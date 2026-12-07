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

The Inspector shows the page's other names and the same links. **Lore > Characters** links back: when a character
has a page, its Inspector shows who they are and **Read in the Wiki**.

> [!NOTE]
> The pages are written for the Studio in its own words. No game text is copied into them. What the characters say
> stays in your copy of the game, one link away.

## Adding to it

The wiki lives in `gui/src/Classes/LoreData.gd`, one entry per page. Each entry has an `id`, a `type`, a `title`,
`aliases` (other names the game's files and scripts use), a one-line `summary` and a `body`. In the body, `[[id]]` or
`[[id|words]]` links another page, and other pages' names are linked by themselves. `character` names the
character on the Characters screen; `levels` lists level files.

`LoreDb` indexes the entries, so other screens can put names to what they show: `LoreDb.find(name)`,
`LoreDb.for_character(name)` and `LoreDb.for_level(level)` each read a dictionary.

## Related

- [Models and characters](models-and-characters.md)
- [Media](media.md)
- [Roadmap](../roadmap.md)
