# DCoTE Mod Studio documentation

> Guides and reference for modding Call of Cthulhu: Dark Corners of the Earth with DCoTE Mod Studio and the
> `dcotemod` command-line tool.

New here? Start with [Getting started](getting-started.md). To play mods rather than make them, install the
[Dark Corners of the Earth Launcher](https://github.com/coreydwillis/DCotE-Launcher) and use its **Mods** page.

## Get started

- [Getting started](getting-started.md): install the tools, make a project and see your first change in the game.
- [macOS and Linux](macos-linux.md): install the Studio there, play from it, and what's different from Windows.
- [How mods reach the game](getting-started.md#how-mods-reach-the-game): the `mods` folder, the DCoTE Launcher, and why
  some changes need a new game.

## DCoTE Mod Studio

- [Mod Studio overview](mod-studio.md): the window, menus, projects, Explore mode and settings.
- [World Explorer](world-explorer.md): browse levels, characters, lore and assets in the separate read-only edition.
- [Levels](studio/levels.md): view levels in 3D; move, copy and remove props; add characters, sounds and collision.
- [The 3D view compared with Godot](studio/3d-view.md): Godot's 3D editor tools, which the Levels view has, and
  what comes next.
- [Models and characters](studio/models-and-characters.md): every object and character, with their textures, voice
  lines and spawns.
- [Textures, sounds, text and shaders](studio/assets.md): replace pictures and sounds, edit text, change shaders.
- [Scripts](studio/scripts.md): the script editor, its checker and its snippets.
- [Settings, difficulty and logs](studio/logic.md): game settings, difficulty values, tuning tables and crash
  reports.

## Guides

- [Your first script changes](scripting-tutorial.md): a guided path from reading a script to writing one.
- [The script language](scripting.md): the syntax of the game's scripts and how they run.
- [Making scripts safe to change](safety.md): guard scripts against killed characters and removed objects.
- [Difficulty](difficulty.md): where difficulty is decided and how to tune it.
- [Characters and spawning](characters-and-spawning.md): how levels create enemies, and how to add more.
- [Script logic and multiplayer](multiplayer-script-logic.md): what starts a level's scripts, and what of it reaches
  every player in a multiplayer session.
- [Characters from other levels](cross-level-characters.md): what it takes to use a body from one level in another, such as Jack for every player.
- [Sounds](sounds.md): find, replace and convert sounds.
- [Mod packs](mod-packs.md): share your mod, and the pack format the launcher reads.
- [Share your mod](sharing.md): GitHub and mod sites, with templates for the repository and the release pages.

## Reference

- [Command reference](commands.md): every `dcotemod` command and option.
- [Level scripts](level-scripts/README.md): every level's scripts, who runs them, what they change, and what
  multiplayer has to share, level by level.
- [Game files](game-files.md): what is in the game folder and what each part is for.
- [Sound catalog](sound-catalog/README.md): every sound file, with what is known about it.
- File formats:
  - [Script bundles (.bat)](formats/script-bundle.md)
  - [Compiled scripts (.bin)](formats/script-bin.md)
  - [Levels and objects (.naf, .xbd)](formats/levels-and-objects.md)
  - [Text tables (LNGC, LNGL)](formats/language-tables.md)
  - [Tuning tables (.iot)](formats/io-tables.md)
  - [Shaders (.vso, .pso)](formats/shaders.md)

## Project

- [Roadmap](roadmap.md): what works, what still needs checking in the game, and what comes next.
- [Known issues](known-issues.md): reported crashes, project-state problems and editor bugs.
- [Research notes](research.md): what is known about the game's data for features not built yet.
- [Development](development.md): build from source, the repository layout and the contribution rules.
- [Credits](../CREDITS.md): attribution and license notices.

## Related

- [Dark Corners of the Earth Launcher](https://github.com/coreydwillis/DCotE-Launcher): the patch and launcher that load mods
  from the `mods` folder and apply mod packs.
