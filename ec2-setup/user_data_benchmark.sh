#!/usr/bin/env bash
set -Eeuo pipefail

exec > >(tee -a /var/log/pgss-benchmark.log) 2>&1

echo "pgss benchmark bootstrap started at $(date -u +%Y-%m-%dT%H:%M:%SZ)"

status=0
uploaded=0

finish() {
  status="$?"
  set +e

  echo "pgss benchmark bootstrap finished with status $status at $(date -u +%Y-%m-%dT%H:%M:%SZ)"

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
      echo "benchmark succeeded and uploaded; shutting down to $AUTO_SHUTDOWN"
      shutdown -h now
    elif [[ "${SHUTDOWN_ON_FAILURE:-0}" == "1" ]]; then
      echo "benchmark failed but SHUTDOWN_ON_FAILURE=1; shutting down to $AUTO_SHUTDOWN"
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

# A reused instance, see REUSE_INSTANCE_ID, was set up by its first run.
SETUP_DONE=/var/lib/pgss-benchmark-setup-done
if [[ -e "$SETUP_DONE" ]]; then
  echo "reusing instance set up at $(cat "$SETUP_DONE")"
else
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
fi

runuser -l ec2-user -c "mkdir -p '$WORK_ROOT' '$PREFIX'"

# Stop a server left by an interrupted run.
for pid_file in "$PREFIX"/pgdata/*/postmaster.pid; do
  [[ -e "$pid_file" ]] || continue
  pgdata="$(dirname "$pid_file")"
  for pg_ctl in "$PREFIX"/pghome/*/bin/pg_ctl; do
    runuser -l ec2-user -c "'$pg_ctl' -D '$pgdata' stop -m fast" && break
  done
done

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
  # The commits to benchmark may be on no fetched branch
  if [[ -n '${PATCH_COMMIT:-}' ]] && ! git cat-file -e '${PATCH_COMMIT:-}^{commit}' 2>/dev/null; then
    git fetch samimseih '${PATCH_COMMIT:-}'
  fi
  if [[ -n '${BASE_COMMIT:-}' ]] && ! git cat-file -e '${BASE_COMMIT:-}^{commit}' 2>/dev/null; then
    git fetch origin '${BASE_COMMIT:-}'
  fi
  for c in ${EXTRA_COMMITS:-}; do
    git cat-file -e \$c^{commit} 2>/dev/null || git fetch samimseih \$c
  done
  if [[ ! -d build-release ]]; then
    meson setup build-release \
      --prefix='$PREFIX/pghome/dev' \
      --buildtype=release \
      -Db_ndebug=true \
      -Dcassert=false
  fi
  cd '$WORK_ROOT'
  if [[ -d pg_stat_statements_benchmark ]]; then
    git -C pg_stat_statements_benchmark fetch origin
    git -C pg_stat_statements_benchmark reset --hard origin/HEAD
  else
    git clone '$BENCHMARK_REPO' pg_stat_statements_benchmark
  fi
"
date -u +%Y-%m-%dT%H:%M:%SZ >"$SETUP_DONE"

COMMITS="${PATCH_COMMIT:-samimseih/$PATCH_REF} ${EXTRA_COMMITS:-} ${BASE_COMMIT:-origin/$BASE_REF}"
SUITE_BUILD_MODE=worktree

runuser -l ec2-user -c "
  set -Eeuo pipefail
  cd '$WORK_ROOT/pg_stat_statements_benchmark'
  env \
    PG_WORKTREE='$WORK_ROOT/postgres' \
    BUILD_MODE='$SUITE_BUILD_MODE' \
    PREFIX='$PREFIX' \
    WORKTREE_NAME=dev \
    BUILD_DIR='$WORK_ROOT/postgres/build-release' \
    COMMITS='$COMMITS' \
    CLIENTS='$CLIENTS' \
    SELECT_CLIENTS='$SELECT_CLIENTS' \
    HOTCOLD_100M_CLIENTS='$HOTCOLD_100M_CLIENTS' \
    HOTCOLD_1500_CLIENTS='$HOTCOLD_1500_CLIENTS' \
    HOTCOLD_50K_CLIENTS='${HOTCOLD_50K_CLIENTS:-$CLIENTS}' \
    HOTCOLD_SECONDS='$HOTCOLD_SECONDS' \
    SELECT_SECONDS='$SELECT_SECONDS' \
    RUN_HOTCOLD_4000_100M='$RUN_HOTCOLD_4000_100M' \
    RUN_HOTCOLD_4000_1500='$RUN_HOTCOLD_4000_1500' \
    RUN_HOTCOLD_4000_50K='${RUN_HOTCOLD_4000_50K:-0}' \
    RUN_SELECT_ONLY='$RUN_SELECT_ONLY' \
    RUN_TRICKLE_5000='${RUN_TRICKLE_5000:-0}' \
    TRICKLE_CLIENTS='${TRICKLE_CLIENTS:-32}' \
    TRICKLE_SECONDS='${TRICKLE_SECONDS:-300}' \
    TRICKLE_RATE='${TRICKLE_RATE:-1}' \
    TRICKLE_RESIDENTS='${TRICKLE_RESIDENTS:-5000}' \
    RUN_ORDER='$RUN_ORDER' \
    CLIENT_ORDER='$CLIENT_ORDER' \
    PGSS_SAMPLE_SECONDS='$PGSS_SAMPLE_SECONDS' \
    PGSS_SAMPLE_START_DELAY_SECONDS='$PGSS_SAMPLE_START_DELAY_SECONDS' \
    PROGRESS_SECONDS='$PROGRESS_SECONDS' \
    MINMAX_RESET_SECS='${MINMAX_RESET_SECS:-}' \
    SELECT_SCALE='$SELECT_SCALE' \
    PGSS_MAX='$PGSS_MAX' \
    PGSS_QUERY_TEXT_MEMORY='$PGSS_QUERY_TEXT_MEMORY' \
    MAX_CONNECTIONS='$MAX_CONNECTIONS' \
    SHARED_BUFFERS='${SHARED_BUFFERS:-}' \
    RESULT_ROOT='$RESULT_ROOT' \
    ./run_pgss_benchmark_suite.sh
"
