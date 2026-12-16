#!/usr/bin/env bash
# Packs what build.ps1 made for macOS or Linux, on that system:
#   macOS: a disk image for Mod Studio and one for World Explorer
#   Linux: a .tar.xz for each
# Usage: packaging/package.sh [<dist folder>] [<folder for the packages>]
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
case "$(uname)" in Darwin) system=macos ;; Linux) system=linux ;; *) echo "Run this on macOS or Linux." >&2; exit 1 ;; esac
dist=$(cd "${1:-$root/dist/$system}" && pwd)
out=${2:-$dist/packages}
rm -rf "$out" && mkdir -p "$out"
out=$(cd "$out" && pwd)
version=$(sed -n 's/^config\/version="\([0-9.]*\)".*/\1/p' "$root/gui/project.godot")
[ -n "$version" ] || { echo "No version in gui/project.godot." >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

# Everything the program needs, without the exported app itself and what belongs to the other package.
companions() { # <from> <to> <exported app>
    mkdir -p "$2"
    for item in "$1"/*; do
        case "${item##*/}" in "$3" | world-explorer | packages) continue ;; esac
        cp -R "$item" "$2/"
    done
}

package() { # <from> <exported app> <tool> <file name> <menu name> <installed name>
    if [ "$system" = macos ]; then
        mkdir -p "$work/$4"
        ditto -x -k "$1/$2" "$work/$4"
        local apps=("$work/$4"/*.app)
        [ ${#apps[@]} = 1 ] && [ -d "${apps[0]}" ] || { echo "$2 doesn't hold one app." >&2; exit 1; }
        local app="$work/$4/$5.app"
        [ "${apps[0]}" = "$app" ] || mv "${apps[0]}" "$app"
        companions "$1" "$app/Contents/Resources" "$2"
        codesign --force --sign - "$app/Contents/Resources/$3"
        codesign --force --sign - "$app"
        codesign --verify --deep --strict "$app"
        ln -s /Applications "$work/$4/Applications"
        hdiutil create -quiet -ov -fs HFS+ -format UDZO -volname "$5" -srcfolder "$work/$4" "$out/$4_${version}_macOS.dmg"
    else
        companions "$1" "$work/$4" "$2"
        cp "$1/$2" "$work/$4/$6"
        cp "$root/gui/assets/graphics/icon.svg" "$work/$4/icon.svg"
        sed -e "s/@NAME@/$5/g" -e "s/@PROGRAM@/$6/g" "$root/packaging/install.sh.in" > "$work/$4/install.sh"
        chmod 755 "$work/$4/install.sh" "$work/$4/$6" "$work/$4/$3"
        # xz with every core: tar's -J uses one, which took over a minute here
        tar -C "$work" --owner=0 --group=0 -cf - "$4" | xz -T0 -6 > "$out/$4_${version}_Linux.tar.xz"
    fi
}

suffix=$([ "$system" = macos ] && echo .zip || echo .x86_64)
package "$dist" "DCoTEModStudio$suffix" dcotemod DCoTE_Mod_Studio "DCoTE Mod Studio" dcote-mod-studio
package "$dist/world-explorer" "DCoTEWorldExplorer$suffix" dcoteexplore DCoTE_World_Explorer "DCoTE World Explorer" dcote-world-explorer

cd "$out"
for file in *; do
    if [ "$system" = macos ]; then shasum -a 256 "$file"; else sha256sum "$file"; fi > "$file.sha256"
done
ls -l
