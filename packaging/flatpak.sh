#!/usr/bin/env bash
# Makes the Mod Studio download for SteamOS, Bazzite and other systems with Flatpak, from what package.sh made for Linux:
#   packaging/flatpak.sh <folder with the packages> [<a DCoTE Recomp download>]
# The game can't be started from another Flatpak without access to the whole computer, so this one has its own DCoTE
# Recomp, the build in flatpak/recomp.json. Libraries come from the GNOME runtime on Flathub, the one the launcher uses.
# Needs flatpak, zstd and appstreamcli with compose (Ubuntu: flatpak zstd appstream appstream-compose librsvg2-bin librsvg2-common).
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out=$(cd "$1" && pwd)
id=io.github.coreydwillis.DCoTEModStudio
runtime=50
version=$(sed -n 's/^config\/version="\([0-9.]*\)".*/\1/p' "$here/../gui/project.godot")
grep -q "<release version=\"$version\"" "$here/flatpak/$id.metainfo.xml" || { echo "$version isn't in the metainfo file." >&2; exit 1; }
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
app=$work/app files=$work/app/files
lib=$files/share/dcote-mod-studio
mkdir -p "$app/var" "$lib" "$files/bin" "$files/share/applications" "$files/share/metainfo" "$files/share/licenses/$id"

value() { sed -n "s/^ *\"$1\": \"\(.*\)\",*$/\1/p" "$here/flatpak/recomp.json"; }
recomp=${2:-$work/recomp.tar.zst}
[ -n "${2:-}" ] || curl -fsSL --retry 3 -o "$recomp" "https://github.com/coreydwillis/DCotE-Recomp/releases/download/$(value version)/$(value file)"
echo "$(value sha256)  $recomp" | sha256sum -c

tar -xJf "$out/DCoTE_Mod_Studio_${version}_Linux.tar.xz" -C "$lib" --strip-components 1
rm "$lib/install.sh"
tar --zstd -xf "$recomp" -C "$lib"
test -x "$lib/DCoTE_Recomp/bin/DCoTERecomp"
cp "$lib"/LICENSE* "$files/share/licenses/$id/"
install -m 755 "$here/flatpak/dcote-mod-studio" "$files/bin/"
cp "$here/flatpak/$id.desktop" "$files/share/applications/"
cp "$here/flatpak/$id.metainfo.xml" "$files/share/metainfo/"
if command -v desktop-file-validate >/dev/null 2>&1; then
    desktop-file-validate "$files/share/applications/$id.desktop"
fi
appstreamcli validate --no-net --explain "$files/share/metainfo/$id.metainfo.xml"
mkdir -p "$files/share/icons/hicolor/scalable/apps" "$files/share/icons/hicolor/128x128/apps" "$files/share/icons/hicolor/512x512/apps"
cp "$lib/icon.svg" "$files/share/icons/hicolor/scalable/apps/$id.svg"
rsvg-convert -w 128 -h 128 "$lib/icon.svg" -o "$files/share/icons/hicolor/128x128/apps/$id.png"
rsvg-convert -w 512 -h 512 "$lib/icon.svg" -o "$files/share/icons/hicolor/512x512/apps/$id.png"
# the name, icon and version that an app store shows
appstreamcli compose --print-report=full --prefix=/ --origin="$id" --result-root="$files" --data-dir="$files/share/app-info/xmls" \
    --icons-dir="$files/share/app-info/icons/flatpak" --components="$id" "$files"

# what flatpak build-init writes, which asks for the whole GNOME SDK. Nothing is compiled here
printf '[Application]\nname=%s\nruntime=org.gnome.Platform/x86_64/%s\nsdk=org.gnome.Sdk/x86_64/%s\n' "$id" "$runtime" "$runtime" > "$app/metadata"
# Only what the Studio needs. A game or a project in another folder is opened with the file chooser, which gives access to it.
#   X11           only on a desktop without Wayland, and in SteamOS's Gaming Mode
#   DCoTE-mods    the projects, in Documents
#   the others    where the launcher, Heroic, Lutris, Bottles and Wine keep games
flatpak build-finish "$app" --command=dcote-mod-studio \
    --socket=wayland --socket=fallback-x11 --share=ipc --socket=pulseaudio --device=dri --share=network \
    --filesystem=xdg-documents/DCoTE-mods:create --filesystem=~/Games:create \
    --filesystem=~/.var/app/com.usebottles.bottles/data/bottles/bottles --filesystem=~/.wine/drive_c
# controllers, for the game. Flatpak 1.16 knows "input", but the version that builds this may not. An older one ignores it
sed -i 's/^devices=dri;$/devices=dri;input;/' "$app/metadata"
grep -q '^devices=dri;input;$' "$app/metadata"
flatpak build-export "$work/repo" "$app" stable
file=DCoTE_Mod_Studio_${version}_SteamOS_Bazzite.flatpak
flatpak build-bundle "$work/repo" "$out/$file" "$id" stable --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo
(cd "$out" && sha256sum "$file" > "$file.sha256" && ls -l "$file")
