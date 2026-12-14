# macOS and Linux

> Use DCoTE Mod Studio on a Mac or a Linux PC. These versions are new, and nobody has tried them with the game yet.

## Requirements

- A Mac with Apple silicon, or a 64-bit Linux PC
- GOG's release of the game, version 1.0(A)
- To play: the [DCoTE Launcher](https://github.com/coreydwillis/DCotE-Launcher/releases) for your system. It unpacks GOG's
  offline installer, and has DCoTE Recomp, the native version of the game

The Studio can read the Steam release, but **Run** can't start it, because its program is encrypted.

## Build

There is no release for macOS and Linux yet. The [Studio workflow](https://github.com/coreydwillis/DCoTE-mods/actions/workflows/studio.yml)
builds both for every change. To build on your own computer, install the .NET 9 SDK, PowerShell 7, and Godot 4.8 with its
export templates. Then run:

```sh
pwsh build.ps1 -Godot <path to the Godot program>
packaging/package.sh
```

The packages are in `dist/macos/packages` or `dist/linux/packages`.

## Install on macOS

1. Open the `.dmg` and drag **DCoTE Mod Studio** to **Applications**.
2. The app isn't notarized. Open it once, then go to **System Settings > Privacy & Security** and click **Open Anyway**.

## Install on Linux

1. Extract the `.tar.xz`.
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
