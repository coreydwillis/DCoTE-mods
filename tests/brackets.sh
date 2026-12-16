#!/usr/bin/env bash
# Checks that dcotemod decompile keeps the brackets a script needs (DCoTE-mods #65): a - (b - c), a / (b * c),
# (a + b) * c and !(a && b) compiled and decompiled again read the same and compile to the same code. Before, the
# brackets were lost, so a script read and rebuilt subtracted or divided in another order.
# Usage: tests/brackets.sh <dcotemod> <empty folder>
set -euo pipefail
tool=$1
mkdir -p "$2"
cd "$2"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

mkdir -p src bin back rebin
cat > src/brackets.hfs <<'HFS'
Float fA;
Float fB;
Float fC;
Float fD;
int nA;
int nB;
fA = D_GetGlobalFloat("a");
fB = D_GetGlobalFloat("b");
fC = D_GetGlobalFloat("c");
nA = D_GetGlobalInt("x");
nB = D_GetGlobalInt("y");
fD = fA - (fB - fC);
fD = fA / (fB * fC);
fD = (fA + fB) * fC;
fD = fA - fB - fC;
if (!(nA && nB))
{
    fD = fA * (fB / fC);
}
HFS
"$tool" compile src bin brackets.hfs > compile.log 2>&1 || { cat compile.log; fail "the test script did not compile"; }
"$tool" decompile bin back > decompile.log 2>&1 || { cat decompile.log; fail "the test script did not decompile"; }
out=back/brackets.hfs
cat "$out"
grep -q -- '- (fVar[0-9]* - fVar[0-9]*)' "$out" || fail "a - (b - c) lost its brackets"
grep -q '/ (fVar[0-9]* \* fVar[0-9]*)' "$out" || fail "a / (b * c) lost its brackets"
grep -q '(fVar[0-9]* + fVar[0-9]*) \*' "$out" || fail "(a + b) * c lost its brackets"
grep -q '\* (fVar[0-9]* / fVar[0-9]*)' "$out" || fail "a * (b / c) lost its brackets"
grep -q '(nVar[0-9]* && nVar[0-9]*))' "$out" || fail "!(a && b) lost its brackets"
if grep -q '(fVar[0-9]* - fVar[0-9]*) -' "$out"; then fail "a - b - c gained brackets it does not need"; fi
"$tool" compile back rebin brackets.hfs > recompile.log 2>&1 || { cat recompile.log; fail "the decompiled script did not compile"; }
cmp bin/brackets.bin rebin/brackets.bin || fail "the decompiled script compiles to other code"
printf '\nPASS\n'
