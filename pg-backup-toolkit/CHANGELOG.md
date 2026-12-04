# Changelog

## [1.0.0]
- Logical backup (pg_dump custom format + globals) with checksums
- Physical base backup (pg_basebackup) + WAL archiving script
- Retention with MIN_KEEP safety and WAL-aware pruning
- Restore verification (logical + physical)
- systemd timers, cron alternative, email alerts, logging, locking
