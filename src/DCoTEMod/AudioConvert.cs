// DCoTE-mods - converts common audio files into the Ogg Vorbis files the game plays.
//   dcotemod sound convert <input> <output.ogg> [--like <sound>] [--rate R] [--channels N] [--quality Q]
//                                                [--gain dB] [--match-volume]
// Reading uses NAudio (MIT) and Windows' own decoders (Media Foundation) for WAV, MP3, FLAC, M4A/AAC and WMA,
// NAudio's AIFF reader, and NVorbis (MIT) for Ogg Vorbis. Writing uses the OggVorbisEncoder library (MIT), a C#
// port of the reference libvorbis encoder. No code is taken from Audacity.
using System;
using System.Collections.Generic;
using System.IO;
using NAudio.Wave;
using NAudio.Wave.SampleProviders;
using NVorbis;
using OggVorbisEncoder;

namespace DCoTEMods
{
    internal static class AudioConvert
    {
        /// <summary>The file types the converter reads.</summary>
        public static readonly string[] Extensions = { ".ogg", ".wav", ".mp3", ".flac", ".m4a", ".aac", ".mp4", ".wma", ".aif", ".aiff" };

        public const float DefaultQuality = 0.5f;   // Vorbis quality 0 to 1; 0.5 is about 160 kbps for stereo

        public sealed class Format
        {
            public int Channels, Rate;
            public override string ToString() => $"{(Channels == 1 ? "mono" : Channels == 2 ? "stereo" : Channels + " channels")}, {Rate} Hz";
        }

        public sealed class Settings
        {
            public Format Target;
            public float Quality = DefaultQuality;
            public float GainDb;
            /// <summary>Scale the result to the loudness (RMS) of this Ogg file, the sound being replaced.</summary>
            public string MatchVolumeOf;
        }

        /// <summary>Channels and sample rate of an Ogg Vorbis file.</summary>
        public static Format ReadOggFormat(string file)
        {
            using var r = new VorbisReader(file);
            return new Format { Channels = r.Channels, Rate = r.SampleRate };
        }

        public static bool IsOgg(string file)
        {
            using var f = File.OpenRead(file);
            var head = new byte[4];
            return f.Read(head, 0, 4) == 4 && head[0] == 'O' && head[1] == 'g' && head[2] == 'g' && head[3] == 'S';
        }

        /// <summary>Converts <paramref name="input"/> to Ogg Vorbis at the target format. Returns a one-line summary.</summary>
        public static string Convert(string input, string output, Settings s, string outputName = null)
        {
            Format from;
            float[] samples;   // interleaved, in the target format
            using (var source = Open(input, out from))
                samples = ReadAll(Reformat(source, s.Target));
            if (samples.Length == 0)
                throw new ToolException(input + " has no audio.");

            float scale = (float)Math.Pow(10, s.GainDb / 20);
            string volume = s.GainDb != 0 ? $", {s.GainDb:+0.#;-0.#} dB" : "";
            if (s.MatchVolumeOf != null)
            {
                float want, have = Rms(samples);
                using (var orig = Open(s.MatchVolumeOf, out _))
                    want = Rms(ReadAll(orig));
                if (have > 1e-6f && want > 1e-6f)
                {
                    scale *= want / have;
                    volume += $", volume matched ({20 * Math.Log10(want / have):+0.0;-0.0} dB)";
                }
            }
            float peak = 0;
            for (int i = 0; i < samples.Length; i++)
            {
                samples[i] *= scale;
                peak = Math.Max(peak, Math.Abs(samples[i]));
            }
            if (peak > 1f)
            {
                // keep it from clipping: lower the whole sound rather than cutting off the peaks
                float k = 0.99f / peak;
                for (int i = 0; i < samples.Length; i++)
                    samples[i] *= k;
                volume += $", lowered {-20 * Math.Log10(k):0.0} dB to avoid clipping";
            }

            string dir = Path.GetDirectoryName(Path.GetFullPath(output));
            Directory.CreateDirectory(dir);
            using (var fs = File.Create(output))
                Encode(samples, s.Target, s.Quality, fs);
            double seconds = (double)samples.Length / s.Target.Channels / s.Target.Rate;
            return $"{Path.GetFileName(input)} ({from}) -> {outputName ?? Path.GetFileName(output)} ({s.Target}, {seconds:0.00} s, quality {s.Quality:0.0#}{volume})";
        }

        /// <summary>NAudio doesn't read "extensible" WAVs, which many programs write: they name their real encoding,
        /// PCM or float, in the extra part of the format. This gives it the plain format of the same data.</summary>
        private static ISampleProvider Samples(WaveFileReader r)
        {
            if (r.WaveFormat.Encoding != WaveFormatEncoding.Extensible)
                return r.ToSampleProvider();
            byte[] extra = (r.WaveFormat as WaveFormatExtraData)?.ExtraData;
            int kind = extra != null && extra.Length >= 8 ? BitConverter.ToUInt16(extra, 6) : 0;
            var f = r.WaveFormat;
            if (kind != 1 && kind != 3)
                throw new ToolException("this kind of WAV isn't supported. Save it as PCM first.");
            return new PlainWave(r, kind == 3
                ? WaveFormat.CreateIeeeFloatWaveFormat(f.SampleRate, f.Channels)
                : new WaveFormat(f.SampleRate, f.BitsPerSample, f.Channels)).ToSampleProvider();
        }

        private sealed class PlainWave : IWaveProvider
        {
            private readonly IWaveProvider _from;
            public PlainWave(IWaveProvider from, WaveFormat format) { _from = from; WaveFormat = format; }
            public WaveFormat WaveFormat { get; }
            public int Read(byte[] buffer, int offset, int count) => _from.Read(buffer, offset, count);
        }

        // ---- other formats on macOS and Linux ---------------------------------------------------------------------

        /// <summary>A decoded copy, deleted once it has been read.</summary>
        private sealed class DecodedWav : IDisposable
        {
            private readonly string path;
            public readonly WaveFileReader Reader;

            public DecodedWav(string wav)
            {
                path = wav;
                try { Reader = new WaveFileReader(wav); }
                catch { File.Delete(wav); throw; }
            }

            public void Dispose()
            {
                Reader.Dispose();
                File.Delete(path);
            }
        }

        /// <summary>MP3, AAC, FLAC and others: macOS decodes them with its own afconvert, Linux with FFmpeg when it is
        /// installed. Returns a temporary WAV.</summary>
        private static string DecodeToWav(string file)
        {
            string wav = Path.Combine(Path.GetTempPath(), "dcotemod-" + Guid.NewGuid().ToString("N") + ".wav");
            string full = Path.GetFullPath(file);
            string problem = null;
            if (OperatingSystem.IsMacOS() && RunDecoder("/usr/bin/afconvert", ref problem, "-f", "WAVE", "-d", "LEI16", full, wav))
                return wav;
            // also on macOS, for what afconvert can't read (WMA)
            if (RunDecoder("ffmpeg", ref problem, "-nostdin", "-v", "error", "-i", full, "-vn", "-c:a", "pcm_s16le", wav))
                return wav;
            File.Delete(wav);
            throw new ToolException(problem ??
                (OperatingSystem.IsMacOS() ? "macOS can't decode this file." : "this format needs FFmpeg. Install the ffmpeg package.") +
                " Or convert it to OGG, AIFF or uncompressed WAV first.");
        }

        /// <summary>False with problem unchanged when the program isn't there.</summary>
        private static bool RunDecoder(string program, ref string problem, params string[] arguments)
        {
            var start = new System.Diagnostics.ProcessStartInfo(program) { UseShellExecute = false, RedirectStandardError = true };
            foreach (string a in arguments)
                start.ArgumentList.Add(a);
            try
            {
                using var process = System.Diagnostics.Process.Start(start);
                string said = process.StandardError.ReadToEnd().Trim();
                process.WaitForExit();
                if (process.ExitCode == 0)
                    return true;
                problem = said.Split('\n')[^1];
                if (string.IsNullOrWhiteSpace(problem))
                    problem = Path.GetFileName(program) + " could not decode it.";
                return false;
            }
            catch (System.ComponentModel.Win32Exception) { return false; }
        }

        // ---- reading ------------------------------------------------------------------------------------------

        /// <summary>Opens an audio file as 32-bit float samples.</summary>
        private static IDisposableSampleProvider Open(string file, out Format format)
        {
            if (!File.Exists(file))
                throw new ToolException("file not found: " + file);
            ISampleProvider p;
            IDisposable owner;
            string ext = Path.GetExtension(file).ToLowerInvariant();
            try
            {
                if (IsOgg(file))
                {
                    var v = new VorbisSampleProvider(file);
                    p = v;
                    owner = v;
                }
                else if (ext == ".aif" || ext == ".aiff")
                {
                    var a = new AiffFileReader(file);
                    p = a.ToSampleProvider();
                    owner = a;
                }
                else if (ext == ".wav" && TryWave(file, out var w))
                {
                    p = Samples(w);
                    owner = w;
                }
                else if (!OperatingSystem.IsWindows())
                {
                    string wav = DecodeToWav(file);
                    var d = new DecodedWav(wav);
                    p = Samples(d.Reader);
                    owner = d;
                }
                else
                {
                    // Windows' Media Foundation decoders: MP3, AAC/M4A, WMA, FLAC (Windows 10 and later), other WAVs
                    var m = new MediaFoundationReader(file);
                    p = m.ToSampleProvider();
                    owner = m;
                }
            }
            catch (ToolException) { throw; }
            catch (Exception e)
            {
                throw new ToolException($"cannot read {Path.GetFileName(file)}: {e.Message} " +
                                        $"(supported: {string.Join(", ", Extensions)})");
            }
            format = new Format { Channels = p.WaveFormat.Channels, Rate = p.WaveFormat.SampleRate };
            return new IDisposableSampleProvider(p, owner);
        }

        /// <summary>Plain PCM and float WAVs are read directly; compressed ones (ADPCM, for example) go to Media Foundation.</summary>
        private static bool TryWave(string file, out WaveFileReader reader)
        {
            reader = null;
            try
            {
                var r = new WaveFileReader(file);
                var enc = r.WaveFormat.Encoding;
                if (enc == WaveFormatEncoding.Pcm || enc == WaveFormatEncoding.IeeeFloat || enc == WaveFormatEncoding.Extensible)
                {
                    reader = r;
                    return true;
                }
                r.Dispose();
            }
            catch (FormatException) { }
            return false;
        }

        /// <summary>Changes the channel count, then the sample rate.</summary>
        private static ISampleProvider Reformat(ISampleProvider p, Format to)
        {
            if (p.WaveFormat.Channels != to.Channels)
                p = new ChannelMixer(p, to.Channels);
            if (p.WaveFormat.SampleRate != to.Rate)
                p = new WdlResamplingSampleProvider(p, to.Rate);
            return p;
        }

        private static float[] ReadAll(ISampleProvider p)
        {
            var all = new List<float>();
            var buf = new float[p.WaveFormat.SampleRate * p.WaveFormat.Channels];
            int n;
            while ((n = p.Read(buf, 0, buf.Length)) > 0)
                for (int i = 0; i < n; i++)
                    all.Add(buf[i]);
            return all.ToArray();
        }

        private static float Rms(float[] s)
        {
            double sum = 0;
            foreach (float x in s)
                sum += x * x;
            return s.Length == 0 ? 0 : (float)Math.Sqrt(sum / s.Length);
        }

        // ---- writing ------------------------------------------------------------------------------------------

        private static void Encode(float[] interleaved, Format f, float quality, Stream output)
        {
            var info = VorbisInfo.InitVariableBitRate(f.Channels, f.Rate, quality);
            var ogg = new OggStream(new Random().Next());
            var comments = new Comments();
            comments.AddTag("ENCODER", "dcotemod (OggVorbisEncoder)");
            ogg.PacketIn(HeaderPacketBuilder.BuildInfoPacket(info));
            ogg.PacketIn(HeaderPacketBuilder.BuildCommentsPacket(comments));
            ogg.PacketIn(HeaderPacketBuilder.BuildBooksPacket(info));
            while (ogg.PageOut(out OggPage page, true))
                Write(page, output);

            var state = ProcessingState.Create(info);
            int frames = interleaved.Length / f.Channels;
            const int Block = 1024;
            var buf = new float[f.Channels][];
            for (int c = 0; c < f.Channels; c++)
                buf[c] = new float[Block];
            for (int start = 0; start < frames; start += Block)
            {
                int n = Math.Min(Block, frames - start);
                for (int i = 0; i < n; i++)
                    for (int c = 0; c < f.Channels; c++)
                        buf[c][i] = interleaved[(start + i) * f.Channels + c];
                state.WriteData(buf, n);
                Flush(state, ogg, output);
            }
            state.WriteEndOfStream();
            Flush(state, ogg, output);
            // the last packets sit in a page that is not full yet: write it out too
            while (ogg.PageOut(out OggPage last, true))
                Write(last, output);
        }

        private static void Flush(ProcessingState state, OggStream ogg, Stream output)
        {
            while (!ogg.Finished && state.PacketOut(out OggPacket packet))
            {
                ogg.PacketIn(packet);
                while (!ogg.Finished && ogg.PageOut(out OggPage page, false))
                    Write(page, output);
            }
        }

        private static void Write(OggPage page, Stream output)
        {
            output.Write(page.Header, 0, page.Header.Length);
            output.Write(page.Body, 0, page.Body.Length);
        }

        // ---- sample providers ---------------------------------------------------------------------------------

        private sealed class IDisposableSampleProvider : ISampleProvider, IDisposable
        {
            private readonly ISampleProvider _p;
            private readonly IDisposable _owner;
            public IDisposableSampleProvider(ISampleProvider p, IDisposable owner) { _p = p; _owner = owner; }
            public WaveFormat WaveFormat => _p.WaveFormat;
            public int Read(float[] buffer, int offset, int count) => _p.Read(buffer, offset, count);
            public void Dispose() => _owner?.Dispose();
        }

        private sealed class VorbisSampleProvider : ISampleProvider, IDisposable
        {
            private readonly VorbisReader _r;
            public VorbisSampleProvider(string file)
            {
                _r = new VorbisReader(file);
                WaveFormat = WaveFormat.CreateIeeeFloatWaveFormat(_r.SampleRate, _r.Channels);
            }
            public WaveFormat WaveFormat { get; }
            public int Read(float[] buffer, int offset, int count)
            {
                count -= count % _r.Channels;
                return _r.ReadSamples(buffer, offset, count);
            }
            public void Dispose() => _r.Dispose();
        }

        /// <summary>Any channel count to mono (the average) or stereo (mono doubled; more than two: front left and right
        /// with the others mixed in).</summary>
        private sealed class ChannelMixer : ISampleProvider
        {
            private readonly ISampleProvider _src;
            private readonly int _in, _out;
            private float[] _buf = Array.Empty<float>();

            public ChannelMixer(ISampleProvider src, int channels)
            {
                if (channels < 1 || channels > 2)
                    throw new ToolException("the game's sounds are mono or stereo (--channels 1 or 2)");
                _src = src;
                _in = src.WaveFormat.Channels;
                _out = channels;
                WaveFormat = WaveFormat.CreateIeeeFloatWaveFormat(src.WaveFormat.SampleRate, channels);
            }

            public WaveFormat WaveFormat { get; }

            public int Read(float[] buffer, int offset, int count)
            {
                int frames = count / _out;
                if (_buf.Length < frames * _in)
                    _buf = new float[frames * _in];
                int got = _src.Read(_buf, 0, frames * _in) / _in;
                for (int i = 0; i < got; i++)
                {
                    int s = i * _in, d = offset + i * _out;
                    if (_out == 1)
                    {
                        float sum = 0;
                        for (int c = 0; c < _in; c++)
                            sum += _buf[s + c];
                        buffer[d] = sum / _in;
                    }
                    else if (_in == 1)
                        buffer[d] = buffer[d + 1] = _buf[s];
                    else
                    {
                        // 5.1 and the like: keep left and right, and share the rest between them
                        float rest = 0;
                        for (int c = 2; c < _in; c++)
                            rest += _buf[s + c];
                        float k = _in > 2 ? 0.5f / (_in - 2) : 0;
                        buffer[d] = _buf[s] + rest * k;
                        buffer[d + 1] = _buf[s + 1] + rest * k;
                    }
                }
                return got * _out;
            }
        }
    }
}
