# Sounds

## Where the audio is

Everything is under `Pc Sound\` in the game folder. Almost all of it is Ogg Vorbis.

| Folder | Contents |
|---|---|
| `SFX\` | About 4,100 sound effects with numeric names (`01002.ogg` …), plus a few named ones and sub-folders |
| `Voice\<LEVEL>\` | Spoken lines, one folder per level, with numeric names |
| `Music\<AREA>\` | Music stems, one folder per area |
| `XACT\<LEVEL>\` | Per-level XACT data, from the Xbox audio tool chain the PC port inherited |

## How scripts refer to sounds

Scripts name a sound by a path that is not the real file: `"Sound/SFX/NNNNN.wav"`. The engine maps it to the
real file:

```
"Sound/SFX/01234.wav"  →  Pc Sound\SFX\01234.ogg
```

The `.wav` extension and the `Sound/` root are leftovers from the original Xbox build. The PC build swaps in
`Pc Sound\` and `.ogg`. Voice lines work the same way under `Sound/Voice/...`.

The main calls are listed below. The exact argument lists are easiest to copy from the game's own uses in your
extracted scripts.

| Function | Typical use |
|---|---|
| `D_PlaySoundAmbient(path, volume, flag)` | A non-positional sound, e.g. a stinger or UI sound |
| `D_PlaySoundPositional(path, point, minDist, maxDist, flag)` | A sound in the 3D world at a point |
| `D_PlaySoundObject(...)`, `D_PlaySoundObjectById(...)` | A sound attached to an object |
| `…Wait` variants | Same as the above, but the script waits until the sound ends |
| `…Fade` variants | Fade in or out |
| `D_MusicChangeBank(name)`, `D_MusicPlayBase(...)`, `D_MusicPlayOverlayIndex(index, ...)` | The layered music system: a base track and overlays from the current bank |

Music banks are defined in the `MusicData.xml` settings that are built into the game exe. Sound properties are in
`SoundData.xml`. DCoTEHook can write both out for editing; see [game-files.md](game-files.md).

## Modding sounds

These are three ways to change the game's sounds, from safest to most experimental.

1. **Replace a sound file.** Put a different sound in place of the original, under the same name. No script change
   is needed. There are three ways to do it:
   - In DCoTE Mod Studio's **Sounds** section, select a sound and press **Replace...** in the Inspector.
   - Run `dcotemod sound replace 01234 my.mp3`. Either way the original is backed up, and **Restore Original** or
     `dcotemod sound restore` undoes it.
   - With DCoTEHook, put an `.ogg` under `mods\Pc Sound\SFX\` instead, so the original stays untouched. Use
     `dcotemod sound convert` to make it (see below).

   Your file can be in any common format; see [Converting audio](#converting-audio).
2. **Play an existing sound somewhere new.** Add a `D_PlaySound…` call to a script, using any number that exists in
   `Pc Sound\SFX\`, then build and install.
3. **Add a brand-new sound.** Add `Pc Sound\SFX\<new number>.ogg` and play it as `"Sound/SFX/<new number>.wav"`.
   *Untested.* It works only if the engine opens files by name, not through an index. The fact that every
   referenced number exists as a file suggests it opens them by name. See [roadmap.md](roadmap.md).

To find which number is which sound, use the Sounds section, which plays them and finds the scripts that use each
one. You can also run `dcotemod sound find 01234`, or listen in any player that handles `.ogg`.

## Converting audio

The game plays Ogg Vorbis files. Almost all are 44,100 Hz; voice lines and most sound effects are mono, and music is
stereo. `dcotemod` converts other audio to match, so you do not need Audacity or another editor:

| Reads | How |
|---|---|
| `.ogg` (Ogg Vorbis) | NVorbis |
| `.wav`, `.aif`, `.aiff` | NAudio |
| `.mp3`, `.m4a`, `.aac`, `.wma`, `.flac`, and WAVs in other encodings | Windows' own Media Foundation decoders, through NAudio |

**Replacing** converts automatically. The replacement is turned into Ogg Vorbis with the original's channel count
and sample rate, read from the game's file (or its backup, if it was replaced before). An `.ogg` that already
matches is used as it is. Stereo is mixed down to mono, mono is doubled to stereo, surround keeps its front left and
right with the other channels mixed in, and the sample rate is converted with NAudio's WDL resampler. If the result
would clip, the whole sound is lowered just enough to avoid it.

| Option | Effect |
|---|---|
| `--match-volume` | Scales your sound to the loudness (RMS) of the original. On by default in DCoTE Mod Studio ("Match the original's volume" in the Inspector) |
| `--gain dB` | Raises or lowers the volume, e.g. `--gain -6` |
| `--quality Q` | Vorbis quality from 0 (smallest) to 1 (best). The default is 0.5, about 160 kbps for stereo |

Put the options after the file names:

```powershell
dcotemod sound replace 07529 "my line.wav" --match-volume
```

**Converting** without replacing writes an `.ogg` you can keep, put in a DCoTEHook `mods\` folder, or share:

```powershell
dcotemod sound convert song.mp3 Heavy.ogg --like Music\AIR_FILLED_TUNNELS\Heavy.ogg --match-volume
dcotemod sound convert effect.flac 01234.ogg --channels 1 --rate 44100
```

`--like <sound>` copies the channels and rate of a game sound; `--channels 1|2` and `--rate Hz` set them directly
(the default is mono at 44,100 Hz). No code from Audacity is used: the decoders are NAudio, NVorbis and Windows', and
the encoder is the OggVorbisEncoder library, a C# port of Xiph.Org's reference encoder. See
[CREDITS.md](../CREDITS.md).

## Telling sounds apart

The files have only numbers for names, and no list of names has been published. The Sounds section and
`dcotemod sound info` describe each sound from what the game itself records:

| Source | Covers | What it tells you |
|---|---|---|
| The game's text tables (`LNGC`, `LNGL`) | 4,950 of 4,953 voice lines | The words of the line, as its subtitle |
| The extracted scripts | About 1,400 sound effects | The scripts that play it, and how |
| The extracted scripts | About 2,000 voice lines | Who says it: see [Speakers](#speakers) |
| The XACT sound projects (`Pc Sound\XACT`) | About half of the sound effects | Which levels' sound banks hold it |
| The project's descriptions | Sounds someone has identified | What the sound is, in this project's words. See the [sound catalog](sound-catalog/README.md) |
| Your notes | Any sound | Whatever you write |

The text is read from your copy of the game each time and kept only in your work folder, so nothing from the game
is copied into this repository. See [formats/language-tables.md](formats/language-tables.md) for the layout.

About half of the sound effects appear in no script and no sound bank: the engine plays them itself, probably for
the speech and effects of enemies and objects. Some of them are recordings of lines that also exist as voice lines (`SFX\07529.ogg`
says the same as voice line 5960), but the game files do not link them. Notes are the way to label these. Write one
in the Inspector, or run:

```powershell
dcotemod sound note 07529 "Hybrid taunt"
```

Notes are saved in `sound-notes.json` in the work folder, and the Sounds filter searches them along with the
subtitles.

## Speakers

The text tables do not say who speaks a line, but the scripts that play it usually do. Scripts play a voice line by
its text id, and the Sounds screen's **Speaker** column, the Inspector and `dcotemod sound info` show who it is:

| In the script | Speaker |
|---|---|
| `PlayerSay(601, 0)` | `Player (Jack)` |
| `Say(cVar765, 2925, 1)`, with `cVar765 = GetCharacterByName("Police2")` | `Police2` |
| `Say(Me, 3010, 1)` in `scripts\04_jail_break\brian\` | `Brian`, inferred: the deepest folder of the script that is a character's name elsewhere in the scripts |
| `SayCutsceneCharacter("...", "Bip01busdriver Head", 476, ...)` | `Busdriver`, inferred from the head bone the cutscene animates |

The names are the characters' names in the scripts, not the names shown in the game. Inferred speakers are shown
dimmed. A line said by several characters lists them all.

To see only one character's lines, pick the character in the Sounds screen's **Speaker** drop-down. Searching for a
name also finds lines that mention it.

About 2,000 of the 4,953 voice lines have a known speaker. Most of the rest are in `Voice\GLOBAL` and are never played
by number from a script: the engine picks them, for example the barks of enemies in combat. Use a note to label
these.

## The sound catalog

[sound-catalog/README.md](sound-catalog/README.md) lists every sound file with everything gathered about it: length,
format, sound banks, the scripts that play it, whether a voice line has a subtitle, who says it, and the project's
description.
It is public, so it holds no game text; the subtitles themselves are read only from your own copy of the game. To
share what you have worked out, add descriptions to
[data/sound-descriptions.json](../data/sound-descriptions.json) and regenerate it with `dcotemod sound catalog`.
