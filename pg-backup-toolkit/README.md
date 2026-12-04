# pg-backup-toolkit

Pure Bash backup and restore toolkit for PostgreSQL. No external tools: only
`pg_dump`, `pg_basebackup`, `psql`, `systemd` or `cron`, and (optionally) `mail`.

## Features
- **Logical backups**: every DB via `pg_dump -Fc` + roles/tablespaces via `pg_dumpall --globals-only`
- **Physical backups**: `pg_basebackup` (tar+gzip, WAL streamed)
- **WAL archiving**: safe, atomic `archive_command` script for point-in-time recovery
- **Retention**: age-based cleanup with a minimum-keep safety net; WAL pruned only when safe
- **Restore verification**: restores the latest backup into scratch DBs, runs sanity SQL, drops them
- **Integrity**: SHA-256 checksums for every backup, `.complete` marker so partial backups are never trusted
- **Alerts and logs**: email on any failure, single log file, lock files prevent overlapping runs
- **Scheduling**: systemd timers (default) or cron

## Layout
```
bin/        logical_backup.sh  physical_backup.sh  retention.sh
            restore_verify.sh  restore_verify_physical.sh  test_alert.sh  lib.sh
wal/        archive_wal.sh  postgresql.conf.snippet
config/     backup.conf.example
sql/        sanity_checks.sql      (custom post-restore checks)
systemd/    service template + 4 timers
cron/       pg-backup.cron
docs/       RESTORE_RUNBOOK.md  PITR.md  GIT_WORKFLOW.md
install.sh
```

## Prerequisites
Linux, PostgreSQL 12+ client tools, bash 4+, `flock`, `sha256sum` (all standard).
For email alerts: any `mail` or `sendmail` command (optional).

## Quick start
```bash
git clone <your-repo-url> && cd pg-backup-toolkit
sudo ./install.sh systemd          # or: sudo ./install.sh cron
sudoedit /etc/pg-backup-toolkit/backup.conf
sudo -u postgres /opt/pg-backup-toolkit/bin/test_alert.sh
sudo -u postgres /opt/pg-backup-toolkit/bin/logical_backup.sh
sudo -u postgres /opt/pg-backup-toolkit/bin/restore_verify.sh
```
Enable WAL archiving: add `wal/postgresql.conf.snippet` to `postgresql.conf` and restart PostgreSQL.

## Default schedule
| Job | When | Purpose |
|---|---|---|
| logical_backup | daily 01:30 | per-DB dumps |
| physical_backup | Sunday 02:30 | base backup for PITR |
| restore_verify | Monday 03:30 | proves backups restore |
| retention | daily 04:30 | cleanup |

Check timers: `systemctl list-timers 'pg-backup-*'`
Logs: `/var/log/pg-backup/pg-backup.log` and `journalctl -u 'pg-backup@*'`

## Backup layout on disk
```
/var/backups/postgresql/
  logical/20260101_013000/  globals.sql.gz  mydb.dump  SHA256SUMS  .complete
  physical/20260104_023000/ base.tar.gz  pg_wal.tar.gz  SHA256SUMS  .complete
  wal/                      000000010000000000000012 ...
```

## Restore
See [docs/RESTORE_RUNBOOK.md](docs/RESTORE_RUNBOOK.md) and [docs/PITR.md](docs/PITR.md).

## Safety notes
- Backups on the same disk as the database are not real backups: point `BACKUP_ROOT` to a separate volume or mount, and copy offsite.
- Never commit `backup.conf`, passwords or dumps (covered by `.gitignore`).
- Test restores regularly: `restore_verify.sh` automates this.

## License
MIT
