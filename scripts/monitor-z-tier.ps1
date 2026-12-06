param(
    [string]$DriveLetter = 'Z',
    [int]$SampleSeconds = 30,
    [int]$QuietMinutes = 5,
    [double]$QuietMBps = 1,
    [int]$CooldownMinutes = 360
)

$ErrorActionPreference = 'Continue'
$requiredQuietSamples = [math]::Ceiling(($QuietMinutes * 60) / $SampleSeconds)
$quietSamples = 0
$lastOptimize = [datetime]::MinValue

while ($true) {
    try {
        if (-not (Get-Volume -DriveLetter $DriveLetter -ErrorAction SilentlyContinue)) {
            Start-Sleep -Seconds $SampleSeconds
            continue
        }

        $instance = '{0}:' -f $DriveLetter
        $counterPath = '\LogicalDisk({0})\Disk Write Bytes/sec' -f $instance
        $sample = Get-Counter -Counter $counterPath -SampleInterval 1 -MaxSamples 1
        $writeMBps = [math]::Round(($sample.CounterSamples[0].CookedValue / 1MB), 2)
        $jobs = @(Get-StorageJob -ErrorAction SilentlyContinue | Where-Object { $_.JobState -in @('Running','Queued') })

        if ($writeMBps -le $QuietMBps -and $jobs.Count -eq 0) {
            $quietSamples++
        } else {
            $quietSamples = 0
        }

        $cooldownReady = ((Get-Date) - $lastOptimize).TotalMinutes -ge $CooldownMinutes
        if ($quietSamples -ge $requiredQuietSamples -and $cooldownReady) {
            Write-Output ('{0:u} Z quieto; iniciando TierOptimize.' -f (Get-Date))
            Optimize-Volume -DriveLetter $DriveLetter -TierOptimize -NormalPriority -Verbose
            $lastOptimize = Get-Date
            $quietSamples = 0
        }
    } catch {
        Write-Warning $_.Exception.Message
    }

    Start-Sleep -Seconds $SampleSeconds
}