# Alertas e ajuste de thresholds

Este guia descreve o template Zabbix 6.0 da versão 2.1.1. Os limites são referências iniciais, não recomendações universais da NLnet Labs. Ajuste conforme carga, perfil de consultas e histórico de cada resolvedor.

## Macros

| Macro | Padrão atual | Unidade | Finalidade |
|---|---:|---|---|
| `{$UNBOUND.CACHE.MIN}` | 80 | % | Eficiência mínima recente do cache |
| `{$UNBOUND.WARMUP}` | 3600 | segundos | Aquecimento após início do Unbound |
| `{$UNBOUND.SERVFAIL.MAX}` | 1 | % | Limite de SERVFAIL recente |
| `{$UNBOUND.LATENCY.MAX}` | 500 | ms | Limite da média recursiva acumulada |
| `{$UNBOUND.RPZ.AGE.MAX}` | 93600 | segundos | Idade máxima do arquivo (26 horas) |
| `{$UNBOUND.RPZ.MIN}` | 1000 | registros | Quantidade mínima de CNAME de bloqueio |

## Como personalizar

No Zabbix 6.0: Configuração → Templates → Template Unbound-DNS → Macros. Altere o valor e salve. Os hosts vinculados herdam a macro, salvo sobrescritas locais. Para ajustar apenas um servidor, use Configuração → Hosts → host desejado → Macros, incluindo macros herdadas. Não é necessário reinstalar o coletor, reimportar YAML ou reiniciar serviços. Confira os valores efetivos e os dados recentes após salvar.

## Triggers existentes

A tabela descreve as expressões atuais, não novas regras. Não há expressões de recuperação separadas no YAML: em condições normais, a recuperação ocorre quando a expressão de problema deixa de ser verdadeira e pode ser avaliada. Ausência de dados não equivale a recuperação. max/min consideram amostras disponíveis, não garantem cobertura integral da janela.

| Trigger | Severidade | Condição de problema |
|---|---|---|
| Coleta ausente | High | Sem dados do item mestre stats por 5 min |
| Teste DNSSEC local IPv4 falhando | High | Máximo dos testes IPv4 em 3 min = 0 e pelo menos 3 amostras |
| Teste DNSSEC local IPv6 falhando | High | Máximo dos testes IPv6 em 3 min = 0 e pelo menos 3 amostras |
| DNSSEC inválido não rejeitado | High | Máximo do teste bogus em 3 min = 0 e último teste IPv4 = 1 |
| Cache hit ratio baixo | Warning | Máximo do ratio recente em 15 min abaixo da macro CACHE.MIN, uptime acima de WARMUP e média de QPS em 15 min > 1 |
| SERVFAIL elevado | High | Mínimo do percentual recente em 5 min acima de SERVFAIL.MAX e média de QPS em 5 min > 1 |
| Requestlist exceeded | High | Máximo da taxa em 5 min > 0 |
| Requestlist overwritten | Warning | Máximo da taxa em 5 min > 0 |
| Respostas indesejadas | Warning | Máximo da taxa unwanted.replies em 5 min > 0 |
| Latência recursiva acumulada elevada | Warning | Mínimo da média acumulada em 5 min acima de LATENCY.MAX e uptime acima de WARMUP |
| Reiniciado | Information | Variação do uptime negativa entre duas amostras |
| RPZ: arquivo antigo | Warning | Última idade do arquivo acima de RPZ.AGE.MAX |
| RPZ: serial divergente | High | Máximo do indicador de correspondência em 15 min = 0 |
| RPZ: coleta ausente | High | Sem dados do item mestre RPZ por 15 min |
| RPZ: quantidade insuficiente | High | Última contagem abaixo de RPZ.MIN |
| RPZ: redução superior a 20% | Warning | Última contagem inferior a 80% da penúltima |
| NTP: daemon sem referência válida | Warning | Máximo do indicador de validade em 5 min = 0 |
| nftables: serviço inativo | High | Máximo do indicador de serviço em 3 min = 0 |

## Cache: exemplo prático

O ratio recente é calculado a cada minuto pela razão das médias das taxas de hits e consultas em 5 min, multiplicada por 100 (o denominador contém uma pequena constante para evitar divisão por zero). A trigger usa o máximo desse indicador em 15 min, não a média de 15 min. Se todas as amostras disponíveis estiverem abaixo de 80%, pode disparar mesmo com eficiência estável de 79%.

Para um resolvedor cuja linha de base recente esteja entre 78% e 80%, experimente CACHE.MIN = 70. Compare horários equivalentes e monitore SERVFAIL, latência, filas e timeouts. Não reduza limites apenas para silenciar uma degradação real. O padrão do YAML permanece 80 nesta revisão documental. O cache acumulado não é usado na trigger de cache recente.

## Ajustes por ambiente e falsos positivos

- Cache: perfil de consultas, TTLs e aquecimento influenciam a eficiência. Ajuste WARMUP quando necessário. Não interprete cache baixo isoladamente como indisponibilidade.
- SERVFAIL: investigue DNSSEC, conectividade e servidores autoritativos; compare com o volume de consultas. Não aumente o limite sem diagnóstico.
- Latência: a métrica atual é acumulada, não latência dos últimos cinco minutos. Compare com carga e filas.
- RPZ: adapte AGE.MAX à periodicidade de atualização com margem; mtime antigo não prova falha de atualização. MIN depende do tamanho esperado da lista; uma redução pode ser legítima. Investigue seriais divergentes.
- IPv6, RPZ, NTP e nftables são condicionais: desative itens e triggers não aplicáveis; não interprete métricas ausentes como zero. Testes locais não comprovam disponibilidade na rede dos clientes.
- Se precisar de histerese, configure uma expressão de recuperação no Zabbix após validar a expressão de problema; não há histerese dedicada no template atual. Exporte o template antes de editar triggers e preserve UUIDs e histórico.

## Referências

- [Macros de usuário — Zabbix 6.0](https://www.zabbix.com/documentation/6.0/en/manual/config/macros/user_macros)
- [Expressões de triggers — Zabbix 6.0](https://www.zabbix.com/documentation/6.0/en/manual/config/triggers/expression)
- [Funções de histórico — Zabbix 6.0](https://www.zabbix.com/documentation/6.0/en/manual/appendix/functions/history)
- [Métricas e diagnóstico](METRICAS.md)
