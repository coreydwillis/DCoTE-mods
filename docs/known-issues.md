# Known issues

These reports are open and still need reproduction on a recorded Studio version and game build. The GitHub issues
hold the steps, expected behavior and checks for a fix. See the [roadmap](roadmap.md) for planned work.

## Crashes and project state

Start with failures that stop a level from loading, leave a project unusable, or make it hard to trust which
project owns an edit.

| Area | Reported behavior | Issue |
|---|---|---|
| Character spawns | One added character works, but a second spawn using a different character crashes the level. | [#9](https://github.com/coreydwillis/DCoTE-mods/issues/9) |
| Character scripts | **Scripts > Its Own** crashes on level load while **Idle** works. The crash can persist after deleting the spawn. | [#8](https://github.com/coreydwillis/DCoTE-mods/issues/8) |
| Level and script resets | **Put Back Everything in This Level** and **Reset Scripts to the Game's** can leave a crash in place. Creating a new project worked in the reported case. | [#6](https://github.com/coreydwillis/DCoTE-mods/issues/6) |
| Movement settings | Some longer movement speed values crash the game. The accepted range, numeric format, and field width still need checking. | [#7](https://github.com/coreydwillis/DCoTE-mods/issues/7) |
| Project texture previews | The moon replacement from `01_HOUSE.pc.xbd` can appear in a new project's preview even though the game uses the original. | [#13](https://github.com/coreydwillis/DCoTE-mods/issues/13) |

## Levels

| Area | Reported behavior | Issue |
|---|---|---|
| Added objects | New props can be invisible when placed and unselectable after deselection, even though they still render in game. | [#10](https://github.com/coreydwillis/DCoTE-mods/issues/10) |
| Spawn editing | Creation fields such as **Behaves like** are unavailable after placement. | [#19](https://github.com/coreydwillis/DCoTE-mods/issues/19) |
| Spawn behavior | Toggling **Hunts the player** can move the spawn. | [#12](https://github.com/coreydwillis/DCoTE-mods/issues/12) |
| Positional sounds | Looping works, but radius can appear inverted and the `1.0` volume cap may be too low. The game's supported gain range is unverified. | [#11](https://github.com/coreydwillis/DCoTE-mods/issues/11) |

## Settings and recording

| Area | Reported behavior | Issue |
|---|---|---|
| Bodies After Death | First-level police bodies fade immediately with a timed fade or **Never fade** selected. | [#15](https://github.com/coreydwillis/DCoTE-mods/issues/15) |
| Settings filters | The unfiltered list sometimes omits entries until **Changed only** is turned on and off. | [#14](https://github.com/coreydwillis/DCoTE-mods/issues/14) |
| Settings saves | A save can be slow, with little feedback until another action reports that Studio is busy. | [#16](https://github.com/coreydwillis/DCoTE-mods/issues/16) |
| Text and audio | Recording from an already edited script in **Text** can prompt for the same script update again. | [#17](https://github.com/coreydwillis/DCoTE-mods/issues/17) |

To add a reproduction or report a new problem, see [Contributing](../CONTRIBUTING.md#report-a-bug-or-request-a-feature).
