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
"$tool" mods enable port-test --game game
"$tool" mods apply --game game
"$tool" mods --game game
"$tool" mods clear --game game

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
