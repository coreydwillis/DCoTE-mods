# DCoTE World Explorer

World Explorer is a separate build for browsing a copy of Call of Cthulhu: Dark Corners of the Earth. It opens the viewer without a project list.

## Browse the game

Extract the World Explorer download and open the app. It looks for the game on startup. If it cannot find it, choose **File > Choose Game Folder** and select the folder that contains `Engine` and `Scripts`.

- In **World > Levels**, pick a level on the left. Hold the right mouse button and use WASD to fly around.
- Use **Models** to inspect objects, and **Lore > Characters** or **Wiki** to browse the people and places in the game.
- Use **Assets** to look at textures, listen to sounds, read text, and inspect shaders.

The app caches previews and script indexes in its own user data folder. The game and Mod Studio projects stay in place. World Explorer has no project management, mod pack authoring, game installation or launch actions.

## Build and release plan

1. Use the same viewers as Mod Studio, with Explore mode always on. Keep the app name, settings and caches separate.
2. Ship a companion reader with only the commands the viewer needs. Keep the Studio installer and its game hook out of the Explorer download.
3. Build both editions whenever the Godot GUI is exported. Publish the Explorer portable archive alongside the Studio installer and Studio portable archive for each Windows release.
4. Check startup with and without a game folder, menu and keyboard access, the viewing tools and cache creation. Verify that an Explorer build rejects commands that change the game.

See [Development](development.md#releases) for the release files.
