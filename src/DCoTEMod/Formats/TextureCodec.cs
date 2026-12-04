// DCoTE-mods - image helpers for replacing textures: PNG and TGA to RGBA pixels, resizing, mip levels, DXT1/3/5
// (BC1/2/3) compression and TGA writing. The DXT encoder picks each block's end points from the block's colour
// range: fast and good enough for game textures; it is not a high-quality compressor.
using System;
using System.Collections.Generic;
using System.IO;
using System.IO.Compression;

namespace DCoTEMods.Formats
{
    internal static class PngReader
    {
        public static RgbaImage Decode(byte[] d)
        {
            byte[] sig = { 137, 80, 78, 71, 13, 10, 26, 10 };
            for (int i = 0; i < 8; i++)
                if (d.Length < 8 || d[i] != sig[i]) throw new ToolException("not a PNG image");
            int w = 0, h = 0, depth = 0, type = 0, interlace = 0;
            byte[] palette = null, trns = null;
            var idat = new MemoryStream();
            int p = 8;
            while (p + 8 <= d.Length)
            {
                int len = BE(d, p);
                string kind = System.Text.Encoding.ASCII.GetString(d, p + 4, 4);
                int at = p + 8;
                if (len < 0 || at + len > d.Length) throw new ToolException("PNG image is cut short");
                switch (kind)
                {
                    case "IHDR":
                        w = BE(d, at); h = BE(d, at + 4); depth = d[at + 8]; type = d[at + 9]; interlace = d[at + 12];
                        break;
                    case "PLTE": palette = d.AsSpan(at, len).ToArray(); break;
                    case "tRNS": trns = d.AsSpan(at, len).ToArray(); break;
                    case "IDAT": idat.Write(d, at, len); break;
                }
                if (kind == "IEND") break;
                p = at + len + 4;
            }
            if (w <= 0 || h <= 0 || w > 16384 || h > 16384) throw new ToolException("PNG image of unusual size");
            if (depth != 8 || interlace != 0)
                throw new ToolException("only 8-bit, non-interlaced PNG images can be read (save it again as a normal PNG)");
            int channels = type switch { 0 => 1, 2 => 3, 3 => 1, 4 => 2, 6 => 4, _ => throw new ToolException("unknown PNG colour type " + type) };
            int stride = w * channels;
            var raw = new byte[(stride + 1) * h];
            idat.Position = 0;
            using (var z = new ZLibStream(idat, CompressionMode.Decompress))
            {
                int got = 0, n;
                while (got < raw.Length && (n = z.Read(raw, got, raw.Length - got)) > 0) got += n;
                if (got < raw.Length) throw new ToolException("PNG image data is cut short");
            }
            var rows = new byte[stride * h];
            for (int y = 0; y < h; y++)
            {
                int filter = raw[y * (stride + 1)];
                int src = y * (stride + 1) + 1, dst = y * stride;
                for (int x = 0; x < stride; x++)
                {
                    int a = x >= channels ? rows[dst + x - channels] : 0;
                    int b = y > 0 ? rows[dst - stride + x] : 0;
                    int c = x >= channels && y > 0 ? rows[dst - stride + x - channels] : 0;
                    int v = raw[src + x];
                    switch (filter)
                    {
                        case 1: v += a; break;
                        case 2: v += b; break;
                        case 3: v += (a + b) / 2; break;
                        case 4:
                            int pp = a + b - c, pa = Math.Abs(pp - a), pb = Math.Abs(pp - b), pc = Math.Abs(pp - c);
                            v += pa <= pb && pa <= pc ? a : pb <= pc ? b : c;
                            break;
                    }
                    rows[dst + x] = (byte)v;
                }
            }
            var img = new RgbaImage { Width = w, Height = h, Pixels = new byte[w * h * 4] };
            for (int i = 0; i < w * h; i++)
            {
                int o = i * 4, s = i * channels;
                switch (type)
                {
                    case 0: img.Pixels[o] = img.Pixels[o + 1] = img.Pixels[o + 2] = rows[s]; img.Pixels[o + 3] = 255; break;
                    case 4: img.Pixels[o] = img.Pixels[o + 1] = img.Pixels[o + 2] = rows[s]; img.Pixels[o + 3] = rows[s + 1]; break;
                    case 2: img.Pixels[o] = rows[s]; img.Pixels[o + 1] = rows[s + 1]; img.Pixels[o + 2] = rows[s + 2]; img.Pixels[o + 3] = 255; break;
                    case 6: Array.Copy(rows, s, img.Pixels, o, 4); break;
                    case 3:
                        int k = rows[s];
                        if (palette == null || k * 3 + 2 >= palette.Length) throw new ToolException("PNG palette is missing");
                        img.Pixels[o] = palette[k * 3]; img.Pixels[o + 1] = palette[k * 3 + 1]; img.Pixels[o + 2] = palette[k * 3 + 2];
                        img.Pixels[o + 3] = trns != null && k < trns.Length ? trns[k] : (byte)255;
                        break;
                }
            }
            return img;
        }

        private static int BE(byte[] d, int p) => d[p] << 24 | d[p + 1] << 16 | d[p + 2] << 8 | d[p + 3];
    }

    internal static class Tga
    {
        /// <summary>Width, height and bits per pixel of a TGA file.</summary>
        public static (int Width, int Height, int Bits) Header(ReadOnlySpan<byte> d)
        {
            if (d.Length < 18) throw new ToolException("not a TGA image");
            return (d[12] | d[13] << 8, d[14] | d[15] << 8, d[16]);
        }

        /// <summary>Reads a true-colour TGA (types 2 and 10, 24 or 32 bits) or a grey one (types 3 and 11).</summary>
        public static RgbaImage Decode(ReadOnlySpan<byte> span)
        {
            byte[] d = span.ToArray(); // the local functions below can't capture a span
            var (w, h, bits) = Header(d);
            int type = d[2], bpp = bits / 8;
            bool grey = type == 3 || type == 11, rle = type >= 9;
            if (type != 2 && type != 3 && type != 10 && type != 11) throw new ToolException("TGA type " + type + " is not supported");
            if (grey ? bpp != 1 : bpp != 3 && bpp != 4) throw new ToolException("TGA with " + bits + " bits per pixel is not supported");
            var img = new RgbaImage { Width = w, Height = h, Pixels = new byte[w * h * 4] };
            int p = 18 + d[0];
            var px = new byte[4];
            int n = 0, total = w * h;
            void Put(int i)
            {
                int row = i / w, col = i % w;
                if ((d[17] & 0x20) == 0) row = h - 1 - row; // bottom-up unless the top-left flag is set
                int o = (row * w + col) * 4;
                if (grey) { img.Pixels[o] = img.Pixels[o + 1] = img.Pixels[o + 2] = px[0]; img.Pixels[o + 3] = 255; }
                else { img.Pixels[o] = px[2]; img.Pixels[o + 1] = px[1]; img.Pixels[o + 2] = px[0]; img.Pixels[o + 3] = bpp == 4 ? px[3] : (byte)255; }
            }
            void Read() { if (p + bpp > d.Length) throw new ToolException("TGA image is cut short"); for (int k = 0; k < bpp; k++) px[k] = d[p++]; }
            while (n < total)
            {
                if (!rle) { Read(); Put(n++); continue; }
                if (p >= d.Length) throw new ToolException("TGA image is cut short");
                int head = d[p++], count = (head & 127) + 1;
                if ((head & 128) != 0) { Read(); for (int k = 0; k < count && n < total; k++) Put(n++); }
                else for (int k = 0; k < count && n < total; k++) { Read(); Put(n++); }
            }
            return img;
        }

        /// <summary>An uncompressed TGA, bottom-up, of 24 or 32 bits (32 keeps alpha).</summary>
        public static byte[] Encode(RgbaImage img, int bits)
        {
            int bpp = bits == 32 ? 4 : 3;
            var o = new byte[18 + img.Width * img.Height * bpp];
            o[2] = 2;
            o[12] = (byte)img.Width; o[13] = (byte)(img.Width >> 8);
            o[14] = (byte)img.Height; o[15] = (byte)(img.Height >> 8);
            o[16] = (byte)(bpp * 8);
            o[17] = (byte)(bpp == 4 ? 8 : 0);
            int p = 18;
            for (int y = img.Height - 1; y >= 0; y--)
                for (int x = 0; x < img.Width; x++)
                {
                    int s = (y * img.Width + x) * 4;
                    o[p++] = img.Pixels[s + 2]; o[p++] = img.Pixels[s + 1]; o[p++] = img.Pixels[s];
                    if (bpp == 4) o[p++] = img.Pixels[s + 3];
                }
            return o;
        }
    }

    internal static class ImageOps
    {
        /// <summary>Resizes with bilinear sampling (after halving while the image is more than twice the size, so a
        /// big picture shrinks smoothly).</summary>
        public static RgbaImage Resize(RgbaImage img, int w, int h)
        {
            while (img.Width >= w * 2 && img.Height >= h * 2)
                img = Half(img);
            if (img.Width == w && img.Height == h)
                return img;
            var o = new RgbaImage { Width = w, Height = h, Pixels = new byte[w * h * 4] };
            for (int y = 0; y < h; y++)
            {
                float fy = Math.Max(0, (y + 0.5f) * img.Height / h - 0.5f);
                int y0 = Math.Min((int)fy, img.Height - 1), y1 = Math.Min(y0 + 1, img.Height - 1);
                float ty = fy - y0;
                for (int x = 0; x < w; x++)
                {
                    float fx = Math.Max(0, (x + 0.5f) * img.Width / w - 0.5f);
                    int x0 = Math.Min((int)fx, img.Width - 1), x1 = Math.Min(x0 + 1, img.Width - 1);
                    float tx = fx - x0;
                    for (int c = 0; c < 4; c++)
                    {
                        float a = img.Pixels[(y0 * img.Width + x0) * 4 + c], b = img.Pixels[(y0 * img.Width + x1) * 4 + c];
                        float cc = img.Pixels[(y1 * img.Width + x0) * 4 + c], dd = img.Pixels[(y1 * img.Width + x1) * 4 + c];
                        float v = (a + (b - a) * tx) * (1 - ty) + (cc + (dd - cc) * tx) * ty;
                        o.Pixels[(y * w + x) * 4 + c] = (byte)Math.Clamp((int)(v + 0.5f), 0, 255);
                    }
                }
            }
            return o;
        }

        /// <summary>The next mip level: each pixel the average of a 2x2 square.</summary>
        public static RgbaImage Half(RgbaImage img)
        {
            int w = Math.Max(1, img.Width / 2), h = Math.Max(1, img.Height / 2);
            var o = new RgbaImage { Width = w, Height = h, Pixels = new byte[w * h * 4] };
            for (int y = 0; y < h; y++)
                for (int x = 0; x < w; x++)
                {
                    int x0 = Math.Min(x * 2, img.Width - 1), x1 = Math.Min(x * 2 + 1, img.Width - 1);
                    int y0 = Math.Min(y * 2, img.Height - 1), y1 = Math.Min(y * 2 + 1, img.Height - 1);
                    for (int c = 0; c < 4; c++)
                    {
                        int s = img.Pixels[(y0 * img.Width + x0) * 4 + c] + img.Pixels[(y0 * img.Width + x1) * 4 + c]
                              + img.Pixels[(y1 * img.Width + x0) * 4 + c] + img.Pixels[(y1 * img.Width + x1) * 4 + c];
                        o.Pixels[(y * w + x) * 4 + c] = (byte)((s + 2) / 4);
                    }
                }
            return o;
        }
    }

    /// <summary>What a DDS file holds, read from its header.</summary>
    internal sealed class DdsInfo
    {
        public int Width, Height, Mips;
        public string Format; // DXT1, DXT3, DXT5 or RGBA32

        public static DdsInfo Read(ReadOnlySpan<byte> dds)
        {
            if (dds.Length < 128 || dds[0] != 'D' || dds[1] != 'D' || dds[2] != 'S' || dds[3] != ' ')
                throw new ToolException("not a DDS image");
            int flags = BitConverter.ToInt32(dds.Slice(8, 4));
            int pfFlags = BitConverter.ToInt32(dds.Slice(80, 4));
            string fourCC = System.Text.Encoding.ASCII.GetString(dds.Slice(84, 4));
            int bits = BitConverter.ToInt32(dds.Slice(88, 4));
            int mips = (flags & 0x20000) != 0 ? Math.Max(1, BitConverter.ToInt32(dds.Slice(28, 4))) : 1;
            string format = (pfFlags & 4) != 0 ? fourCC.Replace("DXT2", "DXT3").Replace("DXT4", "DXT5") : bits == 32 ? "RGBA32" : "other";
            return new DdsInfo { Height = BitConverter.ToInt32(dds.Slice(12, 4)), Width = BitConverter.ToInt32(dds.Slice(16, 4)), Mips = mips, Format = format };
        }

        /// <summary>The image data (all mip levels, no header) in this format, made from a picture of the right size.</summary>
        public byte[] EncodeData(RgbaImage img)
        {
            var o = new MemoryStream();
            var level = img;
            for (int m = 0; m < Mips; m++)
            {
                byte[] part = Format switch
                {
                    "DXT1" => Dxt.Encode(level, 1),
                    "DXT3" => Dxt.Encode(level, 3),
                    "DXT5" => Dxt.Encode(level, 5),
                    "RGBA32" => Bgra(level),
                    _ => throw new ToolException("DDS format " + Format + " can't be written"),
                };
                o.Write(part, 0, part.Length);
                if (m + 1 < Mips)
                    level = ImageOps.Half(level);
            }
            return o.ToArray();
        }

        private static byte[] Bgra(RgbaImage img)
        {
            var o = new byte[img.Pixels.Length];
            for (int i = 0; i < o.Length; i += 4)
            {
                o[i] = img.Pixels[i + 2]; o[i + 1] = img.Pixels[i + 1]; o[i + 2] = img.Pixels[i]; o[i + 3] = img.Pixels[i + 3];
            }
            return o;
        }
    }

    internal static class Dxt
    {
        /// <summary>Compresses one image: kind 1 = DXT1 (cut-out alpha), 3 = DXT3, 5 = DXT5.</summary>
        public static byte[] Encode(RgbaImage img, int kind)
        {
            int bw = (img.Width + 3) / 4, bh = (img.Height + 3) / 4, size = kind == 1 ? 8 : 16;
            var o = new byte[bw * bh * size];
            var block = new byte[64];
            int at = 0;
            for (int by = 0; by < bh; by++)
                for (int bx = 0; bx < bw; bx++, at += size)
                {
                    for (int i = 0; i < 16; i++)
                    {
                        int x = Math.Min(bx * 4 + (i & 3), img.Width - 1), y = Math.Min(by * 4 + (i >> 2), img.Height - 1);
                        Array.Copy(img.Pixels, (y * img.Width + x) * 4, block, i * 4, 4);
                    }
                    if (kind == 3)
                    {
                        for (int i = 0; i < 16; i += 2)
                            o[at + i / 2] = (byte)(Nibble(block[i * 4 + 3]) | Nibble(block[i * 4 + 7]) << 4);
                        ColorBlock(block, o, at + 8, false);
                    }
                    else if (kind == 5)
                    {
                        AlphaBlock(block, o, at);
                        ColorBlock(block, o, at + 8, false);
                    }
                    else
                        ColorBlock(block, o, at, true);
                }
            return o;
        }

        private static int Nibble(byte a) => (a * 15 + 127) / 255;

        private static void AlphaBlock(byte[] b, byte[] o, int at)
        {
            int lo = 255, hi = 0;
            for (int i = 0; i < 16; i++) { lo = Math.Min(lo, b[i * 4 + 3]); hi = Math.Max(hi, b[i * 4 + 3]); }
            o[at] = (byte)hi;
            o[at + 1] = (byte)lo;
            ulong bits = 0;
            if (hi > lo)
            {
                var pal = new int[8];
                pal[0] = hi; pal[1] = lo;
                for (int i = 1; i < 7; i++) pal[i + 1] = ((7 - i) * hi + i * lo) / 7;
                for (int i = 0; i < 16; i++)
                {
                    int a = b[i * 4 + 3], best = 0, bestD = int.MaxValue;
                    for (int k = 0; k < 8; k++) { int dd = Math.Abs(pal[k] - a); if (dd < bestD) { bestD = dd; best = k; } }
                    bits |= (ulong)best << (3 * i);
                }
            }
            for (int i = 0; i < 6; i++) o[at + 2 + i] = (byte)(bits >> (8 * i));
        }

        private static void ColorBlock(byte[] b, byte[] o, int at, bool dxt1)
        {
            bool cut = false;
            int[] lo = { 255, 255, 255 }, hi = { 0, 0, 0 };
            for (int i = 0; i < 16; i++)
            {
                if (dxt1 && b[i * 4 + 3] < 128) { cut = true; continue; }
                for (int c = 0; c < 3; c++) { lo[c] = Math.Min(lo[c], b[i * 4 + c]); hi[c] = Math.Max(hi[c], b[i * 4 + c]); }
            }
            if (lo[0] > hi[0]) { lo = new[] { 0, 0, 0 }; hi = new[] { 0, 0, 0 }; } // all cut out
            for (int c = 0; c < 3; c++)
            {
                int inset = (hi[c] - lo[c]) / 16;
                lo[c] += inset; hi[c] -= inset;
            }
            ushort c0 = To565(hi), c1 = To565(lo);
            if (cut) { if (c0 > c1) (c0, c1) = (c1, c0); }      // three colours and transparent
            else if (c0 < c1) (c0, c1) = (c1, c0);              // four colours
            var pal = new int[4, 3];
            From565(c0, pal, 0); From565(c1, pal, 1);
            bool four = c0 > c1;
            for (int c = 0; c < 3; c++)
            {
                if (four) { pal[2, c] = (2 * pal[0, c] + pal[1, c]) / 3; pal[3, c] = (pal[0, c] + 2 * pal[1, c]) / 3; }
                else { pal[2, c] = (pal[0, c] + pal[1, c]) / 2; pal[3, c] = 0; }
            }
            uint bits = 0;
            if (c0 != c1 || cut)
                for (int i = 0; i < 16; i++)
                {
                    int best = 0;
                    if (cut && b[i * 4 + 3] < 128) best = 3;
                    else
                    {
                        int bestD = int.MaxValue;
                        for (int k = 0; k < (four ? 4 : 3); k++)
                        {
                            int dr = pal[k, 0] - b[i * 4], dg = pal[k, 1] - b[i * 4 + 1], db = pal[k, 2] - b[i * 4 + 2];
                            int dd = dr * dr * 3 + dg * dg * 4 + db * db * 2;
                            if (dd < bestD) { bestD = dd; best = k; }
                        }
                    }
                    bits |= (uint)best << (2 * i);
                }
            o[at] = (byte)c0; o[at + 1] = (byte)(c0 >> 8);
            o[at + 2] = (byte)c1; o[at + 3] = (byte)(c1 >> 8);
            o[at + 4] = (byte)bits; o[at + 5] = (byte)(bits >> 8); o[at + 6] = (byte)(bits >> 16); o[at + 7] = (byte)(bits >> 24);
        }

        private static ushort To565(int[] c) => (ushort)((c[0] * 31 + 127) / 255 << 11 | (c[1] * 63 + 127) / 255 << 5 | (c[2] * 31 + 127) / 255);

        private static void From565(ushort v, int[,] pal, int k)
        {
            int r = (v >> 11) & 31, g = (v >> 5) & 63, b = v & 31;
            pal[k, 0] = r << 3 | r >> 2; pal[k, 1] = g << 2 | g >> 4; pal[k, 2] = b << 3 | b >> 2;
        }
    }
}
