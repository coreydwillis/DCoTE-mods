# Levels

> View any level in 3D, lit as in the game, and change it: move, copy and remove props, add characters and sounds,
> and edit collision.

Open **World > Levels** and pick a level. It is converted on first use (about ten seconds) and cached in the project.

> [!IMPORTANT]
> Moved, copied, removed and added things show only in a **new game**. A saved game keeps where the level's props
> were.

![A level in 3D, with the room list, the map and the Inspector](../images/levels.png)

## Test a level in game

Select a level and click **Run from This Level**. When the game opens, choose
**New Game** to start at that level. The action uses your project's current changes and requires the
DCoTE Launcher. The temporary start level is restored when the game closes or fails to launch.
Regular **Run** uses the project's saved **StartupLoading > GameStartLevel**.

### Play from Here

Look at the place you want to test, then click **Play from Here**. The Studio builds and installs your changes,
then starts the level as **Run from This Level** does. Choose **New Game**. One second after the level starts, the
player is moved to the floor under the middle of the view, facing the way the view looks.

A short script does this (dcote/playfromhere.hfs in the level's folder). Its marker shows where the player will
start. The Studio takes it out when the game closes and installs your scripts again without it.

> [!NOTE]
> A level that opens with a scene may move the player again when the scene ends. Check where you are once it has played.

**Props > Put Back Everything in This Level** removes Studio-added scripts and restores props, room parts,
and moved script markers. It clears the affected built, installed and set-aside script bundles. Rebuild to
apply any remaining manual script edits. Separate collision and use-point edits, project Game Settings, and
other levels remain in place. Start a New Game to check the reset.

## Move around

| Action | Control |
|---|---|
| Fly | Hold the right mouse button, then W A S D to move and Q E to go down and up |
| Orbit | Middle mouse button |
| Pan | Shift + middle mouse button |
| Zoom | Mouse wheel |
| Frame the selection | F |
| Keep a view (bookmark) | Ctrl+1 to Ctrl+9 |
| Return to a bookmark | 1 to 9 |
| Perspective or orthographic | Numpad 5, or **View > Orthographic** |
| Back to the normal view | **View > Normal View (Perspective)**, or the button at the top of the view |
| Top, front and side views | Numpad 7, 1 and 3 (with Ctrl, from the other side), or the **View** menu |
| Measure | Shift+M, or **View > Measure**: click two places on the level to see how far apart they are, in metres and the game's centimetres, across and up. Esc stops |

Each level opens where you last looked from.

**Controls**, on the toolbar, shows or hides this help in the corner of the view. It is one setting for every 3D
view: Levels, Models and Characters.

**The tree** lists the rooms and the objects with their items. Tick a row to show or hide it; select it and choose
**Isolate** to see it alone; tick **Moved** to list only what you changed.

**The View menu** has four parts. **Level** turns textures, baked lighting, lightmaps, rooms, objects, untextured
surfaces, animated objects and collision on or off. **Script Items** shows or hides everything the scripts place, and
**Script Item Types** picks each kind (spawns, walk-to points, sounds and the others) and the walk-to paths, kept
between runs. **Display** holds wireframe, overdraw, the FPS counter and **Quality**. **Camera** holds **Normal View
(Perspective)**, **Frame Selection**, the orthographic and axis views, bookmarks and the map. While the view is
orthographic, a **Back to Normal View** button sits at its top. **Quality** (Full, Balanced, Fast, Fastest) and the **FPS Counter** help on slower PCs. The
FPS counter also shows how many objects, triangles and draw calls the last frame drew. **Overdraw** draws every
surface see-through and added up: bright areas are drawn many times over. An axis view is orthographic until you
orbit away, as in Godot. See [The 3D View Compared with Godot](3d-view.md) for what is still missing.
**View > Script Item Types > Walk-to Paths** draws dotted orange lines between the points a character walks to in one script, in
script order, with an arrow at each end, so you can see the way they go.

**The map** shows the level from above. Press **M** or click **Map** to show or hide it. Click an item to select it, double-click to go there, use the wheel to zoom
and drag to pan. Drag its inner corner or edges to resize it. **View > Map** has corner and size presets.

Props carry the game's names where the level has them (doors, pickups, save points, physics props), and an unnamed
object says what it holds. A named prop's Inspector has **Find NAME in Scripts**.

## Move, turn and scale props

1. Select a prop in the view, on the map or in the tree. Ctrl+click or Shift+click selects several. With the select
   tool (**Q**), drag a box on empty space to select the props, items and room parts inside it. Hold Shift or Ctrl to
   add them to what is selected. Script markers are picked one at a time. Press Escape to drop the box.
2. Choose a tool: **Q** select, **W** move, **E** turn, **R** scale.
3. Drag a handle: an arrow moves along an axis, the yellow square slides over the floor, the ring turns, a cube
   scales. Hold Ctrl, or turn on **Snap**, for steps of 10 cm, 15 degrees and 0.1.

You can also type exact values in the bar under the view or in the Inspector: the move along X, Y and Z (up) in
metres, the turn, tilt and roll in degrees, and the scale.

| Command | What it does |
|---|---|
| **Undo** (Ctrl+Z), **Redo** (Ctrl+Shift+Z) | Each drag or typed value is one step |
| **Put Back** | Returns the selected props to where the game has them |
| **Props > Put Back Everything in This Level...** | Returns everything in the level. **Put Back All Props and Parts...** and **Put Back All Script Markers...** return only those |
| **Duplicate** (Ctrl+D) | Copies the selected object, item or room part (a wall, rock or barrier) 1 m along X. Find copies in green under **Objects → Placed Copies**. A whole room can't be copied |
| **Remove** (Delete) | Takes the selection out of the level, with its collision. Removed things are listed in red; **Bring Back** returns them |
| **Props > Drop Selected to the Floor** | Moves the selection straight down, or up when it is sunk in, until its lowest point rests on what is under it (up to 30 m below). One undo step |
| **Props > Check for Problems...** | Lists what is likely to break the level before you build. Pick a row to see what to do. Double-click it, or press **Go to It**, to select the spawn or open the script line. See [Check for Problems](#check-for-problems) |
| **Add > Object from This Level Here...** | Copies an object or item to where the view is looking. If its model preview is unavailable, select or move the blue placement box |

Rooms come apart too: a room lists its parts (a fence, a rock), and an item that draws several things lists its
pieces. Both move like props.

Each change is saved at once into the edited copy of the level in the `mods` folder. Moved things show amber, copies
green and removed things red. A copy has no collision of its own.

> [!TIP]
> When the level's scripts name something you remove (a door they open, an item they give), the Studio lists those
> lines and offers to turn off the ones that only act on it. See
> [Removing an object from a level](../safety.md#removing-an-object-from-a-level).

## Check for Problems

**Props > Check for Problems...** looks over the open level and its scripts and lists:

- Spawns made with **Add** whose point is more than 50 cm above the floor, or has nothing under it. The game crashes when such a character moves.
- Things made with **Add** that nothing starts, or whose starting line is turned off. They never happen in the game.
- Lines the Studio wrote that start a script that is missing.
- Script lines that name something you removed from the level.
- Points of the game's scripts that you moved more than 10 m, when a scripted walk, a distance trigger or another
  script uses them. **Put Back** in the Inspector returns one to where the game has it.
- Things made with **Add** that an older version of the Studio wrote differently, before a fix. Select one and
  click **Write Again** to write it as this version does, with the same settings and place. Changes you made by
  hand to its scripts are lost. Opening a level says in **Output** when it has any.

Each row says what to do. Press **Check Again** after a fix.

## Add to a level

The **Add** menu puts something where you are looking and writes the scripts for it in the project.

| Item | What it adds |
|---|---|
| **Character Spawn Here...** | A character. See [Character spawns](#character-spawns) |
| **Positional Sound Here...** | A sound played at this point, with its range and volume. **Choose a Sound** lists only the sounds this level can play: the ones in its own sound bank and the common bank. A sound from another level's bank is silent, so it is dimmed under **All Sounds**, and its marker says so. Click a sound to see its length, note and scripts under the list, double-click it or press **Play** to hear it, and press **Choose This Sound** to take it. **Loop** plays it over and over; the Inspector shows the line that stops it under **Stop With** |
| **Player Teleport Here...**, **Player Looks Here...** | Moves the player here, or turns the view to this point |
| **Walk-to Point Here...** | A character walks or runs to this point |
| **Named Point Here...**, **Glance Point Here...** | A point stored for other scripts, or one that draws the player's eye |
| **Event Here...** | A common event (lower sanity, hurt the player, give an item, lock a door, shake the camera, and the others of [Snippets](scripts.md#snippets)). With **Player within** set, it happens when the player comes that close to the point; at 0 it happens when **Happens** starts it. Change the **Script line** to set the numbers or names |
| **Use Point Here** | A spot the player can use, running one of the level's use scripts or a new one (experimental) |
| **Collision Box Here** (Cylinder, Ramp, Panel) | A collision shape. See [Collision](#collision) |
| **Object from This Level Here...** | A copy of any object or item of the level |

Each addition runs **when the level starts** or **when a script you pick runs**, after an optional delay. A level in
parts (`02_STREETS_ONE_PT1` to `_PT3`) runs the same main script for every part, so an addition only happens in the
part it was added to. Many main scripts end each of their states early with `Exit()`; the line that starts an addition
goes before each `Exit()` that comes after the loading screen closes, as well as at the end, so it runs on a first
visit too. Select its
marker to change its settings under **Added by You** in the Inspector. **Duplicate** makes another, **Remove** takes it
out with its scripts, and **Props > Remove All Added...** removes everything you added. Added scripts are built into
the level's bundle and go into mod packs.

### Character spawns

| Field | What it does |
|---|---|
| **Character** | The bodies this level's archive holds. Type in the filter to narrow the list by name or class. **Other Levels** adds the characters only other levels have, dimmed. Pick one and OK copies its body into this level's `mods` copies first, with the animations of a character here that has its skeleton ([Copying a body](../cross-level-characters.md#copying-a-body)), then adds the spawn |
| **Behaves like** | One of the level's characters to take the name text, stats and weapons from. Choosing a character sets it to the level's own character made with that body, such as Rebecca for Rebecca Lawrence |
| **Scripts** | **Idle** (the default) gives a character the selected setup without running its original behaviour scripts. **Its Own** can copy a numbered character such as Police1 when Studio confirms the model and variant match and finds where the level creates and activates that character. Copied scripts can still depend on the level's story, so test the spawn in a New Game |
| **Weapon** | Given with `AddWeapon` and `SelectWeapon` |
| **Faces** | Which way it looks when it appears. **Game's Default** writes no line. **Toward the Camera** turns it to look at where the view is. **An Angle** takes degrees: 0 is the level's +Y (the green axis) and 90 is +X (the red axis). Studio writes a `PointAtLocation` line toward a point 1 m ahead |
| **Changes** | **Hunts the Player**: the character goes after the player on sight and keeps chasing and attacking. **Can't Be Hurt**: the player's attacks don't land on it |

A spawn always gets a name no script of the game's uses (Visitor, Visitor2), so the level's scripts for the
character it copies, which find theirs by name, never reach it.

Select a spawn to change its settings in the Inspector: **Behaves like**, **Scripts**, **Weapon**, both checkboxes,
**Faces (degrees)** and a **Face the Camera** button. Each change writes its scripts again where it stands. Only
**Character** can't change: add another spawn for another body. Leave **Faces (degrees)** empty for the game's default. When you drag the spawn, the point it faces moves
with it, so it keeps facing the same way.

To turn a spawn in the view, select it and pick the **Turn** tool (E). Drag the green ring: the arrow turns with
the mouse, and the view shows the angle. Let go to write it. Hold Ctrl to turn in steps (the **Turn** step in
Editor Settings). With any tool, **[** turns the selected spawn left and **]** turns it right by that step. Hold
Shift for 1 degree. Ctrl+Z undoes a turn.

This works for the level's own spawns too. Studio changes the script line that turns the character so it faces the
new way, or writes one after the line that puts the character there, marked `// turned in Levels`. The point it
looks toward goes in a variable of its own on that line (`ptDcoteFace1`), because the game crashes on a point passed
straight into the call. The line is `PointAtLocation(c, ptDcoteFace1, 0.5F, 2)`, the four values the game's own
scripts give it: the character (`Me` in its own script), the point, a time and a mode that turns it at once. Mod
Studio 0.7.7 and 0.7.8 wrote one or two values, for spawns from **Add** too, which the game crashes on. Build now stops on those
lines: turn such a spawn again to rewrite its line. The player turns
only where a line of the script already turns them. A spawn put there inside a condition with no braces, such as
`if (n == 2)` on the line above, can't be turned here, because a new line after it would run every time: open its
script to turn it there. A full copy of a numbered character (Police7) keeps the facing of the one it copies.

A spawn goes on the floor under the middle of the view, never in the air or on a wall: a character that starts
where the game's AI can't walk crashes the game as soon as it moves. Every spawn also gets the name id
(`ResourceID`) of a character of the level, the one it behaves like or one with the same body, even with
**Behaves like** set to nobody. Spawns made with version 0.4.4 before this change have none: select each one and
change any setting to write it again.

### Change the Game's Characters

Select a red **Characters placed** marker to see **Character Changes** in the Inspector, with **Hunts the Player**
and **Can't Be Hurt** for each character placed there. Ticking one adds a small script that waits for the character
and changes it; clearing both takes the script out. A character the level's own scripts take over later, in a cutscene
for example, may go back to what those scripts tell it to do.

## Collision

**View > Collision** draws the level's collision as green lines. Where there are none, nothing stops the player.

| Command | What it does |
|---|---|
| **Collision > Save Collision as OBJ...** | Writes the triangles as an OBJ in metres, Z up (in Blender, set Up Axis to Z and Forward Axis to Y) |
| **Collision > Import Collision OBJ...** | Brings your edited OBJ back. Moving corners keeps the game's search tree; adding or removing triangles builds a new one (experimental) |
| **Collision > Use the Game's Collision** | Drops your collision, shapes and moved pieces |
| **Add > Collision Box Here** (Cylinder, Ramp, Panel) | A simple solid you drag and size like a prop |

**Loose pieces.** With collision shown, the tree's **Collision** group lists your shapes and the game's loose
pieces: collision that lies on nothing drawn, such as invisible walls and blockers. Move, turn or remove them like
props.

**Collision follows moved things.** When you move a prop, item, piece or room part, the collision triangles on it
move too. Once you import your own collision, it is used as it is.

Mod packs carry collision as changes (the game's triangles removed and yours added), never the game's own data.

## Script markers

The Levels screen shows a marker at every point the level's scripts make with `MakePoint(x, y, z)`, coloured by what
the script does with it.

| Marker | Colour | The point is used to |
|---|---|---|
| **Player** | Green, standing | Place or move the player |
| **Characters placed** | Red, standing | Place a character (spawn points) |
| **Characters walk to** | Orange | Send a character there |
| **Sounds** | Blue | Play a sound or line there |
| **Looked at** | Yellow | Turn a character or the camera toward it |
| **Named points** | Purple | Store it under a name for other scripts |
| **Gunfire** | Pink | Aim or fire scripted shots |
| **Distance checks** | Teal | Measure how far someone is from it |
| **Pushes** | Peach | Aim a push on the player or an object |
| **Point maths** | Blue-grey | Feed into another point calculation |
| **Other points** | Grey | Anything else |
| **Unused** | Grey | Nothing: the script never reads the point |
| **Use points** | Lime | A spot the player can use (from the level file, not a script) |

Select a marker to see its point and the script lines that use it, each a button that opens the script there. Drag a
marker, or type new numbers in the Inspector, to move the point: the `MakePoint` numbers in the script change with
it. **Put Back** returns it.

### Facing arrows

Player, character and walk-to markers have an arrow on the ground that shows which way the one put there faces. Studio
reads it from the first line after the placement that turns the same character: `PointAtLocation`,
`PointAtAngle` or `PointAtCharacter`, or `D_PsSetLookAtPosition`
for the player.

| Arrow | Meaning |
|---|---|
| Bright and long | A script line turns it toward a point. Moving that point turns the arrow too |
| Faint and short | A `PointAtAngle` line, drawn as degrees, or a character with no line, drawn as the game's default. Neither has been checked in the game yet |
| None | It faces another character, or the script works the way out some other way |

The Inspector's **Faces** row says where the facing comes from.

Each marker has its own name, such as "Walks here: Guard 1". About 730 of the 4,860 points in the game's scripts are
unused: moving them changes nothing.

## Use points

Use points are the 1,706 spots where the player can press use: comments on a statue, buttons, notes and two save
menus. They come from the level file (`dcotemod level uses`), each with the script it runs.

- A use point moves with the item or room part it stands on (shown as **Moves with** in the Inspector). Removing that
  thing turns the use point off.
- You can also drag a use point on its own, **Turn Off** it, and put it back.
- **Add > Use Point Here** adds a new one (experimental). Mod packs carry added use points.

## Save points

The Elder Signs the player saves at are listed as **Save Point** items. Moving one moves the save point with it. A
copy of an Elder Sign becomes a new save point, named after the original with `_C<k>` added. Not yet checked in the
game.

## Level logic

**View > Level Logic** (Shift+L) shows how the level's scripts fit together, and what of it reaches every player in
a multiplayer session. It reads the project's scripts of the level, so it shows your saved changes.

- **Gaps** come first: globals and calls that only one player's game runs, which the other players never see.
- **Scripts** lists each script with what starts it (an object of the level, another script, a timer, an event or a
  character) and which games run it: every game, one player's game, each game where its event happens, or not known.
- **Globals** lists each global with where it is set and read. It marks the globals kept between levels and the one
  that records how far the player got.
- **What the scripts do** groups every command of the game that changes something (world state, one-time actions,
  doors, pickups, characters, the player, sounds and more), each marked shared, not shared, or that player's own.
- **Level changes** lists the sub-levels the scripts name and what each level change loads.
- **The level's objects that start scripts** names each hook by what sets it off for that kind of object: used,
  walked into, opened, picked up, solved and so on.
- **Events** matches each event a script raises to the scripts that answer it. An event no script raises comes from
  the game itself.
- **Characters and models the scripts add** lists every `AddCharacter` and `CreateModel`, with the model and the
  start script.

Pick **Gaps only** or **One player's game** to narrow the list, or type in the filter box. Double-click a row to open
its script at that line. [Script logic and multiplayer](../multiplayer-script-logic.md) explains what each part
means. The same report is `dcotemod level logic <level>`.

## Export

**Export glTF** saves the level as a `.glb` for Blender. The file holds the game's art: keep it on your own computer.

## Related

- [Models and characters](models-and-characters.md)
- [Making scripts safe to change](../safety.md)
- [Characters and spawning](../characters-and-spawning.md)
- [Level formats](../formats/levels-and-objects.md)
- [`dcotemod level` and `dcotemod model`](../commands.md#levels-and-models)
