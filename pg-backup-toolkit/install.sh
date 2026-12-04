#!/usr/bin/env bash
# Usage: sudo ./install.sh [systemd|cron]
set -euo pipefail
MODE="${1:-systemd}"
[[ $EUID -eq 0 ]] || { echo "Run as root (sudo)"; exit 1; }
SRC="$(cd "$(dirname "$0")" && pwd)"
DEST=/opt/pg-backup-toolkit

mkdir -p "$DEST" /etc/pg-backup-toolkit /var/backups/postgresql/logical /var/backups/postgresql/physical /var/backups/postgresql/wal /var/log/pg-backup
cp -r "$SRC/bin" "$SRC/wal" "$SRC/sql" "$DEST"/
chmod 755 "$DEST"/bin/*.sh "$DEST"/wal/*.sh
[[ -f /etc/pg-backup-toolkit/backup.conf ]] || cp "$SRC/config/backup.conf.example" /etc/pg-backup-toolkit/backup.conf
chown -R postgres:postgres /var/backups/postgresql /var/log/pg-backup
chmod 700 /var/backups/postgresql

if [[ "$MODE" == "systemd" ]]; then
  cp "$SRC"/systemd/* /etc/systemd/system/
  systemctl daemon-reload
  for t in logical physical verify retention; do systemctl enable --now "pg-backup-$t.timer"; done
  systemctl list-timers 'pg-backup-*'
else
  cp "$SRC/cron/pg-backup.cron" /etc/cron.d/pg-backup
  echo "Cron installed."
fi
echo "Next: edit /etc/pg-backup-toolkit/backup.conf, then run: sudo -u postgres $DEST/bin/test_alert.sh"
