#!/usr/bin/env bash
# Restore the latest LOGICAL backup into scratch databases and sanity-check them.
# Proves the backup is actually restorable. Scratch DBs are dropped at the end.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
acquire_lock

MIN_TABLES="${VERIFY_MIN_TABLES:-1}"
latest="$(find "$BACKUP_ROOT/logical" -mindepth 1 -maxdepth 1 -type d -exec test -f '{}/.complete' ';' -print | sort | tail -n1)"
[[ -n "$latest" ]] || { log ERROR "No complete logical backup found"; exit 1; }
log INFO "Verifying backup: $latest"

(cd "$latest" && sha256sum -c SHA256SUMS --quiet)
log INFO "Checksums OK"

scratch=()
cleanup() {
  local s
  for s in "${scratch[@]:-}"; do
    [[ -n "$s" ]] && psql -XAtc "DROP DATABASE IF EXISTS \"$s\"" postgres >/dev/null 2>&1 || true
  done
}
trap 'cleanup' EXIT

for f in "$latest"/*.dump; do
  db="$(basename "$f" .dump)"
  tmp="verify_${db}_$(date +%s)"
  scratch+=("$tmp")
  log INFO "Restoring $db -> $tmp"
  createdb "$tmp"
  pg_restore --exit-on-error --no-owner --no-privileges -d "$tmp" "$f" 2>>"$LOG_FILE"

  tables="$(psql -XAtd "$tmp" -c "SELECT count(*) FROM information_schema.tables WHERE table_schema NOT IN ('pg_catalog','information_schema')")"
  (( tables >= MIN_TABLES )) || { log ERROR "$db restored with only $tables tables"; exit 1; }

  # Optional custom sanity checks: SQL that raises an error on failure.
  if [[ -f "$REPO_DIR/sql/sanity_checks.sql" ]]; then
    psql -X -v ON_ERROR_STOP=1 -d "$tmp" -q -f "$REPO_DIR/sql/sanity_checks.sql" >/dev/null
  fi
  log INFO "$db OK ($tables tables)"
  psql -XAtc "DROP DATABASE \"$tmp\"" postgres >/dev/null
done
log INFO "Restore verification PASSED for $latest"
