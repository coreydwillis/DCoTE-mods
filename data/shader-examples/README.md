# Xbox lighting shader examples

These Direct3D 9 sources are adapted from [CoCFix](https://github.com/cerwym/CoCFix) by Peter Lockett (cerwym).
The MIT notice accompanies them.

- `BackgroundDiffuseLmap.psh` and `BackgroundDiffuseLmapDetail.psh` assemble as pixel shader 1.1. Use each on
  its matching game shader.
- `Skinning.hlsl` compiles as pixel shader 2.0. Its defaults target `SkinningBump_0.pso`. For another listed
  material, set `HAS_SPEC` for a specular variant and `HAS_DAMAGE` for a damage variant. The glow material is
  outside this example.

In **Assets > Shaders**, **Add Xbox example** builds a shader pack you can select in the launcher's
**Graphics > Shader pack** control. The **softer characters** example lowers overbright and specular strength.
The examples change lightmaps and, where selected, character shaders. They do not include CoCFix's
movable-object vertex transformation. Choose **PC** in the launcher's separate **Lighting** control to compare
the packs against the stock game.
