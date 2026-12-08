# Lore

> **Lore > Wiki** tells the game's story as a wiki: its people, places, groups, creatures, events, trade
> and goods, and levels, each page linked to the others and to the rest of the Studio.

![Lore > Wiki](../images/lore.png)

## Reading the wiki

Pick a page in the list on the left, or search it. **Everything** narrows the list to one kind: characters, groups,
creatures, places, events, symbols, trade and goods, or levels. Pages marked **(stub)** have little written yet.

**Trade and Goods** covers the firms, brands and wares the game names: the shops and export houses on Innsmouth's
signs, the motor oils, tonics and cigars on its posters, the labels on Jack's medicine, and the guns he carries.

Underlined words open another page. **Back** and **Forward** (Alt+Left and Alt+Right) go through the pages you read.

**Newspaper**, on the bar, prints each page as the *Arkham Advertiser*, the paper named on a clipping in the game: a
masthead, a headline, the summary under it, and a long story in two columns when the page is wide enough. A short
story is set in one narrower column, and a one-line paragraph is not stretched across it. Turn it off for the Studio's
own look, where links are blue. The choice is kept for next time.

**Full Edition**, beside it, prints every page in one long paper, in the order things happened. It opens on the
front page: the paper's name between the weather and the price, the dateline, and **In This Edition**, a list of the
paper's pages. Click one to go to it.

Each page of the paper covers one period, from the myths of the deep, through Innsmouth in 1846, Boston in 1915 and
the lost years, to the events of 1922. Each has a banner, a lead story across the page and the other stories two to a
row. The last page boxes the notices and advertisements three to a row. On a narrow page every story gets the full
width. Picking a page in the list, or clicking a link, scrolls the paper to that article.

**Quotes.** A character who speaks in the game is quoted near the end of the page, as a paper of the day would
report it, for example *Miss Lawrence is quoted as saying*. The words are read from your copy of the game's voice
lines, so they show once the Sounds screen has indexed the speech. **Spoken lines on the Sounds screen**, under
**In the game**, lists all of that character's lines there.

**Pictures.** A character's page shows the character's model beside the story, posed and lit by one strong lamp:

| Who | Picture |
|---|---|
| Those jailed, and the villains | A police mug shot against a height chart, standing to attention, lit by a flash |
| Other people, such as Miss Lawrence | A portrait against a plain studio backdrop, in a pose of its own: hands clasped, hands behind the back, hands on hips, or standing straight |
| Gods and things of myth | A dark backdrop with a faint glow and mist, lit from below |

**Turning Portrait** shows the figure turning slowly instead. Pages of the Order's gods, its hall and the refinery
show the idols and carvings that stand in those levels, turning against the dark backdrop, with **<** and **>** to go
between them. When the story names a poster, a paper or a report the game shows, the picture is set into
the story after that paragraph, with a caption, as a newspaper would print it. Pages with more posters, newspaper
cuttings or signs print up to six of them under **As Pictured** (**Pictures** in the Studio's look), each captioned
with its level and texture number. Click one to open it on the Textures screen. **Also on textures** lists the rest. Pictures and models are made from your copy of the game the first time a page needs them.

**In the game**, at the end of each page, links the rest of the Studio:

| Link | Opens |
|---|---|
| **on the Characters screen** | **Lore > Characters** on that character |
| **in the Levels screen** | The level file in **World > Levels** |
| **Lines of the game's text that name it** | **Assets > Text**, searching your copy of the game's text for the name, whoever says it |
| **Lines spoken by** | **Assets > Text**, filtered to the lines that character or group says |
| **Voice lines on the Sounds screen** | **Assets > Sounds**, filtered to that character's voice lines |

The section also lists who is where, from the characters in each level of your copy of the game. A level's page
shows **Persons appearing**, and a page with a character shows **Seen in**, the level pages that character turns up
in. Names that have a page link to it; the rest open on the Characters screen.

**On textures** lists the signs, papers, posters and symbols in the game that belong to the page. Each opens the
texture on the Textures screen. The list comes from the project's notes on textures and from the writing read on them
(see [Assets](assets.md#writing-and-kinds)); until the textures are read, the section offers to read them.

The Inspector shows the page's other names and the same links. **Lore > Characters** links back: when a character
has a page, its Inspector shows who they are and **Read in the Wiki**.

> [!NOTE]
> The pages are written for the Studio in its own words. No game text is copied into them. What the characters say
> stays in your copy of the game, one link away.

## Elsewhere in the Studio

- **Levels.** A level's Inspector has a **Story** section: the level's page, and the pages its signs, papers and
  carvings belong to. A room with an idol or carving has a **Carvings Here** section that names each one and links
  the pages that show it. A prop the game gives no name is named from its textures' notes, and its **What It Shows** section lists
  their writing and Lore pages.
- **Scripts.** A script's Inspector has a **Lore** section: its level's page, its characters' pages, and pages whose
  names its strings have. The bar under the code adds **Wiki** links for names on the caret's line.
- **Textures.** Each texture's Lore pages are in its Inspector and in the **About** column of **Details**. A scenery
  texture an idol is carved in is named after the idol, and its Inspector says which room it stands in.

## Adding to it

Pages are written like a Massachusetts newspaper of the 1920s: plain, professional reporting, people named as
Mr. or Dr., and a stub ending without a guess (the page shows **Further particulars are expected**). Use no modern
phrasing and no em dashes.

The wiki lives in `gui/src/Classes/LoreData.gd`, one entry per page. Each entry has an `id`, a `type`, a `title`,
`aliases` (other names the game's files and scripts use), a one-line `summary` and a `body`. In the body, `[[id]]` or
`[[id|words]]` links another page, and other pages' names are linked by themselves. `character` names the
character on the Characters screen; `levels` lists level files. `words` lists fragments that tie the page to writing
on textures, such as a surname on a gravestone. `portrait` set to `mugshot` gives the page a mug shot, and `pose` picks one of `attention`, `clasped`, `behind` and
`akimbo` (without it, one is picked for the page). `EDITION`, at the top of the file, orders the pages for the Full
Edition. `statues` lists ids from `STATUES` at the top of the file; each
names a level, a room number, a texture and a caption, and `part` picks one of two figures that share a texture.
`quote` names a voice file (`Voice/<folder>/<id>.ogg`) to quote; without it, a line is picked from those spoken by
the page's `character` or `speakers` (the speaker names in the game's scripts). `styled` is how the paper names the
person, such as Miss Lawrence. In `TextureNotes.gd`, a note's `phrases` are the words in a story that set that
picture into it.
Types are character, group, creature, place, event, symbol and level.

`LoreDb` indexes the entries, so other screens can put names to what they show: `LoreDb.find(name)`,
`LoreDb.for_character(name)` and `LoreDb.for_level(level)` each read a dictionary.

## Related

- [Models and characters](models-and-characters.md)
- [Assets](assets.md)
- [Roadmap](../roadmap.md)
