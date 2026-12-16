// DCoTE-mods - prints one compiled script (.bin): header, value table and opcodes.
// Parsing uses sucklead's banallib (MIT); the layout is described in docs/formats/script-bin.md.
using System;
using System.IO;
using System.Linq;
using System.Text;
using banallib;

namespace DCoTEMods
{
    internal static class Disassembler
    {
        public static string Disassemble(string binFile)
        {
            string cwd = Directory.GetCurrentDirectory();
            ParsedContent pc;
            try
            {
                Directory.SetCurrentDirectory(Toolchain.ToolDir);
                if (banallib.FunctionTable.Functions.Count == 0)
                    banallib.FunctionTable.LoadData();
                var bin = new BinFile(Path.GetFullPath(Path.Combine(cwd, binFile)));
                if (!bin.Load())
                    throw new ToolException("cannot read " + binFile);
                pc = bin.Parse();
            }
            finally
            {
                Directory.SetCurrentDirectory(cwd);
            }

            var sb = new StringBuilder();
            sb.AppendLine($"script        {pc.ScriptName}");
            sb.AppendLine($"opcodes       {pc.LengthOfOpCodes} bytes at 0x{pc.StartOfOpCodes:X}");
            sb.AppendLine($"values        {pc.NumberOfValues} at 0x{pc.StartOfValues:X}, base address {pc.BaseAddress}{(pc.IsOldFile ? " (old compiler)" : "")}{(pc.BaseAddress == banallib.FunctionTable.OlderBase ? " (the older function table: see docs/research.md)" : "")}");
            sb.AppendLine();
            sb.AppendLine("values:");
            foreach (Value v in pc.ValuesList)
                sb.AppendLine($"  [{v.Address}] {Describe(v)}");
            sb.AppendLine();
            sb.AppendLine("code:");
            foreach (Operation op in pc.OpCodeList)
            {
                string arg = "";
                if (op.DataIndex != null)
                {
                    short x = op.DataIndex.Value;
                    if (op.OpCode == OpCodeType.OP_PUSH && op.DataIndex.IsFunctionPointer)
                        arg = FunctionText(x, pc.BaseAddress);
                    else if (op.OpCode == OpCodeType.OP_PUSH || op.OpCode == OpCodeType.OP_GETTOP)
                    {
                        var v = pc.ValuesList.FirstOrDefault(val => val.Address == x);
                        arg = v != null ? $"[{x}] {Describe(v)}" : $"[{x}]";
                    }
                    else
                        arg = x.ToString();
                }
                sb.AppendLine($"  {op.Address,6}  {op.OpCode,-26} {arg}");
            }
            return sb.ToString();
        }

        /// <summary>A function number and its name. In a script of the older function table (base address 605) it also
        /// gives today's number, from data/functiontable-605.csv.</summary>
        internal static string FunctionText(short x, short baseAddress)
        {
            if (baseAddress == banallib.FunctionTable.OlderBase)
            {
                string older = banallib.FunctionTable.NameFor(x, baseAddress);
                if (older.StartsWith("OldFunction"))
                    return $"fn {x} (older table, no match today)";
                short today = banallib.FunctionTable.Older605[x];
                return $"fn {x} (today {today}) {older}";
            }
            return banallib.FunctionTable.Functions.TryGetValue(x, out var name) ? $"fn {x} {name}" : $"fn {x} (unknown)";
        }

        private static string Describe(Value v)
        {
            string sub = string.Join(", ", v.SubValues.Select(s => s is string str ? "\"" + str + "\"" : s?.ToString()));
            string who = v.IsMe ? " (Me)" : v.IsPlayer ? " (Player)" : "";
            switch (v.DataType)
            {
                case DataTypeType.Float:
                    return "Float " + BitConverter.Int32BitsToSingle(Convert.ToInt32(v.SubValues[0])).ToString("R");
                case DataTypeType.Int:
                    return "Int " + v.SubValues[0];
                case DataTypeType.Point:
                case DataTypeType.Quaternion:
                    return $"{v.DataType}(" + string.Join(", ", v.SubValues.Select(s => BitConverter.Int32BitsToSingle(Convert.ToInt32(s)).ToString("R"))) + ")";
                default:
                    return $"{v.DataType}{who} {sub}";
            }
        }
    }
}
