param(
    [string]$Mql5Path = 'C:\Users\ksvan\AppData\Roaming\MetaQuotes\Terminal\D0E8209F77C8CF37AD8BF550E51FF075\MQL5',
    [switch]$Watch,
    [ValidateRange(1, 60)]
    [int]$IntervalSeconds = 1
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repoRoot = Split-Path -Parent $PSScriptRoot
$mappings = @(
    @{
        Source = Join-Path $repoRoot 'Include\MT5DrawingEngine'
        Destination = Join-Path $Mql5Path 'Include\MT5DrawingEngine'
    },
    @{
        Source = Join-Path $repoRoot 'Include\Turtle'
        Destination = Join-Path $Mql5Path 'Include\Turtle'
    },
    @{
        Source = Join-Path $repoRoot 'Experts'
        Destination = Join-Path $Mql5Path 'Experts'
    },
    @{
        Source = Join-Path $repoRoot 'Indicators\Turtle'
        Destination = Join-Path $Mql5Path 'Indicators\Turtle'
    },
    @{
        Source = Join-Path $repoRoot 'Indicators\LuxAlgo'
        Destination = Join-Path $Mql5Path 'Indicators\LuxAlgo'
    },
    @{
        Source = Join-Path $repoRoot 'Indicators\MeanReversion'
        Destination = Join-Path $Mql5Path 'Indicators\MeanReversion'
    },
    @{
        Source = Join-Path $repoRoot 'Tests'
        Destination = Join-Path $Mql5Path 'Scripts\Turtle2Tests'
    }
)

if (-not (Test-Path -LiteralPath $Mql5Path -PathType Container)) {
    throw "MT5 MQL5 folder not found: $Mql5Path"
}

foreach ($mapping in $mappings) {
    if (-not (Test-Path -LiteralPath $mapping.Source -PathType Container)) {
        throw "Project source folder not found: $($mapping.Source)"
    }
    if (-not (Test-Path -LiteralPath $mapping.Destination -PathType Container)) {
        New-Item -ItemType Directory -Path $mapping.Destination -Force | Out-Null
    }
}

function Sync-MT5Files {
    $updated = 0

    foreach ($mapping in $mappings) {
        $sourceRoot = (Resolve-Path -LiteralPath $mapping.Source).Path
        foreach ($sourceFile in Get-ChildItem -LiteralPath $sourceRoot -File -Recurse) {
            $relativePath = $sourceFile.FullName.Substring($sourceRoot.Length).TrimStart('\')
            $destinationFile = Join-Path $mapping.Destination $relativePath
            $destinationFolder = Split-Path -Parent $destinationFile

            if (-not (Test-Path -LiteralPath $destinationFolder -PathType Container)) {
                New-Item -ItemType Directory -Path $destinationFolder -Force | Out-Null
            }

            $needsCopy = -not (Test-Path -LiteralPath $destinationFile -PathType Leaf)
            if (-not $needsCopy) {
                $sourceHash = (Get-FileHash -LiteralPath $sourceFile.FullName -Algorithm SHA256).Hash
                $destinationHash = (Get-FileHash -LiteralPath $destinationFile -Algorithm SHA256).Hash
                $needsCopy = $sourceHash -ne $destinationHash
            }

            if ($needsCopy) {
                Copy-Item -LiteralPath $sourceFile.FullName -Destination $destinationFile -Force
                $updated++
                Write-Host "Synced $relativePath"
            }
        }
    }

    $legacyDrawingEnginePath = Join-Path `
        (Join-Path $Mql5Path 'Include\MT5DrawingEngine') 'v1.0'
    if (Test-Path -LiteralPath $legacyDrawingEnginePath -PathType Container) {
        $legacyFiles = @(
            'MT5DrawingEngine.mqh',
            'Core\DrawingConfig.mqh',
            'Core\DrawingRegistry.mqh',
            'Core\DrawingTypes.mqh',
            'Layout\DrawingLayout.mqh',
            'Lifecycle\DrawingLifecycle.mqh',
            'Objects\DrawingObject.mqh'
        )
        $unexpectedFiles = @(
            Get-ChildItem -LiteralPath $legacyDrawingEnginePath -File -Recurse -Force |
                ForEach-Object {
                    $relativePath = $_.FullName.Substring(
                        $legacyDrawingEnginePath.Length).TrimStart('\')
                    if ($legacyFiles -notcontains $relativePath) {
                        $relativePath
                    }
                }
        )
        if ($unexpectedFiles.Count -gt 0) {
            throw "Legacy drawing-engine folder contains unexpected files: $($unexpectedFiles -join ', ')"
        }

        Remove-Item -LiteralPath $legacyDrawingEnginePath -Recurse -Force
        Write-Host "Removed obsolete MT5DrawingEngine\v1.0 folder."
    }

    foreach ($obsoleteAdapterFile in @('DrawingObject.mqh', 'DrawingLayout.mqh')) {
        $sourceFile = Join-Path `
            $repoRoot "Include\Turtle\Adapter\$obsoleteAdapterFile"
        $destinationFile = Join-Path `
            $Mql5Path "Include\Turtle\Adapter\$obsoleteAdapterFile"
        if (-not (Test-Path -LiteralPath $sourceFile) -and
            (Test-Path -LiteralPath $destinationFile -PathType Leaf)) {
            Remove-Item -LiteralPath $destinationFile -Force
            Write-Host "Removed obsolete Turtle adapter $obsoleteAdapterFile."
        }
    }

    return $updated
}

if (-not $Watch) {
    $updated = Sync-MT5Files
    Write-Host "MT5 sync complete: $updated file(s) updated."
    exit 0
}

Write-Host "Watching project files for MT5 sync. Press Ctrl+C to stop."
while ($true) {
    try {
        Sync-MT5Files | Out-Null
    }
    catch {
        Write-Warning "MT5 sync failed; it will retry: $_"
    }
    Start-Sleep -Seconds $IntervalSeconds
}
