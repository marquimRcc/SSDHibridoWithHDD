$ErrorActionPreference = 'Stop'

function Require-Admin {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Abra o PowerShell como Administrador e execute novamente.'
    }
}

Require-Admin

$ssd = @(Get-PhysicalDisk | Where-Object {
    $_.FriendlyName -eq 'XrayDisk 1TB SSD' -and $_.MediaType -eq 'SSD'
})
$hdd = @(Get-PhysicalDisk | Where-Object {
    $_.FriendlyName -eq 'TOSHIBA MQ04ABF100' -and $_.MediaType -eq 'HDD'
})
$nvme = @(Get-PhysicalDisk | Where-Object {
    $_.FriendlyName -eq 'Netac NVMe SSD 500GB'
})

if ($ssd.Count -ne 1 -or $hdd.Count -ne 1 -or $nvme.Count -ne 1) {
    throw 'Os tres discos esperados não foram encontrados. Nada foi alterado.'
}

if (-not $ssd[0].CanPool -or -not $hdd[0].CanPool) {
    throw 'O SSD ou o HDD ainda não está disponível para Storage Spaces.'
}

if (Get-Volume -DriveLetter Z -ErrorAction SilentlyContinue) {
    throw 'A letra Z: já está em uso. Nada foi alterado.'
}

$subsystem = @(Get-StorageSubsystem | Where-Object {
    $_.SupportsStoragePoolCreation -and $_.SupportsStorageTieredVirtualDiskCreation
}) | Select-Object -First 1

if (-not $subsystem) {
    throw 'O provedor Windows Storage não oferece criação de Storage Spaces tiered.'
}

$pool = Get-StoragePool -FriendlyName 'ZPool' -ErrorAction SilentlyContinue
if (-not $pool) {
    $pool = New-StoragePool `
        -FriendlyName 'ZPool' `
        -StorageSubsystemFriendlyName $subsystem.FriendlyName `
        -PhysicalDisks @($ssd[0], $hdd[0])
}

$ssdTier = Get-StorageTier -FriendlyName 'Z-SSD' -ErrorAction SilentlyContinue
if (-not $ssdTier) {
    $ssdTier = New-StorageTier `
        -StoragePoolFriendlyName 'ZPool' `
        -FriendlyName 'Z-SSD' `
        -MediaType SSD `
        -ResiliencySettingName Simple `
        -NumberOfColumns 1
}

$hddTier = Get-StorageTier -FriendlyName 'Z-HDD' -ErrorAction SilentlyContinue
if (-not $hddTier) {
    $hddTier = New-StorageTier `
        -StoragePoolFriendlyName 'ZPool' `
        -FriendlyName 'Z-HDD' `
        -MediaType HDD `
        -ResiliencySettingName Simple `
        -NumberOfColumns 1
}

$virtualDisk = Get-VirtualDisk -FriendlyName 'Z-Hybrid' -ErrorAction SilentlyContinue
if (-not $virtualDisk) {
    $virtualDisk = New-VirtualDisk `
        -StoragePoolFriendlyName 'ZPool' `
        -FriendlyName 'Z-Hybrid' `
        -StorageTiers @($ssdTier, $hddTier) `
        -StorageTierSizes @(900GB, 900GB) `
        -ResiliencySettingName Simple `
        -ProvisioningType Fixed
}

$disk = Get-VirtualDisk -FriendlyName 'Z-Hybrid' | Get-Disk
if ($disk.PartitionStyle -eq 'RAW') {
    Initialize-Disk -Number $disk.Number -PartitionStyle GPT | Out-Null
}

if (-not (Get-Volume -DriveLetter Z -ErrorAction SilentlyContinue)) {
    $partition = New-Partition -DiskNumber $disk.Number -UseMaximumSize -DriveLetter Z
    Format-Volume `
        -Partition $partition `
        -FileSystem NTFS `
        -NewFileSystemLabel 'SSDHDD' `
        -AllocationUnitSize 65536 `
        -Confirm:$false | Out-Null
}

Write-Host ''
Write-Host 'CONCLUIDO: volume híbrido criado.' -ForegroundColor Green
Get-Volume -DriveLetter Z | Format-List DriveLetter, FileSystem, FileSystemLabel, Size, SizeRemaining, HealthStatus
Get-VirtualDisk -FriendlyName 'Z-Hybrid' | Format-List FriendlyName, HealthStatus, OperationalStatus, ResiliencySettingName, Size
Get-StorageTier | Where-Object FriendlyName -in @('Z-SSD', 'Z-HDD') |
    Format-Table FriendlyName, MediaType, Size, HealthStatus -AutoSize
