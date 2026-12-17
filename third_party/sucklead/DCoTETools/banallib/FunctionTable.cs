using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.IO;

namespace banallib
{
    public static class FunctionTable
    {
        //public static Dictionary<Int16, Int16> FunctionConversion = new Dictionary<Int16, Int16>();
        //public static Dictionary<Int16, string> OldFunctionValues = new Dictionary<Int16, string>();
        //public static Dictionary<Int16, string> NewFunctionValues = new Dictionary<Int16, string>();
        public static Dictionary<Int16, string> Functions = new Dictionary<Int16, string>();

        /// <summary>dcotemod: today's number for each number of the older function table (scripts with base address 605),
        /// read from functiontable-605.csv (lines of old_from,old_to,new_from).</summary>
        public static Dictionary<Int16, Int16> Older605 = new Dictionary<Int16, Int16>();

        /// <summary>dcotemod: the base address of scripts compiled against the older function table.</summary>
        public const Int16 OlderBase = 605;

        /// <summary>dcotemod: the name a call to function id gets in a script with this base address: today's name, or
        /// Function&lt;id&gt; for a number with no name, or OldFunction&lt;id&gt; for an older-table number with no match today.</summary>
        public static string NameFor(Int16 id, Int16 baseAddress)
        {
            if (baseAddress == OlderBase)
            {
                if (Older605.Count == 0)
                {
                    LoadOlder();
                }
                if (!Older605.TryGetValue(id, out Int16 today))
                {
                    return "OldFunction" + id;
                }
                id = today;
            }
            return Functions.TryGetValue(id, out string name) ? name : "Function" + id;
        }

        private static void LoadOlder()
        {
            string file = Path.Combine(AppContext.BaseDirectory, "functiontable-605.csv");
            if (!File.Exists(file))
            {
                file = "functiontable-605.csv";
            }
            if (!File.Exists(file))
            {
                return;
            }
            foreach (string line in File.ReadAllLines(file))
            {
                if (line.Trim() == "" || line.StartsWith("#"))
                {
                    continue;
                }
                string[] p = line.Split(',');
                short from = short.Parse(p[0]), to = short.Parse(p[1]), start = short.Parse(p[2]);
                for (int o = from; o <= to; o++)
                {
                    Older605[(short)o] = (short)(start + o - from);
                }
            }
        }

        public static bool LoadData()
        {
            try
            {
                //string[] lines = File.ReadAllLines("functiontable.csv");
                //string[] lines = File.ReadAllLines(@"S:\Games\Call Of Cthulhu DCoTE\Scripts\functiontable.csv");
                string[] lines = null;
                if (File.Exists(@"functiontable.csv"))
                {
                    lines = File.ReadAllLines(@"functiontable.csv");
                }
                else if (File.Exists(@"S:\workspaces\DCoTETools\SucCompiler\functiontable.csv"))
                {
                    lines = File.ReadAllLines(@"S:\workspaces\DCoTETools\SucCompiler\functiontable.csv");
                }
                else
                {
                    return false;
                }

                foreach (string line in lines)
                {
                    if (line == "")
                    {
                        continue;
                    }

                    string[] splits = line.Split(',');
                    if (splits.Length < 2
                        || splits[0].StartsWith("//"))
                    {
                        continue;
                    }

                    short functionNumber;
                    short.TryParse(splits[1], out functionNumber);

                    try
                    {
                        // dcotemod: a later line for the same name moves it to the new id, and the old id goes
                        // unnamed (data/functiontable-extra.csv corrects sucklead's table this way)
                        foreach (var old in Functions.Where(f => f.Value == splits[0] && f.Key != functionNumber).ToList())
                        {
                            Functions.Remove(old.Key);
                        }
                        Functions[functionNumber] = splits[0];
                    }
                    catch (Exception ex)
                    {
                        throw (ex);
                    }
                }
            }
            catch (Exception ex)
            {
                Console.WriteLine("Failed to load functiontable.csv {0}", ex);
                return false;
            }

            return true;
        }

    }

}
