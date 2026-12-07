# Lore

> **Lore > Wiki** tells the game's story as a wiki: its people, places, groups, creatures, events and levels, each
> page linked to the others and to the rest of the Studio.

![Lore > Wiki](../images/lore.png)

## Reading the wiki

Pick a page in the list on the left, or search it. **Everything** narrows the list to one kind: characters, groups,
creatures, places, events or levels. Pages marked **(stub)** have little written yet.

Blue words open another page. **Back** and **Forward** (Alt+Left and Alt+Right) go through the pages you read.

**In the game**, at the end of each page, links the rest of the Studio:

| Link | Opens |
|---|---|
| **on the Characters screen** | **Lore > Characters** on that character |
| **in the Levels screen** | The level file in **World > Levels** |
| **Lines of the game's text that name it** | **Media > Text**, searching your copy of the game's text for the name |

**On textures** lists the signs, papers, posters and symbols in the game that belong to the page. Each opens the
texture on the Textures screen. The list comes from the project's notes on textures and from the writing read on them
(see [Media](media.md#writing-and-kinds)); until the textures are read, the section offers to read them.

The Inspector shows the page's other names and the same links. **Lore > Characters** links back: when a character
has a page, its Inspector shows who they are and **Read in the Wiki**.

> [!NOTE]
> The pages are written for the Studio in its own words. No game text is copied into them. What the characters say
> stays in your copy of the game, one link away.

## Elsewhere in the Studio

- **Levels.** A level's Inspector has a **Story** section: the level's page, and the pages its signs and papers
  belong to. A prop the game gives no name is named from its textures' notes, and its **What It Shows** section lists
  their writing and Lore pages.
- **Scripts.** A script's Inspector has a **Lore** section: its level's page, its characters' pages, and pages whose
  names its strings have. The bar under the code adds **Wiki** links for names on the caret's line.
- **Textures.** Each texture's Lore pages are in its Inspector and in the **About** column of **Details**.

## Adding to it

The wiki lives in `gui/src/Classes/LoreData.gd`, one entry per page. Each entry has an `id`, a `type`, a `title`,
`aliases` (other names the game's files and scripts use), a one-line `summary` and a `body`. In the body, `[[id]]` or
`[[id|words]]` links another page, and other pages' names are linked by themselves. `character` names the
character on the Characters screen; `levels` lists level files. `words` lists fragments that tie the page to writing
on textures, such as a surname on a gravestone. Types are character, group, creature, place, event, symbol and level.

`LoreDb` indexes the entries, so other screens can put names to what they show: `LoreDb.find(name)`,
`LoreDb.for_character(name)` and `LoreDb.for_level(level)` each read a dictionary.

## Related

- [Models and characters](models-and-characters.md)
- [Media](media.md)
- [Roadmap](../roadmap.md)
