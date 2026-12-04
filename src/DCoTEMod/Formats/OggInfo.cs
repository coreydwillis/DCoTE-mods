// DCoTE-mods - the channels, sample rate and length of an Ogg Vorbis file, read from its headers without decoding.
using System;
using System.IO;
using System.Text;

namespace DCoTEMods.Formats
{
    internal readonly struct OggInfo
    {
        public readonly int Channels, Rate;
        public readonly double Seconds;

        private OggInfo(int channels, int rate, double seconds) { Channels = channels; Rate = rate; Seconds = seconds; }

        /// <summary>Reads the Vorbis identification header (first page) and the granule position of the last page,
        /// which is the number of samples per channel. Returns null if the file is not Ogg Vorbis.</summary>
        public static OggInfo? Read(string file)
        {
            using var fs = File.OpenRead(file);
            var head = new byte[Math.Min(256, (int)fs.Length)];
            fs.ReadExactly(head);
            int v = IndexOf(head, Encoding.ASCII.GetBytes("\u0001vorbis"), 0);
            if (v < 0 || v + 16 > head.Length || head[0] != 'O' || head[1] != 'g')
                return null;
            int channels = head[v + 11];
            int rate = BitConverter.ToInt32(head, v + 12);
            if (channels <= 0 || rate <= 0)
                return null;

            // the last page starts with "OggS"; its granule position is at offset 6
            int tailLen = (int)Math.Min(fs.Length, 65536);
            var tail = new byte[tailLen];
            fs.Seek(-tailLen, SeekOrigin.End);
            fs.ReadExactly(tail);
            long granule = -1;
            for (int i = tail.Length - 27; i >= 0; i--)
            {
                if (tail[i] == 'O' && tail[i + 1] == 'g' && tail[i + 2] == 'g' && tail[i + 3] == 'S' && tail[i + 4] == 0)
                {
                    granule = BitConverter.ToInt64(tail, i + 6);
                    if (granule >= 0)
                        break;
                }
            }
            return new OggInfo(channels, rate, granule > 0 ? (double)granule / rate : 0);
        }

        private static int IndexOf(byte[] data, byte[] pattern, int start)
        {
            for (int i = start; i <= data.Length - pattern.Length; i++)
            {
                int j = 0;
                while (j < pattern.Length && data[i + j] == pattern[j])
                    j++;
                if (j == pattern.Length)
                    return i;
            }
            return -1;
        }
    }
}
