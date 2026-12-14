# macOS and Linux

> Use DCoTE Mod Studio and World Explorer on a Mac or a Linux PC. These versions are new in 0.7.0.

## Requirements

- A Mac with Apple silicon, or a 64-bit Linux PC
- GOG's release of the game, version 1.0(A)
- To play: the [DCoTE Launcher](https://github.com/coreydwillis/DCotE-Launcher/releases) for your system. It unpacks GOG's
  offline installer, and has DCoTE Recomp, the native version of the game

The Studio can read the Steam release, but **Run** can't start it, because its program is encrypted.

## Install on macOS

1. Download `DCoTE_Mod_Studio_<version>_macOS.dmg` from the
   [latest release](https://github.com/coreydwillis/DCoTE-mods/releases/latest).
2. Open it and drag **DCoTE Mod Studio** to **Applications**.
3. The app isn't notarized. Open it once, then go to **System Settings > Privacy & Security** and click **Open Anyway**.

## Install on Linux

1. Download `DCoTE_Mod_Studio_<version>_Linux.tar.xz` from the
   [latest release](https://github.com/coreydwillis/DCoTE-mods/releases/latest), and extract it.
2. Start `dcote-mod-studio`, or run `./install.sh` to add it to the applications menu. `./install.sh --uninstall` removes it.

## Play

**Run** and **Run From This Level** start the game with DCoTE Recomp from the installed launcher. The first start takes
longer, because it prepares the game. If your launcher is somewhere else, set `DCOTE_RECOMP` to its `DCoTERecomp` program.

Your changes go to the `mods` folder, as on Windows. The game's own files stay unchanged. DCoTE Recomp reads that folder by
itself, so there is no game hook to install.

## What's Different from Windows

| Feature | macOS and Linux |
|---|---|
| Sounds | OGG, WAV, and AIFF work everywhere. macOS also reads MP3, AAC, and FLAC. Linux needs the `ffmpeg` package for those |
| Shaders | Compiling needs Windows. You can replace a shader with a compiled one |
| Textures | The scan doesn't read the writing in pictures |
| Logs | Shows DCoTE Recomp's log, with the script names. It writes a line that repeats only the first three times |

## Build

Install the .NET 9 SDK, PowerShell 7, and Godot 4.8 with its export templates. Then run:

```sh
pwsh build.ps1 -Godot <path to the Godot program>
packaging/package.sh
```

The packages are in `dist/macos/packages` or `dist/linux/packages`.
