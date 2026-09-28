[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '_android_common.ps1')

$context = Get-AppContext
$format = (Read-Menu -Prompt 'Formato do build Android' -Options @('APK', 'AAB')).ToLowerInvariant()
$version = Select-Version -AppPath $context.AppPath
$apiBaseUrl = Get-EnvValue -AppPath $context.AppPath -Name 'API_BASE_URL'

if ([string]::IsNullOrWhiteSpace($apiBaseUrl)) {
    throw 'API_BASE_URL nao foi configurada no .env.'
}

$signingMode = 'debug-local'
Show-ContextSummary `
    -Context $context `
    -Platform 'Android' `
    -Action 'Build release sem assinatura de producao' `
    -Version $version `
    -ApiBaseUrl $apiBaseUrl `
    -Format $format `
    -SigningMode 'chave debug local (sem assinatura de producao)'

Write-Host "`nO artefato Android sera gerado sem configuracao de assinatura de producao." -ForegroundColor Yellow
Write-Host 'A configuracao atual do Gradle usa a chave debug local para o build release.' -ForegroundColor Yellow

if (-not (Read-Confirmation 'Continuar com o build?')) {
    Write-Host 'Operacao cancelada pelo usuario.' -ForegroundColor Yellow
    exit 0
}

Save-SelectedVersion -AppPath $context.AppPath -Version $version
Invoke-Flutter -WorkingDirectory $context.AppPath -Arguments @('pub', 'get')

$startedAt = Get-Date
Invoke-Flutter -WorkingDirectory $context.AppPath -Arguments (Get-AndroidArguments -Context $context -Format $format)

$sourcePath = Find-FlutterArtifact -Context $context -Format $format -StartedAt $startedAt
Publish-Artifact `
    -Context $context `
    -Format $format `
    -Version $version `
    -ApiBaseUrl $apiBaseUrl `
    -SourcePath $sourcePath `
    -SigningMode $signingMode
