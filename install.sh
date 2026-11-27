#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
[[ $EUID == 0 ]] || { echo 'Execute como root'; exit 1; }
MODE=${1:---manual}
[[ $# -le 1 && ( $MODE == --manual || $MODE == --systemd ) ]] || { echo 'Uso: bash install.sh [--manual|--systemd]'; exit 1; }
export UNBOUND_ZABBIX_SERVICE_MODE="$MODE"
if [[ $MODE == --systemd ]]; then
    systemctl is-active --quiet zabbix-agent
fi
for b in /usr/bin/python3 /usr/sbin/unbound-control /usr/sbin/zabbix_agentd /usr/bin/dig; do
    test -x "$b" || { echo "Dependencia ausente: $b"; exit 1; }
done
D=/etc/zabbix/zabbix_agentd.conf.d
F=$D/unbound-v2.conf
P=/usr/local/libexec/zabbix-unbound-v2.py
V=/var/lib/unbound-zabbix/VERSION
mkdir -p "$D" /usr/local/libexec /var/lib/unbound-zabbix
B=$(mktemp -d /root/zabbix-unbound-v2-backup.XXXXXX)
for f in "$F" "$P" "$V"; do
    if [[ -e $f ]]; then cp -a "$f" "$B/"; fi
done
touch "$B/.unbound-zabbix-backup"
rollback(){ bash ./rollback.sh "$B" "$MODE"; }
trap 'echo "Falha; restaurando backup $B" >&2; rollback || echo "Rollback requer verificacao manual" >&2' ERR
install -o root -g root -m 755 collect.py "$P"
install -o root -g root -m 644 userparameters.conf "$F"
chmod 644 "$F"
for k in stats; do
    runuser -u zabbix -- "$P" "$k" >/dev/null
done
/usr/sbin/zabbix_agentd -T -c /etc/zabbix/zabbix_agentd.conf
for k in stats dns4 dns6 bogus; do
    result=$(runuser -u zabbix -- /usr/sbin/zabbix_agentd -t "unbound.v2.$k" -c /etc/zabbix/zabbix_agentd.conf)
    echo "$result"
    if grep -q 'ZBX_NOTSUPPORTED' <<< "$result"; then false; fi
done
if [[ $MODE == --systemd ]]; then
    systemctl restart zabbix-agent
    systemctl is-active --quiet zabbix-agent
else
    echo "Ative os UserParameters pelo supervisor do agente ou zabbix_agentd -R userparameter_reload"
fi
install -m 644 VERSION "$V"
trap - ERR
echo "Backup: $B"
echo "Versao instalada: $(cat "$V")"
echo 'Unbound nao foi reiniciado.'
