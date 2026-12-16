#!/usr/bin/env bash
# Starts the packed macOS or Linux apps as a player gets them, with no game, and checks that they find their tool, show
# their window, and report no script error. It writes a picture of each and its log.
# Usage: tests/studio-start.sh <folder with the packages> <folder for the pictures>
set -euo pipefail
packages=$(cd "$1" && pwd)
mkdir -p "$2"
pictures=$(cd "$2" && pwd)
work=$(mktemp -d)
fail() { echo "FAIL: $*" >&2; exit 1; }

start() { # <file name> <app name> <program> <tool> [<more arguments>]
    local program tool
    if [ "$(uname)" = Darwin ]; then
        mkdir -p "$work/$1"
        hdiutil attach -quiet -nobrowse -readonly -mountpoint "$work/$1" "$(ls "$packages/$1"_*_macOS.dmg)"
        # a copy: as in the Applications folder
        ditto "$work/$1/$2.app" "$work/$2.app"
        hdiutil detach -quiet "$work/$1"
        program=$(ls "$work/$2.app/Contents/MacOS"/*) tool="$work/$2.app/Contents/Resources/$4"
    else
        tar -xJf "$(ls "$packages/$1"_*_Linux.tar.xz)" -C "$work"
        HOME="$work/home" sh "$work/$1/install.sh"
        program="$work/home/.local/share/$3/$3" tool="$work/home/.local/share/$3/$4"
        [ -x "$work/home/.local/bin/$3" ] || fail "install.sh made no command for $2"
    fi
    "$tool" version || fail "$4 doesn't run"
    local log="$pictures/$1.log" picture="$pictures/$1.png"
    local run=(env HOME="$work/home" "$program" -- "--screenshot=$picture" --wait=6 ${5:-})
    mkdir -p "$work/home"
    [ "$(uname)" = Darwin ] || run=(xvfb-run -a -s "-screen 0 1600x1000x24" "${run[@]}")
    # a runner sometimes stalls an app's first start, so a start that doesn't finish gets one more try
    local pid try
    for try in 1 2; do
        "${run[@]}" > "$log" 2>&1 &
        pid=$!
        for _ in $(seq 90); do kill -0 $pid 2>/dev/null || break; sleep 1; done
        kill -0 $pid 2>/dev/null || break
        kill $pid; wait $pid 2>/dev/null || true; cat "$log"
        [ $try = 1 ] || fail "$2 didn't finish in time"
        echo "::warning::$2 didn't finish in time, starting it once more"
    done
    wait $pid || { cat "$log"; fail "$2 ended with an error"; }
    cat "$log"
    ! grep -E "SCRIPT ERROR|Parse Error|Failed to load script|not found at" "$log" || fail "$2 reported errors"
    [ -s "$picture" ] || fail "$2 made no picture"
}

start DCoTE_Mod_Studio "DCoTE Mod Studio" dcote-mod-studio dcotemod "--project-list=1 --layout-check=1"
# every screen fits a small laptop's window: a 13-inch MacBook is 1440 wide at its normal size
grep "^LAYOUT" "$pictures/DCoTE_Mod_Studio.log" > "$work/layout" || fail "no layout check"
while read -r _ screen _ need _; do
    [ "$need" -le 1280 ] || fail "$screen needs a window $need wide"
done < "$work/layout"
start DCoTE_World_Explorer "DCoTE World Explorer" dcote-world-explorer dcoteexplore
echo PASS
