#!/usr/bin/env bash
# Checks `dcotemod character copy`, `copies` and `uncopy` on a stand-in game with two level archives of our own (made up
# bodies, textures and vertex buffers, no game data): the copied body's art must come along with new ids, the donor's
# eyes and animation pairs must replace its own, and the level's own records must stay as they were.
#
# Usage: tests/character-copy.sh <path to dcotemod> <empty work folder>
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
def skinned(node_id, name, normal, colour, vb):
    n = name.encode()
    m = struct.pack('<iBB', node_id, 2, len(n)) + n + struct.pack('<iB', 0, 0)
    m += struct.pack('<iB4fHHi', 3, 0, 0, 0, 0, 1, 0, 0, 1)          # 3 vertices, no morphs, center, 1 face
    m += struct.pack('<HHii', normal, colour, vb, 0)                  # textures, buffer, no bones
    m += struct.pack('<3H', 0, 1, 2) + struct.pack('<HHi', 0, 0, 0) + bytes(68)
    return m
def rigid(node_id, name, vb, first):
    n = name.encode()
    m = struct.pack('<iBB', node_id, 1, len(n)) + n + struct.pack('<iB', 0, 0)
    m += b'*' + struct.pack('<B4fHHiiiiI', 0, 0, 0, 0, 1, 0, 0xFFFF, 3, 0x12, vb, first, 1)
    m += struct.pack('<3H', 0, 1, 2) + struct.pack('<iB', -1, 0)
    return m
def body(name, cls, var, meshes, tail, pairs):
    b = name.encode()
    r = struct.pack('<I', len(b)) + b + struct.pack('<7i', cls, var, 9, 0, 1, 0, 0)
    r += struct.pack('<H', 3) + node(1, 0xFFFF, 0.0) + node(2, 0, 10.0) + node(3, 0, 20.0)
    names = b'Bip01\0Bip01 Pelvis\0'
    r += struct.pack('<I', len(names)) + names + struct.pack('<3I', 0, 67, 5)
    r += b''.join(meshes) + tail
    r += struct.pack('<I', len(pairs)) + b''.join(struct.pack('<2I', a, b) for a, b in pairs)
    return r
def tex(i, fill):
    return struct.pack('<H', i) + b'DXT1' + struct.pack('<HHI', 4, 4, 8) + bytes([fill]) * 8
def buf(i, stride, fill):
    return struct.pack('<HII', i, stride, stride * 3) + bytes([fill]) * (stride * 3)
def archive(name, bodies, textures, buffers, table, pool):
    char = struct.pack('<2I', 1, len(bodies)) + b''.join(bodies)
    resl = struct.pack('<4I', 5, len(textures), len(buffers), pool) + b'RESOURCES' + b'\xad' * 3
    resl += struct.pack('<HI', 20000, len(table)) + b''.join(struct.pack('<i', t) for t in table)
    chunks = [(b'RESL', resl), (b'DYNL', struct.pack('<2I', 1, 0)), (b'CHAR', char)]
    data = b'KNHC' + struct.pack('<2I', 1, len(chunks))
    for sig, c in chunks:
        data += sig[::-1] + struct.pack('<I', len(c)) + c
    open(os.path.join(d, name + '.xbd'), 'wb').write(data)
    open(os.path.join(d, name + '.pc.xbd'), 'wb').write(b''.join(textures) + b''.join(buffers))
# LEVEL_A: Jack (normal map 20000, colour 20001, buffer 20003; an eye in the shared pool, 20002) and a policeman
jack = body('Jack Mirror', 50, 1, [skinned(2, '#LOD[0]{0}', 20000, 20001, 20003), rigid(3, 'Sphere01', 20002, 52)],
            bytes.fromhex('A4DC1200FF000000000000'), [(100, 1), (200, 2), (300, 3)])
police = body('Police', 18, 1, [rigid(3, 'eyeL', 20002, 0)], bytes.fromhex('A4DC1200FF000000000000'), [(100, 4)])
archive('LEVEL_A', [jack, police], [tex(0, 0x10), tex(1, 0x11)], [buf(0, 20, 0x20), buf(1, 36, 0x21)], [0, 1, 0, 1], 5)
# LEVEL_B: a hybrid with its own textures and buffer, and an eye in its shared pool (20003 -> buffer 0)
hybrid = body('Hybrid', 5, 1, [skinned(2, '#LOD[0]{0}', 20000, 20001, 20002), rigid(3, 'eyeL', 20003, 208)],
              bytes.fromhex('A4DC1200FF000000000000'), [(100, 7), (300, 8), (400, 9)])
archive('LEVEL_B', [hybrid], [tex(0, 0x30), tex(1, 0x31), tex(2, 0x32)], [buf(0, 20, 0x40), buf(1, 36, 0x41)],
        [0, 1, 1, 0, 2], 12)
PY
cp game/Resources/Xbox/LEVEL_B.xbd game/Resources/Xbox/LEVEL_B.pc.xbd .

"$tool" character copy LEVEL_A 50:1 LEVEL_B --donor 5:1 --game game | tee copy.txt
grep -q 'Copied LEVEL_A 50:1 into LEVEL_B as 50:1' copy.txt || fail "copy did not say what it did"
grep -q '5:1 lacks 1 of 50:1.s actions (200)' copy.txt || fail "copy did not name the action the donor lacks"
[ -f game/mods/Resources/Xbox/LEVEL_B.xbd ] && [ -f game/mods/Resources/Xbox/LEVEL_B.pc.xbd ] || fail "copy wrote no mods copies"
cmp -s LEVEL_B.xbd game/Resources/Xbox/LEVEL_B.xbd && cmp -s LEVEL_B.pc.xbd game/Resources/Xbox/LEVEL_B.pc.xbd || fail "copy changed the game's own files"

python3 -I - game LEVEL_B.pc.xbd <<'PY' || fail "the copied body's art is not where its ids say"
import struct, sys
game, own_res = sys.argv[1], open(sys.argv[2], 'rb').read()
d = open(game + '/mods/Resources/Xbox/LEVEL_B.xbd', 'rb').read()
res = open(game + '/mods/Resources/Xbox/LEVEL_B.pc.xbd', 'rb').read()
chunks, p = {}, 12
for _ in range(struct.unpack_from('<I', d, 8)[0]):
    sig = d[p:p + 4][::-1].decode(); n = struct.unpack_from('<I', d, p + 4)[0]; chunks[sig] = d[p + 8:p + 8 + n]; p += 8 + n
assert p == len(d)
resl = chunks['RESL']
assert struct.unpack_from('<4I', resl) == (5, 5, 3, 12), struct.unpack_from('<4I', resl)
at = resl.index(struct.pack('<H', 20000), 16)
count = struct.unpack_from('<I', resl, at + 2)[0]
table = struct.unpack_from('<%di' % count, resl, at + 6)
assert at + 6 + 4 * count == len(resl)
assert table == (0, 1, 1, 0, 2, 3, 4, 2), table          # 20005, 20006 textures 3, 4; 20007 buffer 2
entries, p = [], 0
while p < len(res):
    if res[p + 2:p + 4] == b'DX':
        n = 14 + struct.unpack_from('<I', res, p + 10)[0]; entries.append(('t', res[p:p + n]))
    else:
        n = 10 + struct.unpack_from('<I', res, p + 6)[0]; entries.append(('b', res[p:p + n]))
    p += n
kinds = ''.join(k for k, _ in entries)
assert kinds == 'tttttbbb', kinds
t = [e for k, e in entries if k == 't']; b = [e for k, e in entries if k == 'b']
assert t[3][2:] == (b'DXT1' + struct.pack('<HHI', 4, 4, 8) + bytes([0x10]) * 8) and t[3][:2] == struct.pack('<H', 3)
assert t[4][14:] == bytes([0x11]) * 8 and t[4][:2] == struct.pack('<H', 4)
assert b[2][:2] == struct.pack('<H', 2) and b[2][10:] == bytes([0x21]) * 108
assert res.startswith(own_res[:3 * 22]) and res.endswith(b[2])
char = chunks['CHAR']
assert struct.unpack_from('<I', char, 4)[0] == 2
assert char.endswith(struct.pack('<I', 3) + struct.pack('<6I', 100, 7, 300, 8, 400, 9))
PY

# the mods copies read back as the game's own files
mkdir -p check/Scripts check/Engine check/Resources/Xbox
: > check/Scripts/01_house.bat
cp game/mods/Resources/Xbox/* check/Resources/Xbox/
"$tool" character study LEVEL_B 50:1 --game check | tee study.txt
grep -q 'mesh #LOD\[0\]{0}: skinned, node 2, 3 vertices, texture 20006, normal map 20005, buffer 20007' study.txt || fail "the copy's skinned mesh has the wrong ids"
grep -q 'mesh eyeL: normal, node 3, .*buffer 20003' study.txt || fail "the copy does not have the donor's eye"
grep -q 'pairs: 3: (100, 7) (300, 8) (400, 9)' study.txt || fail "the copy does not have the donor's pairs"
"$tool" character study LEVEL_B 5:1 --game check | grep -q 'buffer 20002' || fail "the level's own body changed"

"$tool" character copies --game game | grep -q 'LEVEL_B 50:1: LEVEL_A 50:1, animations of 5:1' || fail "copies did not list the copy"
if "$tool" character copy LEVEL_A 50:1 LEVEL_B --donor 5:1 --game game 2> twice.txt; then fail "copy took the same body twice"; fi
grep -q 'already has a copied body 50:1' twice.txt || fail "copy did not say why it refused"
if "$tool" character copy LEVEL_A 50:1 LEVEL_B --donor 5:1 --as 5:1 --game game 2> taken.txt; then fail "copy took a class:variant the level has"; fi
grep -q 'already holds a body 5:1' taken.txt || fail "copy did not name the body it clashes with"
"$tool" character copy LEVEL_A 50:1 LEVEL_B --donor 5:1 --as 50:2 --game game > /dev/null
"$tool" character copies --game game --json > copies.json
python3 -I -c 'import json,sys; c=json.load(open(sys.argv[1]))["copies"]["LEVEL_B"]; assert [x["as"] for x in c] == ["50:1","50:2"], c' copies.json || fail "copies --json"

"$tool" character uncopy LEVEL_B 50:2 --game game > /dev/null
"$tool" character copies --game game | grep -q '50:2' && fail "uncopy left 50:2"
cp game/mods/Resources/Xbox/LEVEL_B.pc.xbd one-copy.pc.xbd
"$tool" character uncopy LEVEL_B all --game game > /dev/null
[ ! -e game/mods/Resources/Xbox/LEVEL_B.xbd ] && [ ! -e game/mods/Resources/Xbox/LEVEL_B.pc.xbd ] || fail "uncopy left the mods copies"
[ ! -e game/mods/.dcotemod-characters.json ] || fail "uncopy left the list"

# a .pc.xbd copy another tool wrote (edited textures) is never overwritten
cp one-copy.pc.xbd game/mods/Resources/Xbox/LEVEL_B.pc.xbd
if "$tool" character copy LEVEL_A 50:1 LEVEL_B --donor 5:1 --game game 2> theirs.txt; then fail "copy overwrote another .pc.xbd copy"; fi
grep -q 'has its own copy of LEVEL_B.pc.xbd' theirs.txt || fail "copy did not say why it refused"
cmp -s one-copy.pc.xbd game/mods/Resources/Xbox/LEVEL_B.pc.xbd || fail "the other .pc.xbd copy changed"

rm game/mods/Resources/Xbox/LEVEL_B.pc.xbd

# --donor auto, into every level at once (LEVEL_A is the source and is left out)
"$tool" character copy LEVEL_A 50:1 all --donor auto --game game | tee auto.txt
grep -q 'Copied LEVEL_A 50:1 into LEVEL_B as 50:1, with the animations of LEVEL_B.s 5:1' auto.txt || fail "auto did not pick the hybrid"
grep -q 'LEVEL_A' <("$tool" character copies --game game | cut -d' ' -f1) && fail "all copied a body into its own level"
"$tool" character copy LEVEL_A 50:1 all --donor auto --game game | grep -q 'LEVEL_B: already has the copy 50:1' || fail "all did not skip a level that has the copy"
"$tool" character uncopy all --game game | grep -q 'Removed 1 copied body' || fail "uncopy all"
[ ! -e game/mods/Resources/Xbox/LEVEL_B.xbd ] || fail "uncopy all left a mods copy"

# kinds: the game's AI_Model_Mapping (here a made up mods\Settings\AnimSettings.xml) says which bodies move alike.
# Humans (0) and hybrids (1) lend to each other; a Deep One (2) takes no human's or hybrid's animations.
mkdir -p game/mods/Settings
printf '<Anim_Settings>\n<AI_Model_Mapping>\n<ModelID_5>1</ModelID_5> <!-- hybrid -->\n<ModelID_50>2</ModelID_50>\n<ModelID_60>0</ModelID_60>\n</AI_Model_Mapping>\n</Anim_Settings>\n' > game/mods/Settings/AnimSettings.xml
if "$tool" character copy LEVEL_A 50:1 LEVEL_B --donor 5:1 --game game 2> kind.txt; then fail "copy gave a Deep One a hybrid's animations"; fi
grep -q '50:1 is a Deep One and 5:1 in LEVEL_B a hybrid' kind.txt || fail "copy did not say why the donor doesn't fit"
if "$tool" character copy LEVEL_A 50:1 LEVEL_B --donor auto --game game 2> kindauto.txt; then fail "auto picked a donor of another kind"; fi
grep -q 'no body there moves like 50:1 (a Deep One)' kindauto.txt || fail "auto did not say no body moves like it"
"$tool" character donors LEVEL_A 50:1 LEVEL_B --game game | grep -q 'a hybrid, doesn.t fit' || fail "donors did not mark the hybrid as not fitting"
if "$tool" character copy LEVEL_A 50:1 LEVEL_B --donor 5:1 --as 60:1 --game game 2> kindas.txt; then fail "copy took --as of another kind"; fi
[ ! -e game/mods/Resources/Xbox/LEVEL_B.xbd ] || fail "a refused copy left a mods copy"
printf '<Anim_Settings>\n<AI_Model_Mapping>\n<ModelID_5>1</ModelID_5>\n<ModelID_50>0</ModelID_50>\n</AI_Model_Mapping>\n</Anim_Settings>\n' > game/mods/Settings/AnimSettings.xml
"$tool" character copy LEVEL_A 50:1 LEVEL_B --donor auto --game game | grep -q 'with the animations of LEVEL_B.s 5:1' || fail "a human did not take a hybrid's animations"
# a copy listed before kinds were checked: copies says it won't be drawn
printf '<Anim_Settings>\n<AI_Model_Mapping>\n<ModelID_5>1</ModelID_5>\n<ModelID_50>2</ModelID_50>\n</AI_Model_Mapping>\n</Anim_Settings>\n' > game/mods/Settings/AnimSettings.xml
"$tool" character copies --game game | grep -q "5:1's animations don't fit it" || fail "copies did not flag a copy whose donor doesn't fit"
"$tool" character uncopy all --game game > /dev/null
rm -r game/mods/Settings

echo "character copy: all checks passed"
