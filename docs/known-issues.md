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
| Spawn editing | Creation fields such as **Behaves like** are unavailable after placement. | [#19](https://github.com/coreydwillis/DCoTE-mods/issues/19) |
| Map shortcut | The M shortcut could select a level. The 0.6.12 release includes a fix, which still needs a hands-on check. | [#53](https://github.com/coreydwillis/DCoTE-mods/issues/53) |
| Positional sounds | Looping works, but radius can appear inverted and the `1.0` volume cap may be too low. The game's supported gain range is unverified. | [#11](https://github.com/coreydwillis/DCoTE-mods/issues/11) |

## macOS and Linux

Nobody has reported on these versions with the game yet. See [what's different from Windows](macos-linux.md#whats-different-from-windows)
and the [overview issue](https://github.com/coreydwillis/DCoTE-mods/issues/68).

## Settings and recording

| Area | Reported behavior | Issue |
|---|---|---|
| Settings sidebar | Categories could disappear from the left list until **Changed Only** was switched. A fix is released and still needs a hands-on check. | [#14](https://github.com/coreydwillis/DCoTE-mods/issues/14) |
| Bodies After Death reset | Reset Value could leave the override enabled. Since 0.6.13, it returns to Use Launcher Setting. This still needs a hands-on check. | [#55](https://github.com/coreydwillis/DCoTE-mods/issues/55) |

The body fade timing and missing options were resolved in the [0.6.12 release](https://github.com/coreydwillis/DCoTE-mods/releases/tag/v0.6.12).
See [#15](https://github.com/coreydwillis/DCoTE-mods/issues/15) for verification and [#44](https://github.com/coreydwillis/DCoTE-mods/issues/44) for the options fix.

To add a reproduction or report a new problem, see [Contributing](../CONTRIBUTING.md#report-a-bug-or-request-a-feature).
