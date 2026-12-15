# Contributing to DCoTE Mod Studio

> Issues and pull requests are welcome. Every change to `main` goes through a pull request that the maintainer
> reviews and approves.

## Report a bug or request a feature

Check the [known issues](docs/known-issues.md) and search the [Studio issue tracker](https://github.com/coreydwillis/DCoTE-mods/issues). Add reproduction details to an existing issue, or [open a new issue](https://github.com/coreydwillis/DCoTE-mods/issues/new/choose) and pick a template.

Use Studio issues for creating or previewing mods and for `dcotemod`. Use the [launcher issue tracker](https://github.com/coreydwillis/DCotE-Launcher/issues) for launcher setup, game fixes, or applying existing packs from the launcher's **Mods** page.

For a bug, include:

- the `dcotemod` version (`dcotemod version`, or **Help > About** in the Studio);
- your system (Windows, macOS or Linux) and your copy of the game (GOG, Steam or retail);
- the level or asset involved, the steps that lead to the problem, and what you expected;
- the **Output** panel text or the command's output. For a game crash, the report from the Studio's **Logs** screen
  (**Copy**).

## Submit a pull request

1. Fork the repository and create a branch from `main`.
2. Make your change. Keep each pull request to one topic.
3. Build and check it:

   ```powershell
   .\build.ps1
   dist\dcotemod.exe verify --game "<your game folder>"
   ```

4. Update the documentation in `docs\` when you change what a command or screen does.
5. Open the pull request and fill in the template. Link the issue that it addresses.

The maintainer reviews every pull request. A pull request is merged after it is approved and its review
conversations are resolved.

## Rules for everything in this repository

> [!IMPORTANT]
> **No game content.** Don't commit files from the game, decompiled game scripts, converted models, textures or
> sounds, or long extracts from any of them. Writing about how the game works is fine, and so are short identifiers
> such as function names, global names, file names and numbers. Examples should be your own code.

- **Fix every system.** Check whether a fix also applies to Windows, macOS and Linux, and to the
  [launcher](https://github.com/coreydwillis/DCotE-Launcher) when it shares the code. If a fix is for one system only,
  say why in the pull request.
- **Respect licenses.** Code from other projects comes in only under a license that allows it, with its notice kept
  and credited in [CREDITS.md](CREDITS.md). Projects without a license are linked and credited, not copied.
- **Write clear documentation.** Short sentences, sentence-case headings, bold for buttons and menus. No em or en
  dashes.

## Related

- [Development](docs/development.md): build from source and the repository layout.
- [Roadmap](docs/roadmap.md): what to work on next.
- [License](LICENSE): contributions are accepted under the MIT License.
