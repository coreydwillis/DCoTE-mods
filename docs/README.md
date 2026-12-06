# DCoTE-mods documentation

- [Getting started](getting-started.md)
- [DCoTE Mod Studio (the app)](mod-studio.md)
- [Command reference](commands.md)
- [Game files](game-files.md)
- Formats
  - [Script bundles (.bat)](formats/script-bundle.md)
  - [Compiled scripts (.bin)](formats/script-bin.md)
  - [Levels and objects (.naf, .xbd)](formats/levels-and-objects.md)
  - [Text tables (LNGC, LNGL)](formats/language-tables.md)
  - [Tuning tables (.iot)](formats/io-tables.md)
  - [Shaders (.vso, .pso)](formats/shaders.md)
- [The script language](scripting.md)
- [Making scripts safe to change](safety.md)
- [Characters and spawning](characters-and-spawning.md)
- [Difficulty](difficulty.md)
- [Sounds](sounds.md)
  - [Sound catalog](sound-catalog/README.md)
- [Roadmap](roadmap.md)
- [Roadmap](roadmap.md#feature-feasibility): what works, and what is known about level editing, hit boxes, animations

## Ground rules for contributions

- **No game content.** Don't commit files from the game, decompiled game scripts, converted models or textures, or
  long extracts from them. Writing about how the game works is fine. Short identifiers are fine too: function names,
  global names, file names and numbers. Examples should be your own code.
- **Respect licenses.** Code from other projects comes in only under a license that allows it, with its notice kept.
  See [CREDITS.md](../CREDITS.md).
