# Script bundles (`Scripts\*.bat`)

> The game keeps its level scripts in bundle files in `Scripts\`, one per level or cutscene.

The game keeps its level scripts in bundle files, one per level or cutscene, in the `Scripts\` folder. The extension is
`.bat`, but these are not Windows batch files. Each one is a binary container of compiled scripts, and the engine
loads the right one when it loads a level.

The GOG and Steam builds have 17 bundles:

- the ten chapters, `01_house` to `10_air_filled_tunnels`
- `06_refinery_explosion`
- six `misc` cutscene bundles

## Layout

All integers are 32-bit little-endian.

| Offset | Size | Field |
|---|---|---|
| 0 | 4 | `count`: the number of scripts in the bundle |
| 4 | 4 | `length` of script 1 in bytes |
| 8 | `length` | script 1: a whole [compiled script](script-bin.md) |
| ... | | `length` and script, repeated `count` times |

The bundle has no separate index, names, padding or checksum. Each script stores its own path in its first bytes;
see [script-bin.md](script-bin.md). When you split a bundle, that stored path tells you where to write each script.

## What this means for modding

- Rebuilding a bundle is just concatenation. The tools join unchanged scripts back byte for byte, and
  `dcotemod verify` confirms that every bundle rejoins byte-identical.
- **Order matters to us, but probably not to the engine.** The tools keep the original order (it is saved in the
  `.lst` file for each bundle) so that the rebuilt bundles can be compared with the originals. The engine probably
  finds scripts by their stored path, because one script starts another by path (for example a character's startup
  script). If so, new scripts can be added at the end of a bundle. This has not yet been tested in the game; see
  [roadmap.md](../roadmap.md).
- **Shared scripts are copied into every bundle that uses them.** Scripts used by more than one level (`general\`,
  shared AI) appear in several bundles. Editing one means rebuilding every bundle that contains it. `dcotemod build`
  does this for you. The changed `.bin` goes into each bundle whose list names it.
- `06_refinery_explosion` holds older builds of some shared scripts. They were made by an earlier version of the
  script compiler (see "Old compiler" in [script-bin.md](script-bin.md)). For that reason the tools keep that bundle
  in a separate tree.

## Tools

| Tool | Use |
|---|---|
| `dcotemod unbatch` | Uses sucklead's SucUnBatch to split a bundle, writing one `.bin` per script plus a `.lst` file |
| `dcotemod batch` | Uses sucklead's SucBatch to join `.bin` files into a bundle, in the order of a `.lst` file |

A `.lst` file is plain text. Each line is the path of one `.bin` relative to the bin folder, in bundle order.

## Related

- [Compiled scripts (.bin)](script-bin.md)
- [The script language](../scripting.md)
- [Command reference: low level](../commands.md#low-level)
