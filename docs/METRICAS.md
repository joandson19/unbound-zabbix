# Métricas e diagnóstico

| Indicador | Interpretação |
|---|---|
| QPS, hits/s, misses/s | Taxas derivadas de contadores; reinícios podem interromper a série. |
| Cache hit ratio recente | Razão das taxas em janela de cinco minutos. |
| Latência recursiva | Média e mediana acumuladas, não percentis por minuto. |
| Message/RRset | Memória das estruturas reportada pelo daemon, não RSS total. |
| RSS | Memória residente do processo, não memória total do container. |
| Requestlist exceeded/overwritten | Investigar crescimento persistente e comparar com carga. |
| SERVFAIL | Inclui falhas esperadas de DNSSEC; investigar a origem. |
| DNSSEC | Respostas secure/bogus e testes locais. |
| RPZ | Contagem de CNAME de bloqueio e seriais do arquivo e da zona carregada. |
| Idade RPZ | mtime do arquivo; conteúdo idêntico pode não alterar a data mesmo após atualização válida. |
| NTP | Stratum e leap do daemon; não prova de ajuste do relógio do host. |
| nftables | Estado do serviço, não validação do ruleset. |

Compare janelas equivalentes de tráfego. Monitore RAM disponível e swap pelo template Linux e hipervisor. Ajuste macros de alertas conforme histórico. Os testes DNSSEC usam loopback e não comprovam conectividade pela rede de assinantes.

O item mestre utiliza stats_noreset uma vez por minuto. RPZ, NTP e testes funcionais têm coletas separadas. Formatos alternativos de RPZ exigem adaptar o coletor. A idade da RPZ não representa necessariamente a última execução bem-sucedida do cron.

Consulte [Alertas e ajuste de thresholds](ALERTAS.md) para macros, triggers e personalização por host ou template.
