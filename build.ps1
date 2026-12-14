<#
.SYNOPSIS
  Builds dcotemod (self-contained, single file, no .NET install needed to run it) and, if Godot 4.8
  is installed, DCoTE Mod Studio (the GUI) into .\dist, with Linux and macOS builds in their own subfolders.
  GUI builds also export DCoTE World Explorer. A native Windows build packages both the Studio setup
  and a portable World Explorer ZIP.
  Runs in Windows PowerShell and in PowerShell 7 on macOS and Linux.
.PARAMETER Platform
  windows, linux or macos. Defaults to the system the script runs on. dcotemod can be built for any of them
  from any system; the Studio needs Godot's export templates for that platform.
.PARAMETER Godot
  Path to a Godot 4.8.x editor exe (the main exe, standard or .NET build, not _console.exe) with its Windows
  export templates, to also export
  DCoTE Mod Studio (the GUI in .\gui) into .\dist. Defaults to $env:GODOT, then the usual install folder.
.PARAMETER NoGui
  Build only dcotemod.exe, even if Godot is installed.
.PARAMETER FrameworkDependent
  Build a small exe that needs the .NET 9 runtime installed instead.
.PARAMETER Out
  The output folder for this platform. In a linked worktree, pass the main checkout's dist folder on Windows.
.PARAMETER Hook
  The DCoTE Launcher repository (built), whose game hook and ASI loader go into dist\hook for Run to install.
  Defaults to ..\CoC-DCotE-HD-Patch2 next to this repository.
#>
param(
    [ValidateSet('windows', 'linux', 'macos')]
    [string]$Platform = $(if ($IsLinux) { 'linux' } elseif ($IsMacOS) { 'macos' } else { 'windows' }),
    [switch]$FrameworkDependent,
    [switch]$NoGui,
    # Godot 4.8 editor used to export the GUI; skipped if not found.
    [string]$Godot = $env:GODOT,
    # Build here instead of .\dist.
    [string]$Out,
    # The DCoTE Launcher repository (built), whose game hook goes into dist\hook. Defaults to ..\CoC-DCotE-HD-Patch2.
    [string]$Hook
)
$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$proj = Join-Path $root 'src/DCoTEMod/DCoTEMod.csproj'
$dist = if ($Out) { [IO.Path]::GetFullPath($Out) } elseif ($Platform -eq 'windows') { Join-Path $root 'dist' } else { Join-Path $root "dist/$Platform" }
$tool = if ($Platform -eq 'windows') { 'dcotemod.exe' } else { 'dcotemod' }
# what each platform gets: the .NET runtime ids for dcotemod, and the Godot export preset and file for the Studio
$rids = @{ windows = @('win-x64'); linux = @('linux-x64'); macos = @('osx-arm64') }[$Platform]
$preset = @{ windows = 'Windows Desktop'; linux = 'Linux'; macos = 'macOS' }[$Platform]
$studio = @{ windows = 'DCoTEModStudio.exe'; linux = 'DCoTEModStudio.x86_64'; macos = 'DCoTEModStudio.zip' }[$Platform]
$explorerPreset = @{ windows = 'Windows World Explorer'; linux = 'Linux World Explorer'; macos = 'macOS World Explorer' }[$Platform]
$explorerApp = @{ windows = 'DCoTEWorldExplorer.exe'; linux = 'DCoTEWorldExplorer.x86_64'; macos = 'DCoTEWorldExplorer.zip' }[$Platform]
$explorerTool = if ($Platform -eq 'windows') { 'dcoteexplore.exe' } else { 'dcoteexplore' }
$temp = [IO.Path]::GetTempPath()

if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
    throw 'The .NET 9 SDK is needed: https://dotnet.microsoft.com/download'
}

if ($NoGui) {
    $Godot = $null
} elseif ($Godot) {
    if (-not (Test-Path -LiteralPath $Godot -PathType Leaf)) {
        throw "Godot editor executable not found at '$Godot'. Pass -Godot the path to the executable inside the extracted folder."
    }
    $Godot = (Get-Item -LiteralPath $Godot).FullName
} elseif ($Platform -eq 'windows' -and -not ($IsLinux -or $IsMacOS)) {
    # Extracted archives can contain a directory and an executable with the same name.
    $found = @(Get-ChildItem 'C:\Program Files\Godot*', "$env:USERPROFILE\Downloads\Godot_v4.8*", "$env:USERPROFILE\Desktop\Godot 4.8" -File -Recurse -Filter 'Godot_v4.8*_win64.exe' -ErrorAction SilentlyContinue |
        Where-Object Name -Match '^Godot_v4\.8(?:\.\d+)?-stable(?:_mono)?_win64\.exe$')
    $withTemplates = $found | Where-Object {
        if ($_.Name -match '^Godot_v(4\.8(?:\.\d+)?)-stable(_mono)?_win64\.exe$') {
            $folder = $Matches[1] + '.stable' + $(if ($Matches[2]) { '.mono' } else { '' })
            $templateRoot = if (Test-Path -LiteralPath (Join-Path $_.DirectoryName '_sc_')) {
                Join-Path $_.DirectoryName 'editor_data\export_templates'
            } else { Join-Path $env:APPDATA 'Godot\export_templates' }
            Test-Path -LiteralPath (Join-Path $templateRoot "$folder\windows_release_x86_64.exe") -PathType Leaf
        }
    }
    $Godot = @($withTemplates | Where-Object { $_ }) + $found | Select-Object -First 1 -ExpandProperty FullName
}

# Stop before deleting anything if a program in dist is still running (it would leave dist half emptied).
$running = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($dist + [IO.Path]::DirectorySeparatorChar, 'OrdinalIgnoreCase') }
if ($running) {
    throw "Close $(($running | ForEach-Object { $_.Name + '.exe' } | Sort-Object -Unique) -join ' and ') first: it runs from $dist, which the build replaces."
}
if (Test-Path -LiteralPath $dist) {
    $distItem = Get-Item -LiteralPath $dist -Force
    if ($distItem.FullName -ne $dist -or ($distItem.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Unexpected build output path: $dist"
    }
    $keep = @('linux', 'macos')
    if ($NoGui) { $keep += @($studio, 'LICENSE-Godot.txt', 'world-explorer') }
    $oldFiles = Get-ChildItem -LiteralPath $dist -Force | Where-Object { $keep -notcontains $_.Name }
    foreach ($item in $oldFiles) {
        if ((Split-Path -Parent $item.FullName) -ne $dist -or
            ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) -or
            ($item.PSIsContainer -and (Get-ChildItem -LiteralPath $item.FullName -Recurse -Force -Attributes ReparsePoint))) {
            throw "Unexpected build output item: $($item.FullName)"
        }
    }
    foreach ($item in $oldFiles) { Remove-Item -LiteralPath $item.FullName -Recurse -Force }
}
dotnet clean $proj -c Release -v quiet | Out-Null

function Publish-Tool([string]$rid, [string]$to, [switch]$Explorer) {
    $publishArgs = @($proj, '-c', 'Release', '-r', $rid, '-o', $to, '-p:DebugType=none')
    if ($Explorer) { $publishArgs += '-p:WorldExplorer=true' }
    if ($Platform -ne 'windows') { $publishArgs += '-p:InvariantGlobalization=true' }   # else Linux needs the ICU libraries
    if ($FrameworkDependent) {
        $publishArgs += @('--self-contained', 'false')
    } else {
        $publishArgs += @('--self-contained', 'true', '-p:PublishSingleFile=true', '-p:IncludeNativeLibrariesForSelfExtract=true')
        # Not on macOS: there, a compressed program crashes at random when it starts threads or other programs. .NET fixed
        # that in 10.0.13, but not in 9 (dotnet/runtime#123324). The disk image compresses it anyway.
        if ($rid -notlike 'osx-*') { $publishArgs += '-p:EnableCompressionInSingleFile=true' }
    }
    dotnet publish @publishArgs | Out-Host   # printed, not returned
    if ($LASTEXITCODE -ne 0) { throw "dotnet publish for $rid failed ($LASTEXITCODE)" }
}
function Publish-PlatformTool([string]$to, [string]$name, [switch]$Explorer) {
    if ($rids.Count -eq 1) {
        Publish-Tool $rids[0] $to -Explorer:$Explorer
    } else {
        # macOS: one build per processor, joined with lipo if it is available.
        New-Item -ItemType Directory -Force $to | Out-Null
        $stage = Join-Path $temp ("dcote-publish-" + [guid]::NewGuid().ToString('N'))
        New-Item -ItemType Directory $stage | Out-Null
        try {
            $parts = foreach ($rid in $rids) { $part = Join-Path $stage $rid; Publish-Tool $rid $part -Explorer:$Explorer; $part }
            Copy-Item (Join-Path $parts[0] '*') $to -Recurse -Force
            if (Get-Command lipo -ErrorAction SilentlyContinue) {
                & lipo -create -output (Join-Path $to $name) ($parts | ForEach-Object { Join-Path $_ $name })
                if ($LASTEXITCODE -ne 0) { throw 'lipo failed' }
            } else {
                Write-Host "lipo not found: $name is for $($rids[0]) only."
            }
        } finally {
            $item = Get-Item -LiteralPath $stage -Force
            if ($item.FullName -eq [IO.Path]::GetFullPath($stage) -and -not ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                Remove-Item -LiteralPath $item.FullName -Recurse -Force
            }
        }
    }
    if ($Platform -ne 'windows' -and ($IsLinux -or $IsMacOS)) {
        & chmod +x (Join-Path $to $name)
        if ($LASTEXITCODE -ne 0) { throw "Could not make $name executable." }
    }
}

Publish-PlatformTool $dist $tool

# License notices that must travel with the exe (it contains sucklead's MIT-licensed code).
Copy-Item (Join-Path $root 'LICENSE') (Join-Path $dist 'LICENSE.txt')
Copy-Item (Join-Path $root 'third_party/sucklead/DCoTETools/LICENSE') (Join-Path $dist 'LICENSE-sucklead-DCoTETools.txt')
Copy-Item (Join-Path $root 'CREDITS.md') (Join-Path $dist 'CREDITS.md')
# and the notices of the audio libraries it uses (NAudio, NVorbis, OggVorbisEncoder and libvorbis)
foreach ($n in Get-ChildItem (Join-Path $root 'third_party/notices') -Filter '*.txt') {
    Copy-Item $n.FullName (Join-Path $dist ('LICENSE-' + $n.Name -replace '-(LICENSE|COPYING)\.txt$', '.txt'))
}
$shaderSources = Join-Path $dist 'shader-examples'
New-Item -ItemType Directory -Force $shaderSources | Out-Null
Copy-Item (Join-Path $root 'data/shader-examples/*') $shaderSources
Copy-Item (Join-Path $root 'third_party/notices/CoCFix-LICENSE.txt') (Join-Path $shaderSources 'LICENSE-CoCFix.txt')

# The game hook (the DCoTE Launcher's CoCHD.asi, which makes the game read the mods folder) and the ASI loader
# that loads it (dinput8.dll), into dist\hook: Run installs or updates them in the game (dcotemod hook). From a
# build of the launcher repository next to this one (-Hook to name its folder); skipped with a warning without it.
if ($Platform -eq 'windows') {
    if (-not $Hook) { $Hook = Join-Path (Split-Path $root -Parent) 'CoC-DCotE-HD-Patch2' }
    $asi = Join-Path $Hook 'out\obj\CoCHD.asi'
    $loader = Join-Path $Hook 'payload\Engine\dinput8.dll'
    if ((Test-Path $asi) -and (Test-Path $loader)) {
        $hookOut = Join-Path $dist 'hook'
        New-Item -ItemType Directory -Force $hookOut | Out-Null
        Copy-Item $asi, $loader $hookOut
        Copy-Item (Join-Path $Hook 'LICENSE') (Join-Path $hookOut 'LICENSE-CoCHD.txt')
        Copy-Item (Join-Path $Hook 'payload\licenses\UltimateASILoader-License.txt') (Join-Path $hookOut 'LICENSE-UltimateASILoader.txt')
        Copy-Item (Join-Path $root 'third_party\notices\CoCFix-LICENSE.txt') (Join-Path $hookOut 'LICENSE-CoCFix.txt')
        Write-Host "Game hook $((Get-Item $asi).VersionInfo.ProductVersion) bundled from $Hook"
    } else {
        Write-Host "Warning: no game hook bundled (build the launcher in $Hook first, or pass -Hook): Run can't install or update it." -ForegroundColor Yellow
    }
}

# The GUI (Godot project in .\gui), exported next to dcotemod.exe, which it uses.
if ($Godot) {
    Write-Host "Exporting with $Godot"
    $gui = Join-Path $root 'gui'
    # Start-Process -Wait: calling the editor exe directly can return before it has finished writing the export.
    function Invoke-Godot([string[]]$GodotArgs) {
        $quoted = $GodotArgs | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }
        $log = Join-Path $temp 'dcotemod-godot.log'
        $err = Join-Path $temp 'dcotemod-godot-errors.log'
        $process = Start-Process -PassThru -FilePath $Godot -ArgumentList (@('--headless') + $quoted) -Wait -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError $err
        # a script that does not parse is still exported, and fails only when the app runs: stop the build instead
        $scriptErrors = Select-String -Path $log, $err -Pattern 'SCRIPT ERROR|Parse Error|Failed to load script' -ErrorAction SilentlyContinue
        if ($scriptErrors) {
            $scriptErrors | ForEach-Object { Write-Host $_.Line -ForegroundColor Red }
            throw "Godot reported script errors (see $err)"
        }
        if ($process.ExitCode -ne 0) { throw "Godot failed (exit $($process.ExitCode)). See $log and $err." }
    }
    Invoke-Godot @('--path', $gui, '--import')
    Invoke-Godot @('--path', $gui, '--export-release', $preset, (Join-Path $dist $studio))
    if (-not (Test-Path (Join-Path $dist $studio))) {
        throw ("Godot export of the GUI failed. Check that the export templates for this Godot version are installed " +
               "(in the editor: Editor > Manage Export Templates), or pass -NoGui to build only dcotemod.exe.")
    }
    # The exe contains the Godot engine (MIT): its license and third-party notices go with it.
    Invoke-Godot @('--path', $gui, '--script', 'res://tools/write_godot_license.gd', '--', (Join-Path $dist 'LICENSE-Godot.txt'))
    Write-Host "Built $(Join-Path $dist $studio)"
    if ($Platform -eq 'windows' -and -not ($FrameworkDependent -or $IsLinux -or $IsMacOS)) {
        & (Join-Path $root 'src/setup/Build-Setup.ps1') -Dist $dist
    }

    $worldDist = Join-Path $dist 'world-explorer'
    Publish-PlatformTool $worldDist $explorerTool -Explorer
    Invoke-Godot @('--path', $gui, '--export-release', $explorerPreset, (Join-Path $worldDist $explorerApp))
    if (-not (Test-Path -LiteralPath (Join-Path $worldDist $explorerApp))) {
        throw "World Explorer export failed for $explorerPreset."
    }
    foreach ($notice in Get-ChildItem -LiteralPath $dist -Filter 'LICENSE*.txt' -File) {
        Copy-Item -LiteralPath $notice.FullName -Destination $worldDist
    }
    Copy-Item -LiteralPath (Join-Path $dist 'CREDITS.md') -Destination $worldDist
    if ($Platform -eq 'windows' -and -not $FrameworkDependent) {
        $version = [regex]::Match((Get-Content (Join-Path $gui 'project.godot') -Raw), 'config/version="([^"]+)"').Groups[1].Value
        if ($version -notmatch '^\d+\.\d+\.\d+$') { throw 'Invalid World Explorer release version.' }
        $worldZip = Join-Path $dist "DCoTE_World_Explorer_${version}_Windows_Portable.zip"
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        if (Test-Path -LiteralPath $worldZip) { Remove-Item -LiteralPath $worldZip }
        [IO.Compression.ZipFile]::CreateFromDirectory($worldDist, $worldZip)
        Write-Host "Built $worldZip"
    }
    Write-Host "Built $(Join-Path $worldDist $explorerApp)"
} elseif (-not $NoGui) {
    Write-Host 'Godot 4.8 not found: skipped the GUI (pass -Godot <path to Godot_v4.8.x ... _win64.exe>).'
}

Write-Host ''
Write-Host "Built $(Join-Path $dist $tool)"
# run it only where it can run
$native = @{ windows = (-not ($IsLinux -or $IsMacOS)); linux = [bool]$IsLinux; macos = [bool]$IsMacOS }[$Platform]
if ($native) { & (Join-Path $dist $tool) version }
