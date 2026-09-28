[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$AppPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing

$sourcePath = Join-Path $AppPath 'assets\app_icon\app_icon_monochrome.png'
$resourceRoot = Join-Path $AppPath 'android\app\src\main\res'

if (-not (Test-Path -LiteralPath $sourcePath)) {
    throw "Icone monocromatico nao encontrado: $sourcePath"
}

$targets = [ordered]@{
    'drawable-mdpi' = 24
    'drawable-hdpi' = 36
    'drawable-xhdpi' = 48
    'drawable-xxhdpi' = 72
    'drawable-xxxhdpi' = 96
}

$source = [System.Drawing.Image]::FromFile($sourcePath)
try {
    foreach ($target in $targets.GetEnumerator()) {
        $outputDirectory = Join-Path $resourceRoot $target.Key
        $outputPath = Join-Path $outputDirectory 'ic_notification.png'

        if (-not (Test-Path -LiteralPath $outputDirectory)) {
            New-Item -ItemType Directory -Path $outputDirectory -Force | Out-Null
        }

        $size = [int]$target.Value
        $bitmap = New-Object System.Drawing.Bitmap(
            $size,
            $size,
            [System.Drawing.Imaging.PixelFormat]::Format32bppArgb
        )

        try {
            $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
            try {
                $graphics.Clear([System.Drawing.Color]::Transparent)
                $graphics.CompositingMode = [System.Drawing.Drawing2D.CompositingMode]::SourceCopy
                $graphics.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
                $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $graphics.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
                $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $destination = New-Object System.Drawing.Rectangle(0, 0, $size, $size)
                $graphics.DrawImage($source, $destination)
            } finally {
                $graphics.Dispose()
            }

            $bitmap.Save($outputPath, [System.Drawing.Imaging.ImageFormat]::Png)
        } finally {
            $bitmap.Dispose()
        }

        Write-Host "  $($target.Key): ${size}x${size} -> $outputPath"
    }
} finally {
    $source.Dispose()
}
