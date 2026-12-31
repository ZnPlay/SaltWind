param(
    [ValidateSet("tdm","demolition","hostage")][string]$Mode = "tdm",
    [ValidateSet("low","medium","high")][string]$Quality = "low",
    [ValidateSet("mobile","gl_compatibility")][string]$Renderer = "mobile",
    [ValidatePattern("^\d+x\d+$")][string]$Resolution = "1280x720",
    [ValidateRange(0.5,1.0)][double]$Scale = 1,
    [int]$Seed = 42001,
    [ValidateRange(1,100)][int]$Runs = 3,
    [switch]$AutoScale,
    [switch]$BothModes,
    [switch]$Matrix,
    [switch]$Quick
)
$ErrorActionPreference = "Stop"
$exe = Join-Path $PSScriptRoot "Saltwind.exe"
if (-not (Test-Path -LiteralPath $exe)) {
    $exe = Join-Path $PSScriptRoot "..\build\windows\Saltwind.exe"
}
if (-not (Test-Path -LiteralPath $exe)) { throw "Build or extract the Windows Release first." }
if ($Matrix -and ($AutoScale -or $Scale -ne 1 -or $PSBoundParameters.ContainsKey("Resolution") -or
    $PSBoundParameters.ContainsKey("Quality"))) {
    throw "Matrix uses fixed sizes at 100%. Use BothModes for a custom profile."
}
function Get-BenchmarkPower {
    try {
        Add-Type -AssemblyName System.Windows.Forms
        $status = [System.Windows.Forms.SystemInformation]::PowerStatus.PowerLineStatus
        if ($status -eq "Online") { return "ac" }
        if ($status -eq "Offline") { return "battery" }
    } catch {
        Write-Warning "Power status is unavailable."
    }
    return "unknown"
}
$ratio = $Scale.ToString([Globalization.CultureInfo]::InvariantCulture)
if ($AutoScale) { $ratio = "auto" }
$tiers = @($Quality)
$modes = @($Mode)
if ($Matrix) { $tiers = @("low","medium","high") }
if ($BothModes) { $modes = @("tdm","demolition") }
if ($Matrix) { $modes = @("tdm","demolition","hostage") }
if ($Quick) { $Runs = 1 }
$batch = "sw-$(Get-Date -Format 'yyyyMMdd-HHmmss')-$PID"
Write-Host "Reports: $env:APPDATA\Godot\app_userdata\Saltwind\reports\$batch"
foreach ($tier in $tiers) {
    $size = $Resolution
    if ($Matrix -and $tier -ne "low") { $size = "1920x1080" }
    for ($i = 1; $i -le $Runs; $i++) {
        foreach ($test in $modes) {
            $power = Get-BenchmarkPower
            $options = @("--disable-vsync","--resolution",$size,"--rendering-method",$Renderer,
                "--","--benchmark","--mode=$test","--seed=$Seed","--quality=$tier","--scale=$ratio",
                "--power=$power","--batch=$batch")
            if ($Quick) { $options += "--quick" }
            Write-Host "$tier $size $test $i/$Runs ($power). Keep Saltwind focused. Esc cancels."
            $process = Start-Process -FilePath $exe -ArgumentList $options -Wait -PassThru
            if ($process.ExitCode -ne 0) { exit $process.ExitCode }
        }
    }
}
Write-Host "Collection complete. Check each profile with check_frames.py."
exit 0
