#!/usr/bin/env bash
# Sends a test alert so you know email works BEFORE a real failure.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
send_alert "TEST alert" "This is a test alert from pg-backup-toolkit on $HOST_NAME at $(date)."
log INFO "Test alert triggered (check inbox / mail log)"
