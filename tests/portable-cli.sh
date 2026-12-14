#!/usr/bin/env bash
# Checks that dcotemod works the same on Windows, macOS and Linux, without any of the game's files.
#
# It builds a stand-in game from two scripts of our own, with folder names in other letter cases than the game uses
# (to exercise case-insensitive lookups on Linux), then runs the modding workflow on it: extract, edit, build,
# install, export a pack, import, apply and restore. It prints the SHA-256 of the files that must come out the same
# on every system into <out>/hashes.txt.
#
# Usage: tests/portable-cli.sh <path to dcotemod> <empty work folder>
set -euo pipefail

here="$(cd "$(dirname "$0")" && pwd)"
tool="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
out="$2"
mkdir -p "$out"
out="$(cd "$out" && pwd)"
cd "$out"

step() { printf '\n== %s\n' "$*"; }
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
sha() { if command -v sha256sum >/dev/null; then sha256sum "$1" | cut -d' ' -f1; else shasum -a 256 "$1" | cut -d' ' -f1; fi; }

step "version"
"$tool" version

step "compile two scripts of our own"
mkdir -p fixture/src/scripts/01_house/porttest fixture/src/gamescripts/01_house/porttest
cat > fixture/src/scripts/01_house/porttest/hello.hfs <<'EOF'
int nCount;
nCount = D_GetGlobalInt("nPortTest");
nCount = nCount + 1;
D_SetGlobalInt("nPortTest", nCount);
Print("hello from the portability test");
EOF
cat > fixture/src/gamescripts/01_house/porttest/later.hfs <<'EOF'
int nValue;
Float fDelay;
fDelay = 2.5F;
nValue = D_GetGlobalInt("nPortTest");
if (nValue > 3)
{
    D_SetGlobalInt("nPortTest", 0);
}
EOF
"$tool" compile fixture/src fixture/bin
[ -f fixture/bin/scripts/01_house/porttest/hello.bin ] || fail "compile did not write scripts/01_house/porttest/hello.bin"
[ -f fixture/bin/gamescripts/01_house/porttest/later.bin ] || fail "compile did not write gamescripts/01_house/porttest/later.bin"

step "bundle them into a stand-in game (folders named in other cases)"
mkdir -p fixture/lists game/SCRIPTS game/ENGINE/SCRIPTS "game/pc sound"
# an empty stand-in for the DCoTE Launcher hook, so install uses the mods folder
: > game/ENGINE/SCRIPTS/cochd.ASI
printf 'scripts\\01_house\\porttest\\hello.bin\r\ngamescripts\\01_house\\porttest\\later.bin\r\n' > fixture/lists/01_house.lst
"$tool" batch fixture/bin fixture/lists/01_house.lst game/SCRIPTS
[ -f game/SCRIPTS/01_house.bat ] || fail "batch did not write 01_house.bat"
sha game/SCRIPTS/01_house.bat > /dev/null

step "find the game"
"$tool" game --game game

step "extract"
"$tool" extract --game game --work work
hello="work/src/scripts/01_house/porttest/hello.hfs"
[ -f "$hello" ] || fail "extract did not decompile $hello: $(find work -maxdepth 4 | head -20)"
[ -f work/src/gamescripts/01_house/porttest/later.hfs ] || fail "extract did not decompile later.hfs: $(cat work/.dcotemod/failures.txt 2>/dev/null)"
grep -q "nPortTest" "$hello" || fail "the decompiled script lost its global name"

step "edit and build"
sed -i.bak 's/hello from the portability test/edited on every system/' "$hello" && rm -f "$hello.bak"
"$tool" status --work work
"$tool" build --work work
[ -f work/bat/01_house.bat ] || fail "build did not write work/bat/01_house.bat"

step "install and restore"
"$tool" install --work work --game game
installed=$(find game -iname 01_house.bat -path '*mods*' | head -1)
[ -n "$installed" ] || fail "install did not put 01_house.bat in the mods folder: $(find game | head -30)"
"$tool" restore --game game

# macOS and Linux play with DCoTE Recomp. A stand-in for it checks how it is started and how its errors are read.
if [ "$(uname)" = Linux ] || [ "$(uname)" = Darwin ]; then
    step "start the game with a stand-in for DCoTE Recomp"
    mkdir -p recomp home
    cat > recomp/DCoTERecomp <<'EOS'
#!/bin/sh
echo "$@" >> "$RECOMP_CALLS"
if [ "$1" = --prepare ]; then echo "progress 0.5"; echo "${RECOMP_ERROR:-progress 1}"; [ -z "${RECOMP_ERROR:-}" ]; exit; fi
case "$(uname)" in Darwin) data="$HOME/Library/Application Support/DCoTE Recomp" ;; *) data="$HOME/.local/share/dcote-recomp" ;; esac
mkdir -p "$data"
echo "$RECOMP_LOG" > "$data/game.log"
echo "this must not reach Mod Studio"
exec "$(dirname "$0")/real/DCoTERecomp"
EOS
    chmod +x recomp/DCoTERecomp
    # a real program: macOS names the process of a script after its shell
    mkdir -p recomp/real
    printf '#include <stdlib.h>\n#include <unistd.h>\nint main(void) { sleep(atoi(getenv("RECOMP_SECONDS"))); return 0; }\n' > recomp/real/stand-in.c
    cc -o recomp/real/DCoTERecomp recomp/real/stand-in.c
    : > game/ENGINE/CoCMainWin32.exe
    play() { env -u XDG_DATA_HOME HOME="$out/home" RECOMP_CALLS="$out/calls" "$@" "$tool" run --game game --recomp recomp/DCoTERecomp 2>&1; }
    said=$(play RECOMP_SECONDS=15 RECOMP_LOG=)
    grep -q "^Started the game" <<< "$said" || fail "run did not start the game: $said"
    ! grep -q "must not reach" <<< "$said" || fail "the game's output reached the caller"
    [ "$(sed -n 1p calls)" = "--prepare $out/game" ] && [ "$(sed -n 2p calls)" = "CoCMainWin32.exe $out/game" ] || fail "wrong arguments: $(cat calls)"
    if said=$(play RECOMP_SECONDS=0 RECOMP_LOG=); then fail "run did not notice the running game"; fi
    grep -q "Close the running game" <<< "$said" || fail "wrong message for a running game: $said"
    pkill -x DCoTERecomp || fail "the running game can't be found by its name, which Stop needs"
    while pgrep -x DCoTERecomp > /dev/null; do sleep 0.2; done
    if said=$(play RECOMP_SECONDS=0 "RECOMP_LOG=[rt] fatal: no graphics here"); then fail "run hid a game that stopped"; fi
    grep -q "The game stopped: no graphics here" <<< "$said" || fail "run did not say why the game stopped: $said"
    if said=$(play RECOMP_SECONDS=0 RECOMP_LOG= "RECOMP_ERROR=error not the GOG release"); then fail "run started a game that couldn't be prepared"; fi
    grep -q "couldn't be prepared: not the GOG release" <<< "$said" || fail "run did not say why preparing failed: $said"
    if said=$(env -u DCOTE_RECOMP HOME="$out/home" "$tool" run --game game 2>&1); then fail "run worked without DCoTE Recomp"; fi
    grep -q "comes with the DCoTE Launcher" <<< "$said" || fail "run did not say what to install: $said"
    # the installed launcher is found, under the name it has
    case "$(uname)" in
        Darwin) installed="$out/home/Applications/Dark Corners of the Earth Launcher.app/Contents/Helpers/DCoTE Recomp.app/Contents/MacOS" ;;
        *) installed="$out/home/.local/share/dcote-launcher/helpers/DCoTE_Recomp/bin" ;;
    esac
    mkdir -p "$installed"
    cp -R recomp/. "$installed/"
    said=$(env -u DCOTE_RECOMP -u XDG_DATA_HOME HOME="$out/home" RECOMP_CALLS="$out/calls" RECOMP_SECONDS=0 RECOMP_LOG="[k32] ExitProcess" "$tool" run --game game 2>&1) || fail "run did not find the installed launcher: $said"
    rm game/ENGINE/CoCMainWin32.exe
fi

step "list and read textures by the names that Mod Studio uses"
py=$(command -v python3 || command -v python)
mkdir -p game/RESOURCES/xbox game/backgrounds/01_HOUSE
: > game/RESOURCES/xbox/01_house.xbd   # both files have to be there
: > game/backgrounds/01_HOUSE/NifExport.naf
"$py" -c 'import struct
dds = b"DDS " + struct.pack("<7I", 124, 0x81007, 4, 4, 8, 0, 1) + bytes(44) + struct.pack("<2I4s5I", 32, 4, b"DXT1", 0, 0, 0, 0, 0) + struct.pack("<5I", 0x1000, 0, 0, 0, 0)
dds += struct.pack("<HHI", 0xF800, 0x001F, 0)
open("game/RESOURCES/xbox/01_house.pc.xbd", "wb").write(struct.pack("<H4sHHI", 7, b"DXT1", 4, 4, len(dds)) + dds)
open("game/backgrounds/01_HOUSE/NifExport.pc.naf", "wb").write(b"not a level")'
"$tool" texture list --game game | tee textures.txt
tr -d '\r' < textures.txt | grep -qF 'Resources\Xbox\01_house.pc.xbd' || fail "texture list has no 01_house.pc.xbd with backslashes"
tr -d '\r' < textures.txt | grep -qF 'Backgrounds\01_HOUSE\NifExport.pc.naf' || fail "texture list has no level with backslashes"
for name in 'Resources\Xbox\01_house.pc.xbd' 'Resources/Xbox/01_house.pc.xbd'; do
    said=$("$tool" texture info "$name" --game game) || fail "texture info can't read $name: $said"
    grep -q "^7" <<< "$said" || fail "texture info did not find texture 7 in $name: $said"
done
"$tool" texture export 'Resources\Xbox\01_house.pc.xbd' --game game --out textures
[ -s textures/7.png ] || fail "texture export made no picture"
said=$("$tool" texture info 'Backgrounds\01_house\NifExport.pc.naf' --game game 2>&1 || true)
! grep -q "does not hold textures" <<< "$said" || fail "a level's texture file was not recognized: $said"
rm -r game/RESOURCES game/backgrounds

step "export a mod pack"
"$tool" pack export --name "Port Test" --game game --work work --out pack --ai-art no --tags test
[ -f pack/modpack.json ] || fail "pack export did not write modpack.json"
grep -q "edited on every system" pack/modpack.json || fail "the pack does not hold the script edit"

step "import, apply and clear it"
py=$(command -v python3 || command -v python)
"$py" -c 'import shutil, sys; shutil.make_archive("port-test", "zip", sys.argv[1])' pack
"$tool" mods import port-test.zip --game game
[ -f game/mods/ModPacks/port-test/modpack.json ] || fail "import did not put the pack in mods/ModPacks: $(find game | head -30)"
"$py" -c 'import zipfile; z = zipfile.ZipFile("outside.zip", "w"); z.writestr("modpack.json", "{\"format\": 2, \"id\": \"outside\", \"name\": \"Outside\"}"); z.writestr("..\\..\\..\\outside.txt", "x")'
if "$tool" mods import outside.zip --game game; then fail "a pack with a file outside its folder was imported"; fi
[ -z "$(find . -name '*outside.txt')" ] || fail "a pack wrote a file outside its folder"
# a small zip whose index claims 3 files of almost 4 GB each: refused before anything is written
"$py" -c 'import struct, zipfile
z = zipfile.ZipFile("huge.zip", "w"); z.writestr("modpack.json", "{\"format\": 2, \"id\": \"huge\", \"name\": \"Huge\"}")
for i in range(3): z.writestr("files/%d.bin" % i, "x")
z.close(); b = bytearray(open("huge.zip", "rb").read()); at = b.find(b"PK\1\2")
at = b.find(b"PK\1\2", at + 4)
while at >= 0: b[at + 24:at + 28] = struct.pack("<I", 0xFFFFFFF0); at = b.find(b"PK\1\2", at + 4)
open("huge.zip", "wb").write(b)'
if "$tool" mods import huge.zip --game game 2> huge.txt; then fail "a pack of 12 GB was imported"; fi
grep "unpacks to" huge.txt || fail "the reason wasn't its size: $(cat huge.txt)"
[ -z "$(find game -name '.import-*')" ] || fail "a refused pack left its folder"
"$tool" mods enable port-test --game game
"$tool" mods apply --game game
"$tool" mods --game game
"$tool" mods clear --game game

step "convert a compressed sound"
"$py" -c 'import math, struct, wave
w = wave.open("tone.wav", "wb"); w.setnchannels(1); w.setsampwidth(2); w.setframerate(22050)
w.writeframes(b"".join(struct.pack("<h", int(9000 * math.sin(i / 8))) for i in range(22050)))'
"$tool" sound convert tone.wav tone.ogg
[ -s tone.ogg ] || fail "converting a WAV made no file"
# the same sound as an "extensible" WAV, which many programs write
"$py" -c 'import struct
d = open("tone.wav", "rb").read(); data = d[d.index(b"data"):]
fmt = struct.pack("<HHIIHHHHI", 0xFFFE, 1, 22050, 44100, 2, 16, 22, 16, 4) + struct.pack("<H", 1) + bytes.fromhex("000000001000800000aa00389b71")
body = b"WAVEfmt " + struct.pack("<I", len(fmt)) + fmt + data
open("tone-ext.wav", "wb").write(b"RIFF" + struct.pack("<I", len(body)) + body)'
"$tool" sound convert tone-ext.wav tone-ext.ogg
[ "$(wc -c < tone-ext.ogg)" = "$(wc -c < tone.ogg)" ] || fail "an extensible WAV gave another sound than a plain one"
if [ "$(uname)" = Darwin ]; then
    afconvert -f m4af -d aac tone.wav tone.m4a
elif command -v ffmpeg > /dev/null; then
    ffmpeg -nostdin -v error -i tone.wav tone.m4a
fi
if [ -f tone.m4a ]; then
    "$tool" sound convert tone.m4a tone-aac.ogg
    [ -s tone-aac.ogg ] || fail "converting an M4A made no file"
    [ -z "$(find "${TMPDIR:-/tmp}" -maxdepth 1 -name 'dcotemod-*.wav' 2>/dev/null)" ] || fail "a temporary WAV was left behind"
fi

step "hashes"
{
    echo "fixture-bat $(sha game/SCRIPTS/01_house.bat)"
    echo "hello-bin $(sha fixture/bin/scripts/01_house/porttest/hello.bin)"
    echo "later-bin $(sha fixture/bin/gamescripts/01_house/porttest/later.bin)"
    echo "hello-hfs $(tr -d '\r' < "$hello" | sha /dev/stdin)"
    echo "built-bat $(sha work/bat/01_house.bat)"
} | tee hashes.txt

# the same files must come out on every system: compare with the hashes dcotemod makes on Windows
expected="$here/portable-cli.expected"
if [ -f "$expected" ]; then
    step "compare with portable-cli.expected"
    diff <(tr -d '\r' < "$expected") hashes.txt || fail "the files differ from the ones dcotemod makes on Windows"
fi

printf '\nPASS\n'
