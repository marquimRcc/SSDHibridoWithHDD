# Monitor em tempo real do Z:

Este monitor roda em segundo plano e não otimiza enquanto o Z: está recebendo gravações.

Comportamento padrão:

- coleta a escrita do Z: a cada 30 segundos;
- considera o volume quieto abaixo de 1 MB/s;
- aguarda 5 minutos quieto;
- não executa se houver Storage Job ativo;
- aplica TierOptimize no máximo uma vez a cada 6 horas;
- inicia automaticamente no logon.

## Instalação

Execute scripts/install-z-tier-monitor.ps1 em PowerShell como Administrador.

Para remover:

    Unregister-ScheduledTask -TaskName Z-Tier-Realtime-Monitor -Confirm:$false

Este monitor não transforma a camada HDD em SSD e não acelera a gravação atual. Ele evita que a otimização concorra com a Steam.