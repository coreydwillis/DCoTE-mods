#!/usr/bin/env bash
# Checks the functions this project found in the game's exe (data/functiontable-extra.csv, DCoTE-mods #65): each
# compiles to its id and decompiles back to its name, and D_RestrictViewAngleToCharacterDirection, which sucklead's
# table puts at 399, compiles to 453.
# Usage: tests/function-names.sh <dcotemod> <empty folder>
set -euo pipefail
tool=$1
mkdir -p "$2"
cd "$2"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

mkdir -p src bin back
cat > src/names.hfs <<'HFS'
Print("Names.hfs");
Float fHealth;
D_SetSepiaToneLevel(1, 0.5F, 2F);
D_AnimateParticleSystemPath("Ps", "Path", 1, 0);
D_RestrictViewAngleToCharacterDirection(Player, 70F);
fHealth = D_DagonGetHealth();
D_SetGlobalFloat("f", fHealth);
HFS
"$tool" compile src bin names.hfs > compile.log 2>&1 || { cat compile.log; fail "the test script did not compile"; }
"$tool" disasm bin/names.bin > names.txt
cat names.txt | grep 'fn '
for id in 563 566 453 572; do
  grep -q "fn $id " names.txt || fail "function $id is not called"
done
if grep -q 'fn 399 ' names.txt; then fail "D_RestrictViewAngleToCharacterDirection compiled to 399"; fi
"$tool" decompile bin back > decompile.log 2>&1 || { cat decompile.log; fail "the test script did not decompile"; }
for name in D_SetSepiaToneLevel D_AnimateParticleSystemPath D_RestrictViewAngleToCharacterDirection D_DagonGetHealth; do
  grep -q "$name(" back/names.hfs || { cat back/names.hfs; fail "$name did not decompile with its name"; }
done
printf '\nPASS\n'
