# Pizza Tycoon

A multiplayer tycoon game on Roblox. Players build and run a pizzeria across five floors: they hire staff, cook orders in minigames, hatch pets, rebirth, and battle each other in a pie-throwing arena.

![Pizza Tycoon thumbnail](docs/images/thumbnail.png)

## Highlights

- **Built a multiplayer game with a client–server architecture in Luau.** The server owns the economy and decides every outcome: it simulates every thrown projectile, times the minigames itself and rate-limits player input, so a modified client can't award itself cash or wins. Progress is saved with DataStores, and global leaderboards use OrderedDataStores.
- **Automated a 3D asset and UI pipeline with Python and C#.** Python scripts drive Blender's API to build, render and export game models (furniture, pets, a coffee bar, store thumbnails) as FBX. A C# image tool and a token-based design system keep every interface panel consistent.
- **Used player analytics to improve onboarding and reach more devices.** Onboarding funnels and economy events showed where new players dropped off. That led to faster first-session progression, a guided tutorial, touch and controller support, and performance settings for low-end phones.

See **[Problems solved](docs/PROBLEMS-SOLVED.md)** for the bugs, design challenges and fixes behind these.

## Tech stack

| Area | Tools |
| --- | --- |
| Gameplay and networking | Luau, Roblox RemoteEvents, DataStore / OrderedDataStore, AnalyticsService |
| 3D assets | Blender Python API (bpy, bmesh), FBX export |
| Tooling | C# (System.Drawing) image tool, HTML/CSS pattern tiles rendered with headless Edge |
| UI | A token-based design system (colors, type, spacing, components) |

## What's in this repo

This is a curated selection of the game's code, not the full place file.

```
src/
  client/   LocalScripts: the coffee-bar and pizza-making minigames, Pie Dodge cinematics
            (throw animation, team intro, final clash), cutscenes, offline-earnings card
  server/   Server scripts: coffee-bar orders, analytics funnels, decor toggles, world building
  shared/   PizzaEgg: the pet egg built from parts, beams and particles
blender/    Python scripts that build, render and export the 3D models
tools/      C# image helper, icon renderer, CSS pattern tiles for UI backgrounds
design-system/  Design tokens (tokens.json), guidelines and component previews
docs/images/    Renders used in this README
```

### Worth a look

- [`src/client/PieDodgeCinematics.lua`](src/client/PieDodgeCinematics.lua): procedural throw animation layered on top of the default animations, a timed intro cinematic synced to the server clock, and a button-mashing clash with keyboard, touch and controller support.
- [`src/client/PrepTableClient.lua`](src/client/PrepTableClient.lua): a step-by-step cooking minigame with a scripted camera. The server checks the bake timing, so the score can't be faked from the client.
- [`src/server/GameAnalytics.lua`](src/server/GameAnalytics.lua): the onboarding funnel and economy event tracking.
- [`blender/slice_pup.py`](blender/slice_pup.py): a pet model generated entirely from code, then rendered and exported.

## Gallery

| | |
| --- | --- |
| ![Slice Pup pet](docs/images/slice-pup.png) | ![Coffee bar](docs/images/coffee-bar.png) |
| Slice Pup pet, generated in Blender with Python | Coffee bar kit for the coffee minigame |
| ![Record player](docs/images/record-player.png) | ![Exterior kit](docs/images/exterior-kit.png) |
| Record player cabinet | Storefront exterior kit |

## Running the Blender scripts

The scripts were written for Blender 5.x and expect `blib.py` in the same folder:

```
blender --background --python blender/slice_pup.py
```

Each script builds its model, renders a preview PNG and exports an FBX next to it.

## Notes

Built with AI-assisted development (Claude Code) for pair programming, debugging and code review.
