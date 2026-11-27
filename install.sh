#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
[[ $EUID == 0 ]] || { echo 'Execute como root'; exit 1; }
# No Proxmox, informe explicitamente os IDs dos LXCs.
if command -v pct >/dev/null; then
    [[ $# -gt 0 ]] || { echo 'Uso no Proxmox: bash install.sh CTID [CTID...]'; exit 1; }
    for ct in "$@"; do
        [[ $ct =~ ^[0-9]+$ ]] || exit 1
        pct status "$ct" | grep -qx 'status: running'
        stage=$(pct exec "$ct" -- mktemp -d /root/unbound-zabbix.XXXXXX)
        for f in collect.py install.sh rollback.sh VERSION; do
            pct push "$ct" "$f" "$stage/$f"
        done
        pct exec "$ct" -- bash "$stage/install.sh"
        pct exec "$ct" -- rm -rf -- "$stage"
    done
    exit 0
fi
[[ $# == 0 ]] || { echo 'Dentro do LXC, execute sem argumentos'; exit 1; }
for b in /usr/bin/python3 /usr/sbin/unbound-control /usr/sbin/zabbix_agentd /usr/bin/dig /usr/bin/ntpq; do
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
rollback(){ bash ./rollback.sh "$B"; }
trap 'echo "Falha; restaurando backup $B" >&2; rollback || echo "Rollback requer verificacao manual" >&2' ERR
install -o root -g root -m 755 collect.py "$P"
cat > "$F" <<EOF
UserParameter=unbound.v2.stats,$P stats
UserParameter=unbound.v2.rpz,$P rpz
UserParameter=unbound.v2.ntp,$P ntp
UserParameter=unbound.v2.dns4,$P dns4
UserParameter=unbound.v2.dns6,$P dns6
UserParameter=unbound.v2.bogus,$P bogus
UserParameter=unbound.v2.firewall,/usr/bin/systemctl is-active --quiet nftables && echo 1 || echo 0
EOF
chmod 644 "$F"
for k in stats rpz ntp; do
    runuser -u zabbix -- "$P" "$k" >/dev/null
done
/usr/sbin/zabbix_agentd -T -c /etc/zabbix/zabbix_agentd.conf
for k in stats rpz ntp dns4 dns6 bogus firewall; do
    result=$(runuser -u zabbix -- /usr/sbin/zabbix_agentd -t "unbound.v2.$k" -c /etc/zabbix/zabbix_agentd.conf)
    echo "$result"
    if grep -q 'ZBX_NOTSUPPORTED' <<< "$result"; then false; fi
done
systemctl restart zabbix-agent
systemctl is-active --quiet zabbix-agent
install -m 644 VERSION "$V"
trap - ERR
echo "Backup: $B"
echo "Versao instalada: $(cat "$V")"
echo 'Apenas o agente Zabbix foi reiniciado.'
