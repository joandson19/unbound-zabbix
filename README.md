# Unbound-Zabbix

Monitoramento do Unbound por Zabbix, independente do hipervisor. Versão 2.1.0.

## Arquitetura e requisitos

O núcleo é um coletor Python 3, UserParameters e um template Zabbix 6.0. Não depende de Proxmox, Docker, Kubernetes ou systemd. A instalação automatizada usa caminhos Debian e agente clássico; para outras distribuições ou Agent 2, use os arquivos diretamente e ajuste os caminhos conforme o agente. O coletor precisa conseguir executar unbound-control stats_noreset e dig como usuário do agente. RPZ, NTP e firewall são verificações condicionais à infraestrutura; desabilite itens e triggers não aplicáveis no Zabbix (não interprete ausência como zero).

## Instalação padrão (Linux físico, VM ou LXC)

Dentro do sistema que executa o agente, como root, com git, Python 3, Unbound, zabbix-agent e dig instalados:

```bash
git clone https://github.com/joandson19/unbound-zabbix.git /opt/unbound-zabbix
cd /opt/unbound-zabbix
runuser -u zabbix -- /usr/sbin/unbound-control stats_noreset
grep -E '^Include=' /etc/zabbix/zabbix_agentd.conf
bash install.sh --systemd
```

Revise os scripts antes de executar. O Include deve abranger /etc/zabbix/zabbix_agentd.conf.d/*.conf. O modo --systemd reinicia somente o agente, nunca o Unbound. Sem systemd, use bash install.sh --manual e recarregue o agente pelo seu supervisor ou zabbix_agentd -R userparameter_reload. O instalador valida a coleta principal, guarda backup e tenta restaurar os arquivos em falha. Não concede privilégios novos.

## Configuração local opcional

Crie /etc/unbound-zabbix.json, propriedade root e legível pelo agente. Exemplo de conteúdo (valores padrão):

```json
{
  "control_command": ["unbound-control"],
  "rpz_file": "/etc/unbound/rpz/rpz.zone",
  "rpz_zone": "rpz.",
  "dns4": "127.0.0.1",
  "dns6": "::1"
}
```

control_command é um vetor de argumentos, sem shell. Ajuste caminhos e destinos ao ambiente, sem expor a interface administrativa do Unbound à internet. A configuração local não é sobrescrita por atualizações.

## Docker e ambientes sem systemd

Consulte [Implantação em containers](docs/CONTAINERS.md). Use o coletor e o arquivo userparameters.conf diretamente na imagem do agente, em vez de instalar no host Docker. O agente precisa acessar o controle do Unbound e os arquivos necessários; localhost aponta para o próprio namespace. Não há imagem Docker universal publicada.

## Importação no Zabbix

Exporte o template antigo antes de importar [zabbix_unbound_v2.yaml](zabbix_unbound_v2.yaml). Em Configuração → Templates → Importar, marque Criar novos e Atualizar existentes, deixe Excluir ausentes desmarcado. Preserve o vínculo dos hosts. UUIDs e chaves do template 2.0 são mantidos.

Confira Monitoramento → Dados recentes. As taxas exigem duas amostras. Mantenha o template Linux ou de containers para recursos gerais. Desabilite as verificações e triggers de NTP, RPZ, IPv6 ou nftables quando não se aplicarem.

## Atualização

Dentro do sistema onde o projeto foi clonado:

```bash
cd /opt/unbound-zabbix
git fetch origin
git diff HEAD..origin/main
bash update.sh --systemd
```

Para ambiente sem systemd, use bash update.sh --manual e recarregue o agente. O atualizador exige árvore limpa e usa git pull --ff-only. Para Docker imutável, atualize o código fonte da imagem e reconstrua/reimplante pelo fluxo do seu projeto. Valide uma instância antes de atualizar as demais. Reimporte o YAML somente quando houver mudanças nele.

## Rollback

Use o caminho de backup informado pelo instalador, dentro do DNS:

```bash
bash rollback.sh /root/zabbix-unbound-v2-backup.XXXXXX --systemd
```

Substitua o caminho pelo real. Sem systemd, use --manual e recarregue o agente. Para Docker, restaure a imagem/configuração anterior. Para reverter o template, reimporte o export antigo e desabilite novos itens sem apagar histórico inadvertidamente.

## Proxmox opcional

O adaptador separado deploy/proxmox.sh é apenas conveniência. No host com o repositório clonado, execute bash deploy/proxmox.sh CTID (substitua CTID pelo ID real). Para atualizar, git pull --ff-only e execute novamente o adaptador. O núcleo não detecta nem usa pct.

## Diagnóstico

Execute runuser -u zabbix -- /usr/local/libexec/zabbix-unbound-v2.py stats e zabbix_agentd -t unbound.v2.stats. Confira Include, permissões do controle, dependências e logs. Não conceda sudo amplo nem reinicie o Unbound para corrigir coleta. NTP e firewall dependem dos serviços presentes; as verificações locais não substituem testes pela rede de clientes.

[Indicadores](docs/METRICAS.md) · [Histórico](CHANGELOG.md)

Referências: [Zabbix 6.0 UserParameters](https://www.zabbix.com/documentation/6.0/en/manual/config/items/userparameters), [Unbound](https://unbound.docs.nlnetlabs.nl/), [Docker bind mounts](https://docs.docker.com/engine/storage/bind-mounts/).

A instalação e os cenários Docker ainda precisam de homologação real.
