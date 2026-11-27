# Histórico de versões

## Documentação (2.1.1)
- Guia de alertas com seis macros, 18 triggers e ajuste de thresholds; nenhuma mudança no template ou coletor.

## 2.1.1
- Corrige a importação no Zabbix 6.0: remove DISCARD_VALUE das duas etapas JavaScript e retorna null quando não há consultas válidas.
- Correção exclusiva do template; agentes 2.1.0 permanecem compatíveis.

## 2.1.0
- Núcleo independente de hipervisor; Proxmox movido para adaptador opcional.
- Modos explícitos manual e systemd, UserParameters independentes e configuração JSON local.
- Orientações para imagens Docker e serviços opcionais; homologação pendente.

## 2.0.0
- Template Zabbix 6.0 com coleta JSON e itens dependentes.
- Preservação das chaves e UUIDs legados; desativação das duas métricas incompatíveis.
- Métricas de cache, QPS, DNSSEC, RPZ, NTP e disponibilidade.
- Instalação local ou via Proxmox com IDs explícitos, backup e rollback.
- Publicação inicial; homologação em ambiente real pendente.
