# SSDHibridoWithHDD

Configuração documentada de um volume híbrido nativo do Windows usando um SSD SATA e um HDD SATA em um único volume Z:.

## Objetivo

Usar o Storage Spaces do Windows com dois tiers:

- tier SSD para desempenho;
- tier HDD para capacidade;
- um único volume NTFS Z:;
- modo Simple, sem espelhamento ou redundância.

> O modo Simple maximiza capacidade e desempenho, mas a falha de qualquer disco pode comprometer o volume inteiro. Mantenha backups.

## Hardware deste PC

- SSD: XrayDisk 1TB SSD — Storage Spaces DeviceId 1
- HDD: TOSHIBA MQ04ABF100 — Storage Spaces DeviceId 0
- NVMe do Windows: Netac NVMe SSD 500GB — DeviceId 2, preservado e fora do pool

## Resultado validado

- Pool: ZPool
- Virtual disk: Z-Hybrid
- Volume: Z:
- Label: SSDHDD
- Sistema de arquivos: NTFS
- Capacidade: aproximadamente 1,93 TB
- Tier SSD: aproximadamente 966 GB
- Tier HDD: aproximadamente 966 GB
- Estado do pool, virtual disk e volume: Healthy / OK
- Cache de escrita observado: 1 GiB

## Desempenho observado

Teste de gravação sequencial de 4 GiB com WriteThrough:

- aproximadamente 385 MB/s

Um teste de leitura imediato marcou aproximadamente 6,4 GB/s, mas esse resultado foi servido pelo cache da memória e não deve ser usado como velocidade física do volume.

A Steam pode apresentar quedas para cerca de 10 MB/s durante patches porque descompacta arquivos e faz gravações aleatórias. Isso é diferente de uma cópia sequencial grande.

## Reconstrução após formatação

1. Faça backup de tudo.
2. Abra PowerShell como Administrador.
3. Feche Steam e janelas do Explorer que usem Z:.
4. Limpe somente o SSD Xray e o HDD Toshiba.
5. Execute scripts/create-z-hybrid.ps1.
6. Confirme que o NVMe Netac não foi incluído.
7. Restaure os jogos/arquivos no novo Z:.

O script valida os nomes dos três discos antes de criar o pool. Ele não deve ser executado com dados importantes nos dois discos-alvo.

## Otimização manual

Depois de uma grande instalação ou atualização:

    Optimize-Volume -DriveLetter Z -TierOptimize -Verbose

O script equivalente está em scripts/optimize-z-tier.ps1.

Não é recomendado executar a otimização enquanto a Steam estiver gravando intensamente. Ela deve ocorrer em uma pausa entre downloads ou quando o PC estiver ocioso.

## Monitor em segundo plano

A branch feature/realtime-z-tier-monitor contém um monitor que observa a gravação do Z: e otimiza somente após um período de baixa atividade, com cooldown para não disputar I/O com a Steam.

Esse monitor não transforma o HDD em SSD e não acelera uma gravação que já está acontecendo; ele reduz o acúmulo de dados aguardando reorganização entre tiers.

## Diagnóstico

Comandos úteis:

    Get-Volume -DriveLetter Z
    Get-VirtualDisk -FriendlyName Z-Hybrid
    Get-StoragePool -FriendlyName ZPool
    Get-VirtualDisk -FriendlyName Z-Hybrid | Get-StorageTier
    Get-StorageJob
    Get-PhysicalDisk

Sinais saudáveis:

- HealthStatus: Healthy
- OperationalStatus: OK
- nenhum Storage Job preso ou com erro
- ambos os tiers presentes no virtual disk

## Observações

- O volume atual não é um Dynamic Disk/Spanned Volume; é um Storage Space tiered.
- O tier SSD/HDD não é uma garantia de cache SSD permanente para toda escrita.
- Para jogos ativos, gravações sequenciais tendem a ser rápidas; patches com muitos writes aleatórios podem cair para a camada HDD.
- Nunca use Clear-Disk, clean ou remova o pool sem backup confirmado.