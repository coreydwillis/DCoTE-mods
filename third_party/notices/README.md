# License notices for libraries in dcotemod.exe

`dcotemod.exe` includes these libraries from NuGet. Their notices are kept here and copied next to the exe by
`build.ps1`, as their licenses require.

| Library | License | Used for |
|---|---|---|
| [NAudio](https://github.com/naudio/NAudio) (NAudio.Core, NAudio.Wasapi) 2.2.1 | MIT, (c) Mark Heath | Reading WAV and AIFF files, Windows' Media Foundation decoders (MP3, AAC, WMA, FLAC), channel mixing and resampling |
| [NVorbis](https://github.com/NVorbis/NVorbis) 0.10.5 | MIT, (c) Andrew Ward | Reading Ogg Vorbis files |
| [OggVorbisEncoder](https://github.com/SteveLillis/.NET-Ogg-Vorbis-Encoder) 1.2.2 | MIT, (c) Steve Lillis | Writing Ogg Vorbis files. It is a C# port of Xiph.Org's libvorbis encoder (BSD 3-Clause), whose notice is in `libvorbis-COPYING.txt` |
| [Roslyn](https://github.com/dotnet/roslyn) (Microsoft.CodeAnalysis) | MIT, (c) .NET Foundation | The DCoTETools compiler and decompiler |
