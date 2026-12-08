# Shaders (.vso, .pso)

> The layout of the game's Direct3D 9 shaders, and what can be changed in them.

`Resources\PC\SHADERS` holds the game's 119 shaders: 86 vertex shaders (`.vso`, all `vs_1_1`) and 33 pixel shaders
(`.pso`, 32 `ps_1_1` and the Radeon water's `ps_1_4`). They are Direct3D 9 shader bytecode, compiled from assembly
(`.vsh`, `.psh`) with debug info kept, so they read back as the instructions they were written as.

The exe loads them by file name from `Resources\Pc\Shaders\` (`CoCChunkLoaderShaders`). `common.xbd`'s `SHDR` chunk
holds none of their code (it is likely the materials that pick them). So a shader file in
`<game>\mods\Resources\PC\SHADERS` should replace the game's through the mods folder, like any other loose file. Not
yet checked in the game.

## The bytecode

A stream of u32 tokens, as in the public Direct3D 9 documentation:

| Token | Meaning |
|---|---|
| First | The version: `0xFFFE0101` is `vs_1_1`, `0xFFFF0101` `ps_1_1`, `0xFFFF0104` `ps_1_4` |
| Instruction | Bit 31 clear: the opcode in the low 16 bits (bit 30 marks a co-issued pixel instruction, `+`) |
| Parameter | Bit 31 set: a register (number, type, write mask or swizzle, modifier). An instruction's parameters follow it |
| `def` (0x51) | A register, then four raw floats: a constant built into the shader |
| Comment (0xFFFE) | Its length in bits 16 to 30, then that many tokens (the debug info: source lines and file names) |
| End | `0x0000FFFF` |

`dcotemod shader show` (and the Studio's Assets > Shaders screen) disassembles a shader this way; on the game's shaders it gives the same instructions as
Microsoft's D3DX disassembler (checked on a `ps_1_1`, the `ps_1_4` and a `vs_1_1`).

## What can be changed

- **Built-in constants** (`def`): 102 of them in 83 shaders. A changed value is written into a copy of the shader at
  the same place, so the size stays the same. Examples: `BlackNWhite.pso` and `SepiaTone_Pass1.pso` `c0` are the
  weights that turn a colour into grey (0.3, 0.59, 0.11); `Fresnel.pso` `c1` and `c2` shape the water's reflection;
  `psHeatHaze` `c0` is the haze's centre.
- **A whole shader**: `dcotemod shader replace` puts your own compiled shader in its place. It must be the same kind
  (vertex or pixel) and read through to its end; it should use the same inputs and constants as the one it replaces,
  since the game sets those. Compiling `vs_1_1` and `ps_1_x` needs an older shader compiler (the DirectX SDK's
  `fxc` or `psa`/`vsa`, or D3DX9's assembler); `dcotemod` does not assemble yet.

Many effects take their strength from constants the game sets while it runs (the sepia pass blends by `c7`), so not
everything is a built-in constant.

## Related

- [Shaders screen](../studio/assets.md#shaders)
- [Mod packs: shaders](../mod-packs.md#tuning-tables-and-shaders)
- [Command reference: shaders](../commands.md#shaders)
