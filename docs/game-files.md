# Game files

> A map of the installed game folder: what each part is for and which tools read or change it.

The examples are from the GOG build. This page describes the files; it reproduces none of their contents.

| Folder | Contents | Tools |
|---|---|---|
| `Engine\` | `CoCMainWin32.exe` (the game), the launcher, DLLs and patches (`.asi`, `.ini`) | The 25 settings XMLs inside the exe: `dcotemod xml`, the Settings screen |
| `Scripts\` | 17 script bundles (`.bat`) | Fully moddable: `dcotemod extract`, `build`, `install`. See [Script bundles](formats/script-bundle.md) |
| `Backgrounds\<LEVEL>\` | Level geometry (`NifExport.naf`, `.pc.naf`) and room data (`rooms.txt`, `PVS.txt`, `PLS.txt`, `banks.inf`) | `dcotemod level`, the Levels screen. See [Levels and objects](formats/levels-and-objects.md) |
| `Resources\Xbox\` | Per-level archives (`<LEVEL>.xbd`, `<LEVEL>.pc.xbd`) and `common.xbd`: props, characters, textures, text, collision, named objects | `dcotemod model`, `level`, `texture`, `text`, `table`. Animations are not decoded yet |
| `Resources\PC\SHADERS\` | 119 vertex and pixel shaders (`.vso`, `.pso`) | `dcotemod shader`, the Shaders screen. See [Shaders](formats/shaders.md) |
| `Pc Sound\` | `SFX`, `Voice`, `Music` and `XACT`, as Ogg Vorbis | `dcotemod sound`, the Sounds screen. See [Sounds](sounds.md) |
| `IoTables\` | 54 loose tuning tables (`.iot`); 21 are copies of tables in `common.xbd` | `dcotemod table`. See [Tuning tables](formats/io-tables.md) |
| `Development\` | AI data (`.AI1`, `.AI2`, `.AI3`), arm and camera animations (`.anm`), videos | Not read yet. See [Research notes](research.md#ai-navigation) |
| `MainMenu\`, `Fonts\` | Menu art (`.tga`) and fonts | The main menu picture the game shows is a texture in `common.pc.xbd`; fonts are view only |
| `mods\` | Created by the tools: files the game reads instead of its own | See [How mods reach the game](getting-started.md#how-mods-reach-the-game) |

## Levels and bundles

One script bundle can serve several sub-levels: `06_refinery.bat` holds the scripts for `06_REFINERY_PT1` to `PT5`,
whose geometry is in separate `Backgrounds\` and `.xbd` files. `D_LoadLevel("...")` takes the upper-case sub-level
name.

## The mods folder and DCoTEHook

The Complete Launcher's `CoCHD.asi` and sucklead's MIT-licensed
[DCoTEHook](https://github.com/sucklead/DCoTEHook) both hook the game's file opening: when the same relative path
exists under `<game>\mods`, the game loads that copy instead. Mods never overwrite the original files, and removing
`mods` undoes them. The Vortex mod manager installs into the same folder (sucklead's Vortex extension needs
DCoTEHook).

On its first run, DCoTEHook also writes the settings XMLs from the exe to `mods\Settings\` (such as `settings.xml`,
`Weapons.xml`, `SoundData.xml` and `MusicData.xml`), and the game loads them from there. DCoTEHook is released on
[Nexus Mods](https://www.nexusmods.com/callofcthulhudarkcornersoftheearth/mods/3); its README is in
`third_party/sucklead/DCoTEHook/README.md`.

## Related

- [Getting started](getting-started.md)
- [File formats](README.md#reference)
- [Research notes](research.md)
