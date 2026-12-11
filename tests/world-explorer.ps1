# Smoke-test the exported Windows Explorer against a game copy. It never starts the game.
param(
    [Parameter(Mandatory)] [string]$Explorer,
    [Parameter(Mandatory)] [string]$GameCopy
)
$ErrorActionPreference = 'Stop'
$game = (Resolve-Path -LiteralPath $GameCopy).Path
$exe = Join-Path $Explorer 'DCoTEWorldExplorer.exe'
$reader = Join-Path $Explorer 'dcoteexplore.exe'
$test = Join-Path ([IO.Path]::GetTempPath()) ('DCoTE-explorer-test-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Path $test | Out-Null
$oldAppData = $env:APPDATA

# The test window stays hidden, so Process.CloseMainWindow cannot locate it.
Add-Type @'
using System;
using System.Runtime.InteropServices;
using System.Text;

public static class ExplorerTestWindow
{
    private delegate bool Visitor(IntPtr window, IntPtr extra);
    [DllImport("user32.dll")] private static extern bool EnumWindows(Visitor visit, IntPtr extra);
    [DllImport("user32.dll")] private static extern uint GetWindowThreadProcessId(IntPtr window, out int process);
    [DllImport("user32.dll", CharSet = CharSet.Unicode)]
    private static extern int GetWindowText(IntPtr window, StringBuilder text, int length);
    [DllImport("user32.dll")] private static extern bool PostMessage(IntPtr window, uint code, IntPtr wparam, IntPtr lparam);

    public static bool Close(int process)
    {
        bool posted = false;
        EnumWindows((window, extra) =>
        {
            int owner;
            GetWindowThreadProcessId(window, out owner);
            if (owner != process) return true;
            var title = new StringBuilder(128);
            GetWindowText(window, title, title.Capacity);
            if (title.ToString() != "DCoTE World Explorer") return true;
            posted = PostMessage(window, 0x0010, IntPtr.Zero, IntPtr.Zero);
            return !posted;
        }, IntPtr.Zero);
        return posted;
    }
}
'@

function Expect-Rejected([string[]]$Arguments) {
    & $reader @Arguments
    if ($LASTEXITCODE -ne 2) { throw "Reader did not reject $($Arguments -join ' ')." }
}

function Hash-Game {
    Get-ChildItem -LiteralPath $game -File -Recurse -Force | Sort-Object FullName |
        ForEach-Object { $_.FullName + '|' + (Get-FileHash -LiteralPath $_.FullName).Hash }
}

try {
    $before = @(Hash-Game)
    Expect-Rejected @('install', '--game', $game)
    Expect-Rejected @('sound', 'convert')
    Expect-Rejected @('level', 'export', '01_house', '--game', $game, '--out', (Join-Path $game 'preview.glb'))

    $env:APPDATA = $test
    $profile = Join-Path $test 'DCoTE World Explorer'
    $md5 = [Security.Cryptography.MD5]::Create()
    try {
        $gameId = [BitConverter]::ToString($md5.ComputeHash([Text.Encoding]::UTF8.GetBytes($game.Replace('\', '/')))).Replace('-', '').ToLowerInvariant()
    } finally { $md5.Dispose() }
    $workspace = Join-Path $profile "explore\$gameId"
    $cache = Join-Path $profile 'shared-scripts'
    foreach ($screen in 'Levels', 'Models', 'Characters', 'Wiki', 'Textures', 'Sounds', 'Text', 'Shaders') {
        # Asset previews need the normal renderer. The headless renderer cannot render texture previews.
        $arguments = '--', ('"--game-dir={0}"' -f $game), "--section=$screen"
        $stderr = Join-Path $test "$screen.err"
        $p = Start-Process -FilePath $exe -ArgumentList $arguments -WindowStyle Hidden -PassThru -RedirectStandardError $stderr
        $settingsFile = Join-Path $profile 'settings.cfg'
        $expected = '(?m)="' + $screen + '"\s*$'
        # The first launch prepares its empty cache before opening Levels.
        $deadline = (Get-Date).AddSeconds($(if ($screen -eq 'Levels') { 90 } else { 15 }))
        do {
            Start-Sleep -Milliseconds 250
            $opened = (Test-Path -LiteralPath $settingsFile) -and
                      (Get-Content -LiteralPath $settingsFile -Raw) -match $expected
        } while (-not $opened -and -not $p.HasExited -and (Get-Date) -lt $deadline)
        if ($opened -and -not $p.HasExited) {
            # Let pending preview textures render before closing through the regular window action.
            Start-Sleep -Seconds 3
            [void][ExplorerTestWindow]::Close($p.Id)
        }
        if (-not $p.WaitForExit(20000)) {
            Stop-Process -Id $p.Id
            throw "$screen did not finish the Explorer startup check."
        }
        if ($p.ExitCode -ne 0 -or (Select-String -LiteralPath $stderr -Pattern 'SCRIPT ERROR|Parse Error' -Quiet)) {
            Get-Content -LiteralPath $stderr
            throw "World Explorer failed to open $screen (exit $($p.ExitCode))."
        }
        if (-not $opened) { throw "$screen did not become the active viewer." }
        if ($screen -eq 'Levels' -and
            (!(Test-Path -LiteralPath (Join-Path $workspace '.dcotemod/src.sha256')) -or
             !(Test-Path -LiteralPath $cache -PathType Container))) {
            throw 'Explorer opened Levels before preparing its private script cache.'
        }
        Write-Host "PASS $screen"
    }

    if (Compare-Object $before @(Hash-Game)) { throw 'Explorer changed files in the game copy.' }
    Write-Host 'PASS independent Explorer profile, all viewing screens, and byte-identical game files'
} finally {
    $env:APPDATA = $oldAppData
    $item = Get-Item -LiteralPath $test -Force
    if ($item.FullName -ne [IO.Path]::GetFullPath($test) -or
        ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { throw 'Unexpected Explorer test directory.' }
    Remove-Item -LiteralPath $item.FullName -Recurse -Force
}
