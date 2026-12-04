#!/usr/bin/env bash
# Logical backup: globals (roles/tablespaces) + every database in custom format.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
acquire_lock

ts="$(date +%Y%m%d_%H%M%S)"
dest="$BACKUP_ROOT/logical/$ts"
mkdir -p "$dest"
log INFO "Starting logical backup -> $dest"

pg_dumpall --globals-only | gzip -6 > "$dest/globals.sql.gz"

mapfile -t dbs < <(psql -XAtc "SELECT datname FROM pg_database WHERE NOT datistemplate AND datallowconn ORDER BY 1" postgres)
count=0
for db in "${dbs[@]}"; do
  if is_excluded "$db"; then log INFO "Skipping excluded DB: $db"; continue; fi
  log INFO "Dumping $db"
  pg_dump -Fc -Z 6 -f "$dest/$db.dump" "$db"
  pg_restore -l "$dest/$db.dump" >/dev/null   # quick integrity check of the archive
  count=$((count+1))
done

(cd "$dest" && sha256sum ./* > SHA256SUMS)
echo "$count" > "$dest/.db_count"
touch "$dest/.complete"
log INFO "Logical backup OK: $count DB(s), size $(human_size "$dest")"
