using System;
using System.IO;
using System.Linq;
using System.Runtime.InteropServices;
using System.Text;

namespace DCoTEMods
{
    internal static class ShaderCompiler
    {
        [DllImport("d3dcompiler_47.dll", ExactSpelling = true)]
        [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        private static extern int D3DAssemble(byte[] source, UIntPtr bytes, [MarshalAs(UnmanagedType.LPStr)] string name,
            IntPtr defines, IntPtr includes, uint flags, out IntPtr code, out IntPtr errors);

        [DllImport("d3dcompiler_47.dll", ExactSpelling = true)]
        [DefaultDllImportSearchPaths(DllImportSearchPath.System32)]
        private static extern int D3DCompile(byte[] source, UIntPtr bytes, [MarshalAs(UnmanagedType.LPStr)] string name,
            IntPtr defines, IntPtr includes, [MarshalAs(UnmanagedType.LPStr)] string entry,
            [MarshalAs(UnmanagedType.LPStr)] string profile, uint flags, uint effectFlags, out IntPtr code, out IntPtr errors);

        [UnmanagedFunctionPointer(CallingConvention.StdCall)]
        private delegate IntPtr BufferPointer(IntPtr blob);
        [UnmanagedFunctionPointer(CallingConvention.StdCall)]
        private delegate UIntPtr BufferSize(IntPtr blob);

        private static byte[] ReadBlob(IntPtr blob)
        {
            if (blob == IntPtr.Zero) return Array.Empty<byte>();
            IntPtr vt = Marshal.ReadIntPtr(blob);
            var data = Marshal.GetDelegateForFunctionPointer<BufferPointer>(Marshal.ReadIntPtr(vt, 3 * IntPtr.Size));
            var size = Marshal.GetDelegateForFunctionPointer<BufferSize>(Marshal.ReadIntPtr(vt, 4 * IntPtr.Size));
            var bytes = new byte[checked((int)size(blob).ToUInt64())];
            Marshal.Copy(data(blob), bytes, 0, bytes.Length);
            return bytes;
        }

        public static byte[] ReadSource(string file)
        {
            if (!File.Exists(file) || new FileInfo(file).Length > 1024 * 1024)
                throw new ToolException("Select a shader source file of at most 1 MB.");
            // Decoding first also removes any UTF-8 or UTF-16 file marker.
            return Encoding.UTF8.GetBytes(File.ReadAllText(file));
        }

        public static byte[] Compile(string file, byte[] source, bool pixel, string profile = null, string entry = "main")
        {
            if (!OperatingSystem.IsWindows())
                throw new ToolException("Shader compilation needs the Windows Direct3D shader compiler. You can still import compiled shaders.");
            bool hlsl = Path.GetExtension(file).Equals(".hlsl", StringComparison.OrdinalIgnoreCase);
            if (!hlsl && profile != null)
                throw new ToolException("Assembly source declares its shader model on the first line.");
            if (hlsl)
            {
                string stage = pixel ? "ps" : "vs";
                profile ??= stage + "_2_0";
                if (!new[] { stage + "_2_0", stage + "_3_0" }.Contains(profile, StringComparer.OrdinalIgnoreCase))
                    throw new ToolException("Use a Direct3D 9 profile for the selected shader stage: " + stage + "_2_0 or " + stage + "_3_0.");
            }
            IntPtr code = IntPtr.Zero, errors = IntPtr.Zero;
            try
            {
                var size = new UIntPtr((uint)source.Length);
                int hr = hlsl
                    ? D3DCompile(source, size, file, IntPtr.Zero, IntPtr.Zero, entry, profile, 0, 0, out code, out errors)
                    : D3DAssemble(source, size, file, IntPtr.Zero, IntPtr.Zero, 0, out code, out errors);
                if (hr < 0 || code == IntPtr.Zero)
                    throw new ToolException($"Could not build {file} (0x{hr:X8}): " +
                        Encoding.UTF8.GetString(ReadBlob(errors)).TrimEnd('\0', '\r', '\n'));
                return ReadBlob(code);
            }
            catch (DllNotFoundException)
            {
                throw new ToolException("Windows shader compiler d3dcompiler_47.dll is unavailable.");
            }
            catch (EntryPointNotFoundException)
            {
                throw new ToolException("Windows shader compiler does not offer the required Direct3D 9 compiler entry point.");
            }
            finally
            {
                if (errors != IntPtr.Zero) Marshal.Release(errors);
                if (code != IntPtr.Zero) Marshal.Release(code);
            }
        }
    }
}
