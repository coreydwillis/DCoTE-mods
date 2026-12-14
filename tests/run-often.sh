#!/usr/bin/env bash
# Runs a packed dcotemod many times on work that it shares between several copies of itself, as it does with the game's
# scripts. A crash may come only now and then: version 0.7.0 stopped like that on macOS (see build.ps1).
# Usage: tests/run-often.sh <path to dcotemod> [<times>]
set -euo pipefail
tool=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
times=${2:-100}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"
mkdir -p fixture/src/scripts/01_house/often fixture/lists game/Scripts game/Engine
# a stand-in game with 240 scripts of our own: fewer than 200 aren't shared out
for i in $(seq 240); do
    echo 'Print("hello");' > "fixture/src/scripts/01_house/often/s$i.hfs"
    printf 'scripts\\01_house\\often\\s%s.bin\r\n' "$i" >> fixture/lists/01_house.lst
done
"$tool" compile fixture/src fixture/bin > log.txt 2>&1 || { tail -20 log.txt; exit 1; }
"$tool" batch fixture/bin fixture/lists/01_house.lst game/Scripts > log.txt 2>&1 || { tail -20 log.txt; exit 1; }
bad=0
for _ in $(seq "$times"); do
    rm -rf work
    if ! "$tool" extract --game game --work work > log.txt 2>&1; then
        bad=$((bad + 1))
        [ $bad -gt 1 ] || head -20 log.txt
    fi
done
echo "$bad of $times runs failed"
[ $bad = 0 ]
[ -s work/src/scripts/01_house/often/s240.hfs ] || { echo "FAIL: the scripts weren't extracted" >&2; exit 1; }
