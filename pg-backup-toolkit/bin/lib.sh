#!/usr/bin/env bash
# Shared helpers: config loading, logging, locking, email alerts, error trap.
set -Eeuo pipefail

LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(dirname "$LIB_DIR")"

CONF="${PG_BACKUP_CONF:-/etc/pg-backup-toolkit/backup.conf}"
[[ -f "$CONF" ]] || CONF="$REPO_DIR/config/backup.conf"
[[ -f "$CONF" ]] || { echo "ERROR: config not found. Copy config/backup.conf.example" >&2; exit 2; }
# shellcheck disable=SC1090
source "$CONF"

: "${BACKUP_ROOT:?BACKUP_ROOT not set}"
: "${LOG_DIR:?LOG_DIR not set}"
RETENTION_DAYS="${RETENTION_DAYS:-7}"
MIN_KEEP="${MIN_KEEP:-2}"
EXCLUDE_DBS="${EXCLUDE_DBS:-}"
JOB_NAME="$(basename "${0:-job}" .sh)"
HOST_NAME="$(hostname -s)"

mkdir -p "$BACKUP_ROOT" "$LOG_DIR"
LOG_FILE="$LOG_DIR/pg-backup.log"

export PGHOST="${PGHOST:-/var/run/postgresql}"
export PGPORT="${PGPORT:-5432}"
export PGUSER="${PGUSER:-postgres}"

log() {  # log LEVEL message...
  local lvl="$1"; shift
  printf '%s [%s] [%s] %s\n' "$(date '+%F %T')" "$lvl" "$JOB_NAME" "$*" | tee -a "$LOG_FILE" >&2
}

send_alert() {  # send_alert "subject" "body"
  local subject="[pg-backup][$HOST_NAME] $1" body="$2"
  [[ -n "${ALERT_EMAIL:-}" ]] || { log WARN "ALERT_EMAIL not set; alert only logged"; return 0; }
  if command -v mail >/dev/null 2>&1; then
    printf '%s\n' "$body" | mail -s "$subject" "$ALERT_EMAIL" || log WARN "mail command failed"
  elif command -v sendmail >/dev/null 2>&1; then
    { printf 'To: %s\nSubject: %s\n\n%s\n' "$ALERT_EMAIL" "$subject" "$body"; } | sendmail -t || log WARN "sendmail failed"
  else
    log WARN "No mail/sendmail found; alert only logged"
  fi
}

_on_error() {
  local line="$1" code="$2"
  log ERROR "Job failed at line $line (exit $code)"
  send_alert "$JOB_NAME FAILED" "Job: $JOB_NAME
Host: $HOST_NAME
Line: $line
Exit code: $code
Time: $(date '+%F %T')

Last 30 log lines:
$(tail -n 30 "$LOG_FILE" 2>/dev/null)"
  exit "$code"
}
trap '_on_error $LINENO $?' ERR

acquire_lock() {  # prevents overlapping runs of same job
  exec 9>"$BACKUP_ROOT/.lock-$JOB_NAME"
  flock -n 9 || { log WARN "Another $JOB_NAME is already running. Exiting."; exit 0; }
}

is_excluded() {
  local db="$1" x
  for x in $EXCLUDE_DBS; do [[ "$x" == "$db" ]] && return 0; done
  return 1
}

human_size() { du -sh "$1" | cut -f1; }
