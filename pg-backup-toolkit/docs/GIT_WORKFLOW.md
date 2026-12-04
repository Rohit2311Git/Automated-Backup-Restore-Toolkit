# Maintaining this repo with Git only

## First push
```bash
git init -b main
git add .
git commit -m "feat: initial backup and restore toolkit"
git remote add origin https://github.com/<user>/pg-backup-toolkit.git
git push -u origin main
```

## Everyday flow (small, meaningful commits)
```bash
git checkout -b feat/s3-copy          # one branch per change
# edit...
bash -n bin/*.sh                      # syntax check, no extra software
git add -p && git commit -m "feat: copy backups to remote mount"
git checkout main && git merge --no-ff feat/s3-copy
git tag -a v1.1.0 -m "v1.1.0" && git push --follow-tags
```

## Commit message style
`feat:` new capability, `fix:` bug, `docs:` documentation, `refactor:`, `chore:`
Update CHANGELOG.md on every release tag.

## Deploy on a server (pull-based)
```bash
git clone <repo> && cd pg-backup-toolkit
git pull && sudo ./install.sh systemd     # upgrade = pull + install again
```

## Ideas to keep adding (good commit history)
- Backup size/duration metrics appended to a CSV
- Offsite copy step (rsync to a mounted share)
- Encryption with `openssl enc` / `gpg` (when available)
- Per-database retention overrides
- A `bin/backup_status.sh` that prints last success time of every job
