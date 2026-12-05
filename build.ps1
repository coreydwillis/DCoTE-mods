<#
.SYNOPSIS
  Builds dcotemod.exe (self-contained, single file, no .NET install needed to run it) and, if Godot 4.7
  is installed, DCoTE Mod Studio (the GUI) into .\dist.
.PARAMETER Godot
  Path to a Godot 4.7.x editor exe (the main exe, standard or .NET build, not _console.exe) with its Windows
  export templates, to also export
  DCoTE Mod Studio (the GUI in .\gui) into .\dist. Defaults to $env:GODOT, then the usual install folder.
.PARAMETER NoGui
  Build only dcotemod.exe, even if Godot is installed.
.PARAMETER FrameworkDependent
  Build a small exe that needs the .NET 9 runtime installed instead.
.PARAMETER Out
  The folder to build into instead of .\dist (for a release built while the Studio runs from dist).
#>
param(
    [switch]$FrameworkDependent,
    [switch]$NoGui,
    # Godot 4.7 editor used to export the GUI; skipped if not found.
    [string]$Godot = $env:GODOT,
    # Build here instead of .\dist.
    [string]$Out
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$proj = Join-Path $root 'src\DCoTEMod\DCoTEMod.csproj'
$dist = if ($Out) { [IO.Path]::GetFullPath($Out) } else { Join-Path $root 'dist' }

if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
    throw 'The .NET 9 SDK is needed: https://dotnet.microsoft.com/download'
}

# Stop before deleting anything if a program in dist is still running (it would leave dist half emptied).
$running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($dist + '\', 'OrdinalIgnoreCase') }
if ($running) {
    throw "Close $(($running | ForEach-Object { $_.Name + '.exe' } | Sort-Object -Unique) -join ' and ') first: it runs from $dist, which the build replaces."
}
if (Test-Path $dist) {
    # -NoGui rebuilds only dcotemod.exe: keep the Studio from the last full build
    $keep = if ($NoGui) { @('DCoTEModStudio.exe', 'LICENSE-Godot.txt') } else { @() }
    Get-ChildItem $dist | Where-Object { $keep -notcontains $_.Name } | Remove-Item -Recurse -Force
}
dotnet clean $proj -c Release -v quiet | Out-Null

$publishArgs = @($proj, '-c', 'Release', '-r', 'win-x64', '-o', $dist, '-p:DebugType=none')
if ($FrameworkDependent) {
    $publishArgs += @('--self-contained', 'false')
} else {
    $publishArgs += @('--self-contained', 'true', '-p:PublishSingleFile=true', '-p:IncludeNativeLibrariesForSelfExtract=true',
                     '-p:EnableCompressionInSingleFile=true')
}
dotnet publish @publishArgs
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed ($LASTEXITCODE)" }

# License notices that must travel with the exe (it contains sucklead's MIT-licensed code).
Copy-Item (Join-Path $root 'LICENSE') (Join-Path $dist 'LICENSE.txt')
Copy-Item (Join-Path $root 'third_party\sucklead\DCoTETools\LICENSE') (Join-Path $dist 'LICENSE-sucklead-DCoTETools.txt')
Copy-Item (Join-Path $root 'CREDITS.md') (Join-Path $dist 'CREDITS.md')
# and the notices of the audio libraries it uses (NAudio, NVorbis, OggVorbisEncoder and libvorbis)
foreach ($n in Get-ChildItem (Join-Path $root 'third_party\notices') -Filter '*.txt') {
    Copy-Item $n.FullName (Join-Path $dist ('LICENSE-' + $n.Name -replace '-(LICENSE|COPYING)\.txt$', '.txt'))
}

# The GUI (Godot project in .\gui), exported next to dcotemod.exe, which it uses.
if ($NoGui) {
    $Godot = $null
} elseif (-not $Godot) {
    # Prefer an editor whose export templates are installed: a standard build uses export_templates\<version>.stable,
    # a .NET build export_templates\<version>.stable.mono.
    $found = @(Get-ChildItem 'C:\Program Files\Godot*', "$env:USERPROFILE\Downloads\Godot_v4.7*" -Recurse -Filter 'Godot_v4.7*_win64.exe' -ErrorAction SilentlyContinue)
    $withTemplates = $found | Where-Object {
        if ($_.Name -match '^Godot_v([\d.]+)-stable(_mono)?_win64\.exe$') {
            $folder = $Matches[1] + '.stable' + $(if ($Matches[2]) { '.mono' } else { '' })
            Test-Path (Join-Path $env:APPDATA "Godot\export_templates\$folder\windows_release_x86_64.exe")
        }
    }
    $Godot = @($withTemplates) + $found | Select-Object -First 1 -ExpandProperty FullName
}
if ($Godot -and (Test-Path $Godot)) {
    $gui = Join-Path $root 'gui'
    # Start-Process -Wait: calling the editor exe directly can return before it has finished writing the export.
    function Invoke-Godot([string[]]$GodotArgs) {
        $quoted = $GodotArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
        $log = Join-Path $env:TEMP 'dcotemod-godot.log'
        $err = Join-Path $env:TEMP 'dcotemod-godot-errors.log'
        Start-Process -FilePath $Godot -ArgumentList (@('--headless') + $quoted) -Wait -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError $err
        # a script that does not parse is still exported, and fails only when the app runs: stop the build instead
        $scriptErrors = Select-String -Path $log, $err -Pattern 'SCRIPT ERROR|Parse Error|Failed to load script' -ErrorAction SilentlyContinue
        if ($scriptErrors) {
            $scriptErrors | ForEach-Object { Write-Host $_.Line -ForegroundColor Red }
            throw "Godot reported script errors (see $err)"
        }
    }
    Invoke-Godot @('--path', $gui, '--import')
    Invoke-Godot @('--path', $gui, '--export-release', 'Windows Desktop', (Join-Path $dist 'DCoTEModStudio.exe'))
    if (-not (Test-Path (Join-Path $dist 'DCoTEModStudio.exe'))) {
        throw ("Godot export of the GUI failed. Check that the export templates for this Godot version are installed " +
               "(in the editor: Editor > Manage Export Templates), or pass -NoGui to build only dcotemod.exe.")
    }
    # The exe contains the Godot engine (MIT): its license and third-party notices go with it.
    Invoke-Godot @('--path', $gui, '--script', 'res://tools/write_godot_license.gd', '--', (Join-Path $dist 'LICENSE-Godot.txt'))
    Write-Host "Built $(Join-Path $dist 'DCoTEModStudio.exe')"
} elseif (-not $NoGui) {
    Write-Host 'Godot 4.7 not found: skipped the GUI (pass -Godot <path to Godot_v4.7.x ... _win64.exe>).'
}

Write-Host ''
Write-Host "Built $(Join-Path $dist 'dcotemod.exe')"
& (Join-Path $dist 'dcotemod.exe') version
