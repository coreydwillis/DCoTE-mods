# Package a completed self-contained Windows build as a single setup executable.
param(
    [Parameter(Mandatory)] [string]$Dist
)

$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$framework = Join-Path $env:WINDIR 'Microsoft.NET\Framework\v4.0.30319'
$csc = Join-Path $framework 'csc.exe'
$studio = Join-Path $Dist 'DCoTEModStudio.exe'
$setup = Join-Path $Dist 'DCoTEModStudio_Setup.exe'

if (-not (Test-Path -LiteralPath $csc)) { throw 'Windows .NET Framework is required to build Studio setup.' }
foreach ($file in @($studio, (Join-Path $Dist 'dcotemod.exe'), (Join-Path $Dist 'LICENSE-Godot.txt'))) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing setup payload: $file" }
}
$version = ([Diagnostics.FileVersionInfo]::GetVersionInfo($studio)).ProductVersion
if ($version -notmatch '^\d+\.\d+\.\d+\.\d+$') { throw "Invalid Studio executable version: $version" }

$staging = Join-Path ([IO.Path]::GetTempPath()) ('DCoTEModStudio-setup-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $staging | Out-Null
try {
    $assembly = Join-Path $staging 'AssemblyInfo.cs'
    @"
using System.Reflection;
[assembly: AssemblyTitle("DCoTE Mod Studio Setup")]
[assembly: AssemblyProduct("DCoTE Mod Studio")]
[assembly: AssemblyCompany("DCoTE-mods")]
[assembly: AssemblyVersion("$version")]
[assembly: AssemblyFileVersion("$version")]
"@ | Set-Content -LiteralPath $assembly -Encoding utf8

    $ico = Join-Path $root 'gui/assets/graphics/icon.ico'
    $argsBase = @('/nologo', '/target:winexe', '/optimize+', '/warnaserror+', '/platform:anycpu', '/utf8output',
        "/win32icon:$ico", "/win32manifest:$(Join-Path $PSScriptRoot 'setup.manifest')",
        '/reference:System.Drawing.dll', '/reference:System.Windows.Forms.dll', '/reference:Microsoft.CSharp.dll',
        '/reference:System.IO.Compression.dll')
    $sources = @($assembly) + (Get-ChildItem -LiteralPath $PSScriptRoot -Filter '*.cs' -File | ForEach-Object FullName)
    $uninstaller = Join-Path $staging 'DCoTEModStudio_Uninstall.exe'
    & $csc @argsBase "/out:$uninstaller" @sources
    if ($LASTEXITCODE -ne 0) { throw 'Studio uninstaller build failed.' }

    Add-Type -AssemblyName System.IO.Compression
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $zip = Join-Path $staging 'StudioPayload.zip'
    $archive = [IO.Compression.ZipFile]::Open($zip, [IO.Compression.ZipArchiveMode]::Create)
    try {
        $prefix = [IO.Path]::GetFullPath($Dist).TrimEnd('\', '/') + [IO.Path]::DirectorySeparatorChar
        foreach ($file in Get-ChildItem -LiteralPath $Dist -File -Recurse) {
            if ($file.FullName -eq $setup -or $file.FullName -eq "$setup.sha256") { continue }
            $relative = $file.FullName.Substring($prefix.Length).Replace('\', '/')
            if ($relative -match '^(world-explorer|linux|macos)/|^DCoTE(ModStudio|WorldExplorer)-.*-portable\.zip$') { continue }
            [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $file.FullName, $relative) | Out-Null
        }
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $uninstaller, 'DCoTEModStudio_Uninstall.exe') | Out-Null
    } finally { $archive.Dispose() }

    & $csc @argsBase "/resource:$zip,StudioPayload" "/out:$setup" @sources
    if ($LASTEXITCODE -ne 0) { throw 'Studio setup build failed.' }
    $hash = (Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash
    "$hash *DCoTEModStudio_Setup.exe" | Set-Content -LiteralPath "$setup.sha256" -Encoding ascii
    Write-Host "Built $setup (SHA256 $hash)"
} finally {
    # Delete only the directory this invocation created in the Windows temporary folder.
    $resolved = Get-Item -LiteralPath $staging -Force
    if ($resolved.FullName -ne [IO.Path]::GetFullPath($staging) -or
        ($resolved.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Unexpected setup staging path: $staging" }
    Remove-Item -LiteralPath $resolved.FullName -Recurse -Force
}
