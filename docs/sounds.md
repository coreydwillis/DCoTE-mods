# Sounds

> Find any sound in the game, replace it with your own audio, and tell the numbered files apart.

## Where the audio is

Everything is under the game's `Pc Sound` folder, almost all of it Ogg Vorbis.

| Folder | Contents |
|---|---|
| `SFX\` | About 4,100 sound effects with numeric names (`01002.ogg`), plus a few named ones |
| `Voice\<LEVEL>\` | Spoken lines, one folder per level, with numeric names |
| `Music\<AREA>\` | Music stems, one folder per area |
| `XACT\<LEVEL>\` | Each level's sound bank (an XACT project, `<LEVEL>.xap`), plus `COMMON\CommonSounds.xap` |

Scripts name a sound by a path that is not the real file. The engine maps `"Sound/SFX/01234.wav"` to
`Pc Sound\SFX\01234.ogg`; voice lines work the same way under `Sound/Voice/...`.

| Function | Typical use |
|---|---|
| `D_PlaySoundAmbient(path, volume, flag)` | A sound with no position, such as a stinger |
| `D_PlaySoundPositional(path, point, minDist, maxDist, flag)` | A sound at a point in the world |
| `D_PlaySoundObject(...)`, `D_PlaySoundObjectById(...)` | A sound attached to an object |
| `...Wait`, `...Fade` forms | Wait for the sound to end, or fade it |
| `D_MusicChangeBank(name)`, `D_MusicPlayBase(...)`, `D_MusicPlayOverlayIndex(index, ...)` | The layered music: a base track and overlays |

Music banks are defined in the `MusicData.xml` settings and sound properties in `SoundData.xml`, both inside the
exe.

## Replace a sound

**In the Studio:** select a sound on **Assets > Sounds**, then **Replace...** in the Inspector. See
[Sounds screen](studio/assets.md#sounds).

**From the command line:**

```powershell
dcotemod sound replace 07529 "my line.wav" --match-volume
```

The original is backed up to `Pc Sound\_dcotemod_original`. **Restore Original** or `dcotemod sound restore` undoes
it. Replacements apply at once, without a build; close the game first. Mod packs carry replaced sounds as your own
files.

Other ways to change sounds:

- **Play an existing sound somewhere new.** Add a `D_PlaySound...` call to a script, or use **Add > Positional Sound
  Here...** on the Levels screen. The sound must be in that level's sound bank or the common one.

## Looping Sounds

The last argument of a `D_PlaySound...` call does not make a sound loop. A sound loops when its level's sound bank
says so: its track in the `.xap` file has `Loop Count = 65535`. About 440 sounds do, most of them music and room
sounds such as machinery and water. The game keeps the handle such a call returns in a global and ends the sound
with `D_StopSound`.

To loop any other sound, a script plays it again each time it ends. **Loop** on the Levels screen does this:

```
int nStop;
D_SetGlobalInt("Loop01068Stop", 0);
nStop = 0;
while (nStop == 0)
{
    D_PlaySoundPositionalWait("Sound/SFX/01068.wav", ptSound, 1F, 5000F, 1);
    Wait(0.1F);
    nStop = D_GetGlobalInt("Loop01068Stop");
}
```

`D_SetGlobalInt("Loop01068Stop", 1);` in another script ends it once the sound finishes playing. For a sound its
bank already loops, the Studio plays it once and keeps its handle in `Loop01527Handle` instead. `dcotemod sound info
--out <file>` marks those sounds with `"loops": true`.

> [!IMPORTANT]
> A level plays only the sound effects in its own sound bank and the common bank. The game loads
> `Pc Sound\XACT\<LEVEL>\<LEVEL>.xap` and `XACT\COMMON\CommonSounds.xap` as the level starts. A script that plays a
> sound from another level's bank does nothing, with no error. **Assets > Sounds** shows each effect's banks under
> **Levels**.
- **Add a new sound file** with a new number. Untested: it works only if the engine opens sounds by name.

## Add a Sound to a Level's Bank

> [!WARNING]
> This is an experiment. It is not yet known whether the game plays a sound added this way.

`dcotemod sound bank add` copies a sound effect from a level whose bank has it into another level's bank. It copies
the sound's wave entry, its sound and its cue, and numbers them after the ones already there.

```powershell
dcotemod sound bank add 04790 --level 01_HOUSE
```

- `--from <LEVEL>` picks the level to copy from. Without it, the first level whose bank has the sound is used.
- The original `.xap` is kept in `Pc Sound\_dcotemod_original\XACT\<LEVEL>\`.
- `dcotemod sound bank restore --level 01_HOUSE` puts one level's bank back, and `--all` puts every bank back.
- `dcotemod sound bank list` shows which banks were changed.
- The common bank can't be changed this way, since its wave banks have other names.

## Converting audio

The game plays Ogg Vorbis, almost all at 44,100 Hz; voice lines and most effects are mono, and music is stereo.
`dcotemod` converts other audio to match, so no audio editor is needed.

| Reads | With |
|---|---|
| `.ogg` | NVorbis |
| `.wav`, `.aif`, `.aiff` | NAudio |
| `.mp3`, `.m4a`, `.aac`, `.wma`, `.flac`, other WAV encodings | Windows Media Foundation, through NAudio. On macOS, the system's `afconvert`. On Linux, `ffmpeg` |

A replacement is converted to the original's channel count and sample rate. Stereo is mixed to mono and mono doubled
to stereo as needed, and a result that would clip is lowered just enough.

| Option | Effect |
|---|---|
| `--match-volume` | Matches the original's loudness (RMS). On by default in the Studio |
| `--gain dB` | Raises or lowers the volume, such as `--gain -6` |
| `--quality Q` | Vorbis quality from 0 to 1. The default, 0.5, is about 160 kbps for stereo |

To convert without replacing:

```powershell
dcotemod sound convert song.mp3 Heavy.ogg --like Music\AIR_FILLED_TUNNELS\Heavy.ogg --match-volume
dcotemod sound convert effect.flac 01234.ogg --channels 1 --rate 44100
```

`--like <sound>` copies a game sound's channels and rate. The encoder is the OggVorbisEncoder library, a C# port of
Xiph.Org's reference encoder; see [CREDITS.md](../CREDITS.md).

## Telling sounds apart

The files have only numbers for names. The Sounds screen and `dcotemod sound info` describe each sound from what the
game records:

| Source | Covers | Tells you |
|---|---|---|
| The game's text tables | 4,950 of 4,953 voice lines | The words, as the subtitle |
| The extracted scripts | About 1,400 sound effects, 2,000 voice lines | The scripts that play it, and who speaks |
| The XACT sound projects | About half the sound effects | Which levels' sound banks hold it |
| The project's descriptions | Sounds someone identified | What it is. See the [sound catalog](sound-catalog/README.md) |
| Your notes | Any sound | Whatever you write |

The text is read from your copy of the game and kept only in your work folder. About half of the sound effects are
played by the engine itself, not by any script or bank: label them with a note in the Inspector, or:

```powershell
dcotemod sound note 07529 "Hybrid taunt"
```

## Speakers

Scripts play a voice line by its text id, and usually say who speaks it:

| In the script | Speaker |
|---|---|
| `PlayerSay(601, 0)` | `Player (Jack)` |
| `Say(cVar765, 2925, 1)` with `cVar765 = GetCharacterByName("Police2")` | `Police2` |
| `Say(Me, 3010, 1)` in `scripts\04_jail_break\brian\` | `Brian`, inferred from the script's folder |
| `SayCutsceneCharacter("...", "Bip01busdriver Head", 476, ...)` | `Busdriver`, inferred from the head bone |

Names are the characters' names in the scripts. Inferred speakers are shown dimmed. About 2,000 of the 4,953 voice
lines have a known speaker; most of the rest are combat barks the engine picks.

## The sound catalog

The [sound catalog](sound-catalog/README.md) lists every sound file with its length, format, sound banks, scripts,
speaker and description, and no game text. To share what you have identified, add descriptions to
[data/sound-descriptions.json](../data/sound-descriptions.json) and regenerate the catalog with
`dcotemod sound catalog`.

## Related

- [Sounds screen](studio/assets.md#sounds)
- [Text tables](formats/language-tables.md)
- [`dcotemod sound`](commands.md#sounds)
