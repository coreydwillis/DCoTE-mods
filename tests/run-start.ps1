# dcotemod run on Windows starts the game as the DCoTE Launcher's Play does, and checks its fixes run (#106).
#   run-start.ps1 -Build <dist> -Launcher <a clone of DCotE-Launcher>
# Starts a stand-in game (tests\run-start-stub.c, a 32-bit program that imports dinput8.dll as the game does) with
# dcotemod run. With the ASI loader and CoCHD.asi in place, Engine\launcher-start.log has to say the fixes run.
# Without the loader, they can't, so dcotemod has to start the game a second time and say so.
# Needs Visual Studio's C++ tools (x86).
param(
    [string]$Build = (Join-Path (Split-Path $PSScriptRoot) 'dist'),
    [Parameter(Mandatory)][string]$Launcher
)
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$cli = Join-Path $Build 'dcotemod.exe'
$work = Join-Path $env:TEMP 'dcotemod-run-start'
if (Test-Path $work) { Remove-Item -Recurse -Force $work }
$game = Join-Path $work 'game'
$engine = Join-Path $game 'Engine'
$obj = Join-Path $work 'obj'
New-Item -ItemType Directory -Force (Join-Path $engine 'scripts'), (Join-Path $game 'Scripts'), $obj | Out-Null
Set-Content (Join-Path $game 'Scripts\01_house.bat') 'stand-in' -Encoding ASCII
$script:fails = 0
function Check($ok, $what) { if ($ok) { "PASS  $what" } else { $script:fails++; "FAIL  $what" } }

$info = Get-Content (Join-Path $Launcher 'platforms\shared\game.json') -Raw | ConvertFrom-Json
$bytes = New-Object System.Collections.Generic.List[string]
foreach ($group in $info.signatures.PSObject.Properties) {
    foreach ($pattern in $group.Value) {
        foreach ($b in $pattern.Split(' ')) { $bytes.Add($(if ($b -eq '??') { '0x90' } else { '0x' + $b })) }
        $bytes.Add('0xCC')
    }
}
Set-Content "$obj\run-start-sigs.h" ("static const unsigned char stub_sigs[] = {" + ($bytes -join ',') + "};") -Encoding ASCII
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
$vcvars = Join-Path $vs 'VC\Auxiliary\Build\vcvars32.bat'
cmd /c "call `"$vcvars`" >nul 2>nul && cd /d `"$obj`" && cl /nologo /W3 /O1 /MT /I`"$obj`" `"$root\tests\run-start-stub.c`" /FeCoCMainWin32.exe /link /SUBSYSTEM:WINDOWS"
if ($LASTEXITCODE) { throw 'the stand-in game did not build' }
Copy-Item "$obj\CoCMainWin32.exe" "$engine\CoCMainWin32.exe"
Copy-Item (Join-Path $Build 'hook\CoCHD.asi') "$engine\scripts\CoCHD.asi"

$log = Join-Path $engine 'launcher-start.log'
function Run-Game {
    Remove-Item $log -ErrorAction SilentlyContinue
    $ErrorActionPreference = 'Continue'     # Windows PowerShell turns a native program's stderr into errors
    $out = & $cli run --game $game 2>&1 | ForEach-Object { "$_" } | Out-String
    $code = $LASTEXITCODE
    $ErrorActionPreference = 'Stop'
    Get-Process CoCMainWin32 -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 500
    $text = if (Test-Path $log) { Get-Content $log -Raw } else { '' }
    "      dcotemod run said: $($out.Trim())"
    $text.Split("`n") | Where-Object { $_ -match '^(Start|Fixes|dinput8|scripts)' } | ForEach-Object { "      $($_.Trim())" }
    [pscustomobject]@{ Code = $code; Out = $out; Log = $text }
}

"== with the ASI loader"
Copy-Item (Join-Path $Build 'hook\dinput8.dll') "$engine\dinput8.dll"
Set-Content "$engine\multiplayer-session.txt" "role=host`n" -Encoding ASCII
$r = Run-Game
Check ($r.Code -eq 0) 'dcotemod run started the game'
Check ($r.Log -match 'Game start from Mod Studio') 'it wrote Engine\launcher-start.log'
Check ($r.Log -match 'Fixes \(CoCHD\.asi\): running') 'the fixes ran'
Check ($r.Log -notmatch 'Start 2') 'it started the game once'
Check (-not (Test-Path "$engine\multiplayer-session.txt")) 'it deleted a multiplayer session left from Host or Join'

"== with a compatibility layer passed down"
$env:__COMPAT_LAYER = 'WinXPSP3'
$r = Run-Game
Remove-Item Env:__COMPAT_LAYER
Check ($r.Log -match '__COMPAT_LAYER: WinXPSP3 \(cleared for the game\)') 'it logged the layer and cleared it'
Check ($r.Log -match 'Fixes \(CoCHD\.asi\): running') 'the fixes ran'

# How a program that starts the Mod Studio can change the DLL search of the game it runs (launcher #184): Corey's
# 0.7.8 Run loaded System32's dinput8.dll. Each start below comes from a parent with one such change. A parent that
# prefers System32's DLLs passed that on and the fixes never loaded. Windows keeps it even for a game created with it
# off, so dcotemod then has Explorer start the game.
$parent = Join-Path $obj 'run-start-parent.exe'
Add-Type -TypeDefinition (Get-Content (Join-Path $PSScriptRoot 'run-start-parent.cs') -Raw) -OutputAssembly $parent -OutputType ConsoleApplication
function Run-From($how) {
    Remove-Item $log -ErrorAction SilentlyContinue
    $ErrorActionPreference = 'Continue'
    $out = & $parent $how $cli run --game $game 2>&1 | ForEach-Object { "$_" } | Out-String
    $ErrorActionPreference = 'Stop'
    Get-Process CoCMainWin32 -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Milliseconds 500
    $text = if (Test-Path $log) { Get-Content $log -Raw } else { '' }
    Write-Host "      dcotemod run said: $($out.Trim())"
    $text.Split("`n") | Where-Object { $_ -match "^(Start|Fixes|dinput8|d3dx9|dcotemod's|dcotemod started|Game's)" } | ForEach-Object { Write-Host "      $($_.Trim())" }
    [pscustomobject]@{ Out = $out; Log = $text }
}
foreach ($how in 'none', 'prefer-system32', 'self-prefer-system32', 'dll-folder', 'default-folders') {
    "== started by a program with: $how"
    $r = Run-From $how
    Check ($r.Log -match 'Fixes \(CoCHD\.asi\): running') "the fixes ran ($how)"
    Check ($r.Log -notmatch 'Start 2') "on the first start ($how)"
}

"== without the ASI loader"
Remove-Item "$engine\dinput8.dll"
$r = Run-Game
Check ($r.Log -match 'NOT loaded') 'it saw the fixes did not load'
Check ($r.Log -match 'Start 2') 'it started the game a second time'
Check ($r.Out -match 'without the DCoTE Launcher') 'it told the player'

Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
if ($script:fails) { "$script:fails failed"; exit 1 }
"all passed"
