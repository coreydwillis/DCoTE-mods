# Share your mod

> Where to host a mod, how to keep its project on GitHub, and ready-made text for your release pages.

## Where players look

Most players find mods for this game on mod sites, mainly
[Nexus Mods](https://www.nexusmods.com/callofcthulhudarkcornersoftheearth/mods/) and
[ModDB](https://www.moddb.com/games/call-of-cthulhu-dark-corners-of-the-earth/mods). Those sites handle comments, endorsements,
download counts and search, so a mod listed there gets seen.

GitHub suits a different job. It keeps the history of your project, takes bug reports through issues, and gives each
version a release with its own download. Many modders use both: GitHub as the mod's home and source, and a mod site
page that links to it.

| Option | Good for |
|---|---|
| A mod site page only | The simplest way to reach players |
| GitHub only | Modders who want version history, issues and open collaboration |
| Both | The most common setup for larger mods: players use the mod site, contributors use GitHub |

Whatever you choose, share only the mod pack. Never upload the game's files, the decompiled scripts in your project,
or the project's `game-state` folder.

## Templates

The [`templates`](../templates/README.md) folder holds files to copy:

| Folder | What is in it |
|---|---|
| [`templates/github-project`](../templates/github-project) | A README, `.gitignore`, `.gitattributes`, changelog, release notes and a bug report form for a mod's GitHub repository |
| [`templates/mod-sites`](../templates/mod-sites) | Page text for Nexus Mods (BBCode), plain text for ModDB and other sites, and a `README.txt` to put in the pack's zip |

Replace each `{{PLACEHOLDER}}` with your own details. The templates link to the DCoTE Launcher, which players need
to apply mod packs. They are under MIT No Attribution, so you can use them without credit.

## Keep your project on GitHub

A Studio project folder mixes your work with files made from the game: decompiled scripts (`src`), compiled scripts
(`bin`), level lists, model caches (`viewer`) and your edited copies of the game's files (`game-state`). Those belong to
the game's publisher, so they must stay on your computer.

The template `.gitignore` handles this by ignoring everything in the project folder except the files you list. Out of
the box it keeps:

| Path | What to put there |
|---|---|
| `project.dcotemod` | The project file: the mod's name, version, description and credits |
| `pack/` | A copy of the exported mod pack. It holds edits, never the game's own files |
| `assets/` | Your own source art and audio, such as layered image files, recordings and music |
| `docs/` | Notes, screenshots and anything else you write |
| `README.md`, `CHANGELOG.md`, `LICENSE` | The repository's front page, history and license |

> [!IMPORTANT]
> A clone of the repository is not a complete Studio project, because the game-made files are left out. Each
> person rebuilds them from their own copy of the game. Your script edits travel in `pack/modpack.json`.

### Set it up

**Before you begin**, install [Git](https://git-scm.com/download/win) and, optionally, the
[GitHub CLI](https://cli.github.com/).

**1. Copy the templates into the project folder**

```powershell
$project = "C:\path\to\your\project"
$t = "C:\path\to\DCoTE-mods\templates\github-project"
Copy-Item "$t\DCoTE-Mod.gitignore" "$project\.gitignore"
Copy-Item "$t\DCoTE-Mod.gitattributes" "$project\.gitattributes"
Copy-Item "$t\README.md", "$t\CHANGELOG.md" $project
Copy-Item "$t\.github" $project -Recurse
```

Fill in the placeholders in `README.md`, then add a `LICENSE` file (see [Choose a license](#choose-a-license)).

**2. Copy the exported pack into `pack`**

Export the pack in the Studio, then mirror it into the project:

```powershell
robocopy "<game>\mods\ModPacks\<your-mod-id>" "$project\pack" /MIR /XF README.txt
```

`/MIR` makes `pack` match the export exactly. `/XF README.txt` keeps the `README.txt` for players that you add from
`templates/mod-sites/pack-README.txt`, so it ends up in the zip.

**3. Check what Git will commit**

```powershell
cd $project
git init -b main
git add .
git status
```

The list should show only the files from the table above. If you see `src`, `bin`, `game-state` or any game file,
stop and fix the `.gitignore` before you commit.

**4. Commit and publish**

```powershell
git commit -m "First version of the mod"
gh repo create <your-repo-name> --public --source . --push
```

Without the GitHub CLI, create an empty repository on github.com and follow its instructions to push an existing
repository.

### Day-to-day work

- Commit small, related changes with a message that says what changed and why, such as
  `Make the Innsmouth police slower to spot the player`.
- After each export, mirror the pack into `pack/` again and commit it, so the history shows how the mod changed.
- Use a branch for larger experiments (`git switch -c new-ending`) and merge it when it works.
- Keep large source files under 50 MB each. GitHub refuses files over 100 MB. For bigger art and audio, use
  [Git LFS](https://git-lfs.com/); the `.gitattributes` template has the lines ready to turn on.

## Make a release

Each version of the mod gets a release with the pack's zip attached.

**1. Pick the version**

Use [semantic versioning](https://semver.org/): `1.0.0` for the first release, `1.0.1` for fixes, `1.1.0` for new
content, `2.0.0` when saves or other mods may stop working with it. Set the same version in **Project Settings**
before you export.

**2. Update the changelog**

Add a section to `CHANGELOG.md` for the version, with what was added, changed and fixed.

**3. Zip the pack**

```powershell
tar.exe -a -c -f "<your-mod-id>-1.0.0.zip" -C pack .
```

Keep the zip out of the repository; the `.gitignore` template ignores zips.

**4. Tag and publish**

```powershell
git tag v1.0.0
git push origin main --tags
gh release create v1.0.0 "<your-mod-id>-1.0.0.zip" --title "{{MOD_NAME}} 1.0.0" --notes-file RELEASE_NOTES.md
```

Write `RELEASE_NOTES.md` from the template in `templates/github-project`, or paste the text into the release page on
github.com. The `.gitignore` template keeps the file out of the repository.

Players download the zip and select **Import...** on the launcher's **Mods** page.

## List it on a mod site

1. Create the page and upload the same zip you attached to the GitHub release.
2. Paste the text from `templates/mod-sites` and fill in the placeholders. Nexus Mods takes the BBCode version; ModDB
   and most other sites take the plain text version.
3. List the [DCoTE Launcher](https://github.com/coreydwillis/DCotE-Launcher) as a requirement. On Nexus Mods it is an
   off-site requirement.
4. If the site asks whether the mod contains AI-generated content, give the same answer you gave in the Studio.
5. Link the page and the GitHub repository to each other.

## Choose a license

A license tells others what they may do with your work. It can only cover what you made, never the game or its
content.

| Your work | A common choice |
|---|---|
| New scripts and code | [MIT](https://choosealicense.com/licenses/mit/) |
| Art, audio and writing | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), or CC BY-NC 4.0 to rule out commercial use |
| No reuse at all | No license. Others may download and play the mod, but not reuse it |

Mod sites have their own permission settings. Keep them in line with the license in your repository.

## Related

- [Mod packs](mod-packs.md): the pack format and how players import packs.
- [Templates](../templates/README.md): the files this page refers to.
- [Dark Corners of the Earth Launcher](https://github.com/coreydwillis/DCotE-Launcher): what players install to use mod packs.
