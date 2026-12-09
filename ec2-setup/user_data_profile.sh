#!/usr/bin/env bash
set -Eeuo pipefail

exec > >(tee -a /var/log/pgss-benchmark.log) 2>&1

echo "pgss profile bootstrap started at $(date -u +%Y-%m-%dT%H:%M:%SZ)"

status=0
uploaded=0

finish() {
  status="$?"
  set +e

  echo "pgss profile bootstrap finished with status $status at $(date -u +%Y-%m-%dT%H:%M:%SZ)"

  if [[ -n "${RESULT_S3_URI:-}" ]]; then
    mkdir -p /tmp/pgss-upload

    if [[ -d "${RESULT_ROOT:-}" ]]; then
      tar -C "$(dirname "$RESULT_ROOT")" -czf "/tmp/pgss-upload/${RUN_ID}.results.tar.gz" "$(basename "$RESULT_ROOT")"
      aws s3 cp "/tmp/pgss-upload/${RUN_ID}.results.tar.gz" "$RESULT_S3_URI/${RUN_ID}.results.tar.gz" && uploaded=1
    fi

    cp /var/log/pgss-benchmark.log "/tmp/pgss-upload/${RUN_ID}.cloud-init.log"
    aws s3 cp "/tmp/pgss-upload/${RUN_ID}.cloud-init.log" "$RESULT_S3_URI/${RUN_ID}.cloud-init.log" || true
  fi

  if [[ "${AUTO_SHUTDOWN:-none}" != none ]]; then
    if [[ "$status" == "0" && "$uploaded" == "1" ]]; then
      echo "profile succeeded and uploaded; shutting down to $AUTO_SHUTDOWN"
      shutdown -h now
    elif [[ "${SHUTDOWN_ON_FAILURE:-0}" == "1" ]]; then
      echo "profile failed but SHUTDOWN_ON_FAILURE=1; shutting down to $AUTO_SHUTDOWN"
      shutdown -h now
    else
      echo "leaving instance running for inspection"
    fi
  fi

  exit "$status"
}
trap finish EXIT

cat >/etc/pgss-benchmark.env <<'EOF'
__PGSS_BENCHMARK_ENV__
EOF

set -a
# shellcheck source=/dev/null
. /etc/pgss-benchmark.env

# With BACKSTOP_HOURS, shut down after that long whatever happens, so that a
# hung run does not keep the instance up; with AUTO_SHUTDOWN=terminate, the
# instance's shutdown behavior terminates it
if [[ -n "${BACKSTOP_HOURS:-}" ]]; then
  echo "backstop: shutting down in ${BACKSTOP_HOURS} hours"
  shutdown -h "+$((BACKSTOP_HOURS * 60))"
fi
set +a

dnf -y update
dnf -y install \
  bison \
  diffutils \
  flex \
  gcc \
  gcc-c++ \
  git \
  gzip \
  awscli \
  libuuid-devel \
  libxml2-devel \
  libxslt-devel \
  meson \
  ninja-build \
  openssl-devel \
  perl \
  perl-IPC-Run \
  procps-ng \
  python3 \
  readline-devel \
  sysstat \
  tar \
  tmux \
  util-linux \
  which \
  zlib-devel

dnf -y install perf || dnf -y install kernel-tools || true
dnf -y install numactl || true
sysctl -w kernel.perf_event_paranoid=-1 || true
sysctl -w kernel.kptr_restrict=0 || true

runuser -l ec2-user -c "mkdir -p '$WORK_ROOT' '$PREFIX' '$RESULT_ROOT'"

runuser -l ec2-user -c "
  set -Eeuo pipefail
  cd '$WORK_ROOT'
  if [[ ! -d postgres ]]; then
    git clone '$PG_REMOTE' postgres
    git -C postgres remote add samimseih '$PATCH_REMOTE'
  fi
  cd postgres
  git fetch origin '+$BASE_REF:refs/remotes/origin/$BASE_REF'
  git fetch samimseih '+$PATCH_REF:refs/remotes/samimseih/$PATCH_REF'
  if [[ -n '${PATCH_COMMIT:-}' ]] && ! git cat-file -e '${PATCH_COMMIT:-}^{commit}' 2>/dev/null; then
    git fetch samimseih '${PATCH_COMMIT:-}'
  fi
  if [[ ! -d build-release ]]; then
    meson setup build-release \
      --prefix='$PREFIX/pghome/dev' \
      --buildtype=release \
      -Db_ndebug=true \
      -Dcassert=false \
      ${PROFILE_FRAME_POINTERS:+-Dc_args=-fno-omit-frame-pointer}
  fi
  cd '$WORK_ROOT'
  if [[ -d pg_stat_statements_benchmark ]]; then
    git -C pg_stat_statements_benchmark fetch origin
    git -C pg_stat_statements_benchmark reset --hard origin/HEAD
  else
    git clone '$BENCHMARK_REPO' pg_stat_statements_benchmark
  fi
"

cat >"$WORK_ROOT/profile_pgss.sh" <<'EOF'
#!/usr/bin/env bash
set -Eeuo pipefail

PG_WORKTREE="${PG_WORKTREE:?}"
BENCHMARK_DIR="${BENCHMARK_DIR:?}"
PREFIX="${PREFIX:?}"
RESULT_ROOT="${RESULT_ROOT:?}"
PROFILE_COMMITS="${PROFILE_COMMITS:?}"
PROFILE_CLIENTS="${PROFILE_CLIENTS:?}"
PROFILE_SECONDS="${PROFILE_SECONDS:-150}"
PROFILE_WARMUP_SECONDS="${PROFILE_WARMUP_SECONDS:-20}"
PROFILE_RECORD_SECONDS="${PROFILE_RECORD_SECONDS:-90}"
PROFILE_WORKLOAD="${PROFILE_WORKLOAD:-hotcold_4000_100m}"
# PROFILE_SCALE: pgbench scale for select_only (default 10)
PROFILE_SCALE="${PROFILE_SCALE:-10}"
# PROFILE_INTERVAL_SECONDS: a perf window that often
PROFILE_INTERVAL_SECONDS="${PROFILE_INTERVAL_SECONDS:-}"
# PROFILE_FRAME_POINTERS=1: callers in perf
PROFILE_FRAME_POINTERS="${PROFILE_FRAME_POINTERS:-}"
# PROFILE_PGSS=0: no pgss; PROFILE_WORKLOAD=select1: SELECT 1
PROFILE_PGSS="${PROFILE_PGSS:-1}"
# PROFILE_PERF=0: no perf
PROFILE_PERF="${PROFILE_PERF:-1}"
# PROFILE_CALLERS: comma-separated symbols to report callers of
PROFILE_CALLERS="${PROFILE_CALLERS:-}"
# PROFILE_PIN=1: run the server on the first half of the physical cores and
# pgbench on the other half, each with both hyperthreads of its cores;
# PROFILE_SERVER_CORES=N gives the server the first N cores instead
PROFILE_PIN="${PROFILE_PIN:-}"
PROFILE_SERVER_CORES="${PROFILE_SERVER_CORES:-}"
PGSS_MAX="${PGSS_MAX:-5000}"
MAX_CONNECTIONS="${MAX_CONNECTIONS:-300}"
# shared_buffers of the cluster, the initdb default when empty
SHARED_BUFFERS="${SHARED_BUFFERS:-}"
# SHARED_BUFFERS_LIST: run every point at each of these shared_buffers in
# turn, restarting the cluster and reinitializing pgbench for each, with
# results under sb<value>/
SHARED_BUFFERS_LIST="${SHARED_BUFFERS_LIST:-}"
SB_DIR=
# MINMAX_RESET_SECS: reset min/max of all entries that often during each
# point, as run_pgss_benchmark_suite.sh does
MINMAX_RESET_SECS="${MINMAX_RESET_SECS:-}"

PGHOME="$PREFIX/pghome/dev"
PGDATA="$PREFIX/pgdata/dev"
BUILD_DIR="$PG_WORKTREE/build-release"
PGHOST=localhost
PGPORT=5432
PGUSER=postgres
PGDATABASE=postgres

PSQL=("$PGHOME/bin/psql" -X -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE")
PSQL_AT=("$PGHOME/bin/psql" -XAt -F $'\t' -v ON_ERROR_STOP=1 -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -d "$PGDATABASE")
PGBENCH="$PGHOME/bin/pgbench"

SERVER_RUN=()
CLIENT_RUN=()
SERVER_CPUS=
CLIENT_CPUS=
if [[ "$PROFILE_PIN" == 1 ]]; then
  half=$(( $(lscpu -p=CORE | grep -v '^#' | sort -un | wc -l) / 2 ))
  half="${PROFILE_SERVER_CORES:-$half}"
  SERVER_CPUS=$(lscpu -p=CPU,CORE | grep -v '^#' | awk -F, -v h="$half" '$2 < h {print $1}' | paste -sd,)
  CLIENT_CPUS=$(lscpu -p=CPU,CORE | grep -v '^#' | awk -F, -v h="$half" '$2 >= h {print $1}' | paste -sd,)
  SERVER_RUN=(taskset -c "$SERVER_CPUS")
  CLIENT_RUN=(taskset -c "$CLIENT_CPUS")
fi

# pg_ctl and pgbench, on their CPUs with PROFILE_PIN=1
pg_ctl_() {
  "${SERVER_RUN[@]}" "$PGHOME/bin/pg_ctl" "$@"
}

pgbench_() {
  "${CLIENT_RUN[@]}" "$PGBENCH" "$@"
}

threads_for_clients() {
  local clients="$1"

  if ((clients < 32)); then
    echo "$clients"
  else
    echo 32
  fi
}

sql() {
  "${PSQL[@]}" "$@"
}

sql_at() {
  "${PSQL_AT[@]}" "$@"
}

reset_pgss() {
  [[ "$PROFILE_PGSS" == 0 ]] && return 0
  sql -q -c "select pg_stat_statements_reset();" >/dev/null
}

configure_cluster() {
  if [[ -n "$SHARED_BUFFERS" ]]; then
    sql -q -c "ALTER SYSTEM SET shared_buffers = '$SHARED_BUFFERS';" >/dev/null
  fi
  if [[ "$PROFILE_PGSS" == 0 ]]; then
    sql -c "ALTER SYSTEM SET max_connections = '$MAX_CONNECTIONS';"
    pg_ctl_ -D "$PGDATA" -m fast -w -l "$PGDATA/logfile" restart
    return 0
  fi
  sql <<SQL
ALTER SYSTEM SET shared_preload_libraries = 'pg_stat_statements';
ALTER SYSTEM SET pg_stat_statements.max = '$PGSS_MAX';
ALTER SYSTEM SET max_connections = '$MAX_CONNECTIONS';
SQL

  pg_ctl_ -D "$PGDATA" -m fast -w -l "$PGDATA/logfile" restart
  sql -q -c "create extension if not exists pg_stat_statements;" >/dev/null
  reset_pgss
}

recreate_cluster() {
  pg_ctl_ -D "$PGDATA" -m fast -w stop >/dev/null 2>&1 || true
  rm -rf -- "$PGDATA"
  "$PGHOME/bin/initdb" -D "$PGDATA" -U "$PGUSER" --data-checksums
  pg_ctl_ -D "$PGDATA" -l "$PGDATA/logfile" -w start
}

build_commit() {
  local commit="$1"

  echo "==> Building $commit"
  git -C "$PG_WORKTREE" checkout -q "$commit"
  meson configure "$BUILD_DIR" | grep -E '^\s+(buildtype|optimization|debug|b_ndebug|cassert)\s' || true
  ninja -C "$BUILD_DIR" clean
  ninja -C "$BUILD_DIR" install
  recreate_cluster
  configure_cluster
}

start_wait_sampler() {
  local outdir="$1"

  (
    while true; do
      sql_at -c "
        select extract(epoch from clock_timestamp())::numeric(20,3),
               coalesce(wait_event_type, ''),
               coalesce(wait_event, ''),
               count(*)
        from pg_stat_activity
        where datname = current_database()
          and state = 'active'
          and pid <> pg_backend_pid()
        group by 1, 2, 3
        order by 4 desc, 2, 3;"
      sleep 1
    done
  ) >"$outdir/waits.tsv" 2>"$outdir/waits.err" &
  wait_sampler_pid="$!"
}

stop_wait_sampler() {
  if [[ -n "${wait_sampler_pid:-}" ]]; then
    kill "$wait_sampler_pid" 2>/dev/null || true
    wait "$wait_sampler_pid" 2>/dev/null || true
    wait_sampler_pid=""
  fi
}

capture_pgss() {
  local outdir="$1"

  [[ "$PROFILE_PGSS" == 0 ]] && return 0

  sql_at -c "
    select count(*), coalesce(sum(calls), 0)
    from pg_stat_statements(true);" >"$outdir/pgss_count.tsv" 2>"$outdir/pgss_count.err" || true

  sql -c "select * from pg_stat_statements_info;" >"$outdir/pgss_info.out" 2>"$outdir/pgss_info.err" || true
  sql -c "
    select left(query, 80) as query, calls, total_exec_time, mean_exec_time
    from pg_stat_statements(true)
    order by total_exec_time desc
    limit 20;" >"$outdir/top_statements.out" 2>"$outdir/top_statements.err" || true
}

extract_tps() {
  awk '/^tps =/ {v=$3} END {print v+0}' "$1"
}

extract_failed() {
  awk -F: '/number of failed transactions/ {
    gsub(/^[ \t]+/, "", $2);
    split($2, a, " ");
    v = a[1]
  } END {print v+0}' "$1"
}

summarize_waits() {
  local waits="$1"

  awk -F $'\t' '
    NF >= 4 {
      key = ($2 == "" && $3 == "") ? "cpu/no wait" : $2 ":" $3
      counts[key] += $4
    }
    END {
      for (key in counts)
        printf "%s\t%d\n", key, counts[key]
    }' "$waits" | sort -k2,2nr
}

run_point() {
  local label="$1" commit="$2" clients="$3"
  local short_commit threads outdir pgbench_pid status

  short_commit="$(git -C "$PG_WORKTREE" rev-parse --short=12 HEAD)"
  threads="$(threads_for_clients "$clients")"
  outdir="$RESULT_ROOT/$label-$short_commit/$PROFILE_WORKLOAD${SB_DIR:+/$SB_DIR}/c$clients"
  mkdir -p "$outdir"

  {
    echo "label=$label"
    echo "commit=$commit"
    echo "short_commit=$short_commit"
    echo "clients=$clients"
    echo "threads=$threads"
    echo "duration=$PROFILE_SECONDS"
    echo "warmup=$PROFILE_WARMUP_SECONDS"
    echo "record_seconds=$PROFILE_RECORD_SECONDS"
    echo "started_utc=$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  } >"$outdir/meta.txt"

  reset_pgss
  start_wait_sampler "$outdir"
  minmax_pid=
  if [[ "$PROFILE_PGSS" != 0 && -n "$MINMAX_RESET_SECS" ]]; then
    (
      while sleep "$MINMAX_RESET_SECS"; do
        PGOPTIONS='-c pg_stat_statements.track=none' \
          sql_at -c "select pg_stat_statements_reset(0, 0, 0, true)" >/dev/null 2>&1 || true
        date +%s
      done
    ) >"$outdir/minmax_resets.txt" 2>/dev/null &
    minmax_pid="$!"
  fi
  log_start="$(wc -l <"$PGDATA/logfile" 2>/dev/null || echo 0)"

  grep '^cpu[0-9]' /proc/stat >"$outdir/stat.start"
  set +e
  if [[ "$PROFILE_WORKLOAD" == select_only ]]; then
    pgbench_ -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -n -M prepared -S \
      -P 2 -c "$clients" -j "$threads" -T "$PROFILE_SECONDS" "$PGDATABASE" \
      >"$outdir/pgbench.log" 2>&1 &
  elif [[ "$PROFILE_WORKLOAD" == tpcb ]]; then
    pgbench_ -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -n -M prepared \
      -P 2 -c "$clients" -j "$threads" -T "$PROFILE_SECONDS" "$PGDATABASE" \
      >"$outdir/pgbench.log" 2>&1 &
  else
    script="$BENCHMARK_DIR/pgbench_${PROFILE_WORKLOAD/hotcold/hot_cold}.sql"
    if [[ "$PROFILE_WORKLOAD" == select1 ]]; then
      script="$outdir/select1.sql"
      echo "SELECT 1;" >"$script"
    fi
    pgbench_ -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -n -M simple \
      -P 2 -f "$script" \
      -c "$clients" -j "$threads" -T "$PROFILE_SECONDS" "$PGDATABASE" \
      >"$outdir/pgbench.log" 2>&1 &
  fi
  pgbench_pid="$!"

  # vmstat, and NUMA memory every 30 s
  vmstat -t 1 >"$outdir/vmstat.log" 2>&1 &
  vmstat_pid="$!"
  (
    while sleep 30; do
      echo "== $(date +%s)"
      numastat -p postgres 2>/dev/null | tail -n 4
      numastat 2>/dev/null
    done
  ) >"$outdir/numastat.log" 2>&1 &
  numastat_pid="$!"

  sleep "$PROFILE_WARMUP_SECONDS"
  if [[ "$PROFILE_PERF" == 0 ]]; then
    :
  elif ! command -v perf >/dev/null 2>&1; then
    echo "perf not installed" >"$outdir/perf_record.err"
  elif [[ -n "$PROFILE_INTERVAL_SECONDS" ]]; then
    window=0
    report_pids=()
    while kill -0 "$pgbench_pid" 2>/dev/null; do
      at=$((PROFILE_WARMUP_SECONDS + window * PROFILE_INTERVAL_SECONDS))
      perf record -F 99 -g -a -o "$outdir/perf-$at.data" -- sleep "$PROFILE_RECORD_SECONDS" \
        >>"$outdir/perf_record.out" 2>>"$outdir/perf_record.err"
      (
        perf report -i "$outdir/perf-$at.data" --stdio --no-children \
          --sort comm,dso,symbol >"$outdir/perf_report_flat-$at.txt"
        perf report -i "$outdir/perf-$at.data" --stdio --no-children --sort symbol \
          --symbols=LWLockAcquire,LWLockRelease,LWLockAttemptLock \
          --call-graph=caller,0.5,callee,function,percent >"$outdir/perf_lwlock-$at.txt"
      ) 2>>"$outdir/perf_report_flat.err" &
      report_pids+=("$!")
      window=$((window + 1))
      sleep $((PROFILE_INTERVAL_SECONDS - PROFILE_RECORD_SECONDS))
    done
    wait "${report_pids[@]}"
  else
    perf record -F 99 -g -a -o "$outdir/perf.data" -- sleep "$PROFILE_RECORD_SECONDS" \
      >"$outdir/perf_record.out" 2>"$outdir/perf_record.err"
  fi

  wait "$pgbench_pid"
  status="$?"
  grep '^cpu[0-9]' /proc/stat >"$outdir/stat.end"
  kill "$vmstat_pid" "$numastat_pid" ${minmax_pid:+"$minmax_pid"} 2>/dev/null

  # reports after the run, so that they do not take CPU from it
  if [[ "$PROFILE_PERF" != 0 && -z "$PROFILE_INTERVAL_SECONDS" && -f "$outdir/perf.data" ]]; then
    perf report -i "$outdir/perf.data" --stdio --no-children \
      --sort comm,dso,symbol >"$outdir/perf_report_flat.txt" 2>"$outdir/perf_report_flat.err"
    perf report -i "$outdir/perf.data" --stdio --children \
      --sort comm,dso,symbol >"$outdir/perf_report_children.txt" 2>"$outdir/perf_report_children.err"
    if [[ -n "$PROFILE_CALLERS" ]]; then
      perf report -i "$outdir/perf.data" --stdio --no-children --sort symbol \
        --symbols="$PROFILE_CALLERS" \
        --call-graph=caller,0.5,callee,function,percent \
        >"$outdir/perf_callers.txt" 2>"$outdir/perf_callers.err"
    fi
  fi
  set -e

  stop_wait_sampler
  capture_pgss "$outdir"
  summarize_waits "$outdir/waits.tsv" >"$outdir/wait_summary.tsv"
  tail -n 200 "$PGDATA/logfile" >"$outdir/server_log_tail.log" 2>/dev/null || true
  # Lines logged by instrumented builds during this point
  tail -n "+$((log_start + 1))" "$PGDATA/logfile" 2>/dev/null |
    grep 'PGSS_' >"$outdir/pgss_instr.log" || true

  printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
    "$label" "$short_commit" "$clients" "$status" \
    "$(extract_tps "$outdir/pgbench.log")" \
    "$(extract_failed "$outdir/pgbench.log")" \
    "$outdir" >>"$RESULT_ROOT/profile_summary.tsv"

  if [[ "$status" != "0" ]]; then
    echo "pgbench failed for $label $short_commit c$clients; see $outdir/pgbench.log" >&2
  fi
}

capture_env() {
  uname -a
  cat /proc/cmdline
  echo "cpuidle_driver=$(cat /sys/devices/system/cpu/cpuidle/current_driver 2>/dev/null)"
  echo "cpuidle_governor=$(cat /sys/devices/system/cpu/cpuidle/current_governor_ro 2>/dev/null)"
  grep -H . /sys/devices/system/cpu/cpu0/cpuidle/state*/name 2>/dev/null
  echo "thp=$(cat /sys/kernel/mm/transparent_hugepage/enabled)"
  sysctl kernel.sched_autogroup_enabled kernel.numa_balancing 2>/dev/null
  lscpu
  lscpu -e
  free -m
  echo "server_cpus=$SERVER_CPUS"
  echo "client_cpus=$CLIENT_CPUS"
}

init_pgbench() {
  local label="$1" tag="${2:+_$2}"

  pgbench_ -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -i -s "$PROFILE_SCALE" "$PGDATABASE" \
    >"$RESULT_ROOT/select_init_$label$tag.log" 2>&1
  pgbench_ -h "$PGHOST" -p "$PGPORT" -U "$PGUSER" -n -M prepared -S \
    -c 32 -j 32 -T 30 "$PGDATABASE" >"$RESULT_ROOT/select_warmup_$label$tag.log" 2>&1
}

main() {
  local -a commit_specs clients sb_list
  local spec label commit clients_value sb

  capture_env >"$RESULT_ROOT/env.txt" 2>&1 || true

  printf "label\tcommit\tclients\tstatus\ttps\tfailed\toutdir\n" >"$RESULT_ROOT/profile_summary.tsv"

  # shellcheck disable=SC2206
  commit_specs=($PROFILE_COMMITS)
  # shellcheck disable=SC2206
  clients=($PROFILE_CLIENTS)

  for spec in "${commit_specs[@]}"; do
    label="${spec%%=*}"
    commit="${spec#*=}"
    # label-nopgss: no pgss
    PROFILE_PGSS=1
    [[ "$label" == *-nopgss ]] && PROFILE_PGSS=0
    [[ "${PROFILE_PGSS_DEFAULT:-1}" == 0 ]] && PROFILE_PGSS=0
    build_commit "$commit"
    if [[ -z "$SHARED_BUFFERS_LIST" ]]; then
      if [[ "$PROFILE_WORKLOAD" == select_only || "$PROFILE_WORKLOAD" == tpcb ]]; then
        init_pgbench "$label"
      fi
      for clients_value in "${clients[@]}"; do
        echo "==> Profiling $label $commit clients=$clients_value"
        run_point "$label" "$commit" "$clients_value"
      done
      continue
    fi

    # shellcheck disable=SC2206
    sb_list=($SHARED_BUFFERS_LIST)
    for sb in "${sb_list[@]}"; do
      SB_DIR="sb$sb"
      sql -q -c "ALTER SYSTEM SET shared_buffers = '$sb';" >/dev/null
      pg_ctl_ -D "$PGDATA" -m fast -w -l "$PGDATA/logfile" restart
      init_pgbench "$label" "$SB_DIR"
      for clients_value in "${clients[@]}"; do
        echo "==> Profiling $label $commit $SB_DIR clients=$clients_value"
        run_point "$label" "$commit" "$clients_value"
      done
    done
    SB_DIR=
  done
}

main "$@"
EOF

chown ec2-user:ec2-user "$WORK_ROOT/profile_pgss.sh"
chmod +x "$WORK_ROOT/profile_pgss.sh"

runuser -l ec2-user -c "
  set -Eeuo pipefail
  env \
    PG_WORKTREE='$WORK_ROOT/postgres' \
    BENCHMARK_DIR='$WORK_ROOT/pg_stat_statements_benchmark' \
    PREFIX='$PREFIX' \
    RESULT_ROOT='$RESULT_ROOT' \
    PROFILE_COMMITS='${PROFILE_COMMITS:-patch=${PATCH_COMMIT:-samimseih/$PATCH_REF} upstream=origin/$BASE_REF}' \
    PROFILE_CLIENTS='$PROFILE_CLIENTS' \
    PROFILE_SECONDS='$PROFILE_SECONDS' \
    PROFILE_WARMUP_SECONDS='$PROFILE_WARMUP_SECONDS' \
    PROFILE_RECORD_SECONDS='$PROFILE_RECORD_SECONDS' \
    PROFILE_INTERVAL_SECONDS='${PROFILE_INTERVAL_SECONDS:-}' \
    PROFILE_FRAME_POINTERS='${PROFILE_FRAME_POINTERS:-}' \
    PROFILE_PGSS_DEFAULT='${PROFILE_PGSS:-1}' \
    PROFILE_PERF='${PROFILE_PERF:-1}' \
    PROFILE_CALLERS='${PROFILE_CALLERS:-}' \
    PROFILE_PIN='${PROFILE_PIN:-}' \
    PROFILE_SERVER_CORES='${PROFILE_SERVER_CORES:-}' \
    PROFILE_WORKLOAD='${PROFILE_WORKLOAD:-hotcold_4000_100m}' \
    PROFILE_SCALE='${PROFILE_SCALE:-10}' \
    PGSS_MAX='$PGSS_MAX' \
    MAX_CONNECTIONS='$MAX_CONNECTIONS' \
    SHARED_BUFFERS='${SHARED_BUFFERS:-}' \
    SHARED_BUFFERS_LIST='${SHARED_BUFFERS_LIST:-}' \
    MINMAX_RESET_SECS='${MINMAX_RESET_SECS:-}' \
    '$WORK_ROOT/profile_pgss.sh'
"
