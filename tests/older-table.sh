#!/usr/bin/env bash
# Checks the older function table (DCoTE-mods #65): a script compiled before functions were added to the game (base
# address 605, as in 06_refinery_explosion.bat and the developer debug scripts) decompiles with today's names, says so
# in its first line, and recompiles for today's game. Before, its calls got the names of other functions, and 33 of the
# 122 such scripts did not decompile at all.
# The test makes its own older script: it compiles a made-up script and turns it into the older form with
# data/functiontable-605.csv (today's numbers back to the older ones, values moved down to base 605).
# Usage: tests/older-table.sh <dcotemod> <empty folder>
set -euo pipefail
tool=$1
table="$(cd "$(dirname "$0")/.." && pwd)/data/functiontable-605.csv"
mkdir -p "$2"
cd "$2"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

mkdir -p src bin old back rebin nomatch nomatchsrc
cat > src/older.hfs <<'HFS'
Float fWait;
fWait = 0.5F;
RunScript("GENERAL/GeneralPreLevelSetup.hfs", fWait, 3);
D_SetGlobalInt("GS_nLevelNumber", 6);
D_PlayerUnlock();
Function238();
D_LoadLevel("07_ESOTERIC_ORDER");
HFS
"$tool" compile src bin older.hfs > compile.log 2>&1 || { cat compile.log; fail "the test script did not compile"; }

# today's form to the older one: 1 = push and 2 = gettop take an address (below the base address: a function)
python3 - "$table" bin/older.bin old/older.bin nomatch/older.bin <<'PY'
import struct, sys
table, src, dst, nomatch = sys.argv[1:]
older = {}
for line in open(table):
    if line.startswith('#') or not line.strip():
        continue
    a, b, c = map(int, line.split(','))
    for o in range(a, b + 1):
        older[c + o - a] = o
data = bytearray(open(src, 'rb').read())
length, start = struct.unpack_from('<ii', data, 256)
assert struct.unpack_from('<i', data, 268)[0] == 760
struct.pack_into('<i', data, 268, 605)
unlock = None
i = start
while i < start + length:
    op = data[i]
    if op in (1, 2, 5, 6, 8):
        v = struct.unpack_from('<h', data, i + 1)[0]
        if op in (1, 2):
            if v < 760:
                if v not in older:
                    sys.exit('no older number for function %d' % v)
                if v == 231:
                    unlock = i + 1
                v = older[v]
            else:
                v -= 155
            struct.pack_into('<h', data, i + 1, v)
        i += 3
    else:
        i += 1
open(dst, 'wb').write(data)
struct.pack_into('<h', data, unlock, 296)   # an older number with no match today
open(nomatch, 'wb').write(data)
PY

"$tool" disasm old/older.bin > disasm.log
grep -q 'base address 605 (the older function table' disasm.log || { cat disasm.log; fail "disasm does not say the script uses the older table"; }
grep -q 'fn 194 (today 231) D_PlayerUnlock' disasm.log || { cat disasm.log; fail "disasm does not give today's number and name"; }

"$tool" decompile old back > decompile.log 2>&1 || { cat decompile.log; fail "the older script did not decompile"; }
out=back/older.hfs
cat "$out"
head -1 "$out" | grep -q "older function table" || fail "the decompiled script does not say it came from the older table"
grep -q 'D_SetGlobalInt("GS_nLevelNumber", 6)' "$out" || fail "D_SetGlobalInt lost its name"
grep -q 'D_PlayerUnlock()' "$out" || fail "D_PlayerUnlock lost its name"
grep -q 'Function238()' "$out" || fail "a function with no name is not written Function238"
grep -q 'D_LoadLevel("07_ESOTERIC_ORDER")' "$out" || fail "D_LoadLevel lost its name"

"$tool" compile back rebin older.hfs > recompile.log 2>&1 || { cat recompile.log; fail "the decompiled script did not compile"; }
cmp bin/older.bin rebin/older.bin || fail "the older script does not recompile to today's form of the same script"

"$tool" decompile nomatch nomatchsrc > nomatch.log 2>&1 || { cat nomatch.log; fail "a script with an unmatched older call did not decompile"; }
grep -q 'OldFunction296()' nomatchsrc/older.hfs || { cat nomatchsrc/older.hfs; fail "an unmatched older call is not written OldFunction296"; }
if "$tool" compile nomatchsrc rebin older.hfs > nomatchcompile.log 2>&1; then fail "a script with OldFunction296 compiled"; fi
grep -q 'OldFunction296 is a call from the game.s older function table' nomatchcompile.log || { cat nomatchcompile.log; fail "the compiler does not say why OldFunction296 can't be compiled"; }
printf '\nPASS\n'
