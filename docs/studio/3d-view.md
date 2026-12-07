# The 3D View Compared with Godot

> What Godot's own 3D editor view offers, what the Mod Studio's Levels view has of it, and what fits this game.

## What Is This Page?

The Mod Studio is built with Godot, and its Levels view is driven like Godot's 3D editor view. This page lists the
tools of Godot 4.7's 3D view, checked in the editor, and says for each one whether the Studio has it and how it would
fit viewing and editing this game's levels and models. The game's levels differ from a Godot scene in a few ways that
decide what is worth having:

- **Lighting is baked.** Rooms carry their light in vertex colours and lightmaps, so live lights and shadows add little.
- **Units are centimetres, Z up.** The Studio shows metres, Y up, and converts when it writes.
- **Edits are moves.** Props are moved, turned, scaled, copied and removed; nothing new is modelled.
- **Collision is separate.** What the player walks on is its own triangle list, not the drawn meshes.

## Already in the Studio

| Godot | Studio |
|---|---|
| **Freelook** (right mouse, W A S D Q E, wheel for speed) | The same, with Shift to go faster and the speed in the corner |
| **Orbit, pan, zoom** (middle mouse, Shift + middle, wheel) | The same |
| **Focus Selection** (F) | **Frame Selection** (F) |
| **Select, Move, Rotate, Scale** (Q W E R) and their gizmos | The same keys; gizmos with planes, rings and cubes |
| **Use Snap** and **Configure Snap** | **Snap** on the toolbar, Ctrl while dragging; steps in **Editor Settings > Levels** |
| **Display Wireframe** | **View > Wireframe** |
| **Display Overdraw** | **View > Overdraw** (new) |
| **Perspective and Orthogonal** (Numpad 5) | **View > Orthographic** (new) |
| **Top, Front, Right views** (Numpad 7, 1, 3; Ctrl for the other side), **Auto Orthogonal** | The same keys and **View** menu items (new) |
| **View Frame Time** | **View > FPS Counter** |
| **View Information** (objects, primitives, draw calls) | In the FPS counter (new) |
| **Half Resolution** | **View > Quality** (render scale, edge smoothing, draw distance) |
| **Camera bookmarks** (not in Godot) | Ctrl+1 to 9 and 1 to 9, per level |
| **Transform dialog** | The Inspector's typed values |
| **Lock Selected** | Explore mode locks everything; nothing per prop |

## Missing, by Value

| Godot tool | Fit for this game | Cost |
|---|---|---|
| **Snap Object to Floor** (Page Down) | High. A moved or copied prop often floats or sinks. Drop it onto the level's collision below it | Low: the Studio already casts a ray into the level for the Add menu; cast it down from the prop instead |
| **Ruler Mode** (M) | High. Measure gaps, door widths and how far a character walks, in metres and the game's centimetres | Low: two picked points and a line |
| **View Grid** and origin axes | Medium. A grid at the selection's floor height helps line props up, more so in orthographic views | Low to medium: one grid mesh that follows the camera |
| **View Rotation Gizmo** (axis widget in the corner) | Medium. Shows which way is north in a level, and clicking an axis gives the axis views without a number pad | Medium |
| **Use Local Space** (T) | Medium. Moving a turned prop along its own axes (a bench along a wall) | Medium: the gizmo's handles turn with the prop |
| **Align Transform with View** | Low. The Add menu already places things at the point in the middle of the view | Low |
| **Display Unshaded, Display Lighting** | Low. The view already draws without scene lights; **Baked Lighting** and **Lightmaps** cover the rest | Low |
| **Display Normal Buffer** and other advanced views | Low. They show Godot's own renderer, not the game's | Low |
| **Preview Sun, Preview Environment** | Low for levels (baked lighting). Some use in **Models**, to see a prop's shape under a light | Low |
| **View Gizmos** per kind | Medium. Show or hide markers by kind (use points, spawns, sounds) as Godot does per node type | Low: the markers already have kinds |
| **Box selection** | Medium. Pick many props at once by dragging; today Shift or Ctrl click adds one at a time | Medium |
| **1 to 4 Viewports** | Low. A top view beside the perspective view; the map already shows the level from above | High |
| **Cinematic Preview**, camera preview | Later, with camera paths (see the roadmap's **Cameras**) | High |
| **Lock Selected**, **Group Selected** | Medium. Keep room parts from being picked while moving props near them | Low |

## Order to Build

1. **Snap Object to Floor**: drops the selection onto the collision below it.
2. **Ruler Mode**: measures in metres and centimetres.
3. **Grid** at the selection's height, shown in orthographic views.
4. **Marker kinds** in the View menu, like Godot's **View Gizmos**.
5. **Local space** moves, then the **rotation gizmo** in the corner.

## Related Articles

- [Levels](levels.md)
- [Models and characters](models-and-characters.md)
- [Roadmap](../roadmap.md)
