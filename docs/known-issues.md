# Known issues

GitHub issues hold reproduction steps, verified results and remaining checks. See the [roadmap](roadmap.md#issue-tracker-status)
for the current implementation and verification status.

## Crashes and project state

Start with failures that stop a level from loading, leave a project unusable, or make it hard to trust which
project owns an edit.

| Area | Reported behavior | Issue |
|---|---|---|
| Character spawns | One added character works, but a second spawn using a different character crashes the level. | [#9](https://github.com/coreydwillis/DCoTE-mods/issues/9) |
| Character scripts | **Scripts > Its Own** crashes on level load while **Idle** works. The crash can persist after deleting the spawn. | [#8](https://github.com/coreydwillis/DCoTE-mods/issues/8) |
| Level and script resets | **Put Back Everything in This Level** and **Reset Scripts to the Game's** can leave a crash in place. Creating a new project worked in the reported case. | [#6](https://github.com/coreydwillis/DCoTE-mods/issues/6) |
| Movement settings | Some longer movement speed values crash the game. The accepted range, numeric format, and field width still need checking. | [#7](https://github.com/coreydwillis/DCoTE-mods/issues/7) |
| Startup settings | Some selected starting levels reportedly crash when starting a new game. | [#42](https://github.com/coreydwillis/DCoTE-mods/issues/42) |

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
| All Settings search | The installed build reportedly shows no useful results when typing into the global search. | [#39](https://github.com/coreydwillis/DCoTE-mods/issues/39) |
| Bodies After Death control | The settings pane reportedly opens without the body policy choices. | [#44](https://github.com/coreydwillis/DCoTE-mods/issues/44) |
| Reset Group prompt | The Settings confirmation can be too wide. | [#43](https://github.com/coreydwillis/DCoTE-mods/issues/43) |
| Settings saves | A save can be slow, with little feedback until another action reports that Studio is busy. | [#16](https://github.com/coreydwillis/DCoTE-mods/issues/16) |

To add a reproduction or report a new problem, see [Contributing](../CONTRIBUTING.md#report-a-bug-or-request-a-feature).
