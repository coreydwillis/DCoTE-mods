# Puts the Windows files of a release into one folder, after build.ps1: the setup, both portable ZIPs, and their SHA-256.
param([string]$Dist = (Join-Path (Split-Path $PSScriptRoot) 'dist'), [Parameter(Mandatory)][string]$Out)
$ErrorActionPreference = 'Stop'
$version = [regex]::Match((Get-Content (Join-Path $PSScriptRoot '..\gui\project.godot') -Raw), 'config/version="([^"]+)"').Groups[1].Value
New-Item -ItemType Directory -Force $Out | Out-Null
$zip = Join-Path $Out "DCoTEModStudio-$version-windows-x64-portable.zip"
$stage = Join-Path ([IO.Path]::GetTempPath()) ('dcote-portable-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory $stage | Out-Null
try {
    # only the Studio: not the setup, World Explorer, or builds for other systems
    Get-ChildItem -LiteralPath $Dist | Where-Object { $_.Name -notin 'linux', 'macos', 'world-explorer' -and $_.Name -notlike '*_Setup.exe*' -and $_.Extension -ne '.zip' } |
        Copy-Item -Destination $stage -Recurse
    if (Test-Path -LiteralPath $zip) { Remove-Item -LiteralPath $zip }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    [IO.Compression.ZipFile]::CreateFromDirectory($stage, $zip)
} finally { Remove-Item -LiteralPath $stage -Recurse -Force }
Copy-Item (Join-Path $Dist 'DCoTEModStudio_Setup.exe'), (Join-Path $Dist "DCoTEWorldExplorer-$version-windows-x64-portable.zip") $Out -Force
Get-ChildItem -LiteralPath $Out -File | Where-Object Extension -ne '.sha256' | ForEach-Object {
    [IO.File]::WriteAllText("$($_.FullName).sha256", ((Get-FileHash $_.FullName -Algorithm SHA256).Hash.ToLower() + '  ' + $_.Name + "`n"))
}
Get-ChildItem -LiteralPath $Out | Select-Object Name, Length
