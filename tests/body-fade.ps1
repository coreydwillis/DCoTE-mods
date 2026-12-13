param([string]$Tool = (Join-Path (Split-Path $PSScriptRoot) 'dist/dcotemod.exe'))
$ErrorActionPreference = 'Stop'
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('dcote-body-policy-' + [guid]::NewGuid().ToString('N'))
$game = Join-Path $fixture 'game'
$project = Join-Path $fixture 'project'
$policy = Join-Path $game 'mods/Settings/DCoTEBodyFade.ini'
$manifest = Join-Path $game 'mods/.dcotemod-settings.txt'
$config = Join-Path $project 'project.dcotemod'

function Run-Tool([string[]]$Arguments) {
    & $Tool @Arguments
    if ($LASTEXITCODE -ne 0) { throw "dcotemod failed: $Arguments" }
}

function Select-Duration([int]$Seconds) {
    Set-Content -LiteralPath $config -Value @('[project]', "bodies_keep=$Seconds") -Encoding ascii
    Run-Tool @('xml','apply','--game',$game,'--work',$project)
}

function Expect-Policy([string]$Path, [int]$Seconds) {
    $ini = Get-Content -LiteralPath $Path
    if ($ini.Count -ne 2 -or $ini[0] -ne '[Bodies]' -or $ini[1] -ne "KeepSeconds=$Seconds") {
        throw "Incorrect body fade file at $Path"
    }
}

try {
    New-Item -ItemType Directory -Path (Join-Path $game 'Engine'), (Join-Path $game 'Scripts'), $project -Force | Out-Null
    Set-Content -LiteralPath (Join-Path $game 'Scripts/01_house.bat') 'fixture'
    foreach ($duration in 60, 300, 900) {
        Select-Duration $duration
        Expect-Policy $policy $duration
    }
    if ((Get-Content -LiteralPath $manifest -Raw).Trim() -ne 'Settings\DCoTEBodyFade.ini') {
        throw 'Policy missing from the settings manifest.'
    }
    Select-Duration 0
    Expect-Policy $policy 0
    Run-Tool @('pack','export','--name','Body Fixture','--game',$game,'--work',$project,
        '--no-levels','--no-scripts','--no-sounds','--no-shaders','--no-textures')
    $pack = Get-ChildItem -LiteralPath $game -Recurse -Filter modpack.json | Select-Object -First 1
    Expect-Policy (Join-Path $pack.DirectoryName 'files/Settings/DCoTEBodyFade.ini') 0
    Select-Duration -1
    Expect-Policy $policy -1
    Select-Duration -2
    if (Test-Path -LiteralPath $policy) { throw 'The project did not relinquish its override.' }
    Run-Tool @('mods','enable','body-fixture','--game',$game)
    Run-Tool @('mods','apply','--game',$game)
    Expect-Policy $policy 0
    Run-Tool @('mods','disable','body-fixture','--game',$game)
    Run-Tool @('mods','apply','--game',$game)
    if (Test-Path -LiteralPath $policy) { throw 'Disabled pack left the policy active.' }
    Write-Host 'PASS project timing and reset, plus pack export, apply and disable'
} finally {
    $item = Get-Item -LiteralPath $fixture -Force -ErrorAction SilentlyContinue
    if ($item -and $item.FullName -eq [IO.Path]::GetFullPath($fixture) -and !$item.Attributes.HasFlag([IO.FileAttributes]::ReparsePoint)) {
        Remove-Item -LiteralPath $item.FullName -Force -Recurse
    }
}
