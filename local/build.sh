#!/usr/bin/env bash
# Build a git ref of PG_SRC into inst-<short hash>, without touching the
# checkout, and print the install name.
# usage: [PGSS_CFLAGS="<flags>"] build.sh <ref>
# PGSS_CFLAGS: extra C compiler flags, e.g. "-falign-functions=64" to reduce
# code layout noise between builds; the install name then gets a suffix
# derived from the flags, so that builds with other flags are not reused.
set -euo pipefail
. "$(dirname "$(readlink -f "$0")")/common.sh"
[ -n "${PG_SRC:-}" ] || { echo "PG_SRC is not set" >&2; exit 1; }
H=$(git -C "$PG_SRC" rev-parse --short=7 "$1^{commit}")
CFLAGS_EXTRA=${PGSS_CFLAGS:-}
if [ -n "$CFLAGS_EXTRA" ]; then
  H=$H-c$(printf '%s' "$CFLAGS_EXTRA" | md5sum | cut -c1-6)
fi
I=inst-$H
if [ ! -x $I/bin/postgres ]; then
  rm -rf src-$H bld-$H; mkdir src-$H
  git -C "$PG_SRC" archive "$1^{commit}" | tar -x -C src-$H
  echo "PGSS_CFLAGS=$CFLAGS_EXTRA" > bld-$H.log
  meson setup bld-$H src-$H --buildtype=release -Dprefix=$PWD/$I \
    ${CFLAGS_EXTRA:+-Dc_args="$CFLAGS_EXTRA"} >> bld-$H.log 2>&1 &&
    nice ninja -C bld-$H install >> bld-$H.log 2>&1 ||
    { echo "build of $1 failed, see $PWD/bld-$H.log" >&2; exit 1; }
  rm -rf src-$H bld-$H
fi
echo $I
