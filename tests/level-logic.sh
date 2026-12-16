#!/usr/bin/env bash
# Checks dcotemod level logic without any of the game's files: a made-up level of five scripts of our own and a level
# file's object list (DOBS) with a button the player uses and a volume the player walks into.
#
# Usage: tests/level-logic.sh <path to dcotemod> <empty work folder>
set -euo pipefail

tool="$(cd "$(dirname "$1")" && pwd)/$(basename "$1")"
out="$2"
mkdir -p "$out"
cd "$out"
fail() { printf 'FAIL: %s\n' "$*" >&2; exit 1; }
py=$(command -v python3 || command -v python)

mkdir -p fixture/scripts/99_test fixture/gamescripts/99_test
cat > fixture/scripts/99_test/setup.hfs <<'EOF'
String szDoor;
szDoor = "TEST_DOOR_01";
AddCharacter("Guard1", "GUARD", "99_TEST/GuardStart.hfs");
SetEventResponse("GuardDied", "99_TEST/GuardDied.hfs", 0F);
SetEventResponse("BELL_RUNG", "99_TEST/Bell.hfs", 0F);
D_SetGlobalInt("nButtons", 0);
D_SetGlobalInt("P03_bTestDone", 0);
D_SetLevelName("99_TEST_PT1");
CreateModel("Crate1", "CRATE", 0);
D_SetDoorLocked(szDoor, 1);
EOF
cat > fixture/scripts/99_test/guardstart.hfs <<'EOF'
AddWeapon(Me, "PISTOL");
EOF
cat > fixture/scripts/99_test/guarddied.hfs <<'EOF'
D_JournalAddEntry("TEST_GUARD");
EOF
cat > fixture/gamescripts/99_test/button.hfs <<'EOF'
int nCount;
nCount = D_GetGlobalInt("nButtons");
nCount = nCount + 1;
D_SetGlobalInt("nButtons", nCount);   // counted on this player's game only
if (nCount > 1)
{
    D_RunGameScript("99_TEST/Opened.hfs");
}
D_GenerateEvent("bell_rung");
EOF
cat > fixture/scripts/99_test/bell.hfs <<'EOF'
D_SetGlobalInt("nGamePart", 2);
EOF
cat > fixture/gamescripts/99_test/door.hfs <<'EOF'
D_SetInputMode(1);
EOF
cat > fixture/gamescripts/99_test/opened.hfs <<'EOF'
D_SetDoorOpen("TEST_DOOR_01", 1);
D_PlayDobCutScene("TEST_END");
D_SetInputMode(0);
D_LoadLevel("98_NEXT");
EOF
cat > fixture/gamescripts/99_test/hall.hfs <<'EOF'
D_EnablePlanarTrigger("HALL", 0);
D_DobPickUpShow("CRYSTAL", 1);
D_EnableActionNode("HALL_NODE", 0);
EOF

# DOBS: a u32 version, a u32 count and that many names (256 bytes and a u32 id), a u32 size, a u16 count and the
# records: a u32, the name's u32 id, a u32 size, then a u16 property count and the properties (u32 size, u32 key,
# u32 type, the value)
"$py" - <<'EOF'
import struct
def text(key, t):
    b = t.encode("latin-1")
    return struct.pack("<IIIH", 10 + len(b), key, 0, len(b)) + b
def place(x, y, z):
    return struct.pack("<IIIfff", 20, 0, 5, x, y, z)
def record(i, props):
    body = struct.pack("<H", len(props)) + b"".join(props)
    return struct.pack("<III", 0, i, len(body)) + body
names = ["BUTTON_A", "HALL_TRIGGER", "FRONT_DOOR"]
recs = [
    record(1, [text(100, "DOB(USEPOINT){BUTTON_A}"), place(100, 200, 50), text(1, "gamescripts\\99_test\\button.hfs")]),
    record(2, [text(100, "DOB(TRIGGER){HALL_TRIGGER}"), text(3, "gamescripts\\99_test\\hall.hfs")]),
    record(3, [text(100, "DOB(DOOR){FRONT_DOOR}"), text(7, "gamescripts\\99_test\\door.hfs")]),
]
d = struct.pack("<II", 1, len(names))
for i, n in enumerate(names, 1):
    d += n.encode().ljust(256, b"\0") + struct.pack("<I", i)
rest = struct.pack("<H", len(recs)) + b"".join(recs)
d += struct.pack("<I", len(rest)) + rest
open("fixture/99_TEST.dobs", "wb").write(d)
EOF

"$tool" level logic 99_TEST --scripts fixture --dobs fixture/99_TEST.dobs | tee logic.txt
"$tool" level logic 99_TEST --scripts fixture --dobs fixture/99_TEST.dobs --json > logic.json
grep -q '^Gaps: what only one player' logic.txt || fail "the report has no gaps section"
grep -q 'global nButtons: set in gamescripts/99_test/button.hfs:4,' logic.txt || fail "the report does not name nButtons as a gap"

"$py" - <<'EOF'
import json, sys
r = json.load(open("logic.json"))
fails = []
def check(ok, what):
    if not ok: fails.append(what)
runs = {s["key"]: s["runs"] for s in r["scripts"]}
check(runs.get("99_test/setup.hfs") == "all", "setup runs in every game")
check(runs.get("99_test/guardstart.hfs") == "all", "the guard's start script runs where its AddCharacter does")
check(runs.get("99_test/button.hfs") == "player", "the button's script runs for the player who used it")
check(runs.get("99_test/opened.hfs") == "player", "a script the button's script starts runs for that player only")
check(runs.get("99_test/hall.hfs") == "player", "the volume's script runs for the player who walked in")
check(runs.get("99_test/guarddied.hfs") == "engine", "an event no script raises is the game's own")
check(runs.get("99_test/bell.hfs") == "player", "an event's answer runs where the event is raised, whatever its case")
check(runs.get("99_test/door.hfs") == "player", "a door's opened hook runs for the player who opened it")
hooks = {(h["object"], h["event"], h["when"]) for h in r["hooks"]}
check(hooks == {("BUTTON_A", 1, "used"), ("HALL_TRIGGER", 3, "walked into"), ("FRONT_DOOR", 7, "opened")}, "the hooks are read and named by kind: %s" % sorted(hooks))
ev = {e["name"].lower(): e for e in r["events"]}
check(ev.get("bell_rung", {}).get("runs") == "player" and len(ev["bell_rung"]["raisers"]) == 1 and len(ev["bell_rung"]["answers"]) == 1,
      "the bell event is raised once and answered once, in one player's game")
check(ev.get("guarddied", {}).get("runs") == "engine", "GuardDied is raised by the game")
sp = {(s["function"], s["name"], s["model"], s["start"]) for s in r["spawns"]}
check(sp == {("AddCharacter", "Guard1", "GUARD", "99_TEST/GuardStart.hfs"), ("CreateModel", "Crate1", "CRATE", "")}, "the spawns: %s" % sorted(sp))
check(r["sublevels"] == ["99_TEST_PT1"], "the sub-level D_SetLevelName names")
check(any(h["place"] == [100, 200, 50] for h in r["hooks"]), "the button's place is read")
g = {x["name"]: x for x in r["globals"]}
check("nButtons" in g and len(g["nButtons"]["sets"]) == 2 and len(g["nButtons"]["reads"]) == 1, "nButtons is set twice and read once")
check(g.get("nButtons", {}).get("oneplayer") is True, "nButtons is changed in one player's game")
check(g.get("P03_bTestDone", {}).get("persistent") is True, "a P03_ global is kept between levels")
check(g.get("nGamePart", {}).get("progress") is True and g["nGamePart"]["oneplayer"] is True, "nGamePart is how far the player got, set in one game")
eff = {(e["function"], e["target"]): e for e in r["effects"]}
check(eff.get(("D_SetDoorLocked", "TEST_DOOR_01"), {}).get("sync") == "shared", "a door's lock is shared, its name read from a String variable")
check(eff.get(("D_LoadLevel", "98_NEXT"), {}).get("runs") == "player", "the level change runs for one player")
check(eff.get(("D_DobPickUpShow", "CRYSTAL"), {}).get("sync") == "partly", "a pickup is partly shared")
check(eff.get(("D_EnableActionNode", "HALL_NODE"), {}).get("category") == "world", "a command sorted only by its kind is in the table")
check(all(e["sync"] == "local" for e in r["effects"] if e["function"] == "D_SetInputMode"), "the input mode is the player's own")
gaps = {e["function"] for e in r["effects"] if e["runs"] == "player" and e["sync"] not in ("shared", "local")}
check(gaps == {"D_PlayDobCutScene", "D_LoadLevel", "D_EnablePlanarTrigger", "D_DobPickUpShow", "D_EnableActionNode", "D_GenerateEvent"}, "the gaps: %s" % sorted(gaps))
if fails:
    print("FAIL: " + "; ".join(fails)); sys.exit(1)
EOF

printf '\nPASS\n'
