using System;
using System.IO;
using System.Linq;
using System.Security.Cryptography;
using System.Text;
using System.Threading;
using System.Xml.Linq;
using DCoTEMods.Packs;

namespace DCoTEMods
{
    internal static class LevelRun
    {
        internal const string StartLevel = "StartupLoading/GameStartLevel";
        private const string CityOfDreams = "MISC01_CITY_OF_DREAMS_01";

        internal static bool CanStart(XElement level) =>
            level != null && ((string)level.Element("HideInRelease"))?.Trim() != "1" &&
            ((string)level.Element("ID"))?.Trim() != "999" &&
            !string.Equals(((string)level.Element("Name"))?.Trim(), "LOADING_SCREEN_DUMMY", StringComparison.OrdinalIgnoreCase);

        internal static void ValidateStart(string levelsXml, string id)
        {
            if (string.Equals(id, CityOfDreams, StringComparison.OrdinalIgnoreCase))
                throw new ToolException($"Game Start Level '{id}' can crash when started directly. Choose another level or reset this setting.");
            var level = XElement.Parse(levelsXml).Elements("Level").FirstOrDefault(e =>
                string.Equals(((string)e.Element("Name"))?.Trim(), id, StringComparison.Ordinal));
            if (string.IsNullOrWhiteSpace(id) || !CanStart(level))
                throw new ToolException($"Game Start Level '{id}' is not a playable level ID in Levels.xml. Use Startup > Reset Value for the original start.");
        }

        // Hold this handle for the entire test run. Another Studio cannot apply settings over the temporary file.
        public static Mutex Lock(string game)
        {
            string key = Convert.ToHexString(SHA256.HashData(Encoding.UTF8.GetBytes(Path.TrimEndingDirectorySeparator(game).ToUpperInvariant())));
            var mutex = new Mutex(true, "DCoTEModStudio.Run." + key, out bool owned);
            if (owned) return mutex;
            mutex.Dispose();
            throw new ToolException("Another Studio run is still using this game folder.");
        }

        internal static int WithOverride(string game, string exe, string background, Func<int> run)
        {
            string LevelXml(string name)
            {
                string file = Path.Combine(Game.ModsDir(game), SettingsXml.OverlayPath(name));
                return File.Exists(file) ? SettingsXml.Encoding.GetString(File.ReadAllBytes(file)) : SettingsXml.ReadFromExe(exe, name);
            }

            // The picker lists Backgrounds folders. The game uses the corresponding internal level Name.
            string levelsXml = LevelXml("Levels");
            string level = XElement.Parse(levelsXml).Elements("Level")
                .FirstOrDefault(e => string.Equals(((string)e.Element("BackgroundPath"))?.Trim(), background, StringComparison.OrdinalIgnoreCase))
                ?.Element("Name")?.Value.Trim();
            if (string.IsNullOrEmpty(level))
                throw new ToolException($"'{background}' has no matching start level in Levels.xml.");
            ValidateStart(levelsXml, level);

            string path = Path.Combine(Game.ModsDir(game), SettingsXml.OverlayPath("settings"));
            byte[] previous = File.Exists(path) ? File.ReadAllBytes(path) : null;
            string original = SettingsXml.ReadFromExe(exe, "settings");
            string text = previous == null ? original : SettingsXml.Encoding.GetString(previous);
            if (SettingsXml.Get(text, StartLevel) != null)
                text = SettingsXml.Set(text, StartLevel, level);
            else
            {
                var root = XElement.Parse(text, LoadOptions.PreserveWhitespace);
                var startup = root.Element("StartupLoading");
                if (startup == null)
                {
                    startup = new XElement("StartupLoading");
                    root.Add(startup);
                }
                startup.SetElementValue("GameStartLevel", level);
                text = root.ToString(SaveOptions.DisableFormatting);
            }

            byte[] temporary = SettingsXml.Encoding.GetBytes(SettingsXml.Fit("settings", text, SettingsXml.Encoding.GetByteCount(original)));
            Directory.CreateDirectory(Path.GetDirectoryName(path));
            WriteSettings(path, temporary);
            try
            {
                Console.WriteLine($"Choose New Game to start at {level} for this run.");
                return run();
            }
            finally
            {
                if (previous == null) File.Delete(path);
                else WriteSettings(path, previous);
            }
        }

        private static void WriteSettings(string path, byte[] contents)
        {
            string file = path + "." + Guid.NewGuid().ToString("N") + ".tmp";
            try
            {
                File.WriteAllBytes(file, contents);
                File.Move(file, path, true);
            }
            finally { File.Delete(file); }
        }
    }
}
