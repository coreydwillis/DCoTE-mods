// Part of DCoTE-mods (not sucklead's code): .NET 9 ships without the Windows-1252 code page that
// sucklead's tools use (Encoding.GetEncoding(1252)); registering the provider at module load lets
// their source build and run unchanged.
using System.Runtime.CompilerServices;
using System.Text;

namespace DCoTEMods.Shared
{
    internal static class CodePages
    {
        [ModuleInitializer]
        internal static void Register() => Encoding.RegisterProvider(CodePagesEncodingProvider.Instance);
    }
}
