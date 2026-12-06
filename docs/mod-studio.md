# DCoTE Mod Studio (the GUI)

`DCoTEModStudio.exe` is a Windows app for the whole modding workflow. It is built with the
[Godot Engine](https://godotengine.org) 4.7 (MIT), and its source is in `gui/`.

The app does no conversion work itself. Every action runs `dcotemod.exe`, the command-line tool documented in
[commands.md](commands.md). The app shows the tool's output in the **Output** panel. Keep the two exes in the same
folder; `build.ps1` puts both in `dist\`.

## Getting started

**Help > Getting Started** opens this section.

1. **Project > New Project**: name your mod and say what it does. Its folder is made for you in
   `Documents\DCoTE-mods\projects`. Pick the game folder in **Project > Project Settings** if it was not found.
2. **Extract Scripts** (on Home, in the Project menu, or offered when the project is made) unpacks and decompiles the level
   scripts into the project folder. It takes about half a minute and is needed once per project.
3. Make your changes: edit scripts on the **Scripts** screen, or use the **Sounds**, **Settings** and
   **Difficulty** screens.
4. **Run** (F5) builds the changed scripts, installs them into the game and starts it. **Build** (Alt+B) and
   **Install into Game** do the first two steps on their own.
5. Start a **New Game** to see script changes. A saved game keeps the scripts it was saved with.

Sound replacements apply at once, without a build. Settings changes reach the game through a mod pack (see
[Mod packs](#mod-packs)). **Restore Originals** puts the game's own scripts back. Hover over any button for what it
does.

## Layout

The window is laid out like the Godot editor. If you know Godot, things are where you expect them, and the look is
Godot's own (see [Look and feel](#look-and-feel)).

| Where | Godot editor | DCoTE Mod Studio |
|---|---|---|
| Title bar, left | Scene / Project / Debug / Editor / Help menus | **File** (new, open, open recent, Explore the Game; save and close a project; import and export mod packs; open the game, project and mod packs folders; quit), **View** (Explore Mode, the bottom panel, a screenshot, full screen, interface scale), **Project** (settings; extract, build, install, run and stop the game; restore and reset; verify the tool chain), **Editor** (Editor Settings, the editor's data folder), **Help** |
| Title bar, middle | 2D / 3D / Script / Game / AssetLib | **Home** (the house, Ctrl+F1) and three areas: **World**, **Media** and **Logic**. The screens of the open area are the sub-tabs under the title bar: World has **Levels** (Ctrl+F2), **Models** (Ctrl+F3) and **Characters** (Ctrl+F4); Media has **Textures** (Ctrl+F5), **Sounds** (Ctrl+F6) and **Text** (Ctrl+F7); Logic has **Scripts** (Ctrl+F8), **Settings** (Ctrl+F9), **Difficulty** (Ctrl+F10) and **Logs**. An area opens on the screen it showed last |
| Title bar, right | Run (F5), Stop (F8), Build (Alt+B, C#) | **Explore** turns [Explore mode](#explore-mode) on and off. **Build** (Alt+B) rebuilds changed scripts. **Run** (F5) builds, installs and starts the game. **Stop** (F8) |
| Left dock | Scene, FileSystem | **FileSystem**: the extracted scripts and the game's sounds; (*) marks changed scripts. It shows on the Scripts and Sounds screens, which use its files |
| Right dock | Inspector | **Inspector**: the properties and actions of what is selected. Every screen but Home has it |

Each piece of information has one place. The state of the mod (the game folder, the scripts, what you changed) is on
**Home**, with the project's commands; the Project menu has them too, as menus do.

What you changed looks the same on every screen: amber text on a faint amber band (scripts, sounds, textures, text
lines, settings, difficulty values, moved props). Each list screen has a **Changed Only** (or **Replaced Only**) box
that keeps only those. The Inspector keeps the width you drag it to, whatever is selected, and scrolls when its
content is longer.
| Bottom panel | Output, Debugger, ... (Ctrl+J) | **Output** and **Search Results** (Ctrl+J). While a task runs, a progress bar on the right shows its current step and how far along it is |

### Main screens

| Screen | What it does |
|---|---|
| **Scripts** | Opens several scripts at once, like Godot's script editor. It has highlighting and line numbers, and completes function names from the function table (Ctrl+Space). Find and Replace (Ctrl+F, Ctrl+R), Find in Files (Ctrl+Shift+F), Go to Line (Ctrl+L), toggle comment (Ctrl+K), and search for a script function and its uses. The bar under the code knows what the caret's line is about and links to it: a point (show it in its level), a sound (play it, open it in Sounds, or choose another from a searchable list of every sound, which rewrites the line), a character, a script, or a line of text. Lines that differ from the game's own script are marked as code editors mark changes: a green bar beside the line numbers for added lines, blue for changed lines and a red wedge where lines were taken out, with a faint tint on the lines and in the minimap. **Go To > Next Change** (Alt+F5) and **Previous Change** (Shift+Alt+F5) step through them, and clicking a bar shows the game's lines there with **Put Back the Game's Lines** (one undo step). The count is in the bar under the code. Mistakes the compiler would take without a word (a missing `;`, an undeclared name, a function that doesn't exist, the wrong number of arguments, `=` in an `if`) are underlined as you type, red for errors and amber for warnings, with a dot beside the line number; **Go To > Next Problem** (F8) steps through them. **Edit > Insert Safety Check** puts a ready-made check around the selected lines: only if a character is alive, only if a door is open, once only, a wait with a time limit. See [safety.md](safety.md). **Edit > Insert Camera Shot** puts a first-person shot around them instead: control taken away, the view turned to a point and zoomed, then given back (see [Cameras and cutscenes](scripting.md#cameras-and-cutscenes)) |
| **Sounds** | Lists SFX, Voice or Music with a **Description** of each, and for voice lines the **Speaker** (see [sounds.md](sounds.md#speakers)). The description is your note, else the project's description from the [sound catalog](sound-catalog/README.md), else the words of a voice line, else the scripts and sound banks that use it. The search box also searches descriptions, so "hide from me" finds the line. The drop-downs below it narrow the list by **Speaker** (voice lines only: "Player (Jack)" lists only the lines Jack says, not lines that mention him), by **Level** (the level folder of a voice line or music track, or the sound banks of a sound effect) and by **Source** (played by scripts, or only by the engine). Each drop-down shows how many sounds match. The Inspector shows the subtitle (**Edit Subtitle** opens it on the Text screen), the scripts that play it (click one to open it at that line) and a note you can edit. Play a sound, replace it with any common audio file (`.ogg`, `.wav`, `.mp3`, `.flac`, `.m4a`, `.wma`, `.aiff`), play the original or restore it. A replacement is converted to the original's channels and sample rate, and to its volume when "Match the original's volume" is ticked; the original is backed up. See [sounds.md](sounds.md#converting-audio) |
| **Text** | Every line of text the game shows, about 4,500 in all: the subtitles of the voice lines and the text shown without a voice (item descriptions, hints, menus). Search the text, ids and speakers, and narrow the list to **Subtitles** or **Shown Only**, to one archive (**Shared** is `common.xbd`, read in every level) or to the lines you changed. Pick a line to edit it in the box under the list: **Save** (Ctrl+Enter) writes it, **Use the Game's Text** puts the original back, and **Play Voice Line** plays the recorded line. The Inspector links the line to its voice line (**Show in Sounds**), its speaker's model, and the script lines that show it (the `Say` calls that use its id). Saved lines go into an edited copy of the archives in the game's mods folder, as [`dcotemod text set`](commands.md#game-text) does; only Windows-1252 characters can be shown |
| **Shaders** | The game's 119 shaders (Media > Shaders): the vertex shaders that place the scenery and characters and the pixel shaders that colour them, including the sepia, black and white, blur, water and heat haze effects. Filter by name, or tick **With Constants** for the 83 that have numbers built in. Pick one to read its instructions, and to change each built-in constant (`c0`, `c1`, ...) as four numbers or as a colour (the swatch): **Apply** writes it into the mods folder's copy, **Game's** puts the original numbers back in the fields. **Replace...** puts your own compiled shader (`.vso` or `.pso` of the same kind) in its place, and **Reset** puts the game's back. Changed shaders are in yellow; Export Mod Pack carries them. Not yet checked in the game. See [shaders.md](formats/shaders.md) |
| **Settings** | The 25 settings XMLs built into the game's exe, about 5,000 values in all: weapon damage and magazines, ammo capacity, pickups, AI health, senses and speeds, god mode, and more. Edit a value in the **Value** column; **Game Value** shows the original. Changes are kept in the work folder's `settings.json`, and Export Mod Pack puts them in a pack |
| **Difficulty** | The values in the shared scripts that decide how hard the game is: the player's damage on each difficulty, the steps each difficulty adds to enemies, the health, aim, dodging and courage of each enemy class, and the AI's senses. Pick a **Preset** and press **Apply**, or edit values one by one; **Game Value** shows the original. These are script edits, so Build and Install them, or export a mod pack. See [difficulty.md](difficulty.md). The **Tuning Tables** tab shows the curves the game reads numbers through (fall damage, recoil, aiming, arm sway, gamma, camera shakes): pick one to see the game's curve and yours on a graph (hover for the value at a point), then set **Scale** and **Add**, or type **Points** (`input:output`, or click the graph to add one), and **Apply**. **Reset** puts the game's back. The change goes straight into the mods folder; Export Mod Pack carries it. See [io-tables.md](formats/io-tables.md) |
| **Logs** | The game's log, which the HD Patch writes to `Engine\scripts\CoCHD.log` when `[Debug] Log=1` is in `CoCHD.ini` (**Turn On Logging** sets it). Only the runs of the open project are listed (**All Runs** shows the others too); a run started outside the Studio is named as such. It is read live while the game runs: the patch's setup, the files the game reads from the mods folder, and the text the game prints, where each script prints its own name as it starts (`house1.hfs`). Show **Everything**, the **Script Trace**, **Mod Files**, the **HD Patch** lines or the **Crash Report**, and search them. A line naming a script opens it with a double-click, and the scripts this project changed are in yellow. The game writes its log again on every start, so the Studio keeps a copy of each run (the last 30, in its own data folder) to pick from the first list. **When the game crashed**, a report sits on top: the exception and where it happened (the game's code, the HD Patch, the graphics driver, the sound library), whether it read near address zero (something a script names that is not there), the scripts that ran last with the ones this project changed marked and linked, the files it read from the mods folder last, and where to look first. When the game stops after a crash, the Studio says so and offers to open Logs. **Windows Reports** lists the crashes Windows itself recorded for the game (Event Viewer, Application Error), with where each happened, for a crash the log missed. **Copy** puts the report and the lines shown on the clipboard for a bug report |
| **Levels** | A 3D view of every level, with the props placed in it, where you also move them. Pick a level and it is converted on first use (about ten seconds) and cached in the work folder. Fly with the right mouse button held and W A S D Q E, orbit with the middle button, pan with Shift + middle, zoom with the wheel, and press F to frame the selection. The tree lists the rooms and the objects with their items (chairs, doors, lamps: several hundred in 01_HOUSE): tick them to show or hide them, select one and press **Isolate** to see it alone, tick **Moved** to list only what you changed. Each level opens where you last looked from, and **View > Bookmarks** keeps up to nine views per level: **Ctrl+1** to **Ctrl+9** keeps the view, **1** to **9** goes back to it. **View** turns textures, baked lighting, lightmaps, untextured surfaces and wireframe on or off, shows an **FPS Counter**, and sets the **Quality** (Full, Balanced, Fast, Fastest: render scale, smoothing and how far the view draws) for big levels on a slower PC. **Script Markers** (on by default, in View) shows where the level's scripts put things; see [Script markers](#script-markers). **Map** shows the level from above in a corner, with the camera on it: click an item to pick it, double-click to go there, wheel to zoom, drag to move. Drag the map's inner corner (the one with the grip lines) or its inner edges to resize it; it follows the mouse at once and keeps the zoom, so a larger map shows more of the level. Hover the map for its controls: the arrow puts it in another corner, **−** and **+** zoom out and in, **Fit** shows the whole level, **×** hides it. **View > Map** has the corner and size presets (18%, 28%, 40% or 55% of the view's width); the corner and size you pick or drag are kept, as shares of the view. **Collision** (in View) shows the level's collision as green lines, and the **Collision** menu changes it. **Add** puts a character, a sound or a copy of a prop into the level. Props and items carry the game's own names where the level has them (doors, pickups, save points, physics props, breakable glass), and the things you added carry the name you gave them, and an unnamed object says what it holds ("Object 3: Doors, Pickups"). **Export glTF** saves the level as a `.glb` for Blender. See [Moving props](#moving-props) and [Adding to a level](#adding-to-a-level) |
| **Textures** | The game's textures, grouped as level textures, level objects, shared objects, menus and fonts. **Main Menu Picture**, the list's first row, opens the picture behind the main menu (texture 54 of the shared `common.pc.xbd`, 512 x 256), ready to replace. Pick a file to see its textures as thumbnails, and one to see it larger with its size and format. **Replace...** takes any common picture (`.png`, `.jpg`, `.webp`, `.tga`, ...) and encodes it in the original's format. It is scaled to the original's size, unless **Editor Settings > Scripts and Media > Replacement Size** is **Use the Picture's Size**: then a larger picture keeps its size (rounded to a power of 2, up to 4096), for sharper textures, as high resolution texture packs do; **Restore Original** puts the game's texture back; **Export PNG...** saves it. Replaced textures are marked with `*`. The game's files are not changed: the edited copy goes in `<game>\mods`, which needs the HD Patch (or DCoTEHook) to take effect. Fonts are view only. Export Mod Pack carries replaced textures as your pictures, never the game's files. See [commands.md](commands.md#textures) |
| **Home** | The start page: the project with **Install into Game**, **Export Mod Pack** and **Project Settings**, a step by step guide (the step to take now, with **<** and **>** to go through all nine: find the game, make a project, extract the scripts, look around a level, change pictures, sounds and text, tune how it plays, change what happens, try it in the game, share it), the state of the game folder and the scripts, what you changed (each count opens the screen that changes it), the project's commands (Extract Scripts, Build, Restore Originals, Verify Tool Chain), and the three areas with their screens |
| **Characters** | Pick a character to see everything about it: its model turning in 3D, every level and variant it appears in, and five tabs. **Textures** (double-click to replace one in Textures). **Voice Lines** in the order the game plays them. **Scripts** that name it (double-click to open). **Sound Effects**: the sounds its scripts play and those of its weapons. **Spawns**: every place a level creates it (`CreateModel` with its class and variant), with the start script. Selecting a voice line or a sound effect shows it in the Inspector, where you can play it, open it in Sounds, record over it or open the script that plays it. Selecting a spawn links to the point in Levels, its scripts and its model. The character's Inspector lists its weapons, its spawns and its models in every level (each opens in Models) |
| **Models** | The objects in each level's archive (props, doors, machinery, creatures), one at a time in 3D, with the same camera controls as Levels. **Weapons and Shared Objects** is `common.xbd`, which every level loads: the guns and melee weapons as the player holds them, the player's arm, other weapon parts and items, the ammunition box and the body of the health screen. The game keeps each of these sets in one place, one on top of the other; here an object with items shows them laid out side by side, and lists each one under it (**Weapon 1**, **Item 4**, **Ammunition 2**, and **Everything Else** for the hands and holders) to see it alone. The files give them no names. Their Inspector lists the **Weapon Sounds** (sound effects whose names or descriptions name a weapon), each opening in Sounds. **Export glTF...** saves the object as a `.glb`. A skinned body shows up misshapen, because the bones are not read yet |

### Moving props

The props of a level (furniture, doors, lamps, crates) can be moved, turned and scaled in the **Levels** screen, as
in the Godot editor. Its toolbar is in groups, left to right: the tools (select, move, turn, scale) and **Snap**;
**Undo** and **Redo**; **Duplicate** and **Remove**, for the selection; the **Add**, **Props** and **Collision**
menus; **View**, **Isolate** and **Map**; and at the right, converting the level again and **Export glTF**. On a small
screen Duplicate and Remove show only their icons.

- Pick a prop by clicking it in the view, on the map or in the list. An object in the list moves all its items at
  once. The box at the right of each row shows or hides it; clicking the name only picks it.
- **Ctrl** or **Shift** click in the view or the list picks several. They move, turn and scale together: the handles
  sit on the last one picked, a turn swings the others round it, and a value typed in the bar changes each of them
  by as much. The Inspector lists them, with **Put Back All** for just those. One drag or one typed value is one step
  to undo.
- **Q** select, **W** move, **E** turn, **R** scale, or the buttons at the left of the toolbar. Drag an arrow to move
  along it, the yellow square to slide over the floor, the ring to turn about the vertical, a cube to scale.
- Hold **Ctrl** while dragging, or turn on **Snap**, for steps of 10 cm, 15 degrees and 0.1 (Editor Settings > Levels
  changes the steps, and whether Snap starts on).
- Or type the numbers, in the bar under the view or in the Inspector: how far it moved along the game's X, Y and Z
  (up) in metres, its turn (about the vertical), tilt (about X) and roll (about Y) in degrees, and its scale. Press
  Enter to apply.
- **Ctrl+Z** undoes and **Ctrl+Shift+Z** redoes, or the two arrow buttons in the toolbar, which are greyed out when
  there is nothing to undo or redo (their tooltips say what). **Put Back** (in the bar, or in the Inspector of a moved
  prop) puts the selected props where the game has them. The **Props** menu puts back everything in the level (props,
  parts, pieces, copies, removed things and script markers), only the props and parts, or only the script markers.
  The level's Inspector (pick nothing) counts what you moved, copied and removed, with the same buttons.
- **Duplicate** in the toolbar (or **Ctrl+D**, or **Duplicate** in the Inspector) makes a copy of the selected
  object or item 1 m along X, which you then move like any prop. It is listed right under the original, in green, as
  the original's name with **(1)**, **(2)** and so on; type a new name in its Inspector to rename it. A copy draws
  the same meshes; the game's collision and scripts don't know it, so it is solid only where the original is.
  **Delete This Copy** in its Inspector (or the Delete key) removes it.
- **Add > Object from This Level Here...** lists every object and item the level places (doors, lamps, crates),
  with a filter: the one you pick is copied to where the view is looking, resting on what is there.
- **Remove** in the toolbar (or **Delete**, **Props > Remove Selected**, or **Remove** in the Inspector) takes the selected props, items, room
  parts or pieces out of the level: they are shrunk to nothing where they are, with their collision, and listed in
  red. **Bring Back** returns them; Ctrl+Z undoes it too. When the level's scripts name what you removed (a door
  they open, an item they give), a dialog lists those lines and offers to **turn off** the ones that only act on it
  (they are commented out with a mark, and turned on again when it comes back); lines that test it are listed for
  you to look at. See [safety.md](safety.md#removing-an-object-from-a-level).
- Rooms come apart too: a room's tree row lists its parts (a fence, a rock, a barrier), and an item that draws
  several separate things lists its pieces. Both move like props.

The game's names come from the level's `DOBS` chunk (`dcotemod level names`). A named prop's Inspector says what kind
of object it is and has **Find NAME in Scripts**, which searches every script for the scripts that open, lock or hide
it.

Each change is saved at once: the moved copy of the level goes to the game's mods folder (`dcotemod model move`),
where the HD Patch or DCoTEHook makes the game read it. The game's own files are not changed. Moved props show in
amber in the list and on the map, copies in green and removed things in red. **Moved, copied and removed props need
a New Game**: a saved game keeps where the level's props were, so loading a save shows them where they were. Their
collision goes with them (see [Collision](#collision)).

### Adding to a level

The **Add** menu of the Levels screen puts something at the point you look at (the surface under the middle of the
view, else the floor, else 4 m ahead), and writes the scripts for it in the project:

| Item | What it does |
|---|---|
| **Character Spawn Here...** | A character the game loads in this level (the list comes from `dcotemod model list`, with a turning preview; models no script of the level spawns are marked, since they may not work), with a name, a behaviour copied from one of the level's own start scripts and a weapon. The name is made unique (Visitor, Visitor2), and each spawn makes its own model under its own name (the game's scripts make one kind under several names too), so it never depends on a model another script makes only at some point in the story. From the start script it copies, it keeps the set-up lines (name, health, weapons, team, AI) and the scripts they run, but leaves out, with a comment saying why, any script that talks to other characters by name or changes the level's story (globals, adding, killing or removing characters, loading levels), checked a few calls deep. Those were written for that one character and can crash the game when a second one runs them. You can add as many spawns as you like this way |
| **Positional Sound Here...** | A sound played at this point: pick it from the searchable sound list, set its range and volume, and optionally **Record Over It** or **Open in Sounds** to replace it first |
| **Player Teleport Here...**, **Player Looks Here...** | Moves the player to this point, or turns the view to it over a time you set |
| **Walk-to Point Here...** | A character of the level (or one you added) walks or runs to this point |
| **Named Point Here...**, **Glance Point Here...** | A point stored for other scripts to use, or one that draws the player's eye with a range and strength |
| **Collision Box Here** (and Cylinder, Ramp, Panel) | A collision shape: see [Collision](#collision) |
| **Object from This Level Here...** | A copy of any object or item of the level, picked from a searchable list with a textured preview, placed where the view is looking |

Each one can happen **when the level starts** or **when a script you pick runs** (an event, a trigger), after a delay
in seconds. The settings are kept in a comment at the top of the script it writes, so selecting its marker shows them
under **Added by You** in the Inspector, where any of them can be changed: the scripts are written again, and the
`RunScript` line moves to the new trigger. **Duplicate** (Ctrl+D) makes another with the next free name, **Remove**
(Delete) takes it out with its scripts and lines, and **Props > Remove All Added...** takes out everything added to
the level. On the game's own markers, Duplicate (Ctrl+D) opens Add with that point's kind and settings filled in.

The new markers appear at once and can be dragged like the level's own; their scripts open from the Inspector. New
scripts are built into the level's bundle by Build, and go into mod packs.

### Collision

**View > Collision** shows the level's collision mesh (the `PHYS` chunk) as green lines along its triangles, so you
can see what the player walks on and bumps into. Where there are none, nothing stops you.

The **Collision** menu changes it:

- **Save Collision as OBJ...** writes the triangles as a Wavefront OBJ, in metres with Z up (in Blender's OBJ import,
  set Up Axis to Z and Forward Axis to Y), one material per surface type.
- **Import Collision OBJ...** brings your edited OBJ back. Move corners, delete triangles (an invisible wall) or add
  your own (a ledge, a blocked door). It is written into the level's copy in the mods folder, with its moved props and
  text. Moving corners keeps the game's search tree, with its boxes fitted again; adding or removing triangles builds a
  new one, which is experimental until checked in game.
- **Use the Game's Collision** drops yours.

**Collision shapes.** Add > Collision Box, Cylinder, Ramp or Panel puts a simple solid in front of the camera, drawn
orange and see-through. Drag it like a prop, and set its size, turn and surface in the Inspector; Delete removes it.
Shapes are kept in `mods\.dcotemod-collision\<LEVEL>.shapes` and added to the level's collision (the game's own, or
your imported OBJ) whenever it is written, so they follow any other change. `dcotemod level collision <LEVEL>
--shapes`, `--shape-add`, `--shape-set` and `--shape-remove` do the same from the command line.

**Loose collision pieces.** With View > Collision on, the tree has a **Collision** group: the shapes you added, and
the game's **Loose Pieces**, collision that lies on nothing the level draws (an invisible wall, a blocker across a
street, a step of the collision's own). Each is a **Floor**, **Wall** or **Block** with its number, drawn cyan and
see-through. Pick one in the tree or the view: drag it with the move handles (W), turn it (E), or type its move and
turn in the Inspector; Delete takes it out, **Put Back** returns it where the game has it. Moved pieces show amber in
the tree, removed ones red. Collision on props and room parts is not listed: it goes with them when they move. The
changes are kept in `mods\.dcotemod-collision\<LEVEL>.pieces` and written whenever the level is (after your imported
OBJ and moved things, before your shapes); Use the Game's Collision drops them too.

**Collision follows moved props, items, pieces and room parts.** The game's collision doesn't say which thing a
triangle belongs to, so dcotemod works it out: a triangle goes with a moved thing when every corner is within 30 cm of
one of the thing's drawn corners (and, for a thing up to 5 m across, inside its box). It is moved the same way, and
View > Collision shows it in its new place once the move is saved. A collision triangle far from anything drawn (an
invisible wall, a simplified floor) is not picked up: it is a loose piece, moved on its own (above). Once you import your own
collision, it is used as it is and following stops, since it already says where everything collides; Use the Game's
Collision turns following back on. Copies of props have no collision of their own.

Export Mod Pack carries your collision as which of the game's triangles go and the ones you added, never the
game's own. `dcotemod level collision` does the same from the command line. See
[levels-and-objects.md](formats/levels-and-objects.md#collision-phys).

### Script markers

The Levels screen reads the project's scripts of the open level and puts a see-through marker at every point they
make with `MakePoint(x, y, z)`, coloured by what the script does with it next:

| Marker | Colour | The point is used to |
|---|---|---|
| **Player** | green, standing | put the player there, move or glide them (`D_PlayerTeleport`, `D_PsSetStartPosition`, ...) |
| **Characters placed** | red, standing | put a character there: their spawn points (`TeleportToPosition`) |
| **Characters walk to** | orange | send a character there (`MoveToPosition`) |
| **Sounds** | blue | play a sound or a spoken line there |
| **Looked at** | yellow | turn a character or the camera to face it |
| **Named points** | purple | store it under a name for other scripts (`D_SetGlobalPoint`) |
| **Gunfire** | pink | aim scripted shots or fire them from there (`D_FireTracerBullet`, `D_FireBullet`): "Shot aimed here" or "Shot fired from" |
| **Distance checks** | teal | measure how far the player or a character is from there (`PointLength`), to act when they come close |
| **Pushes** | peach | aim a push on the player or an object (impulses and forces): "Push toward" or "Push from" |
| **Point maths** | blue-grey | taken from or added to another point for a use not sorted yet |
| **Other points** | grey | anything else |
| **Unused** | grey | nothing: the script makes the point and never reads it |
| **Use points** | lime | a spot the player can use (look at a picture, press a button, read a note): from the level file, not a script |

**No offsets.** The game's scripts often take one point from another (`D_PointSubtract`). Every such point in the
game is a real place more than 5 m from the level's origin, not an offset: the result is the direction of a shot or a
push, or a distance to check. So these markers are named for what the result is used for (gunfire, a distance check,
a push), and one whose result is never read counts as unused.

**Every marker has its own name.** A marker is labelled with what it is and who or what it is for: the character, the
sound, the name in the level file (use points), or else the script it comes from ("Shot aimed here: alley_ambush").
When a level still has two with the same name, they are numbered in the order of their script lines
("Walks here: Guard 1", "Walks here: Guard 2"), so each can be told apart in the tree and the Inspector.

**Unused points are really unused.** The script makes the point (`ptVar = MakePoint(...)`) and then never reads that
variable: it is never passed to a call, or it is made again in the same block before anything reads it. Moving it
changes nothing in the game. They are leftovers of how the game's scripts were written and compiled; about 730 of
the 4,860 points in the game's scripts are such points. A point made in one branch of an `if` and read after the
branches counts as used. They are not points whose use the Studio cannot work out: those are **Other points**.

People markers are labelled with the character's name when the script names it. They are listed under **Markers** in
the tree (tick to hide a kind) and can be clicked in the view: the Inspector shows the point in metres and as the
script has it, what that kind of marker is for (a spawn, a walk-to point for enemy navigation, a sound, a trigger),
and a button per script and line that uses it, which opens the script there. Points outside the level's rooms
(another part of the level, or offsets) are left out. Drag a marker, or type its numbers in the Inspector, to move the
point: the `MakePoint` numbers in the script change with it (and an open script with them). A moved marker is
amber in the tree like a moved prop, and its Inspector says where it was, with **Put Back** to return it to the
game's numbers. **Props > Put Back All Script Markers** returns every one in the level.

**Use points** come from the level file itself (`dcotemod level uses`): the 1,706 spots in the game where the player
can press use, each with the script the game runs then. Many are the comments the player says about a thing (a
statue, a wardrobe, a picture: labelled **Comment**); others are buttons, notes and, in two places, the save menu.
Each is labelled with its name in the level file ("Use: Store Room Shelves 02").

A use point is not tied to a prop in the level file, so the Studio links it to what it stands on: the smallest item
or room part (up to 5 m across) whose box holds it, give or take 30 cm. The Inspector shows it as **Moves with**.
Moving, turning or removing that thing takes the use point along (a removed thing's use points are turned off), so
the comment on a picture you moved is still on the picture. A use point can also be dragged on its own, turned off
(**Turn Off**: the player can no longer use it) and on again, and put back.

**Add > Use Point Here** makes a new one where the view is looking (experimental). It runs one of the level's own use
scripts (**Same as** an existing use point: a comment, a note, a button) or a new script of yours in the level's
`dcote` folder, which can have the player say a line (`PlayerSay`, by the line's text id; the Text screen finds the
ids, and a line you recorded or wrote works too). Drag its marker to place it; **Remove** takes it away again. Mod
packs don't carry added use points yet.

**Save points.** The Elder Signs the player saves at are listed as **Save Point** items. Moving one moves the save
point with its symbol (the game keeps the save at the node above the symbol, which moves too). A copy of an Elder
Sign (Add > Object from This Level Here) is a new save point: the level gets a save point record for the copy, named
after the one it was copied from with `_C<k>` added, so the save list names it the same way. Not seen in the game yet.

### Explore mode

For looking at what the game has, with nothing to edit. **File > Explore the Game** (or **Explore the Game** on the
project list and Home) opens it without a project of yours: a workspace of its own whose scripts are extracted once,
never listed among your projects. In a project, **Explore** in the title bar (or **View > Explore Mode**) turns it on
and off.

In Explore mode the Logic screens, the run bar and the Project menu go away, and every screen is view only: Levels
opens lit as in the game, with markers, collision and helpers hidden (View still changes them), and clicking
anything says what it is; the Inspector shows properties without their edit buttons; Text is read only; Textures and
Sounds play and show but replace nothing. Nothing is installed or changed in the game. Settings that only change how
things look (View, Quality, Editor Settings) still work. Home shows its own six steps: levels, characters, models,
textures, sounds and text.

### Projects

A project is one mod. It is a folder with a `project.dcotemod` file holding the mod's name, author, version and
description, and the project's own extracted scripts, sound notes, settings edits and difficulty tuning.

| Command | What it does |
|---|---|
| **File > New Project** | Names a new mod and makes its folder |
| **File > Open Project** / **Open Recent** | Opens another project. Unsaved scripts are offered for saving first |
| **File > Save Project** | Saves the open scripts and the project file |
| **File > Close Project** | Goes back to the project list, where you can make, open or remove projects |
| **Project > Reset Game to Original** | Undoes everything the open project changed in the game (installed scripts, replaced sounds and textures, edited text, moved props, collision). The project's own files are kept |
| **Project > Project Settings** | The mod's name, version, author, description and attribution (credits), the game folder and the project folder |

Like Godot, the app starts at the project list (or, with Editor Settings > On Startup, in the last project), where you make, open or remove projects. A work folder from before
projects is put on the list as a project named after your last mod pack export (or "My Mod"); rename it in Project
Settings.

**Each project has its own game.** A new project starts from the game exactly as it shipped: nothing of the last
project stays, neither in the game nor on any screen (the Levels screen closes the level it had open and forgets
its moves, removals and added shapes, and moves not written yet are written into the project you leave first). A project's changes live in the game folder while it is open: installed scripts,
replaced textures, edited text, moved props and collision in the `mods` folder, and replaced sounds in `Pc Sound`.
Opening another project keeps them in the first project's `game-state` folder, puts the game back as it shipped, and
puts the opened project's own changes back (`dcotemod state switch`). A new project starts from the game as it
shipped. Only files dcotemod wrote are touched: mod packs the launcher put in the `mods` folder, Vortex installs and
DCoTEHook stay. The `game-state` folder holds your edited copies of the game's files: keep it on your computer, and
share your work as a mod pack instead. The mod pack export takes the mod's name, description and attribution from the project, and adds a list of the
changes it holds (scripts edited, settings changed, sounds replaced), which the launcher's Mods tab shows.

### Mod packs

**Project > Export Mod Pack** makes a [mod pack](mod-packs.md) from your work. A pack can hold:

- your changed scripts, saved as small find/replace edits rather than whole scripts
- the scripts you added (with the Add menu, for example), whole
- your changed settings
- your replaced sounds, and your pictures for replaced textures (the player's dcotemod encodes them into their own
  copy of the game's file)
- your moved, turned, scaled and copied props, and your changed text, as numbers and text: the player's
  `dcotemod.exe` rebuilds the level files from their own copy of the game

The pack is saved to `<game>\mods\ModPacks\<id>` (the game's mods folder, which other tools use too), where the HD Patch launcher's **Mods** tab lists it. Tick **Turn it on**
and the pack is enabled right away. **File > Open Mod Packs Folder** opens that folder. **Project > Import Mod Pack**
brings someone else's pack into the game's mods folder.

### Interface scale

The app follows Windows' display scaling (Settings > System > Display > Scale), as the Godot editor does: at 150% the
whole interface, its menus and dialogs are drawn half as large again, and the window opens at a size to match.
**Editor > Interface Scale** (or Editor Settings > General) overrides it with a fixed size from 75% to 300%, or goes
back to **Auto**. The choice is saved with the other settings.

### Editor Settings

**Editor > Editor Settings** holds the app's own choices, kept for every project:

| Page | Settings |
|---|---|
| **General** | On Startup (the project list, or the last project), Reopen the Last Screen, Interface Scale, Ask Before Putting Everything Back |
| **Levels** | What View shows when a level opens (textures, baked lighting, lightmaps, rooms, objects, untextured surfaces, animated objects, script markers, collision, wireframe, the map), the FPS counter, the Quality, the map's corner, width and height, Remember Where You Were, the fly and mouse look speeds, Check Scripts When Removing, whether Snap starts on, and the snap steps |
| **Scripts and Media** | The script editor's font size, indent size, minimap, line wrapping, closing brackets, drawn tabs and spaces, whether mistakes are underlined (Check for Mistakes) and whether changes from the game's script are marked; the size of replaced textures (the game's or the picture's); whether a sound plays when picked |

Settings are kept in `%APPDATA%\DCoTE Mod Studio\settings.cfg`. Version 0.1 kept them under `Godot\app_userdata`;
the app copies them over once.

## Things to know

- **Restore Originals** (Home) sets this project's changes aside in the project folder and puts the game back as it
  was; **Put My Changes Back** returns them, and Install does too. Files in the mods folder that no project and no mod
  pack made (an older Studio, another tool, by hand) are shown on Home apart from your changes, where you can show them
  or move them to the Recycle Bin. `dcotemod state unknown` lists them.
- **When the game crashes,** open **Logs**: with the game's log on it shows the scripts that ran last and which of
  them you changed. Without the HD Patch's log, **Windows Reports** still shows where it crashed.
- **Moved, copied and removed props need a new game**, for the same reason: a save keeps where the props were.
- **Script changes need a new game.** A saved game holds the scripts that were running when it was saved, so loading a
  save does not show your edits. Start a New Game, or reach the level from the previous one.
- **Sound replacements apply at once.** They change files in `Pc Sound\` directly and don't need a build. Close the game
  first.
- **Settings changes reach the game through a mod pack.** The XMLs are inside the exe. Export a pack, tick it in the
  launcher, and press Play. `CoCHD.asi` loads it into the game.
- **Scripts are Windows-1252 text.** The editor reads and writes that encoding, so curly quotes and `£` signs in a few
  scripts survive editing.
- **Write access.** If the game is under `Program Files` and Windows refuses to let you write there, start the app as
  administrator for Install, Restore, sound replacement and Export Mod Pack.

## Look and feel

The app uses the Godot editor's own theme. Its styles, colours, icons and fonts are generated by the engine's
editor theme code, not drawn to look alike. `gui/assets/themes/editor_theme.tres` is a saved copy of the theme that
Godot 4.7.2 builds for itself. Regenerate it after a Godot update:

```powershell
.\gui\tools\export_editor_theme.ps1 -Godot "C:\...\Godot_v4.7.2-stable_mono_win64.exe"
```

The script works as follows:

1. It runs a self-contained copy of the editor at 100% scale, so your own editor settings are not touched.
2. The editor plugin in `gui/addons/editor_theme_export` saves the theme.
3. The plugin maps the app's few own style names (`EditorBackground`, `DockPanel`, `OutputLog` and so on) to the
   editor styles that play the same part.

The editor icons in `gui/assets/graphics/icons/godot/` are copied from Godot's source (MIT).

## Building

```powershell
.\build.ps1 -Godot "C:\...\Godot_v4.7.2-stable_mono_win64.exe"
```

The build needs:

- Godot 4.7, the standard or .NET editor (the app uses only GDScript). Use the main exe, not `_console.exe`.
- the matching Windows export templates (Editor → Manage Export Templates)

The build also writes `LICENSE-Godot.txt`, the engine's license and third-party notices, which must ship with the app.

To work on the app, open `gui/project.godot` in Godot 4.7. The layout follows Pixelorama's (a large Godot app):

| Folder | What is in it |
|---|---|
| `src/Main.tscn` | the window |
| `src/Autoload/` | `Global` (settings, paths, signals, the dcotemod runner) and `Workflow` (extract, build, install, run) |
| `src/UI/` | one scene per part: `TopMenuContainer`, `Docks`, `MainScreens`, `BottomPanel`, `Dialogs` |
| `src/Classes/` | `DcoteRunner`, which runs `dcotemod.exe` on a background thread |
| `assets/`, `addons/`, `tools/` | the theme, icons and helpers |

Keyboard shortcuts are input actions in Project Settings → Input Map.

### Command-line switches for testing

| Switch | Effect |
|---|---|
| `--set=game=…`, `--set=work=…`, `--set=dcotemod=…` | Store a setting |
| `--section=Sounds` | Open a main screen (Scripts, Sounds, Text, Settings, Difficulty, Logs, Levels, Textures, Models, Characters) |
| `--logs=on\|windows\|copy` | On the Logs screen: turn the game's log on in `CoCHD.ini`, print Windows' error reports for the game, or print the crash report |
| `--text=77 [--text-edit=words]` | Select a line on the Text screen (with `--section=Text`), and save new words into it |
| `--texture-file=Resources/Xbox/01_HOUSE.pc.xbd` | Open a file in the Textures screen (with `--section=Textures`) |
| `--model=01_HOUSE:5` | Open an archive's object in the Models screen (with `--section=Models`); `common:1` is the weapons |
| `--menu=0` | Click a top menu (0 File, 1 Project, 2 Editor, 3 Help) and print where it opens; with `--screenshot` the menu's own picture is saved next to it |
| `--level=01_house [--room=MORGUE]` | Open a level in the Levels screen, and select the first room whose name contains the text |
| `--prop=3.1231` | With `--level`, select a prop, item, room part or copy once the level is built |
| `--props=R31.0,R31.1` | With `--prop`, select several |
| `--marker-back=1` | With a marker test move, put the marker back after and print its state |
| `--bookmark-test=1` | With `--level`, keep a camera bookmark, look elsewhere, go back to it and print whether the view matches |
| `--menu-button=Add` | Open the toolbar menu with that name once it is on screen, print its size and save its picture next to the screenshot (`long-list`: a dropdown of 300 items) |
| `--test-add=dup\|spawn\|sound:<rel>\|player\|look\|path\|stored\|glance` | With `--level` and `--prop`, run the Add menu's item and confirm it |
| `--test-add=shape:box` | Add a collision shape (box, cylinder, ramp, panel) and select it |
| `--then=change\|dup\|remove\|removeall` | After `--test-add`, change the added item's trigger, duplicate it, remove it, or remove everything added |
| `--test-add=spawn-open [--open-list=2]` | Open the Character Spawn dialog (or `sound-open`), print its size and save its picture (and the Nth dropdown's) next to the screenshot, writing nothing |
| `--test-add=pick:4.62` | Add > Object from This Level Here with that object or item, placed where the view looks |
| `--map-strip=1`, `--map-test=1` | Show the map's control strip without hovering; run the View > Map menu's items and print where the map went (`--set=levels_map_corner=0`, `--set=levels_map_size=40` and `--set=levels_map_height=50` set the map's place for a run) |
| `--map-drag=DX,DY` | Drag the map's inner corner by DX, DY pixels in 20 steps, and print its new place, the kept size and the time a frame took (the real mouse is not moved) |
| `--narrow-toolbar=1` | Show the Levels toolbar as on a small screen (Duplicate and Remove as icons only) |
| `--textures=0`, `--lighting=1`, `--lightmaps=1`, `--objects=0`, `--wireframe=1`, `--markers=0`, `--collision=1` | Set the Levels screen's View options |
| `--open=<script>:<line> --diff-test=1` | Add and take out lines in the open script (unsaved), print the changes from the game's script, step to the next and open the last change's panel; `--diff-test=revert` also puts every change back and checks the text is the game's again |
| `--open=<script>:<line> --lint-test=1` | Put a line with each kind of mistake in the open script (unsaved), print what the checker finds and go to the first |
| `--open=<script>:<line> --snippet-test=<i>,<line>` | Put safety snippet i (in the order of Edit > Insert Safety Check, separators counted) around a line (unsaved), type a name over its fields, and print the lines and what the checker finds |
| `--level=01_house --prop=<id> --refs-test=1\|undo` | Remove the picked prop, turning off the script lines that name it without asking, and print them; `undo` then undoes it and checks the lines are on again |
| `--character=Policeman [--char-tab=4]` | Open a character on the Characters screen, on one of its tabs (0 Textures to 4 Spawns). `--character=Cultist,Jack` opens each in turn, 3 seconds apart |
| `--scroll=600` | Scroll the Home screen down |
| `--open=src/scripts/…/x.hfs:120` | Open a script at a line |
| `--search=text` | Search all scripts |
| `--sound=05016` | Select a sound |
| `--sound=05016 --uses=1` | Select a sound and list the scripts that play it |
| `--sound-speaker="Player (Jack)"` | Show the voice lines a character says |
| `--sound-level=01_HOUSE` | Show the sounds of a level |
| `--task=verify` | Start Verify Tool Chain, to see the progress bar; with `--screenshot` the task is stopped when the app quits |
| `--tool=C:/path/dcotemod.exe` | Use another dcotemod.exe for this run only (the setting is not changed) |
| `--project=C:/path/folder` | Open this project for this run only (it is not remembered) |
| `--project-list=1` | Show the project list over the open project |
| `--bottom=0` | Start with the bottom panel closed |
| `--window-size=1500x1000` | Start with a smaller window (in pixels), to check that no screen is cut off |
| `--layout-check=1` | Print how wide each screen needs the window to be, and the widest controls on it |
| `--scale=1.5` | Use this interface scale instead of the saved or automatic one |
| `--dialog=ProjectSettings` | Open a dialog (ProjectSettings, About, ExportPack, EditorSettings) or the Editor menu (`Editor`) |
| `--settings-tab=1` | With `--dialog=EditorSettings`, show a page (0 General, 1 Levels, 2 Scripts and Media) |
| `--screenshot=out.png [--wait=6]` | Save a picture of the window after loading, then quit. With `--dialog`, the picture is of the dialog or menu itself (never the screen) |

Pass them after `--`, for example:

```powershell
DCoTEModStudio.exe -- --section=Settings
Godot_v4.7.2-stable_mono_win64.exe --path gui -- --section=Settings
```
