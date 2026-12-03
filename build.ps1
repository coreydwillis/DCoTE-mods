<#
.SYNOPSIS
  Builds dcotemod.exe into .\dist (self-contained, single file, no .NET install needed to run it).
.PARAMETER FrameworkDependent
  Build a small exe that needs the .NET 9 runtime installed instead.
#>
param(
    [switch]$FrameworkDependent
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
    $publishArgs += @('--self-contained', 'true', '-p:PublishSingleFile=true', '-p:IncludeNativeLibrariesForSelfExtract=true')
}
dotnet publish @publishArgs
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed ($LASTEXITCODE)" }

# License notices that must travel with the exe (it contains sucklead's MIT-licensed code).
Copy-Item (Join-Path $root 'LICENSE') (Join-Path $dist 'LICENSE.txt')
Copy-Item (Join-Path $root 'third_party\sucklead\DCoTETools\LICENSE') (Join-Path $dist 'LICENSE-sucklead-DCoTETools.txt')
Copy-Item (Join-Path $root 'CREDITS.md') (Join-Path $dist 'CREDITS.md')

Write-Host ''
Write-Host "Built $(Join-Path $dist 'dcotemod.exe')"
& (Join-Path $dist 'dcotemod.exe') version
