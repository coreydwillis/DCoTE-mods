# {{MOD_NAME}}

{{ONE_SENTENCE_SUMMARY}}

A mod for *Call of Cthulhu: Dark Corners of the Earth*, made with
[DCoTE Mod Studio](https://github.com/coreydwillis/DCoTE-mods).

![Screenshot]({{SCREENSHOT_PATH, for example docs/screenshot.png}})

## What it changes

{{A few sentences on what the mod does and why. Then list the main changes:}}

- {{Change one}}
- {{Change two}}
- {{Change three}}

{{Keep one of these two lines:}}
This mod takes effect when you start a new game.
This mod works with an existing save.

## Requirements

- *Call of Cthulhu: Dark Corners of the Earth* for PC on Windows (GOG, Steam or retail), or on macOS or Linux (GOG).
- The [Dark Corners of the Earth Launcher](https://github.com/coreydwillis/DCotE-Launcher) {{MINIMUM_PATCH_VERSION}} or newer. Its
  launcher applies mod packs when you play.

## Install

1. Install the DCoTE Launcher if you have not already.
2. Download `{{MOD_ID}}-<version>.zip` from the [latest release]({{REPO_URL}}/releases/latest). Keep it zipped.
3. Open the DCoTE Launcher, go to the **Mods** page and select **Import...**, then choose the zip.
   If you don't see **Mods**, turn off **KISS** at the top right.
4. Tick **{{MOD_NAME}}** in the list and select **Play**.

To update, import the new zip the same way. It replaces the old version and starts unticked, so tick it again. To
uninstall, untick the mod, or open **Mods folder** and delete its folder.

## Compatibility

{{Say which other mods it conflicts with, if any. Packs lower in the launcher's list win when two change the same
thing.}}

## AI usage

{{Keep one of these two lines. Give the same answer you gave in the Studio.}}
No generative AI was used to make this mod's art, sounds, voices or writing.
Generative AI was used for {{WHAT_IT_WAS_USED_FOR}}.

## Report a problem

Open an [issue]({{REPO_URL}}/issues) and include the mod's version, the DCoTE Launcher version, and what happened. For a
crash, add the report from the DCoTE Mod Studio **Logs** screen or the game's log.

## For modders

This repository holds the DCoTE Mod Studio project's own files: `project.dcotemod`, the exported pack in `pack/`, and
source art and audio in `assets/`. Files made from the game, such as decompiled scripts, are left out on purpose. Your
copy of the game provides them.

To work on the mod, clone the repository, open the folder in DCoTE Mod Studio with **File > Open Project**, and select
**Extract Scripts** on the Home screen to rebuild the game files from your copy. The mod's own edits are in
`pack/modpack.json`; see the [mod pack format](https://github.com/coreydwillis/DCoTE-mods/blob/main/docs/mod-packs.md).
Pull requests are welcome.

## Credits

- {{People, tools and assets this mod uses, with their licenses}}
- Made with [DCoTE Mod Studio](https://github.com/coreydwillis/DCoTE-mods).

## License

{{Your license, for example: The scripts in this mod are under the MIT License and its art and audio under CC BY 4.0.
See LICENSE.}} This license covers only the work in this repository. *Call of Cthulhu: Dark Corners of the Earth* and
its content belong to their owners and are not included.
