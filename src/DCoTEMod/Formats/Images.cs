// DCoTE-mods - image helpers for the level and model converter: DDS (DXT1, DXT3, DXT5 and 32-bit RGBA) to
// RGBA pixels, and RGBA pixels to PNG.
using System;
using System.IO;
using System.IO.Compression;

namespace DCoTEMods.Formats
{
    internal sealed class RgbaImage
    {
        public int Width, Height;
        public byte[] Pixels; // RGBA, rows top to bottom

        /// <summary>How the alpha channel is used: 0 = opaque, 1 = cut-out (mostly 0 or 255), 2 = blended.</summary>
        public int AlphaKind()
        {
            int partial = 0, clear = 0;
            for (int i = 3; i < Pixels.Length; i += 4)
            {
                byte a = Pixels[i];
                if (a < 250)
                {
                    clear++;
                    if (a > 8) partial++;
                }
            }
            if (clear == 0)
                return 0;
            return partial * 4 < clear ? 1 : 2;
        }
    }

    internal static class Dds
    {
        /// <summary>Decodes the top mip level of a DDS file.</summary>
        public static RgbaImage Decode(ReadOnlySpan<byte> dds)
        {
            if (dds.Length < 128 || dds[0] != 'D' || dds[1] != 'D' || dds[2] != 'S' || dds[3] != ' ')
                throw new ToolException("not a DDS image");
            int height = BitConverter.ToInt32(dds.Slice(12, 4));
            int width = BitConverter.ToInt32(dds.Slice(16, 4));
            int pfFlags = BitConverter.ToInt32(dds.Slice(80, 4));
            string fourCC = System.Text.Encoding.ASCII.GetString(dds.Slice(84, 4));
            int bits = BitConverter.ToInt32(dds.Slice(88, 4));
            if (width <= 0 || height <= 0 || width > 8192 || height > 8192)
                throw new ToolException($"DDS image of unusual size {width}x{height}");
            var img = new RgbaImage { Width = width, Height = height, Pixels = new byte[width * height * 4] };
            var data = dds.Slice(128);
            if ((pfFlags & 4) != 0)
            {
                int kind = fourCC switch { "DXT1" => 1, "DXT2" => 3, "DXT3" => 3, "DXT4" => 5, "DXT5" => 5, _ => 0 };
                if (kind == 0)
                    throw new ToolException($"DDS format {fourCC} is not supported");
                DecodeBlocks(data, img, kind);
            }
            else if (bits == 32)
            {
                // A8R8G8B8 (stored B, G, R, A)
                int n = width * height;
                if (data.Length < n * 4)
                    throw new ToolException("DDS image is cut short");
                for (int i = 0; i < n; i++)
                {
                    img.Pixels[i * 4] = data[i * 4 + 2];
                    img.Pixels[i * 4 + 1] = data[i * 4 + 1];
                    img.Pixels[i * 4 + 2] = data[i * 4];
                    img.Pixels[i * 4 + 3] = data[i * 4 + 3];
                }
            }
            else
                throw new ToolException($"DDS images with {bits} bits per pixel are not supported");
            return img;
        }

        private static void DecodeBlocks(ReadOnlySpan<byte> data, RgbaImage img, int kind)
        {
            int bw = (img.Width + 3) / 4, bh = (img.Height + 3) / 4;
            int blockSize = kind == 1 ? 8 : 16;
            if (data.Length < bw * bh * blockSize)
                throw new ToolException("DDS image is cut short");
            Span<byte> colors = stackalloc byte[16];
            Span<byte> alpha = stackalloc byte[16];
            int at = 0;
            for (int by = 0; by < bh; by++)
            {
                for (int bx = 0; bx < bw; bx++, at += blockSize)
                {
                    var block = data.Slice(at, blockSize);
                    var colorBlock = kind == 1 ? block : block.Slice(8);
                    if (kind == 3)
                    {
                        for (int i = 0; i < 16; i++)
                        {
                            int nib = (block[i / 2] >> ((i & 1) * 4)) & 15;
                            alpha[i] = (byte)(nib * 17);
                        }
                    }
                    else if (kind == 5)
                        Dxt5Alpha(block, alpha);
                    else
                        alpha.Fill(255);

                    ushort c0 = (ushort)(colorBlock[0] | colorBlock[1] << 8);
                    ushort c1 = (ushort)(colorBlock[2] | colorBlock[3] << 8);
                    Rgb565(c0, colors, 0);
                    Rgb565(c1, colors, 4);
                    bool fourColors = kind != 1 || c0 > c1;
                    for (int k = 0; k < 3; k++)
                    {
                        if (fourColors)
                        {
                            colors[8 + k] = (byte)((2 * colors[k] + colors[4 + k]) / 3);
                            colors[12 + k] = (byte)((colors[k] + 2 * colors[4 + k]) / 3);
                        }
                        else
                        {
                            colors[8 + k] = (byte)((colors[k] + colors[4 + k]) / 2);
                            colors[12 + k] = 0;
                        }
                    }
                    colors[3] = colors[7] = colors[11] = 255;
                    colors[15] = (byte)(fourColors ? 255 : 0);
                    uint bitsSel = (uint)(colorBlock[4] | colorBlock[5] << 8 | colorBlock[6] << 16 | colorBlock[7] << 24);
                    for (int i = 0; i < 16; i++)
                    {
                        int x = bx * 4 + (i & 3), y = by * 4 + (i >> 2);
                        if (x >= img.Width || y >= img.Height)
                            continue;
                        int sel = (int)((bitsSel >> (2 * i)) & 3);
                        int o = (y * img.Width + x) * 4;
                        img.Pixels[o] = colors[sel * 4];
                        img.Pixels[o + 1] = colors[sel * 4 + 1];
                        img.Pixels[o + 2] = colors[sel * 4 + 2];
                        img.Pixels[o + 3] = kind == 1 ? colors[sel * 4 + 3] : alpha[i];
                    }
                }
            }
        }

        private static void Dxt5Alpha(ReadOnlySpan<byte> block, Span<byte> alpha)
        {
            Span<byte> a = stackalloc byte[8];
            a[0] = block[0];
            a[1] = block[1];
            if (a[0] > a[1])
                for (int i = 1; i < 7; i++) a[i + 1] = (byte)(((7 - i) * a[0] + i * a[1]) / 7);
            else
            {
                for (int i = 1; i < 5; i++) a[i + 1] = (byte)(((5 - i) * a[0] + i * a[1]) / 5);
                a[6] = 0;
                a[7] = 255;
            }
            ulong bits = 0;
            for (int i = 0; i < 6; i++)
                bits |= (ulong)block[2 + i] << (8 * i);
            for (int i = 0; i < 16; i++)
                alpha[i] = a[(int)((bits >> (3 * i)) & 7)];
        }

        private static void Rgb565(ushort c, Span<byte> o, int at)
        {
            int r = (c >> 11) & 31, g = (c >> 5) & 63, b = c & 31;
            o[at] = (byte)(r << 3 | r >> 2);
            o[at + 1] = (byte)(g << 2 | g >> 4);
            o[at + 2] = (byte)(b << 3 | b >> 2);
        }
    }

    internal static class Png
    {
        public static byte[] Encode(RgbaImage img, bool alpha)
        {
            int channels = alpha ? 4 : 3;
            int stride = img.Width * channels;
            var raw = new byte[(stride + 1) * img.Height];
            for (int y = 0; y < img.Height; y++)
            {
                int o = y * (stride + 1);
                raw[o] = 0;
                for (int x = 0; x < img.Width; x++)
                    for (int c = 0; c < channels; c++)
                        raw[o + 1 + x * channels + c] = img.Pixels[(y * img.Width + x) * 4 + c];
                // Up filter where it helps: cheap and shrinks smooth textures
                if (y > 0)
                {
                    raw[o] = 2;
                    for (int i = stride; i >= 1; i--)
                        raw[o + i] = (byte)(raw[o + i] - (byte)Pixel(img, channels, y - 1, i - 1));
                }
            }
            byte[] z;
            using (var ms = new MemoryStream())
            {
                using (var zs = new ZLibStream(ms, CompressionLevel.Fastest, true))
                    zs.Write(raw, 0, raw.Length);
                z = ms.ToArray();
            }
            using var png = new MemoryStream();
            png.Write(new byte[] { 137, 80, 78, 71, 13, 10, 26, 10 });
            var ihdr = new byte[13];
            BigEndian(ihdr, 0, (uint)img.Width);
            BigEndian(ihdr, 4, (uint)img.Height);
            ihdr[8] = 8;
            ihdr[9] = (byte)(alpha ? 6 : 2);
            Chunk(png, "IHDR", ihdr);
            Chunk(png, "IDAT", z);
            Chunk(png, "IEND", Array.Empty<byte>());
            return png.ToArray();
        }

        private static int Pixel(RgbaImage img, int channels, int y, int i) =>
            img.Pixels[(y * img.Width + i / channels) * 4 + i % channels];

        private static void Chunk(Stream s, string type, byte[] data)
        {
            var len = new byte[4];
            BigEndian(len, 0, (uint)data.Length);
            s.Write(len);
            var head = System.Text.Encoding.ASCII.GetBytes(type);
            s.Write(head);
            s.Write(data);
            uint crc = Crc(head, 0xFFFFFFFF);
            crc = Crc(data, crc) ^ 0xFFFFFFFF;
            var c = new byte[4];
            BigEndian(c, 0, crc);
            s.Write(c);
        }

        private static uint[] table;

        private static uint Crc(byte[] data, uint crc)
        {
            if (table == null)
            {
                var t = new uint[256];
                for (uint n = 0; n < 256; n++)
                {
                    uint c = n;
                    for (int k = 0; k < 8; k++)
                        c = (c & 1) != 0 ? 0xEDB88320 ^ (c >> 1) : c >> 1;
                    t[n] = c;
                }
                table = t;
            }
            foreach (byte b in data)
                crc = table[(crc ^ b) & 0xFF] ^ (crc >> 8);
            return crc;
        }

        private static void BigEndian(byte[] b, int at, uint v)
        {
            b[at] = (byte)(v >> 24);
            b[at + 1] = (byte)(v >> 16);
            b[at + 2] = (byte)(v >> 8);
            b[at + 3] = (byte)v;
        }
    }
}
