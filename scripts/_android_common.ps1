Set-StrictMode -Version Latest

$script:RepoRoot = [System.IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$script:FlutterCommand = $null
$script:DartCommand = $null

function Resolve-FlutterCommand {
    if ($script:FlutterCommand) { return $script:FlutterCommand }

    foreach ($name in @('flutter.bat', 'flutter')) {
        $command = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($command) {
            $script:FlutterCommand = $command.Source
            return $script:FlutterCommand
        }
    }

    throw 'Flutter nao foi encontrado no PATH.'
}

function Resolve-DartCommand {
    if ($script:DartCommand) { return $script:DartCommand }

    $command = Get-Command 'dart' -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($command) {
        $script:DartCommand = $command.Source
        return $script:DartCommand
    }

    throw 'Dart nao foi encontrado no PATH.'
}

function Invoke-Flutter {
    param(
        [Parameter(Mandatory = $true)][string]$WorkingDirectory,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    $flutter = Resolve-FlutterCommand
    Write-Host ("`n> flutter {0}" -f ($Arguments -join ' ')) -ForegroundColor DarkGray
    Push-Location $WorkingDirectory
    try {
        & $flutter @Arguments
        if ($LASTEXITCODE -ne 0) {
            throw "O comando Flutter falhou com codigo $LASTEXITCODE."
        }
    } finally {
        Pop-Location
    }
}

function Invoke-Dart {
    param(
        [Parameter(Mandatory = $true)][string]$WorkingDirectory,
        [Parameter(Mandatory = $true)][string[]]$Arguments
    )

    $dart = Resolve-DartCommand
    Write-Host ("`n> dart {0}" -f ($Arguments -join ' ')) -ForegroundColor DarkGray
    Push-Location $WorkingDirectory
    try {
        & $dart @Arguments
        if ($LASTEXITCODE -ne 0) {
            throw "O comando Dart falhou com codigo $LASTEXITCODE."
        }
    } finally {
        Pop-Location
    }
}

function Read-Menu {
    param(
        [Parameter(Mandatory = $true)][string]$Prompt,
        [Parameter(Mandatory = $true)][string[]]$Options
    )

    Write-Host "`n$Prompt" -ForegroundColor Cyan
    for ($index = 0; $index -lt $Options.Count; $index++) {
        Write-Host ("[{0}] {1}" -f ($index + 1), $Options[$index])
    }

    do {
        $value = Read-Host 'Escolha'
        $valid = $value -match '^[0-9]+$' -and [int]$value -ge 1 -and [int]$value -le $Options.Count
    } while (-not $valid)

    return $Options[[int]$value - 1]
}

function Read-Confirmation {
    param([Parameter(Mandatory = $true)][string]$Prompt)

    do {
        $answer = (Read-Host "$Prompt [S/N]").Trim().ToUpperInvariant()
    } while ($answer -notin @('S', 'N', 'SIM', 'NAO', 'NÃO'))

    return $answer -in @('S', 'SIM')
}

function Get-EnvValue {
    param(
        [Parameter(Mandatory = $true)][string]$AppPath,
        [Parameter(Mandatory = $true)][string]$Name
    )

    $envPath = Join-Path $AppPath '.env'
    if (-not (Test-Path -LiteralPath $envPath)) {
        throw ".env nao encontrado: $envPath"
    }

    $line = Get-Content -LiteralPath $envPath |
        Where-Object { $_ -match ("^\s*{0}\s*=" -f [regex]::Escape($Name)) } |
        Select-Object -First 1

    if (-not $line) { return $null }

    $value = ($line -split '=', 2)[1].Trim()
    if ($value -match '^"([^"]*)"') { return $matches[1] }
    if ($value -match "^'([^']*)'") { return $matches[1] }
    return ($value -split '#', 2)[0].Trim()
}

function Get-AppContext {
    $displayName = Get-EnvValue -AppPath $script:RepoRoot -Name 'APP_NAME'
    if ([string]::IsNullOrWhiteSpace($displayName)) {
        $displayName = 'Movemind'
    }

    return [pscustomobject]@{
        AppFolderName = 'movemind'
        ProjectLabel = 'Movemind'
        AppPath = $script:RepoRoot
        DisplayName = $displayName
        Target = 'lib/main.dart'
    }
}

function Get-VersionInfo {
    param([Parameter(Mandatory = $true)][string]$AppPath)

    $pubspecPath = Join-Path $AppPath 'pubspec.yaml'
    $content = Get-Content -LiteralPath $pubspecPath -Raw
    $match = [regex]::Match($content, '(?m)^version:\s*(?<main>[0-9]+\.[0-9]+\.[0-9]+)(?:\+(?<build>[0-9]+))?\s*$')
    if (-not $match.Success) {
        throw "Versao nao encontrada em $pubspecPath"
    }

    $build = if ($match.Groups['build'].Success) { [int]$match.Groups['build'].Value } else { 0 }
    return [pscustomobject]@{
        Path = $pubspecPath
        Main = $match.Groups['main'].Value
        Build = $build
        Value = "{0}+{1}" -f $match.Groups['main'].Value, $build
    }
}

function Set-PubspecVersion {
    param(
        [Parameter(Mandatory = $true)][string]$PubspecPath,
        [Parameter(Mandatory = $true)][string]$Version
    )

    $content = Get-Content -LiteralPath $PubspecPath -Raw
    $updated = [regex]::Replace($content, '(?m)^version:\s*[^\r\n]+', "version: $Version", 1)
    if ($updated -eq $content) {
        throw "Nao foi possivel atualizar a versao em $PubspecPath"
    }

    $utf8 = New-Object System.Text.UTF8Encoding -ArgumentList $false
    [System.IO.File]::WriteAllText($PubspecPath, $updated, $utf8)
}

function Select-Version {
    param([Parameter(Mandatory = $true)][string]$AppPath)

    $current = Get-VersionInfo -AppPath $AppPath
    Write-Host "`nVersao atual no pubspec.yaml: $($current.Value)" -ForegroundColor Yellow
    $choice = Read-Menu -Prompt 'Versao para este build' -Options @(
        "Manter $($current.Value)",
        'Incrementar major',
        'Incrementar minor',
        'Incrementar patch',
        'Incrementar build',
        'Informar versao manualmente'
    )

    $mainParts = $current.Main.Split('.') | ForEach-Object { [int]$_ }
    switch ($choice) {
        "Manter $($current.Value)" { return $current.Value }
        'Incrementar major' { $newMain = "{0}.0.0" -f ($mainParts[0] + 1); $newBuild = $current.Build + 1 }
        'Incrementar minor' { $newMain = "{0}.{1}.0" -f $mainParts[0], ($mainParts[1] + 1); $newBuild = $current.Build + 1 }
        'Incrementar patch' { $newMain = "{0}.{1}.{2}" -f $mainParts[0], $mainParts[1], ($mainParts[2] + 1); $newBuild = $current.Build + 1 }
        'Incrementar build' { $newMain = $current.Main; $newBuild = $current.Build + 1 }
        'Informar versao manualmente' {
            do {
                $manual = (Read-Host 'Informe a versao (ex.: 1.2.3+45)').Trim()
            } while ($manual -notmatch '^[0-9]+\.[0-9]+\.[0-9]+(?:\+[0-9]+)?$')

            if ($manual -notmatch '\+') { $manual = "$manual+$($current.Build)" }
            return $manual
        }
    }

    return "$newMain+$newBuild"
}

function Save-SelectedVersion {
    param(
        [Parameter(Mandatory = $true)][string]$AppPath,
        [Parameter(Mandatory = $true)][string]$Version
    )

    $current = Get-VersionInfo -AppPath $AppPath
    if ($current.Value -ne $Version) {
        Set-PubspecVersion -PubspecPath $current.Path -Version $Version
    }
}

function Get-AndroidArguments {
    param(
        [Parameter(Mandatory = $true)]$Context,
        [Parameter(Mandatory = $true)][string]$Format
    )

    return @('build', $Format, '--release', '--target', $Context.Target)
}

function Get-RunArguments {
    param(
        [Parameter(Mandatory = $true)]$Context
    )

    return @('run', '--target', $Context.Target)
}

function Get-InstallArguments {
    param(
        [Parameter(Mandatory = $true)]$Context
    )

    return @('install', '--target', $Context.Target)
}

function Find-FlutterArtifact {
    param(
        [Parameter(Mandatory = $true)]$Context,
        [Parameter(Mandatory = $true)][string]$Format,
        [Parameter(Mandatory = $true)][datetime]$StartedAt
    )

    $buildPath = Join-Path $Context.AppPath 'build'
    $artifacts = @(Get-ChildItem -LiteralPath $buildPath -Recurse -File -Filter "*.$Format" -ErrorAction SilentlyContinue |
        Where-Object { $_.LastWriteTime -ge $StartedAt.AddSeconds(-2) } |
        Sort-Object LastWriteTime -Descending)

    if ($artifacts.Count -eq 0) {
        $artifacts = @(Get-ChildItem -LiteralPath $buildPath -Recurse -File -Filter "*.$Format" -ErrorAction SilentlyContinue |
            Sort-Object LastWriteTime -Descending)
    }

    if ($artifacts.Count -eq 0) {
        throw "Nenhum artefato .$Format foi encontrado em $buildPath"
    }

    return $artifacts[0].FullName
}

function Get-GitCommit {
    $commit = & git -C $script:RepoRoot rev-parse --short HEAD 2>$null
    if ($LASTEXITCODE -eq 0) { return ($commit | Out-String).Trim() }
    return 'desconhecido'
}

function Publish-Artifact {
    param(
        [Parameter(Mandatory = $true)]$Context,
        [Parameter(Mandatory = $true)][string]$Format,
        [Parameter(Mandatory = $true)][string]$Version,
        [Parameter(Mandatory = $true)][string]$ApiBaseUrl,
        [Parameter(Mandatory = $true)][string]$SourcePath,
        [Parameter(Mandatory = $true)][string]$SigningMode
    )

    $destinationDirectory = Join-Path $script:RepoRoot "builds\android\$($Context.AppFolderName)"
    New-Item -ItemType Directory -Path $destinationDirectory -Force | Out-Null

    $date = Get-Date -Format 'yyyy-MM-dd'
    $fileName = "movemind-{0}-v{1}.{2}" -f $date, $Version, $Format
    $destinationPath = Join-Path $destinationDirectory $fileName

    if (Test-Path -LiteralPath $destinationPath) {
        if (-not (Read-Confirmation "O arquivo ja existe. Substituir ${destinationPath}?")) {
            throw 'Operacao cancelada pelo usuario.'
        }
    }

    Copy-Item -LiteralPath $SourcePath -Destination $destinationPath -Force
    $metadata = [ordered]@{
        app = $Context.AppFolderName
        displayName = $Context.DisplayName
        platform = 'android'
        format = $Format
        version = $Version
        date = (Get-Date).ToString('o')
        apiBaseUrl = $ApiBaseUrl
        signing = $SigningMode
        gitCommit = Get-GitCommit
    }

    $metadataPath = "$destinationPath.metadata.json"
    $metadata | ConvertTo-Json | Set-Content -LiteralPath $metadataPath -Encoding UTF8
    Write-Host "`nArtefato salvo em:`n$destinationPath`nMetadados salvos em:`n$metadataPath" -ForegroundColor Green
}

function Show-ContextSummary {
    param(
        [Parameter(Mandatory = $true)]$Context,
        [Parameter(Mandatory = $true)][string]$Platform,
        [Parameter(Mandatory = $true)][string]$Action,
        [Parameter(Mandatory = $true)][string]$Version,
        [Parameter(Mandatory = $true)][string]$ApiBaseUrl,
        [string]$Format,
        [string]$SigningMode
    )

    Write-Host "`nResumo" -ForegroundColor Cyan
    Write-Host "  Aplicativo: $($Context.ProjectLabel)"
    Write-Host "  Nome: $($Context.DisplayName)"
    Write-Host "  Plataforma: $Platform"
    Write-Host "  Acao: $Action"
    if ($Format) { Write-Host "  Formato: $Format" }
    if ($SigningMode) { Write-Host "  Assinatura: $SigningMode" }
    Write-Host "  Versao: $Version"
    Write-Host "  API: $ApiBaseUrl"
}
