$ErrorActionPreference = "Stop"
Push-Location (Join-Path $PSScriptRoot "..")
try {
    if (Get-Command py -ErrorAction SilentlyContinue) {
        & py -3 tools/verify.py @args
    } else {
        & python tools/verify.py @args
    }
    $code = $LASTEXITCODE
} finally {
    Pop-Location
}
exit $code
