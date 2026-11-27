#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
[[ $# -gt 0 ]] || { echo 'Uso: bash deploy/proxmox.sh CTID [CTID...]'; exit 1; }
for ct in "$@"; do
    [[ $ct =~ ^[0-9]+$ ]] || exit 1
    pct status "$ct" | grep -qx 'status: running'
    stage=$(pct exec "$ct" -- mktemp -d /root/unbound-zabbix.XXXXXX)
    for f in collect.py install.sh rollback.sh VERSION userparameters.conf; do
        pct push "$ct" "$f" "$stage/$f"
    done
    pct exec "$ct" -- bash "$stage/install.sh" --systemd
    pct exec "$ct" -- rm -rf -- "$stage"
done
