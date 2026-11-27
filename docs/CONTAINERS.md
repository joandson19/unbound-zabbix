# Containers e ambientes sem systemd

O projeto não exige Docker nem Proxmox. Em Docker, incorpore os arquivos à imagem que executa o agente Zabbix ou monte-os somente para leitura em caminhos equivalentes. Exemplo de fragmento de Dockerfile para uma imagem existente que já possui agente, Python 3, dig e unbound-control:

```dockerfile
COPY collect.py /usr/local/libexec/zabbix-unbound-v2.py
COPY userparameters.conf /etc/zabbix/zabbix_agentd.conf.d/unbound-v2.conf
RUN chmod 755 /usr/local/libexec/zabbix-unbound-v2.py
```

Adapte o Include e os caminhos à imagem escolhida; o fragmento não é uma imagem completa. O agente deve executar com usuário não privilegiado. Em containers separados, configure o acesso ao controle com socket compartilhado ou interface TCP autenticada com certificados, usando control_command no JSON local. Não monte o socket Docker, não use privileged e não publique o controle administrativo. Se compartilhar socket, restrinja a montagem e as permissões ao agente autorizado; o protocolo de controle tem poderes administrativos. Ajuste dns4/dns6 para o endereço real do resolvedor no namespace do agente. Se RPZ estiver em outro container, disponibilize o arquivo em montagem somente leitura; se não existir, desabilite seus itens e triggers. NTP e firewall geralmente pertencem ao host: desabilite verificações locais não aplicáveis e monitore o host separadamente. RSS de processo exige visibilidade do processo, portanto desabilite o item em agente separado quando não for representativo.

Teste o coletor como usuário do agente. Atualize reconstruindo a imagem com uma revisão Git conhecida e recriando somente o componente de monitoramento quando separado. Preserve configuração e dados persistentes, e mantenha a imagem anterior para rollback. O template permanece o mesmo. Nenhum cenário Docker foi testado em execução nesta versão.
