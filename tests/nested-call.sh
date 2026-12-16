#!/usr/bin/env bash
# Checks that dcotemod compile stops on a call passed straight into another call, which builds a script that loses
# the inner result (the game crashed on PointAtLocation(MakePoint(...)) from Mod Studio 0.7.7), and that the same
# point put in a variable first, on one line as the Levels screen writes it, compiles to the same code as on three.
# It also stops on PointAtLocation given other than the four values the game reads (character, point, time, mode):
# the game crashed on two values and on one, both written by Mod Studio 0.7.8.
# Usage: tests/nested-call.sh <dcotemod> <empty folder>
set -euo pipefail
tool=$1
mkdir -p "$2"
cd "$2"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

mkdir -p src bin
printf 'Wait(1F);\nPointAtLocation(Me, MakePoint(1F, 2F, 3F), 0.5F, 2);\n' > src/nested.hfs
printf 'Point ptA;\nptA = MakePoint(1F, 2F, 3F);\nPointAtLocation(Me, ptA, 0.5F, 2);\n' > src/three.hfs
printf 'Point ptDcoteFace1; ptDcoteFace1 = MakePoint(1F, 2F, 3F); PointAtLocation(Me, ptDcoteFace1, 0.5F, 2); // turned in Levels\n' > src/one.hfs

if "$tool" compile src bin nested.hfs > nested.log 2>&1; then
    cat nested.log; fail "a call passed straight into another compiled"
fi
grep -q "nested.hfs line 2: MakePoint(...) is passed straight into PointAtLocation" nested.log || { cat nested.log; fail "no line named"; }
[ ! -f bin/nested.bin ] || fail "a script was built anyway"

for n in 1 2; do
    if [ "$n" = 1 ]; then call='PointAtLocation(ptA)'; else call='PointAtLocation(c, ptA)'; fi
    printf 'Point ptA; Character c;\nptA = MakePoint(1F, 2F, 3F);\n%s; // turned in Levels\n' "$call" > src/short$n.hfs
    if "$tool" compile src bin short$n.hfs > short$n.log 2>&1; then
        cat short$n.log; fail "PointAtLocation given $n value(s) compiled"
    fi
    grep -q "short$n.hfs line 3: PointAtLocation is given $n values" short$n.log || { cat short$n.log; fail "no line named for $n value(s)"; }
done
printf 'Character c; Point ptA;\nptA = MakePoint(1F, 2F, 3F);\nPointAtLocation(c, ptA, 0.5F, 2);\nPointAtCharacter(Me, Player, 0F, 0);\n' > src/four.hfs
"$tool" compile src bin four.hfs > four.log 2>&1 || { cat four.log; fail "the four-value form did not compile"; }

"$tool" compile src bin three.hfs one.hfs
"$tool" disasm bin/three.bin | sed -n '/^code:/,$p' > three.txt
"$tool" disasm bin/one.bin | sed -n '/^code:/,$p' > one.txt
diff three.txt one.txt || fail "the one-line point compiles differently"
grep -q "OP_GETTOP" one.txt || fail "the point is not put in its variable"
echo PASS
