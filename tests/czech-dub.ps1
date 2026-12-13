# The launcher's Czech dub is played before the sounds a project replaced: dcotemod says so. Uses a stand-in game.
param([string]$Tool = (Join-Path (Split-Path $PSScriptRoot) 'dist/dcotemod.exe'))
$ErrorActionPreference = 'Stop'
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('dcote-czech-dub-' + [guid]::NewGuid().ToString('N'))
$game = Join-Path $fixture 'game'
$ini = Join-Path $game 'Engine/scripts/CoCHD.ini'
$dub = Join-Path $game 'mods/.VoicePacks/Czech'
$sound = 'Voice/01_House/test.ogg'
$wav = Join-Path $fixture 'tone.wav'

function Add-File([string]$Path, $Value = 'fixture') { New-Item -ItemType File -Path $Path -Value $Value -Force | Out-Null }

function Expect-Warning([bool]$Wanted, [string]$What) {
    $text = (& $Tool sound replace $sound $wav --game $game) -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "sound replace failed: $text" }
    if (($text -match 'warning: the Czech dub is on.*test\.ogg') -ne $Wanted) { throw "${What}: $text" }
    "ok  $What"
}

try {
    Add-File (Join-Path $game 'Scripts/01_house.bat')
    New-Item -ItemType Directory -Path (Join-Path $game 'Engine/scripts') -Force | Out-Null
    # half a second of silence, as 16-bit mono at 22050 Hz
    $data = 22050
    $stream = [IO.File]::Create($wav)
    $w = New-Object IO.BinaryWriter $stream
    $w.Write([Text.Encoding]::ASCII.GetBytes('RIFF')); $w.Write([int](36 + $data)); $w.Write([Text.Encoding]::ASCII.GetBytes('WAVEfmt '))
    $w.Write([int]16); $w.Write([int16]1); $w.Write([int16]1); $w.Write([int]22050); $w.Write([int]44100); $w.Write([int16]2); $w.Write([int16]16)
    $w.Write([Text.Encoding]::ASCII.GetBytes('data')); $w.Write([int]$data); $w.Write((New-Object byte[] $data)); $w.Close()
    $target = Join-Path $game "Pc Sound/$sound"
    New-Item -ItemType Directory -Path (Split-Path $target) -Force | Out-Null
    & $Tool sound convert $wav $target | Out-Null
    if (-not (Test-Path $target)) { throw 'the stand-in sound was not made' }

    Expect-Warning $false 'no launcher settings'
    Set-Content $ini '[Audio]', 'CzechDub=1'
    Expect-Warning $false 'on, but not imported'
    Add-File (Join-Path $dub '.imported')
    Expect-Warning $false 'imported, without this sound'
    Add-File (Join-Path $dub "Pc Sound/$sound")
    Expect-Warning $true 'on, with this sound'
    Set-Content $ini '[Audio]', 'CzechDub=0', '[Other]', 'CzechDub=1'
    Expect-Warning $false 'off'
    'PASS'
} finally {
    if (Test-Path $fixture) { Remove-Item $fixture -Recurse -Force }
}
