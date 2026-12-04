#!/usr/bin/env bash
# Retention: delete backups older than RETENTION_DAYS but always keep MIN_KEEP newest complete ones.
# WAL files are pruned only if older than the oldest base backup that is still kept.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
acquire_lock

prune_dir() {
  local dir="$1" kept=0 d
  [[ -d "$dir" ]] || return 0
  while IFS= read -r d; do
    if [[ -f "$d/.complete" ]]; then
      kept=$((kept+1))
      if (( kept > MIN_KEEP )) && [[ -n "$(find "$d" -maxdepth 0 -mtime +"$RETENTION_DAYS")" ]]; then
        log INFO "Deleting old backup: $d"; rm -rf -- "$d"
      fi
    elif [[ -n "$(find "$d" -maxdepth 0 -mtime +1)" ]]; then
      log WARN "Deleting incomplete backup: $d"; rm -rf -- "$d"
    fi
  done < <(find "$dir" -mindepth 1 -maxdepth 1 -type d | sort -r)
}

prune_dir "$BACKUP_ROOT/logical"
prune_dir "$BACKUP_ROOT/physical"

WAL_DIR="${WAL_ARCHIVE_DIR:-$BACKUP_ROOT/wal}"
if [[ -d "$WAL_DIR" ]]; then
  oldest="$(find "$BACKUP_ROOT/physical" -mindepth 2 -maxdepth 2 -name .started 2>/dev/null | sort | head -n1 || true)"
  if [[ -n "$oldest" ]]; then
    epoch="$(stat -c %Y "$oldest")"
    cutoff=$((epoch - 3600))   # 1h safety margin
    n="$(find "$WAL_DIR" -type f ! -newermt "@$cutoff" | wc -l)"
    find "$WAL_DIR" -type f ! -newermt "@$cutoff" -delete
    log INFO "Pruned $n WAL file(s) older than oldest kept base backup"
  else
    log INFO "No base backup found; WAL pruning skipped"
  fi
fi
log INFO "Retention done"
