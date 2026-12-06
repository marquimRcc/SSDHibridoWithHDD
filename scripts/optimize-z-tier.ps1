$ErrorActionPreference = 'Stop'

$volume = Get-Volume -DriveLetter Z -ErrorAction SilentlyContinue
if ($volume) {
    Optimize-Volume -DriveLetter Z -TierOptimize -Verbose
}
