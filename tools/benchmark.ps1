param(
    [ValidateSet("tdm","demolition")][string]$Mode = "tdm",
    [ValidateSet("low","medium","high")][string]$Quality = "low",
    [ValidateSet("mobile","gl_compatibility")][string]$Renderer = "mobile",
    [ValidatePattern("^\d+x\d+$")][string]$Resolution = "1280x720",
    [ValidateRange(0.5,1.0)][double]$Scale = 1,
    [int]$Seed = 42001,
    [ValidateRange(1,100)][int]$Runs = 3,
    [switch]$AutoScale,
    [switch]$Quick
)
$ErrorActionPreference = "Stop"
$exe = Join-Path $PSScriptRoot "Saltwind.exe"
if (-not (Test-Path -LiteralPath $exe)) {
    $exe = Join-Path $PSScriptRoot "..\build\windows\Saltwind.exe"
}
if (-not (Test-Path -LiteralPath $exe)) { throw "Build or extract the Windows Release first." }
$power = "unknown"
try {
    Add-Type -AssemblyName System.Windows.Forms
    $status = [System.Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus
    if ($status -eq "Online") { $power = "ac" }
    if ($status -eq "Offline") { $power = "battery" }
} catch {
    Write-Warning "Power status is unavailable."
}
$ratio = $Scale.ToString([Globalization.CultureInfo]::InvariantCulture)
if ($AutoScale) { $ratio = "auto" }
$options = @("--disable-vsync","--resolution",$Resolution,"--rendering-method",$Renderer,
    "--","--benchmark","--mode=$Mode","--seed=$Seed","--quality=$Quality","--scale=$ratio","--power=$power")
if ($Quick) { $options += "--quick"; $Runs = 1 }
Write-Host "Reports: $env:APPDATA\Godot\app_userdata\Saltwind\reports"
for ($i = 1; $i -le $Runs; $i++) {
    Write-Host "Run $i/$Runs. Keep Saltwind focused. Esc cancels."
    $process = Start-Process -FilePath $exe -ArgumentList $options -Wait -PassThru
    if ($process.ExitCode -ne 0) { exit $process.ExitCode }
}
