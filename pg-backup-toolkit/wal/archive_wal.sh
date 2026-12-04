#!/usr/bin/env bash
# postgresql.conf:  archive_command = '/opt/pg-backup-toolkit/wal/archive_wal.sh %p %f'
# Safe archive: never overwrite, atomic rename, exit non-zero on any problem (Postgres retries).
set -euo pipefail
src="$1"; name="$2"

CONF="${PG_BACKUP_CONF:-/etc/pg-backup-toolkit/backup.conf}"
# shellcheck disable=SC1090
[[ -f "$CONF" ]] && source "$CONF"
WAL_DIR="${WAL_ARCHIVE_DIR:-${BACKUP_ROOT:-/var/backups/postgresql}/wal}"
mkdir -p "$WAL_DIR"

dest="$WAL_DIR/$name"
if [[ -f "$dest" ]]; then
  cmp -s "$src" "$dest" && exit 0      # already archived identically
  echo "WAL $name exists with different content" >&2; exit 1
fi
tmp="$dest.tmp.$$"
cp -- "$src" "$tmp"
sync "$tmp" 2>/dev/null || sync
mv -- "$tmp" "$dest"
