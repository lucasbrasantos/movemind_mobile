[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_android_common.ps1')

$context = Get-AppContext
$apiBaseUrl = Get-EnvValue -AppPath $context.AppPath -Name 'API_BASE_URL'
if ([string]::IsNullOrWhiteSpace($apiBaseUrl)) {
    throw 'API_BASE_URL nao foi configurada no .env.'
}

$version = (Get-VersionInfo -AppPath $context.AppPath).Value
Show-ContextSummary `
    -Context $context `
    -Platform 'Android' `
    -Action 'run debug' `
    -Version $version `
    -ApiBaseUrl $apiBaseUrl

# if (-not (Read-Confirmation 'Iniciar o aplicativo?')) {
#     Write-Host 'Operacao cancelada pelo usuario.' -ForegroundColor Yellow
#     exit 0
# }

Invoke-Flutter -WorkingDirectory $context.AppPath -Arguments @('pub', 'get')
Invoke-Flutter -WorkingDirectory $context.AppPath -Arguments (Get-RunArguments -Context $context)
