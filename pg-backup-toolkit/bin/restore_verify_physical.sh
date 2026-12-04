#!/usr/bin/env bash
# Extract latest base backup to a temp dir, start a throwaway instance on another port, run checks.
# Run as the postgres OS user. Set PG_BIN in config if pg_ctl is not next to pg_basebackup.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
acquire_lock

PG_BIN="${PG_BIN:-$(dirname "$(command -v pg_basebackup)")}"
TEST_PORT="${VERIFY_PORT:-55432}"
latest="$(find "$BACKUP_ROOT/physical" -mindepth 1 -maxdepth 1 -type d -exec test -f '{}/.complete' ';' -print | sort | tail -n1)"
[[ -n "$latest" ]] || { log ERROR "No complete physical backup found"; exit 1; }
log INFO "Verifying physical backup: $latest"
(cd "$latest" && sha256sum -c SHA256SUMS --quiet)

work="$(mktemp -d "${VERIFY_TMP:-/tmp}/pgverify.XXXXXX")"
cleanup() { "$PG_BIN/pg_ctl" -D "$work" -m immediate stop >/dev/null 2>&1 || true; rm -rf "$work"; }
trap cleanup EXIT

tar -xzf "$latest/base.tar.gz" -C "$work"
mkdir -p "$work/pg_wal"
if [[ -f "$latest/pg_wal.tar.gz" ]]; then tar -xzf "$latest/pg_wal.tar.gz" -C "$work/pg_wal"; fi
chmod 700 "$work"

"$PG_BIN/pg_ctl" -D "$work" -w -t 120 -l "$work/verify.log" \
  -o "-p $TEST_PORT -c listen_addresses='' -c unix_socket_directories=/tmp -c archive_mode=off" start

PGHOST=/tmp PGPORT="$TEST_PORT" psql -XAtc "SELECT 'instance up, dbs=' || count(*) FROM pg_database" postgres | tee -a "$LOG_FILE"
log INFO "Physical restore verification PASSED"
