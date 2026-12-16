#!/usr/bin/env bash
# Checks `dcotemod character bodies`, `study` and `compare` on a stand-in game with two level archives of our own
# (made up bodies, no game data): the CHAR fields not understood yet must come out as written.
#
# Usage: tests/character-study.sh <path to dcotemod> <empty work folder>
set -euo pipefail

tool="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
out="$2"
mkdir -p "$out"
cd "$out"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }

mkdir -p game/Scripts game/Engine game/Resources/Xbox
: > game/Scripts/01_house.bat
python3 -I - game/Resources/Xbox <<'PY'
import struct, sys, os
d = sys.argv[1]
def node(i, parent, x):
    m = [1,0,0,0, 0,1,0,0, 0,0,1,0, x,0,0,1]
    return struct.pack('<6H', 0, parent, 0xFFFF, 0xFFFF, i, 0) + struct.pack('<16f', *m) + struct.pack('<16f', *m)
def body(name, cls, var, unknown, pairs, x):
    b = name.encode()
    r = struct.pack('<I', len(b)) + b + struct.pack('<7i', cls, var, *unknown)
    r += struct.pack('<H', 2) + node(1, 0xFFFF, 0.0) + node(2, 0, x)
    names = b'Bip01\0Bip01 Pelvis\0'
    r += struct.pack('<I', len(names)) + names
    r += struct.pack('<3I', 0, 7, 9)                 # no 24-byte records; the two u32 before them
    r += bytes([0, 0, 0, 0, 0xAA, 0xBB, 0xCC, 0xDD, 0xEE, 0xFF, 0x11])   # the 11 bytes after the meshes
    r += struct.pack('<I', len(pairs)) + b''.join(struct.pack('<2I', a, b) for a, b in pairs)
    return r
def archive(name, bodies):
    char = struct.pack('<2I', 1, len(bodies)) + b''.join(bodies)
    resl = struct.pack('<4I', 5, 64, 50, 897) + bytes(4000)
    chunks = [(b'CHAR', char), (b'RESL', resl)]
    data = b'KNHC' + struct.pack('<2I', 1, len(chunks))
    for sig, c in chunks:
        data += sig[::-1] + struct.pack('<I', len(c)) + c
    open(os.path.join(d, name + '.xbd'), 'wb').write(data)
    open(os.path.join(d, name + '.pc.xbd'), 'wb').close()
archive('LEVEL_A', [body('Jack Mirror', 50, 1, [1, 2, 3, 4, 5], [(100, 20), (200, 30)], 10.0),
                    body('Police Variant #0', 18, 0, [6, 7, 8, 9, 10], [(100, 20), (300, 40)], 10.0)])
archive('LEVEL_B', [body('Hybrid Variant #0', 5, 0, [11, 12, 13, 14, 15], [(100, 20), (999999, 1)], 12.5)])
PY

"$tool" character bodies --game game | tee bodies.txt
grep -q ' 50:1 .*Jack Mirror .*LEVEL_A' bodies.txt || fail "bodies did not list Jack in LEVEL_A"
grep -q '  5:0 .*LEVEL_B' bodies.txt || fail "bodies did not list the hybrid in LEVEL_B"

"$tool" character study LEVEL_A 50:1 --game game | tee study.txt
grep -q 'class 50 variant 1' study.txt || fail "study did not find 50:1"
grep -q 'five unknown u32: 1, 2, 3, 4, 5' study.txt || fail "study lost the unknown u32"
grep -q 'two u32 before them: 7, 9' study.txt || fail "study lost the two u32"
grep -q 'after the meshes: 00000000AABBCCDDEEFF11' study.txt || fail "study lost the 11 bytes"
grep -q 'pairs: 2: (100, 20) (200, 30)' study.txt || fail "study lost the pairs"
grep -q 'starting 5, 64, 50, 897' study.txt || fail "study did not read RESL's start"
grep -q 'same pairs: 18:0 Police Variant #0 (1 of 2)' study.txt || fail "study did not see the shared pair"
"$tool" character study LEVEL_A 50:1 --game game --json > study.json
python3 -I -c 'import json,sys; assert json.load(open(sys.argv[1]))["unknown"] == [1,2,3,4,5]' study.json || fail "study --json lost the unknown u32"

"$tool" character compare LEVEL_A 50:1 LEVEL_B 5:0 --game game | tee compare.txt
grep -q 'same bone names in order: True' compare.txt || fail "compare: bone names"
grep -q 'same node tree: True' compare.txt || fail "compare: node tree"
grep -q 'most a node rest place differs cm: 2.5' compare.txt || fail "compare: rest pose"
grep -q 'same pairs: 1' compare.txt || fail "compare: pairs"

if "$tool" character study LEVEL_B 50:1 --game game 2> missing.txt; then fail "study found a body LEVEL_B doesn't hold"; fi
grep -q 'LEVEL_B holds no body 50:1. It holds 5:0' missing.txt || fail "study did not say which bodies LEVEL_B holds"
"$tool" character donors LEVEL_A 50:1 --game game | tee donors.txt
grep -q 'LEVEL_B (animation pool 897)' donors.txt || fail "donors: the level's animation pool"
grep -q '  5:0   Hybrid Variant #0 .*same bones, actions: 1, not 200, 1 more' donors.txt || fail "donors: what the hybrid lends"
grep -q 'LEVEL_A (' donors.txt && fail "donors listed the body's own level"
"$tool" character donors LEVEL_A 50:1 LEVEL_B --game game --json > donors.json
python3 -c "import json,sys; j=json.load(open('donors.json')); b=j['levels'][0]['bodies'][0]; assert j['actions']==[100,200] and b['covers']==1 and b['missing']==[200] and b['same_bones'] and b['animations_inside_pool'], j" \
  || fail "donors --json"
if "$tool" character donors LEVEL_A 50:1 NO_SUCH --game game 2> nolevel.txt; then fail "donors took a level that isn't there"; fi
grep -q "no level archive 'NO_SUCH'" nolevel.txt || fail "donors: unknown level message"
echo "character study: all checks passed"
