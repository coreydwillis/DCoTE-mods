# Publishing to Flathub and Bazaar

Bazaar (the default Flatpak software center on Bazzite and GNOME) reads its catalog and app cards directly from Flathub and each package's AppStream metadata. Once DCoTE Mod Studio is published on Flathub, it appears in Bazaar automatically with its branding colors, screenshots, release notes, categories and input badges.

## Included Metadata and Config

- `../flatpak/io.github.coreydwillis.DCoTEModStudio.metainfo.xml`: AppStream metadata (branding colors, screenshots, description, developer, OARS content rating, links, categories, keywords, input support and release notes).
- `../flatpak/io.github.coreydwillis.DCoTEModStudio.desktop`: Freedesktop desktop entry.
- `io.github.coreydwillis.DCoTEModStudio.yml`: Flathub `flatpak-builder` manifest.
- `flathub.json`: Limits Flathub builds to `x86_64`.

## Local Validation Before Submission

1. Update the release `url` and `sha256` entries in `io.github.coreydwillis.DCoTEModStudio.yml` after publishing a release.
2. Validate the metadata and manifest using Flathub's official linter:

```sh
flatpak install -y flathub org.flatpak.Builder
flatpak run --command=flatpak-builder-lint org.flatpak.Builder appstream ../flatpak/io.github.coreydwillis.DCoTEModStudio.metainfo.xml
flatpak run --command=flatpak-builder-lint org.flatpak.Builder manifest io.github.coreydwillis.DCoTEModStudio.yml
```

3. Test a local `flatpak-builder` build and lint the built repo:

```sh
flatpak run org.flatpak.Builder --force-clean --sandbox --user --install --install-deps-from=flathub --repo=repo builddir io.github.coreydwillis.DCoTEModStudio.yml
flatpak run --command=flatpak-builder-lint org.flatpak.Builder repo repo
```

4. Submit a pull request to `https://github.com/flathub/flathub` (branch `new-pr`) containing `io.github.coreydwillis.DCoTEModStudio.yml`, `flathub.json`, and the referenced desktop, metainfo and launcher wrapper files.
