# Reads the original GOG executable from -Game and writes only to a disposable fixture.
param(
    [Parameter(Mandatory)][string]$Game,
    [string]$Tool = (Join-Path (Split-Path $PSScriptRoot) 'dist/dcotemod.exe')
)
$ErrorActionPreference = 'Stop'
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('dcote-startup-' + [guid]::NewGuid().ToString('N'))
$gameCopy = Join-Path $fixture 'game'
$work = Join-Path $fixture 'work'
$overlay = Join-Path $gameCopy 'mods/Settings/settings.xml'

function Run-Tool([string[]]$Arguments) {
    & $Tool @Arguments --game $gameCopy --work $work
    if ($LASTEXITCODE -ne 0) { throw "dcotemod failed: $Arguments" }
}

try {
    New-Item -ItemType Directory -Path (Join-Path $gameCopy 'Engine'), (Join-Path $gameCopy 'Scripts'), $work -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $Game 'Engine/CoCMainWin32.exe') -Destination (Join-Path $gameCopy 'Engine')
    Set-Content -LiteralPath (Join-Path $gameCopy 'Scripts/01_house.bat') -Value 'fixture'
    Run-Tool @('xml','set','settings','StartupLoading/GameStartLevel','01_HOUSE')
    Run-Tool @('xml','apply')
    # the game reads line by line into 1024 bytes without a check, and stops at an empty line
    $lines = [IO.File]::ReadAllText($overlay) -split "`n"
    if ($lines | Where-Object { $_.Length -gt 1000 }) { throw 'A line of the settings is too long for the game.' }
    if ($lines[0..($lines.Count - 2)] -eq '') { throw 'The settings have an empty line.' }
    $valid = (Get-FileHash -LiteralPath $overlay).Hash
    Run-Tool @('xml','set','settings','StartupLoading/GameStartLevel','MISC01_CITY_OF_DREAMS_01')
    $message = & $Tool xml apply --game $gameCopy --work $work 2>&1
    if ($LASTEXITCODE -eq 0 -or ($message -join ' ') -notmatch 'can crash when started directly') {
        throw "City of Dreams was not rejected: $message"
    }
    if ((Get-FileHash -LiteralPath $overlay).Hash -ne $valid) {
        throw 'Rejecting City of Dreams changed the applied settings.'
    }
    Write-Host 'PASS House can be applied and City of Dreams is rejected without changing the live overlay'
} finally {
    $item = Get-Item -LiteralPath $fixture -Force -ErrorAction SilentlyContinue
    if ($item -and $item.FullName -eq [IO.Path]::GetFullPath($fixture) -and !$item.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint)) {
        Remove-Item -LiteralPath $item.FullName -Force -Recurse
    }
}
