#!/usr/bin/env bash
# Runs a packed dcotemod many times on work that it does on several threads, as a crash may come only now and then.
# Usage: tests/run-often.sh <path to dcotemod> [<times>]
set -euo pipefail
tool=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
times=${2:-200}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir -p game/Scripts game/Engine game/Resources/Xbox
: > game/Scripts/01_house.bat
: > game/Resources/Xbox/01_house.xbd
# 200 small textures of our own in one file
python3 -c 'import struct
dds = b"DDS " + struct.pack("<7I", 124, 0x81007, 4, 4, 8, 0, 1) + bytes(44) + struct.pack("<2I4s5I", 32, 4, b"DXT1", 0, 0, 0, 0, 0) + struct.pack("<5I", 0x1000, 0, 0, 0, 0)
dds += struct.pack("<HHI", 0xF800, 0x001F, 0)
with open("game/Resources/Xbox/01_house.pc.xbd", "wb") as f:
    for i in range(1, 201):
        f.write(struct.pack("<H4sHHI", i, b"DXT1", 4, 4, len(dds)) + dds)'
bad=0
for i in $(seq "$times"); do
    rm -rf out
    if ! "$tool" texture export 'Resources\Xbox\01_house.pc.xbd' --game game --out out > log.txt 2>&1; then
        bad=$((bad + 1))
        [ $bad -gt 1 ] || head -20 log.txt
    fi
done
[ -s out/200.png ] || [ $bad -gt 0 ] || { echo "FAIL: no pictures" >&2; exit 1; }
echo "$bad of $times runs failed"
[ $bad = 0 ]
