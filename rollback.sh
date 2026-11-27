#!/bin/bash
set -euo pipefail
[[ $EUID == 0 && $# -ge 1 && $# -le 2 ]] || { echo 'Uso: bash rollback.sh /root/zabbix-unbound-v2-backup.XXXXXX'; exit 1; }
MODE=${2:---manual}
[[ $MODE == --manual || $MODE == --systemd ]] || exit 1
B=$(realpath "$1")
[[ $B == /root/zabbix-unbound-v2-backup.* && -f $B/.unbound-zabbix-backup ]] || { echo 'Backup invalido'; exit 1; }
for f in /etc/zabbix/zabbix_agentd.conf.d/unbound-v2.conf /usr/local/libexec/zabbix-unbound-v2.py /var/lib/unbound-zabbix/VERSION; do
    if [[ -e $B/$(basename "$f") ]]; then
        cp -a "$B/$(basename "$f")" "$f"
    else
        rm -f -- "$f"
    fi
done
/usr/sbin/zabbix_agentd -T -c /etc/zabbix/zabbix_agentd.conf
if [[ $MODE == --systemd ]]; then
    systemctl restart zabbix-agent
    systemctl is-active zabbix-agent
else
    echo 'Recarregue os UserParameters pelo mecanismo de supervisao local.'
fi
