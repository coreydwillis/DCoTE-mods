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
#>
param(
    [switch]$FrameworkDependent,
    [switch]$NoGui,
    # Godot 4.7 editor used to export the GUI; skipped if not found.
    [string]$Godot = $env:GODOT
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$proj = Join-Path $root 'src\DCoTEMod\DCoTEMod.csproj'
$dist = Join-Path $root 'dist'

if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
    throw 'The .NET 9 SDK is needed: https://dotnet.microsoft.com/download'
}

if (Test-Path $dist) { Remove-Item $dist -Recurse -Force }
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

# The GUI (Godot project in .\gui), exported next to dcotemod.exe, which it uses.
if ($NoGui) {
    $Godot = $null
} elseif (-not $Godot) {
    $Godot = Get-ChildItem 'C:\Program Files\Godot*', "$env:USERPROFILE\Downloads\Godot_v4.7*" -Recurse -Filter 'Godot_v4.7*_win64.exe' -ErrorAction SilentlyContinue |
        Select-Object -First 1 -ExpandProperty FullName
}
if ($Godot -and (Test-Path $Godot)) {
    $gui = Join-Path $root 'gui'
    & $Godot --headless --path $gui --import | Out-Null
    & $Godot --headless --path $gui --export-release 'Windows Desktop' (Join-Path $dist 'DCoTEModStudio.exe') | Out-Null
    if (-not (Test-Path (Join-Path $dist 'DCoTEModStudio.exe'))) {
        throw ("Godot export of the GUI failed. Check that the export templates for this Godot version are installed " +
               "(in the editor: Editor > Manage Export Templates), or pass -NoGui to build only dcotemod.exe.")
    }
    # The exe contains the Godot engine (MIT): its license and third-party notices go with it.
    & $Godot --headless --path $gui --script res://tools/write_godot_license.gd -- (Join-Path $dist 'LICENSE-Godot.txt') | Out-Null
    Write-Host "Built $(Join-Path $dist 'DCoTEModStudio.exe')"
} elseif (-not $NoGui) {
    Write-Host 'Godot 4.7 not found: skipped the GUI (pass -Godot <path to Godot_v4.7.x ... _win64.exe>).'
}

Write-Host ''
Write-Host "Built $(Join-Path $dist 'dcotemod.exe')"
& (Join-Path $dist 'dcotemod.exe') version
