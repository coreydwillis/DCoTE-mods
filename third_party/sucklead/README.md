# Third-party code: sucklead

This folder holds unchanged copies of sucklead's repositories.

| Folder | Source | Commit | Commit date | License |
|---|---|---|---|---|
| `DCoTETools/` | https://github.com/sucklead/DCoTETools | `abfe4dbc1f6d75719c7678c1045e9a00b0108849` | 2017-12-30 | MIT (its `LICENSE`) |
| `DCoTEHook/` | https://github.com/sucklead/DCoTEHook | `5819fba9b471b73abaec30ecb3554cbf0efd06cb` | 2021-03-07 | MIT (its `LICENSE`) |
| `nafcheck/` | https://github.com/sucklead/nafcheck | `c8d813acf9d3377d830d7b7a21051509ef4fe83d` | 2018-05-16 | MIT (its `LICENSE`) |
| `game-callofcthulhudarkcornersoftheearth/` | https://github.com/sucklead/game-callofcthulhudarkcornersoftheearth | `0f2669732c34dc2decb9030d767490a35cb56efe` | 2021-07-02 | MIT (its `LICENSE`) |
| `xbdsplit/` | https://github.com/sucklead/xbdsplit | `69707c8de58e9984c1677ba34281eff29bbe66a3` | 2015-07-26 | None published; treated as MIT |
| `DCoTEPatch/` | https://github.com/sucklead/DCoTEPatch | `3132afa4e2ba3038d19409ee4f90f77104d8fc70` | 2018-04-21 | None published; treated as MIT |
| `DCoTETex/` | https://github.com/sucklead/DCoTETex | `9233f57e7e2833ba6020e50213b7f22d33751c1a` | 2015-07-12 | None published; treated as MIT |
| `DCoTEIDE/` | https://github.com/sucklead/DCoTEIDE | `8c5d313e1165c61e07be45a05af11748f4c1315d` | 2017-11-25 | None published; treated as MIT |

Each copy holds the repository's tracked files, minus images (`.jpg`, `.png`, `.ico`), prebuilt binaries (`.dll`,
`.exe`) and `package-lock.json`. From `DCoTEIDE/` the `DxWindow/` folder is also left out: it is a copy of DxWnd, a
separate project by other authors. Nothing else was left out or changed.

> [!NOTE]
> The last four repositories have no license file. sucklead published every other repository used here under the
> MIT License, so this project treats these the same way, with the same credit:
> Copyright (c) sucklead. If sucklead asks for anything different, it will be done.

To build any of this code, use the project files under `src/sucklead/` and `src/DCoTEMod/`. They compile these
sources unchanged.
