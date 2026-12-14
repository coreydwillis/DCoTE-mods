# Settings, difficulty and logs

> The Logic screens change how the game plays and help you find out why it crashed.

## Settings

**Logic > Settings** brings together **Game Settings**, **Difficulty**, and **Tuning Tables**. In Game Settings,
use the groups on the left to find player movement, combat, interface, display, startup and other game options.
Use **All Settings** above the tabs to find values across Game Settings, Difficulty and Tuning Tables.
Choose a result to open its tab. Each tab also has a local filter. In Game Settings, the local filter
narrows the values while keeping the categories visible. **Changed Only** shows groups with project overrides.
Use the category selector beside the local filter to change which settings appear in the sidebar.
Drag the edge of a column header to resize it in any Settings tab. Double-click the divider to return the
column to its automatic width.

| Category | What it contains |
|---|---|
| **Game Settings** | Player movement, health and stealth, weapons, pickups, AI behavior, subtitles, startup levels, and body behavior. |
| **Graphics Settings** | The game's window and fullscreen defaults, anti-aliasing, tracers, impact culling, and blood effects. |
| **Engine Settings** | Read-only memory budgets, object pool capacities, asset loading, language mappings, and physics categories. Memory budgets reserve space for engine work. Pools limit how many instances of a resource, such as animation players, the engine can have allocated. |
| **Developer Settings** | Read-only test-script definitions, debug draws and culling switches, profiling, logging, and free-camera settings. These are primarily for inspecting the game and may depend on the game build. |

Engine Settings and Developer Settings contain the values previously shown by **Reference**. Existing project overrides
still load and export using their original XML paths.

1. Find a value. **Game Value** shows the original.
2. Edit it in the **Value** column.
3. **Run** (or **Install into Game**) to try it, or export a mod pack to share it.

Changes are kept in the project's `settings.json`. **Run** and **Install** write them to `mods\Settings\<name>.xml`,
which the game hook reads in place of the XML inside the exe (`dcotemod xml apply`). A [mod pack](../mod-packs.md)
carries them to other players.

Verified on/off fields such as **God Mode** save as `0` or `1`. In **Startup**, level menus show the level's display
name and save its internal ID. Studio rejects unknown IDs, hidden debug maps, and the loading placeholder for **Game Start Level**.
City of Dreams can crash when started directly, so Studio leaves it out of the **Game Start Level** picker.
Later levels may rely on earlier story state. Confirm a changed starting level with **New Game**, and use **Reset Value** to return to the default.
**Home > Reset Settings** clears the project's game-setting overrides and generated
body watchers. Studio refreshes applied settings and removes stale bundles for the levels whose watchers were removed.
Build and run again to apply the original body behavior and reinstall any remaining edits to those bundles.
Other script edits and Studio preferences are preserved.

The four basic player movement speeds accept 0.1 to 999.9 with up to one decimal place for new edits. This limits the
entry format while the game's safe movement range is being investigated.

### Bodies After Death

Select **Bodies After Death** in Game Settings to change the body fade behavior:

| Choice | Bodies |
|---|---|
| **Use Launcher Setting** | Follow the launcher’s Game page, which defaults to **Stay 5 Minutes** |
| **Game Original** | Override the launcher and fade out as the game does |
| **Stay 1 Minute**, **Stay 5 Minutes**, **Stay 15 Minutes** | Stay where they fall, then fade out |
| **Never Fade** | Stay until the level unloads |

The updated GOG game hook holds combat deaths and explicit scripted death fades before starting the ordinary
fade. It delays automatic combat cleanup and deactivation paired with a scripted death fade until the fade
finishes. **Never Fade** disables that timer and defers the matching cleanup until the level unloads.
Separate story commands that directly hide or remove an actor still apply.

An explicit choice overrides the launcher. Resetting the group returns it to **Use Launcher Setting**.
**Build** removes watchers from older projects, and **Install** or **Run**
applies the policy for the game hook. Start a **New Game** to test it. Exported mod packs carry the policy as a
settings file and require the updated GOG hook. A fade delay is tracked during the current level session.

> [!NOTE]
> The game reads its settings when it starts: quit and start it again after a change. Some values, such as the
> developer debug switches, may do nothing in the released game.

## Difficulty

Open **Difficulty** or **Tuning Tables** under **Logic > Settings**.

### Difficulty Values

![The Difficulty Values tab with the Default preset](../images/difficulty.png)

The values in the scripts that decide how hard the game is: the player's damage on each difficulty, the steps
each difficulty adds to enemies, each enemy class's health, aim, dodging and courage, and the AI's senses. The FBI
agents and the Urania's sailors, who fight on your side, and the cultists and police of the 1915 raid have groups of
their own; the difficulty steps leave them alone. Select a value to see in the Inspector whether the difficulty
changes it.

1. Pick a **Preset** and select **Apply**, or edit values one by one. **Game Value** shows the original.
2. **Build** and **Install**, or export a mod pack.

| Preset | What it does |
|---|---|
| Default | The game's own values |
| Story | Half the damage to the player; enemies have 25% less health and aim worse (allies are left alone) |
| Mythos+ | Twice the damage on Mythos, and twice the difficulty steps |
| Glass Cannon | Three times the damage to the player, half the enemy health |
| Sharp Senses | Enemies see and hear further, search longer and alert more friends |

See [Difficulty](../difficulty.md) for what the values mean.

### Tuning Tables

The curves the game reads numbers through: fall damage, recoil, aiming, arm sway, gamma and camera shakes.

1. Pick a table to see the game's curve and yours on a graph. Hover for the value at a point.
2. Set **Scale** and **Add**, or type **Points** (`input:output`). Click the graph to add a point.
3. Select **Apply**. **Reset** puts the game's table back.

The change is written to the `mods` folder at once, and mod packs carry it. Not yet checked in the game. See
[Tuning tables](../formats/io-tables.md).

## Logs

**Logic > Logs** reads the game's log live while it runs.

**Before you begin.** On Windows, the DCoTE Launcher writes the log to `Engine\scripts\CoCHD.log` when `[Debug] Log=1` is set in
`CoCHD.ini`. Select **Turn On Logging** to set it. On macOS and Linux, the log is always on.

| View | What it shows |
|---|---|
| **Everything** | The whole log |
| **Script Trace** | The scripts as they start |
| **Mod Files** | The files the game read from the `mods` folder |
| **DCoTE Launcher** | The launcher's own lines |
| **Crash Report** | What went wrong, when the game crashed |

**Crash reports.** After a crash, a report sits at the top: the exception and where it happened (the game, the launcher's
hook, the graphics driver or the sound library), the scripts that ran last with the ones your project changed
marked, the files read from the `mods` folder last, and where to look first. **Copy** puts it on the clipboard for a
bug report.

- The Studio keeps a copy of each run (the last 30). Only the open project's runs are listed; **All Runs** shows the
  rest.
- **Windows Reports** (on Windows) lists the crashes Windows recorded for the game, for a crash the log missed.
- Double-click a line that names a script to open it.

## Related

- [Difficulty](../difficulty.md)
- [Mod packs](../mod-packs.md#settings)
- [`dcotemod xml`, `tune` and `table`](../commands.md#settings-xmls)
