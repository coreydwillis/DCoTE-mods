# Exercise the Windows setup without registering an app or creating shortcuts for the current account.
param(
    [string]$Build = (Join-Path (Split-Path $PSScriptRoot) 'dist'),
    [string]$PortableBuild = $Build
)
$ErrorActionPreference = 'Stop'
$setup = Join-Path $Build 'DCoTEModStudio_Setup.exe'
$studio = Join-Path $Build 'DCoTEModStudio.exe'
$cli = Join-Path $Build 'dcotemod.exe'
$test = Join-Path ([IO.Path]::GetTempPath()) ('DCoTEModStudio-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $test | Out-Null

function Run-Setup([string]$Exe, [string]$Action, [string]$Folder, [bool]$ExpectSuccess = $true) {
    $setupArgs = @($Action, '/silent', '/noregister', ('"/dir={0}"' -f $Folder))
    $p = Start-Process -FilePath $Exe -ArgumentList $setupArgs -WindowStyle Hidden -Wait -PassThru
    if (($p.ExitCode -eq 0) -ne $ExpectSuccess) {
        Get-Content (Join-Path ([IO.Path]::GetTempPath()) 'DCoTEModStudio_Setup.log') -ErrorAction SilentlyContinue
        throw "Unexpected setup exit code $($p.ExitCode) for $Action."
    }
}

function Snapshot([string]$Folder) {
    @(Get-ChildItem -LiteralPath $Folder -File -Recurse -Force |
      Sort-Object FullName | ForEach-Object { $_.FullName + '|' + (Get-FileHash -LiteralPath $_.FullName).Hash })
}

function Verify-App([string]$Folder) {
    foreach ($source in $studio, $cli) {
        $target = Join-Path $Folder (Split-Path $source -Leaf)
        if ((Get-FileHash -LiteralPath $source).Hash -ne (Get-FileHash -LiteralPath $target).Hash) {
            throw "Incorrect installed file: $target"
        }
    }
}

try {
    $fresh = Join-Path $test 'New installation'
    Run-Setup $setup '/install' $fresh
    Verify-App $fresh
    & (Join-Path $fresh 'dcotemod.exe') version
    if ($LASTEXITCODE -ne 0) { throw 'The installed tool did not run.' }
    Write-Host 'PASS fresh install and installed CLI'

    $receipt = Join-Path $fresh '.studio-install'
    $files = @(Get-Content -LiteralPath $receipt)
    $files[0] = '0.0.0'
    $obsolete = Join-Path $fresh 'old-package-file.txt'
    $user = Join-Path $fresh 'my-project.txt'
    'obsolete' | Set-Content -LiteralPath $obsolete
    'keep this file' | Set-Content -LiteralPath $user
    $files + 'old-package-file.txt' | Set-Content -LiteralPath $receipt

    $before = Snapshot $fresh
    # Lock a late package file so setup encounters the error after it has already moved other files.
    $locked = [IO.File]::Open((Join-Path $fresh 'old-package-file.txt'), 'Open', 'Read', 'Read')
    try { Run-Setup $setup '/install' $fresh $false } finally { $locked.Dispose() }
    if (Compare-Object $before (Snapshot $fresh)) { throw 'A failed update did not restore the installation.' }
    Write-Host 'PASS failed update restores previous files'

    Run-Setup $setup '/install' $fresh
    Verify-App $fresh
    if ((Get-Content -LiteralPath $receipt -TotalCount 1) -eq '0.0.0' -or (Test-Path -LiteralPath $obsolete)) {
        throw 'Update did not replace the old package.'
    }
    if ((Get-Content -LiteralPath $user -Raw).Trim() -ne 'keep this file') { throw 'Update changed a user file.' }
    Write-Host 'PASS managed update removes obsolete package files and keeps user files'

    $uninstaller = Join-Path $fresh 'DCoTEModStudio_Uninstall.exe'
    $tempLocation = [IO.Path]::GetTempPath()
    $temporaryBefore = @(Get-ChildItem -LiteralPath $tempLocation -Filter 'DCoTEModStudio_Uninstall-*.exe' -Name)
    Run-Setup $uninstaller '/uninstall' $fresh
    if ((Test-Path -LiteralPath $receipt) -or (Test-Path -LiteralPath (Join-Path $fresh 'DCoTEModStudio.exe')) -or
        (Test-Path -LiteralPath $uninstaller) -or -not (Test-Path -LiteralPath $user)) {
        throw 'Uninstall did not remove the package and keep user files.'
    }
    Write-Host 'PASS installed uninstaller keeps user files'
    $temporaryAfter = @(Get-ChildItem -LiteralPath $tempLocation -Filter 'DCoTEModStudio_Uninstall-*.exe' -Name)
    if (@($temporaryAfter | Where-Object { $_ -notin $temporaryBefore }).Count) {
        throw 'The temporary uninstaller did not remove itself.'
    }

    $portable = Join-Path $test 'Portable Studio'
    New-Item -ItemType Directory -Path $portable | Out-Null
    $portableFiles = 'DCoTEModStudio.exe', 'dcotemod.exe' | ForEach-Object { Join-Path $PortableBuild $_ }
    Copy-Item -LiteralPath $portableFiles -Destination $portable
    $project = Join-Path $portable 'project.dcotemod'
    'sample project' | Set-Content -LiteralPath $project
    Run-Setup $setup '/install' $portable
    Verify-App $portable
    if (-not (Test-Path -LiteralPath (Join-Path $portable '.studio-install')) -or
        (Get-Content -LiteralPath $project -Raw).Trim() -ne 'sample project') {
        throw 'Adopting a portable copy failed or changed a project.'
    }
    Write-Host 'PASS portable upgrade registers package ownership and keeps the project'
} finally {
    $item = Get-Item -LiteralPath $test -Force
    if ($item.FullName -ne [IO.Path]::GetFullPath($test) -or
        ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw "Unexpected test path: $test" }
    Remove-Item -LiteralPath $item.FullName -Recurse -Force
}
