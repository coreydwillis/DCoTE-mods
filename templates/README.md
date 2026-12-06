# Templates for sharing a mod

> Starting files for a mod's GitHub repository and its pages on mod sites. The guide that goes with them is
> [Share your mod](../docs/sharing.md).

Replace each `{{PLACEHOLDER}}` with your own details, and delete the instructions in braces once you have followed
them. Common placeholders:

| Placeholder | Example |
|---|---|
| `{{MOD_NAME}}` | Harder Innsmouth |
| `{{MOD_ID}}` | `harder-innsmouth`, the pack's folder name shown in Export Mod Pack |
| `{{VERSION}}` | 1.0.0 |
| `{{REPO_URL}}` | `https://github.com/you/harder-innsmouth` |
| `{{MINIMUM_PATCH_VERSION}}` | The Complete Launcher version you tested with, such as 1.3.4 |

## For a GitHub repository

Copy these into the Studio project folder. See [Keep your project on GitHub](../docs/sharing.md#keep-your-project-on-github).

| File | Copy it as | What it is |
|---|---|---|
| [`github-project/DCoTE-Mod.gitignore`](github-project/DCoTE-Mod.gitignore) | `.gitignore` | Keeps the game's files out of the repository |
| [`github-project/DCoTE-Mod.gitattributes`](github-project/DCoTE-Mod.gitattributes) | `.gitattributes` | Line endings, binary files and optional Git LFS |
| [`github-project/README.md`](github-project/README.md) | `README.md` | The repository's front page: what the mod does, requirements and install steps |
| [`github-project/CHANGELOG.md`](github-project/CHANGELOG.md) | `CHANGELOG.md` | The mod's version history |
| [`github-project/RELEASE_NOTES.md`](github-project/RELEASE_NOTES.md) | the text of each release | What's new, install steps and the AI usage answer |
| [`github-project/.github/ISSUE_TEMPLATE/bug_report.yml`](github-project/.github/ISSUE_TEMPLATE/bug_report.yml) | the same path | A bug report form that asks for the versions and a crash report |

The ignore and attributes files have different names here so they don't apply to this repository.

## For mod sites

| File | Where to use it |
|---|---|
| [`mod-sites/nexus-mods.bbcode.txt`](mod-sites/nexus-mods.bbcode.txt) | The description on Nexus Mods, which uses BBCode |
| [`mod-sites/plain-text.txt`](mod-sites/plain-text.txt) | ModDB and any other site that takes plain text |
| [`mod-sites/pack-README.txt`](mod-sites/pack-README.txt) | Saved as `README.txt` in the pack folder, so it travels in the zip |

## License

The templates are under the [MIT No Attribution License](LICENSE) (MIT-0). Copy, change and publish them as your
own, with no credit or license notice needed.
