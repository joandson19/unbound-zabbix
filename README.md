# Unbound-Zabbix

Monitoramento avançado do Unbound com Zabbix. Versão 2.0.0: publicação inicial, homologação em produção pendente.

## Requisitos

Debian 13, Unbound 1.26.2, Zabbix Server 6.0 e agente clássico 7.0 (ambiente alvo), Python 3, bind9-dnsutils, NTPsec e nftables. O coletor pressupõe a zona RPZ local rpz. em /etc/unbound/rpz/rpz.zone, com CNAME de bloqueio. Não requer bibliotecas Python externas.

## 1. Preparação

Exporte o template atual no Zabbix (Configuração → Templates → Exportar). Não desvincule os hosts. No próprio servidor DNS, verifique:

```bash
unbound-checkconf
unbound-control status
runuser -u zabbix -- /usr/sbin/unbound-control stats_noreset
runuser -u zabbix -- /usr/sbin/unbound-control list_auth_zones
runuser -u zabbix -- test -r /etc/unbound/rpz/rpz.zone
runuser -u zabbix -- ntpq -c rv
grep -E '^Include=' /etc/zabbix/zabbix_agentd.conf
```

O Include deve abranger /etc/zabbix/zabbix_agentd.conf.d/*.conf. Resolva eventuais erros antes de instalar; não conceda sudo amplo nem exponha o controle Unbound na rede. Instale somente dependências ausentes.

## 2. Instalação via Proxmox

No host, como root, com git instalado:

```bash
git clone https://github.com/joandson19/unbound-zabbix.git /opt/unbound-zabbix
cd /opt/unbound-zabbix
git log -1 --oneline
pct list
```

Revise o código antes de executá-lo como root. Selecione o ID do primeiro LXC. Exemplo (substitua 201 pelo ID real):

```bash
bash install.sh 201
```

Após validar o primeiro servidor, repita com o segundo ID. O instalador transfere arquivos, cria backups, testa a coleta como zabbix e reinicia apenas o agente. Não modifica Unbound, RPZ, firewall ou NTP.

## 3. Instalação direta

No próprio DNS, como root:

```bash
git clone https://github.com/joandson19/unbound-zabbix.git /opt/unbound-zabbix
cd /opt/unbound-zabbix
bash install.sh
```

## 4. Importação do template

Baixe [zabbix_unbound_v2.yaml](zabbix_unbound_v2.yaml). No Zabbix 6.0:

1. Configuração → Templates → Importar.
2. Selecione o YAML.
3. Marque Criar novos e Atualizar existentes.
4. Desmarque Excluir ausentes em todas as categorias.
5. Confira a prévia e importe. O nome técnico e UUID originais foram preservados.
6. Em Monitoramento → Dados recentes, filtre os hosts e confirme os valores.

As taxas precisam de duas amostras. Os itens calculados usam janela de cinco minutos. Mantenha o template Linux para CPU, RAM, swap e disco.

## 5. Verificação

No DNS:

```bash
systemctl is-active zabbix-agent unbound
cat /var/lib/unbound-zabbix/VERSION
for k in stats rpz ntp dns4 dns6 bogus firewall; do
  runuser -u zabbix -- zabbix_agentd -t "unbound.v2.$k"
done
```

No servidor Zabbix, se zabbix_get estiver instalado e consultas passivas forem permitidas:

```bash
zabbix_get -s ENDERECO_DO_DNS -k unbound.v2.stats
```

Substitua ENDERECO_DO_DNS pelo IP real e respeite a configuração TLS existente. Confira Dados recentes e os gráficos.

## 6. Atualização

No host que contém o clone Git:

```bash
cd /opt/unbound-zabbix
git fetch origin
git log HEAD..origin/main --oneline
git diff HEAD..origin/main
bash update.sh 201
```

Substitua 201 pelo CT real; em instalação direta use bash update.sh sem argumentos. O atualizador exige árvore Git limpa, executa pull --ff-only e reaplica o instalador com backup. Revise o código novo antes de executar. Valide um servidor antes de atualizar o outro. Quando o YAML mudar, reimporte-o manualmente no Zabbix. Não há atualização automática em segundo plano.

## 7. Rollback

Guarde o caminho /root/zabbix-unbound-v2-backup.XXXXXX informado por cada instalação, dentro do DNS. No Proxmox:

```bash
pct push 201 rollback.sh /root/unbound-zabbix-rollback.sh
pct exec 201 -- bash /root/unbound-zabbix-rollback.sh /root/zabbix-unbound-v2-backup.XXXXXX
```

Substitua o CT e caminho pelos valores reais. Em instalação direta, use bash rollback.sh CAMINHO_DO_BACKUP. O rollback restaura apenas arquivos gerenciados e reinicia o agente. Para reverter o template, reimporte o export antigo e desabilite os novos itens manualmente; não exclua histórico inadvertidamente.

## 8. Métricas e diagnóstico

Consulte [Métricas](docs/METRICAS.md) e [Histórico de versões](CHANGELOG.md).

- ZBX_NOTSUPPORTED: confira Include, dependências e acesso ao socket como zabbix.
- Dados ausentes: confira interface, TLS, Server e logs do agente.
- RPZ: confira caminho, SOA, formato e serial carregado.
- NTP: use ntpq -pn e ntpq -c rv; LXC compartilha o relógio do host.
- Falha de instalação: journalctl -u zabbix-agent -n 50; use o backup indicado. Não reinicie o Unbound para corrigir coleta.

## Referências oficiais

- https://unbound.docs.nlnetlabs.nl/
- https://www.zabbix.com/documentation/6.0/en/manual/config/items/itemtypes/dependent_items
- https://www.zabbix.com/documentation/6.0/en/manual/config/items/preprocessing
- https://pve.proxmox.com/pve-docs/pct.1.html
