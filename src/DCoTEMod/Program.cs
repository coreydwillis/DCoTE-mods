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
                if (WorldExplorer.Enabled)
                    WorldExplorer.CheckCommand(args[0].ToLowerInvariant(), opts);
                switch (args[0].ToLowerInvariant())
                {
                    case "game": return Commands.Game(opts);
                    case "run": return Commands.Run(opts);
                    case "hook": return Hook.Run(opts);
                    case "shared": return Commands.Shared(opts);
                    case "worker": return Workers.Worker(args[1]);   // internal: see Workers.cs
                    case "extract": return Commands.Extract(opts);
                    case "build": return Commands.Build(opts);
                    case "install": return Commands.Install(opts);
                    case "restore": return Commands.Restore(opts);
                    case "state": return GameState.Run(opts);
                    case "status": return Commands.Status(opts);
                    case "originals": return Commands.Originals(opts);
                    case "verify": return Commands.Verify(opts);
                    case "unbatch": return Commands.Unbatch(opts);
                    case "batch": return Commands.Batch(opts);
                    case "decompile": return Commands.Decompile(opts);
                    case "compile": return Commands.Compile(opts);
                    case "disasm": return Commands.Disasm(opts);
                    case "functions": return Commands.Functions(opts);
                    case "sound": return Sounds.Run(opts);
                    case "mods": return ModCommands.Mods(opts);
                    case "pack": return ModCommands.Pack(opts);
                    case "xml": return ModCommands.Xml(opts);
                    case "level": return Levels.Run(opts);
                    case "model": return Levels.Models(opts);
                    case "character": return CharacterStudy.Run(opts);
                    case "texture": return Textures.Run(opts);
                    case "text": return GameText.Run(opts);
                    case "tune": return Tuning.Run(opts);
                    case "table": return Tables.Run(opts);
                    case "shader": return Shaders.Run(opts);
                    case "safety": return Safety.Run(opts);
                    case "save": return SaveFiles.Run(opts);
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
            catch (DCoTEMods.Packs.ModPackException ex)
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
            catch (Exception ex)
            {
                // a bug: where it happened for a report, and what went wrong as the last line (the Studio shows it)
                Console.Error.WriteLine(ex.ToString());
                Console.Error.WriteLine($"ERROR: dcotemod failed ({ex.GetType().Name}: {ex.Message}). This is a bug: the lines above say where.");
                return 4;
            }
        }

        internal static string Version =>
            (WorldExplorer.Enabled ? "dcoteexplore " : "dcotemod ") + Assembly.GetExecutingAssembly().GetName().Version.ToString(3) +
            " (DCoTE-mods; script tools by sucklead, MIT)";

        private static void Usage()
        {
            Console.WriteLine(Version);
            if (WorldExplorer.Enabled)
            {
                Console.WriteLine("Reader for DCoTE World Explorer. Open the World Explorer app to browse your copy of the game.");
                return;
            }
            Console.WriteLine(@"
Workflow (game = the folder that holds Engine\ and Scripts\; found automatically if not given):
  dcotemod game                              show the game folder that was found
  dcotemod extract [--game G] [--work W] [--force]
                                             unpack and decompile all level scripts into W (default .\work);
                                             --force replaces an existing work folder (and your edits in it)
                                             --cache C: decompile once into C (read-only, per game version)
                                             and copy from there; later extracts only copy;
                                             --rebuild-cache makes C again first
  dcotemod shared  --cache C [--make|--rebuild] [--json]
                                             whether the shared extraction in C is there for this game;
                                             --make makes it, --rebuild makes it again
        ... edit W\src\**\*.hfs ...
  dcotemod build   [--work W] [--add-to B]   recompile changed scripts, rebuild W\bat\*.bat;
                                             --add-to puts new .hfs files into bundle B (e.g. 04_jail_break)
  dcotemod install [--work W] [--game G]     put the rebuilt .bat files that differ from the game's into
                                             <game>\mods\Scripts (read through the DCoTE Launcher or DCoTEHook)
  dcotemod restore [--game G]                remove them again
  dcotemod state [reset|save D|load D|switch D|unknown]
                                             the game's changes per project: reset to the game as it shipped,
                                             keep and put back a project's changes, or list files no project made
  dcotemod run     [--game G] [--work W] [--start-level BACKGROUND]
                                             start the game, applying project settings if --work is set.
                                             On macOS and Linux, with DCoTE Recomp from the installed DCoTE
                                             Launcher, or the program that --recomp names.
                                             --start-level keeps the New Game override until the game closes.
  dcotemod hook    [--game G] [--install]    how the game hook (CoCHD.asi, which makes the game read the mods
                                             folder) compares with the one dcotemod carries; --install puts it in
  dcotemod status  [--work W]                list the scripts you changed
  dcotemod originals --out DIR [--work W]    write the game's own text of each script you changed to DIR
  dcotemod safety  [--work W] [--levels L,M] [--skip a.hfs,b.hfs] [--dry-run]
                                             add checks so scripts skip steps on characters who are dead or
                                             gone (and end loops waiting on them) instead of crashing

Low level (the sucklead tool chain):
  dcotemod unbatch   <bat file|dir> <bin dir> [--lists L]   split .bat bundles into compiled .bin scripts
  dcotemod batch     <bin dir> <lst file|dir> <out dir>      join .bin scripts into .bat bundles
  dcotemod decompile <bin dir> <src dir> [files...]          .bin -> .hfs source
  dcotemod compile   <src dir> <bin dir> [files...]          .hfs source -> .bin

Sounds (files under the game's Pc Sound folder; originals kept in Pc Sound\_dcotemod_original):
  dcotemod sound replace <sound> <file>      replace a sound; <sound> is an SFX number or a path like Voice\...\x.ogg.
                                             <file> is .ogg, .wav, .mp3, .flac, .m4a, .aac, .wma or .aiff, and is
                                             converted to the sound's own format. Options: --match-volume,
                                             --gain dB, --quality 0-1
  dcotemod sound convert <in> <out.ogg>      convert an audio file to Ogg Vorbis: --like <sound> (its channels and
                                             rate), --channels 1|2, --rate Hz, --quality 0-1, --gain dB,
                                             --match-volume (with --like)
  dcotemod sound restore <sound> | --all     put originals back
  dcotemod sound list                        sounds currently replaced
  dcotemod sound find <sound> [--work W]     scripts that play it
  dcotemod sound info [<sound>] [--out F]    a voice line's words, the scripts and sound banks that use a sound,
                                             and your note; without <sound>, all of them as JSON
  dcotemod sound note <sound> [text]         save (or clear) your note for a sound
  dcotemod sound catalog [--out DIR]         write the public sound catalog (docs\sound-catalog), no game text
  dcotemod sound bank add <sound> --level L  add a sound to a level's sound bank (copied from a level that has it;
                                             --from L picks which). A level plays only the SFX in its own bank
                                             and COMMON. Original kept in Pc Sound\_dcotemod_original\XACT
  dcotemod sound bank restore --level L | --all   put a level's sound bank back
  dcotemod sound bank list                   sound banks changed

Game text (subtitles, descriptions; an edited copy of the archive goes in <game>\mods\Resources\Xbox):
  dcotemod text list [--filter F] [--spoken] [--changed] [--json]
                                             every line: id, spoken, changed, archives, text
  dcotemod text get <id>                     one line's text
  dcotemod text set <id> <text> [--work W]   change a line (a voice line's id is its sound's number)
  dcotemod text reset <id> | --all           put the game's text back

Mod packs (folders in <game>\mods\ModPacks, see docs/mod-packs.md; the DCoTE Launcher has a Mods page for these):
  dcotemod mods [list]                       the packs found, [x] = enabled
  dcotemod mods enable|disable <id>...       turn packs on or off (later packs in the list win)
  dcotemod mods move <id> up|down            change the order
  dcotemod mods import <zip>                 add a pack someone shared (left off)
  dcotemod mods apply                        write the enabled packs into <game>\mods (the launcher does this on Play)
  dcotemod mods clear                        remove what apply wrote
  dcotemod pack new <id> [--name N]          an empty pack to fill by hand
  dcotemod pack export --name N [--id I] [--author A] [--description D] [--version V] [--attribution C]
                       [--ai-art yes|no [--ai-note TEXT]] [--logo PICTURE|--no-logo]
                       [--new-game] [--no-scripts|--no-settings|--no-sounds|--no-levels|--no-textures] [--out DIR]
                                             a pack from your work: script edits, new scripts, settings, sounds,
                                             textures, moved props, text, collision, use points, tables and
                                             shaders, never the game's own files
  dcotemod pack logo <picture>               whether a picture can be a pack's logo (PNG or JPEG, 64 to 512
                                             pixels, near square, at most 512 KB)

Settings XMLs built into the game's exe (weapons, inventory, AI, ...):
  dcotemod xml list                          their names
  dcotemod xml dump <name>|--all [--out DIR] print or save them (for reading; they are the game's, don't share them)
  dcotemod xml values <name>|--all [--original]
                                             every value: path, value, comment (with your tweaks unless --original)
  dcotemod xml get <name> <path>             one value, e.g. xml get Inventory tommygunammo/Max_Quantity
  dcotemod xml set <name> <path> <value> [--reset]
                                             keep a tweak in the work folder (pack export puts it in a pack)

Difficulty and enemies (numbers in the shared scripts of the work folder, see docs/difficulty.md):
  dcotemod tune [list] [--json]              every value: player damage, difficulty steps, enemy stats, AI senses
  dcotemod tune set <id> <value> [<id> <value>...]
  dcotemod tune reset <id>... | --all        back to the game's values
  dcotemod tune presets                      ready-made sets: default, story, mythos-plus, glass-cannon, sharp-senses
  dcotemod tune preset <name>                apply one (starting from the game's values)

Tuning tables (the curves in common.xbd the game reads numbers through: fall damage, recoil, aiming, stamina,
bleeding, gamma, camera shakes; see docs/formats/io-tables.md):
  dcotemod table list [--all] [--json]       the named tables (--all: all 148): number, name, size, ranges
  dcotemod table get <table> [--csv]         its values, input and output
  dcotemod table set <table> [--scale K] [--add A] [--points X:Y,X:Y] [--work W]
                                             change its outputs, or give your own curve
  dcotemod table reset <table> | --all       the game's table again

Shaders (Resources\PC\SHADERS: vs_1_1, ps_1_1, ps_1_4; a copy in the mods folder replaces one):
  dcotemod shader list [--json]              each shader, its model, size and built-in constants
  dcotemod shader show <name>                its instructions (for reading on your own PC)
  dcotemod shader def <name> c<N> X,Y,Z,W    change a built-in constant, e.g. BlackNWhite c0 (the grey weights)
  dcotemod shader replace <name> <file>      your own compiled shader in its place
  dcotemod shader compile <name> <source>    build .hlsl or assembly on Windows and use it in mods
      [--profile ps_2_0|ps_3_0|vs_2_0|vs_3_0] [--entry main]  HLSL options
  dcotemod shader export <zip> --name NAME   export current shader edits as a shader-only pack
  dcotemod shader export-file <name> <out>   export one of your compiled replacements as a loose file
  dcotemod shader example <variant>         add xbox-lightmaps, xbox-lighting or xbox-soft to the Mods library
  dcotemod shader reset <name> | --all       the game's shader again

Save files (read only; Documents\Bethesda\Call of Cthulhu\<save>\Progress.Data):
  dcotemod save info <file|folder> [--json] [--all] [--globals]
                                             the models and characters in a save: statuses set by scripts,
                                             event responses and PreferredWeapon; --all lists every built-in
                                             status, --globals the scripts' global floats, ints and points

Levels and models (converted to glTF .glb for Blender or any glTF viewer; the files hold the game's art, so
keep them on your own PC):
  dcotemod level list                        the levels with geometry (the Backgrounds folders)
  dcotemod level info <level>                rooms, shapes and textures
  dcotemod level export <level> [--out F] [--rooms 1,2] [--no-objects] [--no-textures] [--scale S]
                                             the level's rooms and props as one .glb (scale 0.01 = metres)
  dcotemod level textures <level> --out DIR  the level's textures as PNG files
  dcotemod level names <level> [--all]       its doors, pickups and other named objects, by prop id
  dcotemod level uses <level> [--moved]      the spots the player can use, with their scripts
  dcotemod level uses <level> --add X,Y,Z --script PATH [--name N] | --set N [--at X,Y,Z] [--script P] | --drop N|all
                                             add a use point of your own, change or remove it
  dcotemod level collision <level> [--points|--obj F|--import F|--reset|--shapes|--pieces|--check]
                                             the collision: list, export, your own, added shapes, loose pieces
  dcotemod level collision <level> --shape-add KIND,X,Y,Z,SX,SY,SZ[,YAW] | --shape-set N,... | --shape-remove N|all
                                             add a box, cylinder, ramp, panel or cut (centimetres)
  dcotemod level collision <level> --piece-set ID,DX,DY,DZ[,YAW] | --piece-remove ID | --piece-reset ID|all
                                             move, remove or put back a loose collision piece
  dcotemod model list [<archive>]            the object archives, or the objects in one
  dcotemod model export <archive> <n,n|all> [--out F] [--no-textures] [--scale S]
                                             objects as a .glb
  dcotemod model places <level> [--pieces] [--rooms]
                                             where each prop and item is
  dcotemod model tree <level> <n>            a prop's nodes
  dcotemod model move <level> <id> --by X,Y,Z [--turn DEG] [--scale F] | --set X,Y,Z,DEG[,F[,TILT,ROLL]]
                                             move a prop (n), item (n.k), room part (R..), use point (U<n>),
                                             or a copy (C<n>-<k>); --remove, --restore, --reset, --all
  dcotemod model moves [--json]              what is moved so far
  dcotemod character bodies [--json]         every character body (class:variant) and the levels that hold it
  dcotemod character study <level> <c:v> [--json]
                                             what a level's archive holds for one body (for issue #38)
  dcotemod character compare <level> <c:v> <level> <c:v> [--json]
                                             two bodies' skeletons and animation pairs side by side
  dcotemod character donors <level> <c:v> [<level>...] [--json]
                                             bodies in other levels that can lend this one animations
  dcotemod character copy <from level> <c:v> <to level>|all --donor <c:v>|auto [--as <c:v>]
                                             put a body in another level (or every level), with the
                                             animations of a body there (auto: the one with most of its actions)
  dcotemod character copies [--json]         the bodies copied into other levels
  dcotemod character uncopy <to level> <c:v>|all, or uncopy all [<c:v>]
                                             take copied bodies out again

Textures (edited copies go to <game>\mods\<same path>; the game's own files are not changed):
  dcotemod texture list                      the files that hold textures (levels, objects, menus, fonts)
  dcotemod texture info <file>               its textures: id, width, height, format, mip levels, bytes
  dcotemod texture export <file> --out DIR [--ids 1,2]
                                             textures as PNG files
  dcotemod texture replace <file> <id> <image.png|.tga> [--work W]
                                             replace one, in the original's size and format; --work keeps the
                                             picture in W\textures
  dcotemod texture restore <file> [<id>] | --all
  dcotemod texture changed                   the textures replaced
  dcotemod texture users <file>              the props and characters that use each texture
  dcotemod texture scan --out FILE           what each texture looks like and the writing on it (Windows text
                                             recognition), as JSON; --files A,B, --rescan, --no-ocr

Inspection:
  dcotemod disasm <file.bin>                 header, values and opcodes of one compiled script
  dcotemod functions [filter]                the script function table (name, number)
  dcotemod functions --signatures [--work W] how the extracted scripts call each function, as JSON
  dcotemod verify [--game G] [--bundles B]   round-trip test of the tool chain on the game's scripts (or bundles B)

Any command: --verbose shows the sucklead tools' own output. dcotemod version prints the version.
Documentation: https://github.com/coreydwillis/DCoTE-mods/tree/main/docs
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
