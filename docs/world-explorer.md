# DCoTE World Explorer

World Explorer is a separate build for browsing a copy of Call of Cthulhu: Dark Corners of the Earth. It opens the viewer without a project list.

## Install

Download World Explorer from the [latest release](https://github.com/coreydwillis/DCoTE-mods/releases/latest):

| System | File |
|---|---|
| Windows 10 and 11 | `DCoTEWorldExplorer-<version>-windows-x64-portable.zip`. Extract it and run `DCoTEWorldExplorer.exe` |
| macOS on Apple silicon | `DCoTE_World_Explorer_<version>_macOS.dmg` |
| Linux, 64-bit | `DCoTE_World_Explorer_<version>_Linux.tar.xz` |

On a Mac or a Linux PC, the steps are the same as for Mod Studio. See [macOS and Linux](macos-linux.md).

## Browse the game

The app looks for the game on startup. If it cannot find it, choose **File > Choose Game Folder** and select the folder that contains `Engine` and `Scripts`.

- In **World > Levels**, pick a level on the left. Hold the right mouse button and use WASD to fly around.
- Use **Models** to inspect objects, and **Lore > Characters** or **Wiki** to browse the people and places in the game.
- Use **Assets** to look at textures, listen to sounds, and read text.

The app caches previews and script indexes in its own user data folder. The game and Mod Studio projects stay in place. World Explorer has no project management, mod pack authoring, game installation or launch actions.

## How it's built

It uses the same viewers as Mod Studio, with Explore mode always on. Its companion program, `dcoteexplore`, has only the
commands that the viewers need, and rejects commands that change the game. `build.ps1` makes both apps.

See [Development](development.md#releases) for the release files.
