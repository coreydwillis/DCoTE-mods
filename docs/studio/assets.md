# Textures, sounds, text and shaders

> The Assets screens view and replace the game's pictures and sounds, edit its text, and change its shaders.

## Textures

![The Textures screen with a level's characters and props](../images/textures.png)

**Assets > Textures** lists the game's textures by group: level textures, level objects, shared objects, menus and
fonts.

1. Pick a **Place** and a **Part** at the top to see their textures as thumbnails, then pick a texture to see it
   larger. The **Size** slider under the
   thumbnails, or Ctrl + mouse wheel over them, changes their size. The size is kept for next time.
2. Select **Replace...** and choose a picture (`.png`, `.jpg`, `.webp`, `.tga` and other common formats).
3. The picture is encoded in the original's format and written to the `mods` folder.

| Command | What it does |
|---|---|
| **Replace...** | Replaces the texture with your picture |
| **Restore Original** | Puts the game's texture back |
| **Export PNG...** | Saves the texture as a PNG |

**Main Menu Picture**, beside **Part**, opens the picture behind the main menu. Fonts are view only. Replaced textures
are marked with `*`.

**Larger textures.** When your picture's size differs from the texture's, **Replace** asks: resize it to the
texture's size, or **Use the Picture's Size** (rounded to a power of 2, up to 4096) for a sharper texture.
**Editor Settings > Assets > Default Replacement Size** picks which button comes first.

**Place and Part.** **Place** picks a level, the shared files, the menus or the fonts; **Part** picks a level's
**Scenery** (its rooms) or its **Characters and Props**, or both. Each place shows how many of its textures pass the
other filters, and places with none are greyed out. **All Places** shows every file at once. Pair it with a category
to see one kind across the whole game, such as every poster. The choice is kept for next time. The first time, each file is made viewable once, which takes a while. The grid
fills as each file is read and the thumbnails load in the background, those in view first, so you can scroll, search
and change filters while it works.
**Show > Menus and Screens** lists the menu and font files and the screens in the shared file. Double-click a texture
to view it large.

Mod packs carry your pictures, never the game's files.

### Writing and Kinds

The first time the screen opens, the Studio reads every texture (about a minute; later only changed files are read
again). For each one it works out its kind and reads any writing on it with Windows' own text recognition (not on macOS and Linux).

- **Details**, under the thumbnails, shows a table: each texture's size, **Kind**, **Writing** and what it is
  **About** (its Lore pages). The choice is kept for next time.
- **Show > With Writing** keeps only textures with writing read on them.
- The category menu, next to **Show**, keeps one kind of texture. Each category shows how many textures it holds,
  and a texture can be in more than one. The Inspector and the **Kind** column's tooltip list a texture's categories.
- The search box also finds writing, kinds and Lore titles: search `Refinery` or `Wanted`.
- The Inspector's **What It Shows** gives the kind, the writing, the project's note and links to Lore.

| Category | What it holds |
|---|---|
| Signs and Shop Fronts | Signs on buildings, shops and streets |
| Posters and Adverts | Posters, adverts and notices |
| Papers and Records | Newspapers, letters, records, cards and charts |
| Cult and Mythos | Symbols, glyphs and textures tied to the cults and the Deep Ones in Lore |
| Story Clues | Textures tied to a Lore page: a person, place or event |
| Other Writing | Other textures with writing read on them |
| Lettering and Fonts | Sheets of letters and numbers, and the fonts |
| Characters, Props | Textures the characters' or props' models use |
| Blood and Gore | Red cut-outs and effects |
| Cut-outs, Dirt and Stains | Other cut-outs and grey masks |
| Effects and Glows | Particles and glows |
| Walls, Floors and Surfaces | Plain paint for walls, floors, models and props |
| Bump Maps, Menus and Screens, Colour Swatches | Normal maps, menu pictures, flat colours |

The categories come from each texture's kind:

| Kind | What it is |
|---|---|
| Surface | Paint for a wall, floor, model or prop |
| Sign, Poster, Document | Signs, adverts, newspapers, letters and charts (from the project's notes) |
| Symbols | Glyphs and signs drawn by hand |
| Lettering | A sheet of letters or numbers, cut up for signs and dials |
| Decal | A cut-out laid over another surface: dirt, blood, cracks, plants |
| Effect | A particle or glow: smoke, fire, sparks, bubbles, light |
| Mask | A grey picture: a light map, a mask or dirt |
| Normal Map, Flat Colour, Swatch | Bumps for lighting, one colour, or a tiny block of colour |

> [!NOTE]
> The writing is read from your copy of the game and stays on your PC, in the app's data folder. Text recognition
> can misread worn or small letters. It needs Windows 10 or later.

Each texture is read upright and turned a quarter each way, so writing on its side (a label down a door, a name on
a tag) is found too. What is read is then tidied: words run together are split (`NOTICEBOARD` reads `NOTICE
BOARD`), stray marks at a word's ends are dropped, and words mixed with symbols keep only their known words.

The project's notes on textures live in `gui/src/Classes/TextureNotes.gd`, in the project's own words. A note is
found by the texture's fingerprint, so it applies to every copy of the same picture in every level.

## Sounds

**Assets > Sounds** lists the sound effects, voice lines and music in columns: **Note** (your note, or what the sound
is), **Played By** (the scripts that play it) and **Levels** (the sound banks that hold an effect, or a voice line's
level). Voice lines show **Speaker** and **Text** instead of **Note**. A replaced sound's row is coloured.

- **Search** matches every column. The text found is highlighted, and the script or level names that match come
  first in their cell. The **Speaker**, **Level** and **Source** lists narrow the results.
- The Inspector shows the subtitle (**Edit Subtitle**), the scripts that play the sound, and your note.
- If a sound's file is not in your game folder, its **Status** reads **Missing from the game folder** and it can't be
  played.

| Command | What it does |
|---|---|
| **Play** | Plays the sound |
| **Replace...** | Replaces it with an `.ogg`, `.wav`, `.mp3`, `.flac`, `.m4a`, `.wma` or `.aiff` file, converted to the original's format |
| **Record Over It...** | Records a new voice line from your microphone, with trim and the original for reference |
| **Play Original**, **Restore Original** | Plays or restores the game's sound |

Tick **Match the original's volume** to bring your sound to the original's loudness. Replacements apply at once,
without a build.

If the launcher's Czech dub is on and has the same sound, the game plays the dub. **Output** warns you when that happens.
To hear yours, set **Game voices** to **Original voices** on the launcher's **Game** page. In a mod pack, your sound is
used either way.

See [Sounds](../sounds.md) for how sounds are named, converted and described.

## Text

![The Text screen with a subtitle and its voice line](../images/text.png)

**Assets > Text** lists every line the game shows, about 6,600: subtitles, item descriptions, hints and menus.

1. Search by text, id or speaker. Narrow to **Subtitles** or **Shown Only**, to one archive, to one speaker, or to lines
   you changed.
2. Pick a line and edit it in the box under the list.
3. Select **Save** (Ctrl+Enter).

**Use the Game's Text** puts the original back, and **Play Voice Line** plays the recording. The Inspector links the
line to its voice line, its speaker and the script lines that show it.

> [!NOTE]
> The game can show only Windows-1252 characters.

## Shaders

**Assets > Shaders** lists the game's 119 shaders: vertex shaders that place the scenery and characters, and pixel
shaders that colour them, including the sepia, black and white, blur, water and heat haze effects.

1. Pick a shader to read its instructions. Tick **With Constants** to list only the 83 that have numbers built in.
2. Change a constant (`c0`, `c1`, ...) as four numbers, as a colour with the swatch, or with the **Strength**
   slider, which scales the game's four numbers from 0 to 3 times.
3. Select **Apply** to write it into the `mods` folder's copy.

| Command | What it does |
|---|---|
| **Reset to Game Values** | Puts the original numbers back in the fields |
| **Replace...** | Uses your own compiled shader (`.vso` or `.pso` of the same kind) |
| **Compile Source...** | Compiles Direct3D 9 assembly or HLSL on Windows for the selected shader. HLSL uses shader model 2.0 and `main` by default |
| **Reset** | Puts the game's shader back |

**Add Xbox example** builds an optional shader pack in the Mods library. Choose lightmaps only, lightmaps and
characters, or the softer character variant. Editable CoCFix example sources and their MIT notice ship in
`shader-examples` next to the Studio executable.

Use **Project > Export Mod Pack** and leave **Changed shaders** selected to ship shaders with the rest of a mod.
**Export Shader Pack** creates a ZIP containing just the shader changes, importable from the launcher's **Mods** page.
**Export Compiled File** saves your selected custom replacement as a loose shader. Use a pack for edits to built-in
constants so the recipient's tool rebuilds them from their own game files. **Load Shader Pack** opens the ZIP's
shader changes for editing in the current project. Keep your HLSL or assembly source alongside the project if you
want to edit the source again. Packs carry compiled replacements and constant values. See [Shaders](../formats/shaders.md).

Select an imported profile under **Graphics > Shader pack** in the launcher and launch the game again to compare.
Studio working files already in the game's `mods` folder take priority. Export your edits and reset those working
copies before comparing packs on the same game installation.

## Related

- [Sounds](../sounds.md)
- [Sound catalog](../sound-catalog/README.md)
- [Text tables](../formats/language-tables.md)
- [`dcotemod texture`, `sound`, `text` and `shader`](../commands.md)
