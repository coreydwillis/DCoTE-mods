# Known issues

GitHub issues hold reproduction steps, verified results and remaining checks. See the [roadmap](roadmap.md#issue-tracker-status)
for the current implementation and verification status.

## Crashes and project state

Start with failures that stop a level from loading, leave a project unusable, or make it hard to trust which
project owns an edit.

| Area | Reported behavior | Issue |
|---|---|---|
| Level and script resets | **Put Back Everything in This Level** and **Reset Scripts to the Game's** can leave a crash in place. Creating a new project worked in the reported case. | [#6](https://github.com/coreydwillis/DCoTE-mods/issues/6) |
| Project ownership | A stale ownership record could block a reset. The fix is released and awaits a check in the Home workflow. | [#49](https://github.com/coreydwillis/DCoTE-mods/issues/49) |
| Startup settings | City of Dreams was confirmed by a player to crash as a direct New Game start. Since 0.6.13, the Studio blocks that start; other starts are still being checked. | [#42](https://github.com/coreydwillis/DCoTE-mods/issues/42) |

## Levels

| Area | Reported behavior | Issue |
|---|---|---|
| Spawns that fight | A spawn that hunts the player can crash the game in a level that has no combat positions: `01_HOUSE`, `02_STREETS_ONE` and its parts, `06_REFINERY_EXPLOSION`, `06_REFINERY_PT5`, and `09_REEF`. Fixed in Mod Studio 0.7.3 and DCoTE Launcher 0.5.6. It still needs a hands-on check. | [DCotE-Launcher#161](https://github.com/coreydwillis/DCotE-Launcher/issues/161) |
| Large fights | More than 8 characters that attack one character at once can crash the game. Fixed in Mod Studio 0.7.4 and DCoTE Launcher 0.5.7. It still needs a hands-on check. | [DCotE-Recomp#26](https://github.com/coreydwillis/DCotE-Recomp/issues/26) |
| Turned spawns | Turning a level's own spawn in Mod Studio 0.7.7 wrote a line that crashes the game when the level runs it. Fixed in 0.7.8: turn the spawn again to rewrite the line. Build names any such line until then. | [#111](https://github.com/coreydwillis/DCoTE-mods/issues/111) |
| Spawn editing | Creation fields such as **Behaves like** are unavailable after placement. | [#19](https://github.com/coreydwillis/DCoTE-mods/issues/19) |
| Map shortcut | The M shortcut could select a level. The 0.6.12 release includes a fix, which still needs a hands-on check. | [#53](https://github.com/coreydwillis/DCoTE-mods/issues/53) |
| Positional sounds | Looping works, but radius can appear inverted and the `1.0` volume cap may be too low. The game's supported gain range is unverified. | [#11](https://github.com/coreydwillis/DCoTE-mods/issues/11) |

## macOS and Linux

Mod Studio and the game work on a Mac with Apple silicon and on Bazzite. A Steam Deck and other Linux distributions haven't
been tested. See [what's different from Windows](macos-linux.md#whats-different-from-windows)
and the [overview issue](https://github.com/coreydwillis/DCoTE-mods/issues/68).

## Settings and recording

| Area | Reported behavior | Issue |
|---|---|---|
| Settings sidebar | Categories could disappear from the left list until **Changed Only** was switched. A fix is released and still needs a hands-on check. | [#14](https://github.com/coreydwillis/DCoTE-mods/issues/14) |
| Bodies After Death reset | Reset Value could leave the override enabled. Since 0.6.13, it returns to Use Launcher Setting. This still needs a hands-on check. | [#55](https://github.com/coreydwillis/DCoTE-mods/issues/55) |

The body fade timing and missing options were resolved in the [0.6.12 release](https://github.com/coreydwillis/DCoTE-mods/releases/tag/v0.6.12).
See [#15](https://github.com/coreydwillis/DCoTE-mods/issues/15) for verification and [#44](https://github.com/coreydwillis/DCoTE-mods/issues/44) for the options fix.

To add a reproduction or report a new problem, see [Contributing](../CONTRIBUTING.md#report-a-bug-or-request-a-feature).
