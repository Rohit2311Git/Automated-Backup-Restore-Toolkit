# Point-in-Time Recovery (PITR)

Requires: a base backup (`physical/`) + continuous WAL archive (`wal/`).

1. Stop PostgreSQL and move the old data directory aside.
2. Extract `base.tar.gz` into a fresh data directory (mode 700, owner postgres).
3. Empty `pg_wal/` (or keep only what the tar contains).
4. Add to `postgresql.conf` (or `postgresql.auto.conf`):
   ```
   restore_command = 'cp /var/backups/postgresql/wal/%f "%p"'
   recovery_target_time = '2026-01-15 14:30:00+00'
   recovery_target_action = 'promote'
   ```
5. Create the signal file: `touch $PGDATA/recovery.signal`
6. Start PostgreSQL and watch the log until it says recovery is complete and the database accepts connections.
7. Verify data, then take a new base backup.

Tip: pick the recovery target a little BEFORE the bad event (e.g. an accidental DROP TABLE).
