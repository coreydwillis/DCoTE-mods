# Game files

This page maps the installed game folder, using the GOG build as the example. It gives no file contents, only what
each part is for.

| Folder | Contents | Modding status |
|---|---|---|
| `Engine\` | `CoCMainWin32.exe` (the game) and the launcher. Also third-party DLLs and fixes, such as the widescreen and HD patches (`.asi` and `.ini`) | The built-in settings XML can be dumped and overridden with DCoTEHook (see below) |
| `Scripts\` | 17 script bundles (`.bat`) | **Fully moddable with `dcotemod`** |
| `Backgrounds\<LEVEL>\` | Level geometry: `NifExport.naf` / `.pc.naf`, `rooms.txt`, `PVS.txt`, `PLS.txt`, `trishapes.txt`, `textures.txt`, `banks.inf` and `Bank_*.h` | Read by `dcotemod level` (rooms and DDS textures to glTF and PNG) and the Levels screen; see [levels-and-objects.md](formats/levels-and-objects.md) |
| `Resources\Xbox\` | Per-level packed data `<LEVEL>.xbd` and `<LEVEL>.pc.xbd`, plus `common.xbd`. These hold character models, textures and animations | Objects (props and skinned meshes in their bind pose) and their DDS textures are read by `dcotemod model` and the Levels screen. Animations are not decoded yet. sucklead's xbdsplit (unlicensed) shows the archives can be taken apart and rebuilt |
| `Resources\PC\SHADERS` | 119 vertex and pixel shaders (`.vso`, `.pso`): Direct3D 9 bytecode with debug info | The exe loads them by name from `Resources\Pc\Shaders\` (`CoCChunkLoaderShaders`, with names in `common.xbd`'s `SHDR` chunk), so a recompiled shader in the mods folder should replace one. Not tried yet; see the roadmap |
| `Pc Sound\` | `SFX`, `Voice`, `Music` and `XACT`, as Ogg Vorbis | Replace files. See [sounds.md](sounds.md) |
| `Development\` | AI data per level (`.AI1`, `.AI2`, `.AI3`), arm and camera animations (`.anm`, `.exd`), videos (`.wmv`) | `.AI1` starts with `IAVN` (NAVI stored backwards): navigation data. `.AI2` is a list of named entries (mostly `none`). The exe has a nav mesh (`m_pNavMesh`, nav cells, waypoints with a nav mesh index), but no `IAVN` is in the archives, so these may be editor copies. The `.anm` keys are bit packed. Unexplored |
| `IoTables\` | 54 `.iot` tuning tables (camera, player, weapons, turrets, interface, sound) | The game's own are inside `common.xbd` and the levels' `.xbd`; 21 of these loose files are copies of them. Edited with `dcotemod table` and the Difficulty screen's Tuning Tables tab. See [io-tables.md](formats/io-tables.md) |
| `MainMenu\`, `Fonts\` | Menu art (`.tga`) and fonts | Images can be replaced |

## Levels and bundles

One script bundle can serve several sub-levels. For example, `06_refinery.bat` holds the scripts for all of
`06_REFINERY_PT1` to `PT5`. Their geometry is in separate `Backgrounds\` and `.xbd` files. Level names in
`D_LoadLevel("…")` are the upper-case sub-level names.

## `.naf` files

`NifExport.naf` appears to hold the level geometry and scene graph. The name suggests it was exported from NetImmerse
`.nif` files, and a few `.NIF` files ship under `Development\`. sucklead's MIT-licensed **nafcheck** (copied in
`third_party/sucklead/nafcheck`) is a checking tool for `.naf` files, and its source is the best reference for the
format.

## DCoTEHook and the `mods\` folder

sucklead's MIT-licensed **DCoTEHook** starts the game with a hook on its file-open calls. Before the game opens any
file, the hook checks whether the same relative path exists under a `mods\` folder in the game directory, and if so
loads that copy instead. With it:

- mods never overwrite the original files, and removing `mods\` undoes everything
- the Vortex mod manager can manage mods (sucklead's Vortex extension needs DCoTEHook)
- on first run it writes the XML settings built into the exe to `mods\Settings\`:
  - `settings.xml`
  - `LanguageRemap.xml`
  - `Weapons.xml`
  - `SoundData.xml`
  - `PoolSizes.xml`
  - `MythosRanking.xml`
  - `MusicData.xml`

  From then on the game loads them from there, so **weapon stats, sound data and pool sizes can be edited as plain
  XML**.

To set it up, follow the DCoTEHook README in `third_party/sucklead/DCoTEHook/README.md`. In short, it goes in
`mods\Engine\`, and you start the game with `mods\Engine\DCoTEHook.exe`. It is released on
[Nexus Mods](https://www.nexusmods.com/callofcthulhudarkcornersoftheearth/mods/3).

`dcotemod install` writes into `Scripts\` directly, with a backup. It does not need DCoTEHook. A future option could
install into `mods\Scripts\` instead; see [roadmap.md](roadmap.md).
