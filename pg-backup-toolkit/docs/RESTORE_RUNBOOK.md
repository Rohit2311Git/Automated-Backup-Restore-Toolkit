# Restore Runbook

## A. Restore one database (logical)
```bash
B=/var/backups/postgresql/logical/<timestamp>
cd $B && sha256sum -c SHA256SUMS            # verify first
createdb mydb_restored
pg_restore --no-owner -j 4 -d mydb_restored $B/mydb.dump
```
Restore one table only: `pg_restore -t tablename -d mydb $B/mydb.dump`
List contents: `pg_restore -l $B/mydb.dump`

## B. Restore roles/tablespaces (fresh server)
```bash
gunzip -c $B/globals.sql.gz | psql postgres
```

## C. Restore full cluster (physical)
```bash
sudo systemctl stop postgresql
mv /var/lib/postgresql/16/main /var/lib/postgresql/16/main.old   # keep until sure
mkdir -m 700 /var/lib/postgresql/16/main && chown postgres: /var/lib/postgresql/16/main
P=/var/backups/postgresql/physical/<timestamp>
sudo -u postgres tar -xzf $P/base.tar.gz -C /var/lib/postgresql/16/main
sudo -u postgres tar -xzf $P/pg_wal.tar.gz -C /var/lib/postgresql/16/main/pg_wal
sudo systemctl start postgresql
```
For recovery to a specific time, see PITR.md.

## Checklist after any restore
- [ ] `SELECT count(*)` on key tables
- [ ] Application connects
- [ ] `ANALYZE;` to refresh statistics
- [ ] Re-enable archiving / take a fresh base backup
