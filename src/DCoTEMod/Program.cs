// DCoTE-mods - dcotemod.exe command line entry point.
// Script unbatching, batching, decompiling and compiling are sucklead's DCoTETools (MIT, see CREDITS.md),
// compiled into this program unchanged; this file adds the workflow around them.
using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Reflection;

namespace DCoTEMods
{
    internal static class Program
    {
        private static int Main(string[] args)
        {
            if (args.Length == 0 || args[0] is "-h" or "--help" or "help")
            {
                Usage();
                return args.Length == 0 ? 1 : 0;
            }

            var opts = Options.Parse(args.Skip(1).ToArray());
            try
            {
                switch (args[0].ToLowerInvariant())
                {
                    case "game": return Commands.Game(opts);
                    case "extract": return Commands.Extract(opts);
                    case "build": return Commands.Build(opts);
                    case "install": return Commands.Install(opts);
                    case "restore": return Commands.Restore(opts);
                    case "status": return Commands.Status(opts);
                    case "verify": return Commands.Verify(opts);
                    case "unbatch": return Commands.Unbatch(opts);
                    case "batch": return Commands.Batch(opts);
                    case "decompile": return Commands.Decompile(opts);
                    case "compile": return Commands.Compile(opts);
                    case "disasm": return Commands.Disasm(opts);
                    case "functions": return Commands.Functions(opts);
                    case "sound": return Sounds.Run(opts);
                    case "version": Console.WriteLine(Version); return 0;
                    default:
                        Console.Error.WriteLine($"Unknown command '{args[0]}'. Run 'dcotemod help'.");
                        return 1;
                }
            }
            catch (ToolException ex)
            {
                Console.Error.WriteLine("ERROR: " + ex.Message);
                return 2;
            }
            catch (UnauthorizedAccessException ex)
            {
                Console.Error.WriteLine("ERROR: " + ex.Message);
                Console.Error.WriteLine("The game folder is probably under Program Files: run the command from an administrator terminal.");
                return 3;
            }
        }

        internal static string Version =>
            "dcotemod " + Assembly.GetExecutingAssembly().GetName().Version.ToString(3) +
            " (DCoTE-mods; script tools by sucklead, MIT)";

        private static void Usage()
        {
            Console.WriteLine(Version);
            Console.WriteLine(@"
Workflow (game = the folder that holds Engine\ and Scripts\; found automatically if not given):
  dcotemod game                              show the game folder that was found
  dcotemod extract [--game G] [--work W] [--force]
                                             unpack and decompile all level scripts into W (default .\work);
                                             --force replaces an existing work folder (and your edits in it)
        ... edit W\src\**\*.hfs ...
  dcotemod build   [--work W] [--add-to B]   recompile changed scripts, rebuild W\bat\*.bat;
                                             --add-to puts new .hfs files into bundle B (e.g. 04_jail_break)
  dcotemod install [--work W] [--game G]     back up the original .bat files once, copy the rebuilt ones in
  dcotemod restore [--game G]                put the original .bat files back
  dcotemod status  [--work W]                list the scripts you changed

Low level (the sucklead tool chain):
  dcotemod unbatch   <bat file|dir> <bin dir> [--lists L]   split .bat bundles into compiled .bin scripts
  dcotemod batch     <bin dir> <lst file|dir> <out dir>      join .bin scripts into .bat bundles
  dcotemod decompile <bin dir> <src dir> [files...]          .bin -> .hfs source
  dcotemod compile   <src dir> <bin dir> [files...]          .hfs source -> .bin

Sounds (files under the game's Pc Sound folder; originals kept in Pc Sound\_dcotemod_original):
  dcotemod sound replace <sound> <file.ogg>  replace a sound; <sound> is an SFX number or a path like Voice\...\x.ogg
  dcotemod sound restore <sound> | --all     put originals back
  dcotemod sound list                        sounds currently replaced
  dcotemod sound find <sound> [--work W]     scripts that play it

Inspection:
  dcotemod disasm <file.bin>                 header, values and opcodes of one compiled script
  dcotemod functions [filter]                the script function table (name, number)
  dcotemod verify [--game G]                 round-trip test of the tool chain on the game's scripts

Any command: --verbose shows the sucklead tools' own output.
");
        }
    }

    internal sealed class ToolException : Exception
    {
        public ToolException(string message) : base(message) { }
    }

    /// <summary>--name value pairs and positional arguments.</summary>
    internal sealed class Options
    {
        public readonly List<string> Positional = new List<string>();
        private readonly Dictionary<string, string> named = new Dictionary<string, string>(StringComparer.OrdinalIgnoreCase);

        public static Options Parse(string[] args)
        {
            var o = new Options();
            for (int i = 0; i < args.Length; i++)
            {
                if (args[i].StartsWith("--"))
                {
                    string key = args[i].Substring(2);
                    string value = i + 1 < args.Length && !args[i + 1].StartsWith("--") ? args[++i] : "true";
                    o.named[key] = value;
                }
                else
                {
                    o.Positional.Add(args[i]);
                }
            }
            return o;
        }

        public string Get(string name, string fallback = null) => named.TryGetValue(name, out var v) ? v : fallback;
        public bool Flag(string name) => named.ContainsKey(name);

        public string Arg(int index, string what)
        {
            if (index >= Positional.Count)
                throw new ToolException("missing argument: " + what);
            return Positional[index];
        }
    }
}
