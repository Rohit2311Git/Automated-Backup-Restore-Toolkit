#!/usr/bin/env bash
# Physical base backup (needed for PITR together with WAL archive).
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
acquire_lock

ts="$(date +%Y%m%d_%H%M%S)"
dest="$BACKUP_ROOT/physical/$ts"
mkdir -p "$dest"
touch "$dest/.started"
log INFO "Starting base backup -> $dest"

pg_basebackup -D "$dest" -Ft -z -X stream -c fast \
  -l "base_$ts" --no-password 2>>"$LOG_FILE"

[[ -s "$dest/base.tar.gz" ]] || { log ERROR "base.tar.gz missing/empty"; exit 1; }
gzip -t "$dest/base.tar.gz"
if [[ -f "$dest/pg_wal.tar.gz" ]]; then gzip -t "$dest/pg_wal.tar.gz"; fi

(cd "$dest" && sha256sum ./*.tar.gz > SHA256SUMS)
touch "$dest/.complete"
log INFO "Base backup OK, size $(human_size "$dest")"
