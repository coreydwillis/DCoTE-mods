# Publishing to Flathub and Bazaar

Bazaar (the default Flatpak software center on Bazzite and GNOME) reads its catalog and app cards directly from Flathub and each package's AppStream metadata. Once DCoTE Mod Studio is published on Flathub, it appears in Bazaar automatically with its branding colors, screenshots, release notes, categories and input badges.

## Included Metadata and Config

- `../flatpak/io.github.coreydwillis.DCoTEModStudio.metainfo.xml`: AppStream metadata (branding colors, screenshots, description, developer, OARS content rating, links, categories, keywords, input support and release notes).
- `../flatpak/io.github.coreydwillis.DCoTEModStudio.desktop`: Freedesktop desktop entry.
- `io.github.coreydwillis.DCoTEModStudio.yml`: Flathub `flatpak-builder` manifest.
- `flathub.json`: Limits Flathub builds to `x86_64`.

## Local Validation Before Submission

The manifest expects its files next to it, the way Flathub stores them. Work in a separate folder that holds everything.

1. After publishing a release, update the Mod Studio `url` and `sha256` in `io.github.coreydwillis.DCoTEModStudio.yml`. The DCoTE Recomp `url` and `sha256` must match `../flatpak/recomp.json`.
2. From this folder, put the files together:

```sh
mkdir -p ~/flathub-mod-studio
cp flathub.json io.github.coreydwillis.DCoTEModStudio.yml ~/flathub-mod-studio/
cp ../flatpak/dcote-mod-studio ../flatpak/io.github.coreydwillis.DCoTEModStudio.desktop ../flatpak/io.github.coreydwillis.DCoTEModStudio.metainfo.xml ~/flathub-mod-studio/
cd ~/flathub-mod-studio
```

3. Check the metadata and manifest with Flathub's linter:

```sh
flatpak install -y flathub org.flatpak.Builder
flatpak run --command=flatpak-builder-lint org.flatpak.Builder appstream io.github.coreydwillis.DCoTEModStudio.metainfo.xml
flatpak run --command=flatpak-builder-lint org.flatpak.Builder manifest io.github.coreydwillis.DCoTEModStudio.yml
```

4. Build it and check the result:

```sh
flatpak run org.flatpak.Builder --force-clean --sandbox --user --install --install-deps-from=flathub --repo=repo builddir io.github.coreydwillis.DCoTEModStudio.yml
flatpak run --command=flatpak-builder-lint org.flatpak.Builder repo repo
```

5. Open a pull request against the `new-pr` branch of `https://github.com/flathub/flathub` with the five files from the folder.
