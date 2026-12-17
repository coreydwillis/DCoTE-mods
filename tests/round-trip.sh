#!/usr/bin/env bash
# Checks that dcotemod decompile puts each variable's declaration where the game's compiler numbered it (DCoTE-mods #65),
# so the script compiles back to the same bytes: a variable read but never set (it decompiled as a literal 0, and its
# declaration was lost), a declaration after a negated number (-1.5F), and one after a string with backslashes
# ("01_TEST\Sub\Thing.hfs"). Before, each of these moved the declarations and the values were numbered in another order.
# It also checks a negative zero (-0F), which decompiled as "--0F" and lost its OP_NEG.
# Usage: tests/round-trip.sh <dcotemod> <empty folder>
set -euo pipefail
tool=$1
mkdir -p "$2"
cd "$2"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

mkdir -p src bin back rebin
cat > src/order.hfs <<'HFS'
Print("Order.hfs");
int nA;
int nUnset;
Point pt;
pt = MakePoint(-1.5F, 2F, -3.25F);
Float fAfter;
fAfter = D_GetGlobalFloat("f");
RunGameScript("01_TEST\Sub\Thing.hfs");
int nLate;
nLate = D_GetGlobalInt("late");
if (nUnset == 0)
{
    D_SetGlobalInt("x", nLate);
}
nA = D_GetGlobalInt("y");
D_SetGlobalFloat("g", fAfter);
TeleportToPosition(pt);
D_PlayerTeleport(pt, -0F, 0.5F, -0.25F, 1F);
HFS
"$tool" compile src bin order.hfs > compile.log 2>&1 || { cat compile.log; fail "the test script did not compile"; }
"$tool" decompile bin back > decompile.log 2>&1 || { cat decompile.log; fail "the test script did not decompile"; }
out=back/order.hfs
cat "$out"
if grep -q '(0 == 0)' "$out"; then fail "a variable that is never set decompiled as the literal 0"; fi
if grep -q -- '--0F' "$out"; then fail "a negative zero decompiled as --0F"; fi
"$tool" compile back rebin order.hfs > recompile.log 2>&1 || { cat recompile.log; fail "the decompiled script did not compile"; }
cmp bin/order.bin rebin/order.bin || { "$tool" disasm bin/order.bin > a.txt; "$tool" disasm rebin/order.bin > b.txt; diff a.txt b.txt || true; fail "the decompiled script numbers its values in another order"; }
printf '\nPASS\n'
