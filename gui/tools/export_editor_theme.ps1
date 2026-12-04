# Regenerates gui/assets/themes/editor_theme.tres from the Godot editor's own theme code.
# Uses a self-contained copy of the Godot editor (scratch folder) set to 100% display scale, so the theme
# is built at scale 1 and your own editor settings are not changed.
#   .\gui\tools\export_editor_theme.ps1 -Godot "C:\...\Godot_v4.7.2-stable_mono_win64.exe"
param([Parameter(Mandatory = $true)][string]$Godot)
$ErrorActionPreference = 'Stop'
$gui = Split-Path $PSScriptRoot -Parent
$sc = Join-Path ([IO.Path]::GetTempPath()) 'dcotemod-godot-sc'
New-Item -ItemType Directory -Force (Join-Path $sc 'editor_data') | Out-Null
Copy-Item $Godot $sc -Force
$sharp = Join-Path (Split-Path $Godot -Parent) 'GodotSharp'
if (Test-Path $sharp) { Copy-Item $sharp $sc -Recurse -Force }
New-Item -ItemType File -Force (Join-Path $sc '_sc_') | Out-Null
$ver = ([regex]::Match((Split-Path $Godot -Leaf), 'v(\d+\.\d+)')).Groups[1].Value
@"
[gd_resource type="EditorSettings" format=3]

[resource]
interface/editor/appearance/display_scale = 2
"@ | Set-Content (Join-Path $sc "editor_data\editor_settings-$ver.tres") -Encoding UTF8
$env:DCOTE_EXPORT_THEME = '1'
try {
    & (Join-Path $sc (Split-Path $Godot -Leaf)) -e --path $gui --log-file (Join-Path $sc 'export.log') | Out-Null
    Select-String -Path (Join-Path $sc 'export.log') -Pattern 'editor theme'
}
finally { Remove-Item Env:DCOTE_EXPORT_THEME }
