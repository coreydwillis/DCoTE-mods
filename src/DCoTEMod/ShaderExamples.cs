using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using System.Text;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal static class ShaderExamples
    {
        private static string Source(string name)
        {
            using var stream = Assembly.GetExecutingAssembly().GetManifestResourceStream("ShaderExamples." + name)
                ?? throw new ToolException("Missing shader example: " + name);
            using var reader = new StreamReader(stream);
            return reader.ReadToEnd();
        }

        public static void InstallPack(string game, string variant)
        {
            string label = variant switch {
                "xbox-lightmaps" => "Xbox lightmaps",
                "xbox-lighting" => "Xbox lightmaps and characters",
                "xbox-soft" => "Xbox lightmaps and softer characters",
                _ => throw new ToolException("Choose xbox-lightmaps, xbox-lighting or xbox-soft.")
            };
            var lib = new ModLibrary(game);
            string id = "cocfix-" + variant;
            string folder = Path.Combine(lib.Root, id);
            if (Directory.Exists(folder) || File.Exists(folder))
                throw new ToolException(label + " already exists in the Mods library.");

            // Compile and validate the complete set before writing anything into the library.
            var result = new Dictionary<string, byte[]>();
            foreach (string stem in new[] { "BackgroundDiffuseLmap", "BackgroundDiffuseLmapDetail" }) {
                string file = stem + ".psh";
                Add(stem + ".pso", file, Source(file));
            }
            if (variant != "xbox-lightmaps") {
                foreach (string stem in new[] { "SkinningBump_0", "SkinningBump_0_Damage", "SkinningBumpSpec_16", "SkinningBumpSpec_16_Damage" }) {
                    bool soft = variant == "xbox-soft";
                    string defines = "#define SIGNED_NDL 1\n#define SPECULAR 1\n#define SPEC_POWER 16.0\n"
                        + "#define OVERBRIGHT " + (soft ? "0.5" : "1.0") + "\n"
                        + "#define SPEC_STRENGTH " + (soft ? "0.25" : "1.0") + "\n"
                        + "#define HAS_SPEC " + (stem.Contains("Spec") ? "1" : "0") + "\n"
                        + "#define HAS_DAMAGE " + (stem.EndsWith("_Damage", StringComparison.Ordinal) ? "1" : "0") + "\n";
                    Add(stem + ".pso", "Skinning.hlsl", defines + Source("Skinning.hlsl"));
                }
            }
            var pack = new ModPack {
                Id = id, Folder = folder, Name = label, Version = "1.0", Author = "cerwym (CoCFix)",
                Attribution = "Adapted from CoCFix by Peter Lockett (MIT). https://github.com/cerwym/CoCFix",
                Description = "Shader example for the PC game. Glow and movable-object shaders are left to the game's lighting setting."
            };
            foreach (var kv in result) {
                Shaders.WritePackShader(pack, kv.Key, kv.Value);
                pack.Changes.Add("Shader replaced: " + kv.Key);
            }
            File.WriteAllText(Path.Combine(folder, "CoCFix-LICENSE.txt"), Source("CoCFix-LICENSE.txt"));
            pack.Save();
            Console.WriteLine("Added " + label + " to the Mods library. Select it in the launcher's Graphics page.");

            void Add(string target, string file, string source)
            {
                string stock = Shaders.Find(game, target);
                byte[] bytes = ShaderCompiler.Compile(file, Encoding.UTF8.GetBytes(source), pixel: true);
                Shaders.CheckReplacement(stock, bytes);
                result.Add(Path.GetFileName(stock), bytes);
            }
        }
    }
}
