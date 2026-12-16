#!/usr/bin/env bash
# Checks that dcotemod compile stops on a call passed straight into another call, which builds a script that loses
# the inner result (the game crashed on PointAtLocation(MakePoint(...)) from Mod Studio 0.7.7), and that the same
# point put in a variable first, on one line as the Levels screen writes it, compiles to the same code as on three.
# It also stops on PointAtLocation given a character as well as a point (the game crashed on it from Mod Studio 0.7.8).
# Usage: tests/nested-call.sh <dcotemod> <empty folder>
set -euo pipefail
tool=$1
mkdir -p "$2"
cd "$2"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

mkdir -p src bin
printf 'Wait(1F);\nPointAtLocation(MakePoint(1F, 2F, 3F));\n' > src/nested.hfs
printf 'Point ptA;\nptA = MakePoint(1F, 2F, 3F);\nPointAtLocation(ptA);\n' > src/three.hfs
printf 'Point ptDcoteFace1; ptDcoteFace1 = MakePoint(1F, 2F, 3F); PointAtLocation(ptDcoteFace1); // turned in Levels\n' > src/one.hfs

if "$tool" compile src bin nested.hfs > nested.log 2>&1; then
    cat nested.log; fail "a call passed straight into another compiled"
fi
grep -q "nested.hfs line 2: MakePoint(...) is passed straight into PointAtLocation" nested.log || { cat nested.log; fail "no line named"; }
[ ! -f bin/nested.bin ] || fail "a script was built anyway"

printf 'Point ptA; Character c;\nptA = MakePoint(1F, 2F, 3F);\nPointAtLocation(c, ptA); // turned in Levels\n' > src/two.hfs
if "$tool" compile src bin two.hfs > two.log 2>&1; then
    cat two.log; fail "PointAtLocation given a character compiled"
fi
grep -q "two.hfs line 3: PointAtLocation is given 2 values" two.log || { cat two.log; fail "no line named for two values"; }

"$tool" compile src bin three.hfs one.hfs
"$tool" disasm bin/three.bin | sed -n '/^code:/,$p' > three.txt
"$tool" disasm bin/one.bin | sed -n '/^code:/,$p' > one.txt
diff three.txt one.txt || fail "the one-line point compiles differently"
grep -q "OP_GETTOP" one.txt || fail "the point is not put in its variable"
echo PASS
