param([string]$Tool = (Join-Path (Split-Path $PSScriptRoot) 'dist/dcotemod.exe'))
$ErrorActionPreference = 'Stop'
$test = Join-Path ([IO.Path]::GetTempPath()) ('dcote-reset-owner-' + [guid]::NewGuid().ToString('N'))
$game = Join-Path $test 'game'
$project = Join-Path $test 'project'
$live = Join-Path $game 'mods'
$saved = Join-Path $project 'game-state/mods'
$marker = Join-Path $live '.dcotemod-project.txt'

function Write-Fixture([string]$Path, [string]$Content) {
    New-Item -ItemType Directory -Force -Path (Split-Path $Path) | Out-Null
    Set-Content -LiteralPath $Path -Value $Content
}

function Seed-Outputs([string]$Mods) {
    Write-Fixture (Join-Path $Mods 'Scripts/01_house.bat') 'applied'
    Write-Fixture (Join-Path $Mods 'Scripts/02_streets_one.bat') 'unrelated level'
    Write-Fixture (Join-Path $Mods '.dcotemod-installed.txt') "Scripts/01_house.bat`nScripts/02_streets_one.bat"
    Write-Fixture (Join-Path $Mods 'Settings/settings.xml') 'old settings'
    Write-Fixture (Join-Path $Mods '.dcotemod-settings.txt') 'Settings/settings.xml'
}

function Snapshot([string]$Path) {
    Get-ChildItem -LiteralPath $Path -File -Recurse -Force | Sort-Object FullName | ForEach-Object {
        $_.FullName + '|' + (Get-FileHash -LiteralPath $_.FullName).Hash
    }
}

function Invoke-Invalidation {
    & $Tool state invalidate --game $game --work $project --scripts --levels 01_house_pt1
    if ($LASTEXITCODE -ne 0) { throw 'Project invalidation failed.' }
}

function Verify-ProjectCleanup {
    foreach ($path in @('bat/01_house.bat', 'game-state/mods/Scripts/01_house.bat', 'game-state/mods/Settings/settings.xml')) {
        if (Test-Path -LiteralPath (Join-Path $project $path)) { throw "Stale output remains at $path." }
    }
    if (!(Test-Path -LiteralPath (Join-Path $saved 'Scripts/02_streets_one.bat'))) { throw 'Removed an unrelated bundle.' }
}

try {
    New-Item -ItemType Directory -Path (Join-Path $game 'Engine') -Force | Out-Null
    Write-Fixture (Join-Path $game 'Scripts/01_house.bat') 'legacy live'
    Write-Fixture (Join-Path $game 'Scripts/_dcotemod_original/01_house.bat') 'original'
    Seed-Outputs $live
    Seed-Outputs $saved
    Write-Fixture (Join-Path $project 'bat/01_house.bat') 'built'
    Write-Fixture $marker (Join-Path $test 'another project/game-state')
    $before = @(Snapshot $game)
    Invoke-Invalidation
    Verify-ProjectCleanup
    if (Compare-Object $before @(Snapshot $game)) { throw 'Changed live files belonging to another project.' }
    Write-Host 'PASS stale owner leaves live files untouched and clears project outputs'

    Seed-Outputs $saved
    Write-Fixture (Join-Path $project 'bat/01_house.bat') 'built'
    Write-Fixture $marker (Join-Path $project 'game-state')
    Invoke-Invalidation
    Verify-ProjectCleanup
    if ((Test-Path -LiteralPath (Join-Path $live 'Scripts/01_house.bat')) -or
        (Test-Path -LiteralPath (Join-Path $live 'Settings/settings.xml')) -or
        !(Test-Path -LiteralPath (Join-Path $live 'Scripts/02_streets_one.bat'))) { throw 'Unexpected live reset scope.' }
    if ((Get-Content -LiteralPath (Join-Path $game 'Scripts/01_house.bat') -Raw).Trim() -ne 'original') {
        throw 'The matching owner did not restore the legacy bundle.'
    }
    Write-Host 'PASS matching owner also clears affected live files and restores legacy backup'
} finally {
    $item = Get-Item -LiteralPath $test -Force -ErrorAction SilentlyContinue
    if ($item -and $item.FullName -eq [IO.Path]::GetFullPath($test) -and !$item.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint)) {
        Remove-Item -LiteralPath $item.FullName -Force -Recurse
    }
}
