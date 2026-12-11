# Models and characters

> Look at every object and character in the game in 3D, with the textures, sounds, scripts and levels linked to
> each.

Both screens use the same camera controls as [Levels](levels.md#move-around). **Controls**, above the view, shows
or hides that help over the view, as it does in Levels.

## Models

![The Models screen with a prop picked](../images/models.png)

**World > Models** shows the objects of each level's archive one at a time: props, doors, machinery and creatures.

- Filter by level, kind and character. The Inspector shows each object's size and statistics.
- **Weapons and Shared Objects** is `common.xbd`, which every level loads: the guns and melee weapons as the player
  holds them, the player's arm, items, the ammunition box and the health screen.
- The game piles a shared set's items in one place. The Studio lays them out side by side and lists each one
  (**Weapon 1**, **Item 4**, **Ammunition 2**, **Everything Else**) so you can see it alone. Their Inspector lists
  the **Weapon Sounds**.
- **Export glTF...** saves the object as a `.glb`.

> [!NOTE]
> Characters and other skinned bodies show in their rest pose. Animations are not decoded yet.

## Characters

![The Characters screen, showing a character's spawns](../images/characters.png)

**Lore > Characters** gathers everything about one character: its model turning in 3D, every level and variant it
appears in, and five tabs.

The list holds one row per model. Many story characters have no model of their own and use another character's, so
the filter also finds the names the scripts give characters (`AddCharacter`): typing a name shows the model it uses,
with **as** and the name. Hover a row to see every script name that uses its model. This needs the project's
extracted scripts.

**View**, above the model, picks how it is shown: **Turntable** (it turns, the default), **Front**, **Face Close-Up**,
**Three Quarter**, **Side**, **Back**, **Top** or **Free Camera**. Left or middle drag orbits, and Shift + middle drag
pans. Scroll to zoom. Hold the right mouse button to look around and use W, A, S, D, Q and E to fly. While flying,
Shift speeds up movement and scrolling adjusts the fly speed. Using the mouse controls switches to **Free Camera**.
Press F to reset to **Turntable**. When a character has a page in
[Lore > Wiki](lore.md), the Inspector links it.

| Tab | What it lists |
|---|---|
| **Textures** | Its textures. Double-click one to replace it on the Textures screen |
| **Voice Lines** | Its lines, in the order the game plays them |
| **Scripts** | The scripts that name it. Double-click to open one |
| **Sound Effects** | The sounds its scripts and weapons play |
| **Spawns** | Every place a level creates it, with the start script |

Select a voice line or sound to play it, open it in **Sounds**, record over it, or open the script that plays it.
Select a spawn to see its point in **Levels**. The character's Inspector lists its weapons, spawns and models in every
level.

## Related

- [Levels](levels.md)
- [Textures, sounds, text and shaders](assets.md)
- [Characters and spawning](../characters-and-spawning.md)
- [`dcotemod model`](../commands.md#levels-and-models)
