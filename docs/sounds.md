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

1. **Replace a sound file.** Put a different `.ogg` with the same name in place of the original. With DCoTEHook,
   place it under `mods\Pc Sound\SFX\` instead, so the original stays untouched. No script change is needed.
   - Encode it as Ogg Vorbis.
   - Match the original's channel count and sample rate to be safe.
2. **Play an existing sound somewhere new.** Add a `D_PlaySound…` call to a script, using any number that exists in
   `Pc Sound\SFX\`, then build and install.
3. **Add a brand-new sound.** Add `Pc Sound\SFX\<new number>.ogg` and play it as `"Sound/SFX/<new number>.wav"`.
   *Untested.* It works only if the engine opens files by name, not through an index. The fact that every
   referenced number exists as a file suggests it opens them by name. See [roadmap.md](roadmap.md).

To find which number is which sound, listen in any player that handles `.ogg`, or find the script that plays it.
