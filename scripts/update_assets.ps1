[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_android_common.ps1')

$context = Get-AppContext
$iconConfig = Join-Path $context.AppPath 'flutter_launcher_icons.yaml'
$splashConfig = Join-Path $context.AppPath 'flutter_native_splash.yaml'

if (-not (Test-Path -LiteralPath $iconConfig)) {
    throw "Configuracao de icones nao encontrada: $iconConfig"
}

if (-not (Test-Path -LiteralPath $splashConfig)) {
    throw "Configuracao de splash nao encontrada: $splashConfig"
}

Show-ContextSummary `
    -Context $context `
    -Platform 'Android/iOS' `
    -Action 'Gerar icones e splash nativos' `
    -Version (Get-VersionInfo -AppPath $context.AppPath).Value `
    -ApiBaseUrl (Get-EnvValue -AppPath $context.AppPath -Name 'API_BASE_URL')

Write-Host "`nEste script altera os assets nativos do projeto Android e iOS." -ForegroundColor Yellow
Write-Host 'Execute-o somente depois de finalizar e revisar os arquivos de origem em assets/app_icon e assets/app_splash.' -ForegroundColor Yellow

if (-not (Read-Confirmation 'Gerar os assets agora?')) {
    Write-Host 'Operacao cancelada pelo usuario.' -ForegroundColor Yellow
    exit 0
}

Invoke-Flutter -WorkingDirectory $context.AppPath -Arguments @('pub', 'get')
Write-Host "`nGerando icones de notificacao Android a partir do asset monocromatico..." -ForegroundColor Cyan
& (Join-Path $PSScriptRoot 'generate_notification_icons.ps1') -AppPath $context.AppPath
Invoke-Dart -WorkingDirectory $context.AppPath -Arguments @('run', 'flutter_launcher_icons', '-f', 'flutter_launcher_icons.yaml')
Invoke-Dart -WorkingDirectory $context.AppPath -Arguments @('run', 'flutter_native_splash:create', '--path', 'flutter_native_splash.yaml')

Write-Host "`nGeracao de icones e splash concluida." -ForegroundColor Green
