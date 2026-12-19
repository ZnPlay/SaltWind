param(
    [ValidateSet("tdm","demolition")][string]$Mode = "tdm",
    [ValidateSet("low","medium","high")][string]$Quality = "low",
    [ValidateSet("mobile","gl_compatibility")][string]$Renderer = "mobile",
    [ValidatePattern("^\d+x\d+$")][string]$Resolution = "1280x720",
    [ValidateRange(0.5,1.0)][double]$Scale = 1,
    [int]$Seed = 42001,
    [ValidateRange(1,100)][int]$Runs = 3,
    [switch]$BothModes,
    [switch]$Matrix,
    [switch]$AutoScale,
    [switch]$Quick
)
$ErrorActionPreference = "Stop"
$exe = Join-Path $PSScriptRoot "Saltwind.exe"
if (-not (Test-Path -LiteralPath $exe)) {
    $exe = Join-Path $PSScriptRoot "..\build\windows\Saltwind.exe"
}
if (-not (Test-Path -LiteralPath $exe)) { throw "Build or extract the Windows Release first." }
if ($Matrix -and ($PSBoundParameters.ContainsKey('Quality') -or $PSBoundParameters.ContainsKey('Resolution') -or $Scale -ne 1 -or $AutoScale)) {
    throw "Matrix uses fixed sizes at 100%. Use BothModes for a custom profile."
}
function Get-PowerSource {
    $power = "unknown"
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $status = [System.Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus
        if ($status -eq "Online") { $power = "ac" }
        if ($status -eq "Offline") { $power = "battery" }
    } catch {
        Write-Warning "Power status is unavailable."
    }
    return $power
}
$ratio = $Scale.ToString([Globalization.CultureInfo]::InvariantCulture)
if ($AutoScale) { $ratio = "auto" }
if ($Quick) { $Runs = 1 }
$batch = "sw-$(Get-Date -Format yyyyMMdd-HHmmss)-$PID"
$tiers = @($Quality)
$modes = @($Mode)
if ($Matrix) { $tiers = @("low", "medium", "high") }
if ($BothModes -or $Matrix) { $modes = @("tdm", "demolition") }
Write-Host "Reports: $env:APPDATA\Godot\app_userdata\Saltwind\reports\$batch"
foreach ($tier in $tiers) {
    if ($Matrix -and $tier -ne "low") { $Resolution = "1920x1080" }
    for ($i = 1; $i -le $Runs; $i++) {
        foreach ($gameMode in $modes) {
            $power = Get-PowerSource
            $options = @("--disable-vsync","--resolution",$Resolution,"--rendering-method",$Renderer,
                "--","--benchmark","--mode=$gameMode","--seed=$Seed","--quality=$tier",
                "--scale=$ratio","--power=$power","--batch=$batch")
            if ($Quick) { $options += "--quick" }
            Write-Host "$tier $Resolution $gameMode $i/$Runs ($power). Keep Saltwind focused. Esc cancels."
            $process = Start-Process -FilePath $exe -ArgumentList $options -Wait -PassThru
            if ($process.ExitCode -ne 0) { exit $process.ExitCode }
        }
    }
}
Write-Host "Collection complete. Check each profile with check_frames.py."
