# Credits and third-party notices

## sucklead

Almost all of the reverse engineering that this project builds on was done by **sucklead**:

- GitHub: https://github.com/sucklead
- Blog, with tools and format notes: https://dcotetools.sucklead.com/

### Code included here, under the MIT License

These repositories carry an MIT license. Their source is copied unchanged into `third_party/sucklead/`, with each
repository's own `LICENSE` file beside it. [third_party/sucklead/README.md](third_party/sucklead/README.md) records
the commit each copy was taken from.

| Repository | License | Copyright | How it is used here |
|---|---|---|---|
| [DCoTETools](https://github.com/sucklead/DCoTETools) | MIT | (c) 2017 sucklead | Compiled into `dcotemod.exe`: the unbatcher, batcher, decompiler, compiler, `banallib`, `functiontable.csv` and `FixTable.csv` |
| [DCoTEHook](https://github.com/sucklead/DCoTEHook) | MIT | (c) 2021 sucklead | Reference only; its behaviour is described in [docs/game-files.md](docs/game-files.md) |
| [nafcheck](https://github.com/sucklead/nafcheck) | MIT | (c) 2018 sucklead | Reference only, for the `.naf` animation notes |
| [game-callofcthulhudarkcornersoftheearth](https://github.com/sucklead/game-callofcthulhudarkcornersoftheearth) | MIT | (c) 2021 sucklead | Reference only; this is the Vortex extension |

Images, binaries and lock files were left out of the copies. No source file was changed. The build files under
`src/sucklead/` and the file `src/sucklead/Shared/CodePages.cs` are new; they let the copied code build on .NET 9.

The MIT License requires its copyright notice and permission notice to go with every copy. Each one is in its
repository's folder under `third_party/sucklead/`, for example
[third_party/sucklead/DCoTETools/LICENSE](third_party/sucklead/DCoTETools/LICENSE). `dcotemod.exe` contains code from
DCoTETools, so anyone who redistributes the exe must ship that LICENSE file with it. `build.ps1` copies it into `dist\`
for this reason.

### Repositories without a license: linked, not copied

sucklead also published the repositories below. None of them has a license file. Without a license, all rights stay
with the author, so nothing from them is copied into this project. Credit for what they made possible goes to
sucklead. Any similar tool here is a separate implementation, written from the format notes in `docs/`.

| Repository | What it is |
|---|---|
| [xbdsplit](https://github.com/sucklead/xbdsplit) | Takes content out of the game's `.xbd` data files and puts it back in; textures can change resolution |
| [DCoTEPatch](https://github.com/sucklead/DCoTEPatch) | A patch for the game |
| [DCoTETex](https://github.com/sucklead/DCoTETex) | Takes textures out and puts them back in, at the original resolution |
| [DCoTEIDE](https://github.com/sucklead/DCoTEIDE) | An Eclipse project for taking DCoTE content out and putting it back in |

If sucklead adds a license to any of these, it may be possible to include it here as well.

## Godot Engine

DCoTE Mod Studio is built with the [Godot Engine](https://godotengine.org) (MIT License,
Copyright (c) 2014-present Godot Engine contributors, (c) 2007-2014 Juan Linietsky, Ariel Manzur). The exported
`DCoTEModStudio.exe` contains the engine. `build.ps1` writes the engine's license and the notices for its
third-party components to `dist\LICENSE-Godot.txt`, which must be shipped with the app.

## Other projects referenced

- [COC_DCoTE_export](https://github.com/Trololp/COC_DCoTE_export) by Trololp converts levels and objects to glTF.
  It has no license, so nothing from it is included here; it is mentioned as a tool you can run yourself.

- [MinHook](https://github.com/TsudaKageyu/minhook) by Tsuda Kageyu (BSD 2-Clause). DCoTEHook uses it; it is not
  included here.
- [Vortex](https://www.nexusmods.com/site/mods/1) by Nexus Mods. It can manage the `mods\` folder that DCoTEHook
  adds to the game.
- [Roslyn](https://github.com/dotnet/roslyn) (Microsoft.CodeAnalysis, MIT). The DCoTETools compiler and decompiler
  use it, and the build fetches it from NuGet.

## The game

Call of Cthulhu: Dark Corners of the Earth was developed by Headfirst Productions and published by Bethesda Softworks
(2005-2006). Its trademarks and content belong to their owners. This project contains none of the game's files,
scripts, art or audio. Its tools work on the copy you own.
