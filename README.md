# Elias' House — The Ancient Magus' Bride (fan exploration)

A walkable 3D recreation of Elias' Cotswold cottage and garden, built entirely from code in Godot 4.6
(no external assets: every wall, book, leaf and texture is procedural). Open the project in Godot and press **F5**.

## Controls
| Key | Action |
|---|---|
| WASD / arrows | walk (Shift = run, Space = jump) |
| Mouse | look (click to capture, Esc to free the mouse) |
| E | open / close doors |
| T | cycle time of day: Morning → Golden autumn evening → Night → Misty dawn |
| V | fly mode (Space / C to go up / down) — great for the roof and chimneys |
| Q | graphics quality: Performance / Balanced (default) / High |
| G / F | toggle global illumination / volumetric light |
| P | screenshot (saved to Godot's user:// folder) · H hides help |

## What's in the world
- **Exterior**: twin-gabled stone house (taller left block), stone-slate roofs with coping, 3 chimneys (the kitchen one smokes),
  quoins, slate porch canopy with lantern, French windows, ivy, rear glass conservatory.
- **Ground floor**: living room (white mantel, plates, bookcases, beams), Elias' library (green carpet, coffered ceiling,
  wingback chair, book piles, fairy sparkles), hall + staircase, dining room (plate dresser, cork board), kitchen (green tiles, range, copper pans).
- **First floor**: Chise's corner room (bed under window 1, tilting desk, mini stove + chimney pipe, cabinet A, dresser B, herb rail),
  Elias' room (oversized bed), bathroom (claw-foot tub), storage room / "stash", Silky's sewing room.
- **Garden**: lawns with daisies, flagstone paths, flower borders, silver birches, rose arch, picket fence, herb beds, washing line, and woodland all around.

## Grass & flowers
Lawn, meadow and flower-bed vegetation uses the grass/flower clumps and anime grass shader from the
Driftholm project (`assets/foliage/*.glb`, `shaders/wh_grass.gdshader`, `shaders/include/`), with its
wind and player-push (the grass bends away as you walk through it).

## Code layout
- `scripts/house.gd` – floor plan, walls/openings, roofs, rooms & furnishing
- `scripts/furniture.gd` – procedural furniture/props
- `scripts/garden.gd` – garden, trees, forest
- `scripts/geo.gd` / `foliage.gd` – batched mesh + MultiMesh builders
- `shaders/` – procedural stone, roof slate, wood, brick, tiles, foliage, sky
- Dev: `-- --shots=/some/dir` renders a screenshot tour, `-- --perf` prints a performance breakdown, `-- --doortest` walks through every door automatically.

## Outside the walls

- **Front:** open meadow with daisies and poppies. A lane leaves through the brick wall, past dry-stone walls and a wire fence, and climbs over the hill. A footpath branches off to the west.
- **Right of the house:** through the double rose arch is a walled garden with a brick walk, a glass gazebo on a stone plinth, and a lily pond.
- **Sides and back:** woodland rising behind the house. Beyond that are fields, a distant farm and far hills.
- **Art:** trees are painted cards (`shaders/tree_leaf.gdshader`, `assets/foliage/tree_atlas.png`). The sky and white clouds are in `shaders/sky.gdshader`.
- **Code:** `scripts/terrain.gd` (hills, lane course, collision), `scripts/landscape.gd` (everything beyond the walls), `scripts/side_garden.gd`, `scripts/meadow.gd` (grass that follows the player).
- **World limit:** you can walk roughly 220 m from the house before an invisible edge stops you.

## Music and sound

- The soundtrack isn't in this repository: see `assets/bg-musics/README.md` for how to add it. With the files in place, the game starts with Chise's Pastoral. Use the record player in the living room (E) to pick a track, turn it off, or set the volume. Music files are in `assets/bg-musics/`, and the list is `TRACKS` in `scripts/sound.gd`.
- Footsteps change with the ground: wood, carpet and rugs, stone and tile, grass, gravel, dirt. Doors, the fires, birds, wind and night crickets have sounds too.
- Sound effects are CC0, listed in `assets/sfx/CREDITS.txt`.

## Performance

Press Q to switch quality. Balanced uses MetalFX on Macs and FSR2 elsewhere. Performance is for weaker machines. To measure, run with `-- --profile`, which prints each feature's cost in five places.
