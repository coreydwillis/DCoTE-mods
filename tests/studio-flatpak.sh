#!/usr/bin/env bash
# Installs Mod Studio's Flatpak as a player does, checks what it may use, and starts it on X11 and on Wayland.
# None of the game's files are used. Needs xvfb, weston and dbus.
# Usage: tests/studio-flatpak.sh <the .flatpak file> <folder for the pictures>
set -euo pipefail
id=io.github.coreydwillis.DCoTEModStudio
mkdir -p "$2"
pictures=$(cd "$2" && pwd)
fail() { echo "FAIL: $*" >&2; exit 1; }
inside() { dbus-run-session flatpak run --user --command=sh "$id" -c "$1"; }
lib=/app/share/dcote-mod-studio

dbus-run-session flatpak install --user --noninteractive "$1"
flatpak info --user --show-permissions "$id" | tee "$pictures/permissions.txt"
# an app store warns about X11 without "fallback-x11", all devices, the whole home folder, and programs outside the sandbox
grep -q "^sockets=.*fallback-x11" "$pictures/permissions.txt" || fail "X11 isn't just a fallback"
if grep -E "^devices=.*all|^filesystems=(.*;)?(home|host|~|/[^;:]*)(:[a-z]+)?(;|$)|org.freedesktop.Flatpak" "$pictures/permissions.txt"; then
    fail "it may use more than it needs"
fi
flatpak info --user --show-metadata "$id" | grep -q "^devices=dri;input;$" || fail "no controllers"

# every program finds its libraries in the runtime
inside "for f in $lib/dcote-mod-studio $lib/DCoTE_Recomp/bin/* $lib/DCoTE_Recomp/lib/*.so* $lib/DCoTE_Recomp/Helpers/*; do ldd \$f; done" > "$pictures/libraries.txt" 2>&1 || true
grep -q "libc.so" "$pictures/libraries.txt" || fail "no list of libraries"
if grep "not found" "$pictures/libraries.txt"; then fail "a library is missing"; fi
inside "$lib/dcotemod version"
inside "command -v pkill && command -v gio && command -v xdg-open" || fail "a program that the Studio starts is missing"
inside "command -v ffmpeg || echo 'no ffmpeg'"
inside "mkdir -p ~/Documents/DCoTE-mods/new ~/Games/new && rmdir ~/Documents/DCoTE-mods/new ~/Games/new && ! ls ~/.bashrc" || fail "wrong folders"

# new projects go to the Documents folder that the player sees
documents=$(inside "xdg-user-dir DOCUMENTS" 2> /dev/null)
[ "$documents" = "$HOME/Documents" ] || fail "Documents is $documents"

# Run finds the DCoTE Recomp in here, which refuses a stand-in game
mkdir -p ~/Games/stand-in/Engine ~/Games/stand-in/Scripts
echo "not the game" | tee ~/Games/stand-in/Engine/CoCMainWin32.exe > ~/Games/stand-in/Scripts/01_house.bat
out=$(inside "$lib/dcotemod run --game ~/Games/stand-in" 2>&1 || true)
echo "$out"
grep -q "is not the GOG release" <<< "$out" || fail "Run didn't reach DCoTE Recomp"

start() { # <name> <what starts a screen for the command after it>...
    local name=$1 log=$pictures/$1.log picture=$HOME/Games/$1.png
    shift
    timeout 120 "$@" dbus-run-session flatpak run --user "$id" -- "--screenshot=$picture" --wait=6 --project-list=1 > "$log" 2>&1 || { cat "$log"; fail "$name: it ended with an error"; }
    cat "$log"
    if grep -E "SCRIPT ERROR|Parse Error|Failed to load script|not found at" "$log"; then fail "$name: it reported errors"; fi
    [ -s "$picture" ] || fail "$name: no picture"
    cp "$picture" "$pictures/"
}
start x11 env -u WAYLAND_DISPLAY xvfb-run -a -s "-screen 0 1600x1000x24"

export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-$(mktemp -d)}
weston --backend=headless --renderer=gl --socket=studio-test --width=1600 --height=1000 --idle-time=0 > "$pictures/weston.log" 2>&1 &
weston=$!
trap 'kill $weston 2> /dev/null || true' EXIT
for _ in $(seq 50); do [ -S "$XDG_RUNTIME_DIR/studio-test" ] && break; sleep 0.2; done
[ -S "$XDG_RUNTIME_DIR/studio-test" ] || { cat "$pictures/weston.log"; fail "weston didn't start"; }
start wayland env -u DISPLAY WAYLAND_DISPLAY=studio-test
echo PASS
