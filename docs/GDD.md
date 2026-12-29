# GONE TO THE BIRDS - MASTER GAME DESIGN + BUILD SPEC
A cozy, open-ended, top-down oblique 2D life simulation sandbox where every character is a bird
and you play as a puffin starting a new life on Bird Island.
Engine: Godot 4.x stable (4.4+), typed GDScript, 2D only, no addons.
This document is the single source of truth. If an image is attached with it, that image is the
perspective reference for section 2.

====================================================================================================
0. RULES FOR THE AGENT
====================================================================================================
- ORIGINALITY: Everything here is original. Never reference, imitate by name, or copy characters,
  maps, sprites, music, text, item names, or UI layouts from any existing game. Generic genre
  conventions (top-down oblique view, urban grid layout, real-time life sim, foraging, fishing)
  are fine. All names below are original placeholders.
- BAREBONES: Build the smallest version of each system exactly as written. Lines marked HOOK
  describe future expansion. For a HOOK, leave a clean extension point (a data field, a signal, an
  empty virtual function, or an interface class) and a "# TODO(HOOK): ..." comment. Do not
  implement the HOOK.
- PLACEHOLDER ART ONLY: All textures are generated in code (scripts/util/placeholder_art.gd) as
  flat-colour pixel shapes that obey section 2. The game must run with zero external image or audio
  files. Every visual is loaded through one function, Art.get_texture(key, variant), so real
  sprites can replace placeholders later by key without touching gameplay code.
- DATA-DRIVEN: Items, crops, critters, fish, NPCs, tasks, and drop tables are Resource files in
  res://data/. Adding content must never require editing system code.
- All tuning numbers live in scripts/autoload/config.gd. No magic numbers elsewhere.
- Systems talk through the EventBus autoload (signals). No system reaches into another system's
  nodes.
- One responsibility per script, max ~300 lines. Static typing everywhere.
- Build only the phase I name (section 21). After each phase the project runs with zero errors and
  zero warnings. If a Godot binary is on PATH, verify with a headless boot
  (godot --headless --path . --quit-after 300) and fix every error printed. Then stop and report.
- Never add systems, content, or assets that are not in this document. Ask first. If a rule or
  number changes, update this document in the same change.

====================================================================================================
1. WHAT THE GAME IS
====================================================================================================
Gone to the Birds is an open-ended, cozy bird-world life simulation sandbox with real-time clock
progression, relationship building with autonomous villagers, and collecting—with zero combat,
zero fail states, and no win/lose conditions.

Opening premise:
You play as a young puffin waking up in your family's single-floor high-rise apartment in the city
on a bright Sunday morning. Your Mom (also a puffin) reminds you to hurry down to the waterfront
dock and fly over to Bird Island to claim the nest your uncle left you while the tailwinds are
still good. You ride the elevator down to a quiet Sunday city (where the Shop, Bank, and other
buildings are closed), walk south to the water-facing dock, choose to take flight, soar over open
sea and passing islands in a brief flight sequence, and touch down on Bird Island's wooden dock to
begin your open-ended island life.

Design pillars:
1. Everything you see can be touched. Trees shake, rocks break, critters flee, water ripples.
2. Short actions, immediate feedback. Every action finishes in under one second with visible and
   audible response.
3. The world keeps real time. Hour of day, weather, and season shape who is awake and what can be
   found right now.
4. Cozy, zero-pressure sandbox. No death, no pass-out penalties, no debt clocks, and no punishment
   for stepping away for days.
5. Small and dense. Bird Island is a few screens across, crossed on foot in ~15 seconds.

Loops:
- 10-second loop: spot something -> waddle over -> interact or use tool -> item pops out -> collect.
- Daily routine loop: check real-time weather/hour -> tend coastal garden -> shake trees, forage
  beach shells, catch bugs and fish -> chat, gift, and help bird villagers -> ship or sell goods
  -> log new discoveries in your Field Guide.
- Seasonal loop (real calendar seasons, debug-swappable): new crops, fruit, critters, fish, and
  forage; island palette transforms.
- Long-term loop: complete the Field Guide collection, deepen villager friendships, and personalize
  daily island life. HOOK: nest upgrades, interior/outdoor furniture placement, AI/LLM dynamic
  villager dialogue, return flights to the city, tool upgrades, festivals.

====================================================================================================
2. PERSPECTIVE - CLASSIC 3/4 TOP-DOWN OBLIQUE (follow these rules strictly)
====================================================================================================
The camera sits above the world and tilts toward the north. It never rotates or zooms. Nothing
shrinks with distance. This is NOT isometric: the ground is a grid of screen-aligned squares.

2.1 The one construction rule
Every standing object is drawn as TWO faces stacked vertically:
  - TOP FACE: its upper surface, drawn as if seen from directly above.
  - FRONT FACE: its south side, drawn as if seen from directly in front, placed below the top.
East, west, and north faces of objects are never drawn. Height and depth share the screen's Y axis:
1 tile of height = 16 px upward on screen.

For an object with a footprint W tiles wide and D tiles deep, and a height of H tiles:
  - sprite size = W wide, (D + H) tall, in tiles
  - the bottom H rows of the sprite are the front face
  - the D rows above that are the top face
  - the sprite's bottom edge sits on the south edge of the footprint
  - the sprite overhangs the ground north of the footprint by H tiles, hiding whatever stands there
Collision is the footprint only. Draw order is by the sprite's bottom edge (Y-sort).

2.2 Consistency rules
- Ground tiles, cliffs, docks, and buildings use full-depth top faces aligned strictly to the grid.
- Small round props (barrel, pot, birdbath/well, stump, rock, nest-bed) have an elliptical top
  whose height is half its width, above a straight-sided front. Use the same ratio on every prop.
- Light comes from the upper left. Top faces are brightest, front faces one step darker, cliff side
  faces darkest. Every face meets the ground with a 2 px dark contact line. Every standing entity
  has a small ellipse shadow (25% alpha) directly under its base.
- 1 px dark outline on characters and props; none on ground tiles.

2.3 How each kind of thing is drawn
- Bird Characters (Player & NPCs): 16 x 24 px on a 16 px grid, webbed/clawed feet in the bottom
  rows, collision 10 x 6 px at the feet. Seen from front and slightly above: large expressive head,
  crown plumage visible as a top band, distinct beak silhouette, compact rounded body with folded
  wing contours. Facing down shows eyes + beak; facing up shows back of head/tail; sideways shows
  profile beak and eye. The head overlaps the tile north of the feet.
- Trees: rounded canopy seen from above and in front (most of sprite); short trunk beneath.
  Footprint is the trunk tile only.
- Island Nest-Houses: footprint 5 wide x 3 deep (solid), height 2 (80 x 80 px). Upper 48 px is a
  pitched/woven-eave roof with horizontal ridge line (lighter south slope, darker north slope, 2 px
  eaves overhang). Lower 32 px is the front wall with centred door and two windows. No side walls.
- City High-Rises & Commercial Buildings: flat parapet rooftop (top face with vents/skylights)
  stacked directly over a tall front facade (repeating window grids, ground-floor awnings, signage,
  and closed doors). No side walls ever drawn. Footprint is the base rectangle only.
- Wooden Docks / Piers: horizontal planked top face aligned to the grid, with a 6 px timber front
  edge and pilings extending downward into the water on the south edge.
- Cliffs: higher ground is walkable grass. South edge shows rock face as many tiles tall as the
  height difference (2 tiles terrace, 3 tiles north wall) with horizontal strata, light grass lip on
  top, contact shadow at base. East/west edges show narrow slanted rock faces with diagonal strata.
  North edges show only a thin lip. South-to-side transitions use diagonal corner tiles (never hard
  square corners). No real Z axis: cliff-face tiles are simply impassable.
- Stairs: strip of steps cut through a south cliff face, matching face height. Walkable.
- Water: flat, lower than land. North shore (facing camera) shows a 4 px bank edge above water;
  south beach shows a soft animated foam line.
- Interiors (Apartment & Island Houses): back (north) wall shows its full face, 2 tiles tall, above
  the floor (with windows, wall decor, or elevator doors). Side walls and interior room dividers
  show top wall caps (6 px wide, plus vertical front faces where an interior wall runs east-west).
  South wall shows a 6 px cap strip with a gap for the exit doormat. Furniture follows rule 2.1.

2.4 Zoom, camera, and movement
- Tile 16 px. Internal resolution 384 x 216 (24 x 13.5 tiles visible). Integer scaling only.
  Keep VIEW_W and VIEW_H in Config and anchor all UI so resolution can switch cleanly later.
- Camera locked to player with zero smoothing/lag, rounded to whole pixels, clamped to area bounds.
  If an area is smaller than the viewport, centre it on black.
- Crisp movement: zero acceleration/deceleration, normalised diagonals. Corner slide: clipping a
  corner by 4 px or less slides smoothly around it.
- All sprite draw positions rounded to whole pixels.
- Tall sprites (canopies, roofs, city towers) fade to 45% alpha when the player's feet are north of
  their sort line and inside their sprite rect.

2.5 Self-check for every new sprite or tile
1. Can I point to its top face and its front face?
2. Is any east, west, or north face drawn? (Only cliffs may show a slanted side face.)
3. Does its top match the camera angle of the crate and table?
4. Is the collision strictly the footprint?
5. Does a character walking north of it get hidden, and south of it cover it?
The debug overlay (F3) must draw every footprint rectangle and every Y-sort line.

====================================================================================================
3. VISUAL STYLE & PALETTES
====================================================================================================
- Pixel art: flat colour blocks, 2-3 shades per material, Nearest filtering, 2D pixel snapping on.
- Island Spring Baseline Palette:
  grass #79A85A, grass dark #5E8C47, path #C2A878, paving #B7B2A6, sand #E6CC96, wet sand #CDB27E,
  foam #EAF6F8, shallow #6FB3DC, deep #4A86C5, cliff face #9A9384, cliff side #857E71,
  cliff shadow #7C7568, cliff lip #B5D68C, wood #8B5E3C, dock wood #9C7248, roof #C45B45,
  wall plaster #EADBC0, soil dry #9B7653, soil wet #6B4E37, UI panel #F4E9D0, UI border #6B4F2A,
  UI text #3A2A18.
- City & High-Rise Palette:
  asphalt #6A6E78, crosswalk #D8D4C8, sidewalk #C4BFB4, plaza stone #B4AFA4, tower wall #D2CBBF,
  tower roof #8B919C, glass window #7FA8C4, bank marble #E3DFD5, bank gold #D4A942,
  shop awning #C95B48 + #F2E8D5, planter #7E6954, elevator metal #9FA8B2, apt floor wood #B88E62,
  kitchen tile #DDD7C8, closed sign #8C3B32.
- Island Season Palette Swap (regenerate island ground + foliage textures on season change):
  spring = baseline + pink blossom dots on some canopies;
  summer = deeper, more saturated greens;
  fall = orange/red/yellow canopies, ochre grass;
  winter = pale blue-white ground, bare snow-capped canopies, liquid sea.

Entity visual specs (all obeying section 2):
- Puffin Protagonist (16 x 24): charcoal-black crown/back/wings (#282B33), crisp white cheeks and
  belly (#F4F5F7), bright orange-red banded beak (#E8642C / #F4B942), orange webbed feet (#E87A30).
  Animations: idle 2 frames (1 px breathing), walk 4 frames (subtle waddle bob), use-tool 3 frames,
  hold-up 1 frame (0.6 s on first discovery of a new collectible), fly 4 frames (wings flapping for
  cutscene).
- Bird Villagers (16 x 24): unique plumage, crest/tuft shape, and beak colour per NpcDef. Same
  4-facing idle/walk animation set.
- Trees: Leaf tree 48 x 64 (48 x 44 canopy, 12 x 20 trunk, 1-tile footprint). Fruit tree same shape,
  slightly lighter canopy, 0-3 visible fruit dots.
- Small Props: Stump 16 x 12; Rock 16 x 20; Bush 16 x 18; Flower 8 x 8 (walkable); Forage/shell
  10 x 10; Lamp post 16 x 32; Bench 32 x 16; Elevator doors 32 x 32 (on north interior wall).
- Island Houses (80 x 80): 5 x 3 footprint, height 2. Unique roof tint per resident; windows glow
  warm yellow from dusk to dawn (18:00-06:00). Uncle's Nest has a subtle woven-twig eaves accent.
- City Buildings:
  - High-Rise Apartment Tower: 6 x 3 footprint, height 4 (96 x 112 px), glass lobby doors.
  - City Shop ("Plume & Goods"): 5 x 3 footprint, height 2 (80 x 80 px), striped awning, shop sign,
    closed plaque on door.
  - City Bank ("First Avian Bank"): 6 x 3 footprint, height 3 (96 x 96 px), stone pilasters, gold
    emblem, closed plaque on door.
  - Filler City Buildings (3-4): 5 x 3 or 4 x 3 footprints, height 2-3, varied muted tones, closed
    Sunday doors.
- Docks:
  - City Waterfront Dock: 4 tiles wide x 4 tiles deep jutting south into sea.
  - Bird Island Arrival Dock: 3 tiles wide x 4 tiles deep extending from beach into shallow sea.
- Village Square (Perch Plaza): grey paving, Notice Board (16 x 24), Market Stall (48 x 32 counter
  + striped awning), Stone Birdbath/Well (16 x 24).
- Shipping Crate (16 x 20) & Mailbox (16 x 20) beside Uncle's Nest.
- UI: cream rounded panels, 2 px brown border, crisp 8 px pixel font, soft drop shadow.

Game feel (all required):
1 px waddle walk bob; tree wobble (0.3 s) + 4-6 leaf particles when shaken; items pop out in an
arc, bounce once, then bob; pickups zip to the player over 0.15 s; 3-frame tool swing + tile hit
flash; till dust puffs; watering droplets; gentle wind streaks + wave motion during flight; 0.3 s
black fade between areas; toast notification on every item gained.

====================================================================================================
4. THE WORLDS & INTRO FLOW
====================================================================================================
All areas use logical grids (scripts/world/world_grid.gd) as single source of truth. Inactive areas
are hidden and paused while preserving state.

4.1 Area 1: High-Rise Apartment (`city_apartment`, 24 x 16 tiles — Intro Start)
Single-floor high-rise home with clean interior room partitions (section 2.3):
- North-West Room — Player's Bedroom (x 1-9, y 2-7): nest-bed where player wakes up at (4, 5),
  small desk, rug, city skyline window on north wall. Doorway gap on south wall into living area.
- North-East Room — Mom's Bedroom (x 11-19, y 2-7): bed, dresser, window on north wall. Doorway
  gap on south wall into living area.
- South-West / Centre — Open Kitchen & Living Room (x 1-17, y 9-14): kitchen counter + fridge +
  dining table on left; cozy sofa + rug + potted plant in centre.
  Mom (Puffin NPC) stands near the kitchen/living room at (9, 11). On first boot, Mom automatically
  faces the player and initiates a brief 2-3 line Sunday morning conversation reminding them to
  hurry down to the dock and fly to Bird Island to claim Uncle's nest while the tailwinds hold.
- East / South-East — Elevator Alcove (x 19-22, y 9-14): tiled landing with sliding metal elevator
  doors on the north alcove wall at (20-21, 9). Interacting (E) prompts: "Take the elevator to the
  street?" -> Yes fades to `city_exterior` outside the high-rise lobby.

4.2 Area 2: The City (`city_exterior`, 48 x 40 tiles — Intro Hub)
Structured as a crisp, dense, walkable urban block grid (inspired by classic 16-bit coastal hub
cities—wide paved avenues, central landscaped plaza, orderly commercial blocks, perimeter walls):
- Perimeter: impassable city block borders/hedges/fences on West (x 0-2), North (y 0-3), and East
  (x 45-47). South edge (y 34-39) is a concrete harbor seawall dropping into shallow/deep sea.
- Wide paved avenues (4 tiles wide) forming a central ring around a landscaped City Plaza
  (x 19-28, y 16-23) with ornamental trees, paving, benches, and a stone fountain.
- Key Buildings (north-facing entrances forbidden; all doors face south per section 2):
  - Player's High-Rise Tower (footprint x 6-11, y 7-9, door at (8, 9), street spawn at (8, 10)):
    interacting with the lobby door offers to ride the elevator back up to the apartment.
  - City Shop — "Plume & Goods" (footprint x 16-20, y 7-9, door at (18, 9)): CLOSED.
    Door prompt: "Read sign" / E -> "Plume & Goods — Closed on Sundays!"
  - City Bank — "First Avian Bank" (footprint x 28-33, y 7-9, door at (30, 9)): CLOSED.
    Door prompt: "Read sign" / E -> "First Avian Bank — Closed until Monday."
  - 3 Additional Closed City Buildings (e.g., West Café at x 6-10 y 22-24, East Post Office at
    x 36-40 y 22-24, Harbor Office at x 36-40 y 12-14): all doors respond with brief Sunday closed
    messages.
- Ambient City Birds (2-3 stationary/slow-wandering pigeons/sparrows on sidewalks) with short
  Sunday flavor lines ("Tailwinds out of the north today—great flying weather!").
- Waterfront Dock: South avenue leads straight to a harbor boardwalk (y 32-33) and a wooden dock
  jutting south into the ocean (x 22-25, y 34-37).
- Launch Trigger at the south tip of the dock (x 22-25, y 37):
  Interacting (E) opens a clean choice prompt: "The winds are strong and steady. Fly to Bird
  Island?" -> [Fly] / [No].
  - Choosing [No] closes the prompt so the player can keep walking around the city.
  - Choosing [Fly] fades into `flight_cutscene`.

4.3 Transition: Flying Cutscene (`flight_cutscene`, ~5 seconds, skippable after 1.5 s)
A lightweight, self-contained 2D Node2D scene at 384 x 216:
- Tiled scrolling deep ocean background with animated whitecap ripples.
- 3-4 small oblique rocky/tree-dotted islands scrolling smoothly past below the player.
- Soft foreground cloud puffs and subtle white wind-streak particles.
- Puffin sprite centred-left, flapping steadily (4-frame fly animation) with gentle vertical sine
  bob and a small dark shadow projected onto the water 24 px below.
- Plays gentle wind/wing audio tones, holds ~5 seconds, fades to black, sets `intro_completed = true`,
  switches GameClock from fixed intro time to `Config.TIME_MODE`, and loads `bird_island` with the
  player landing on the Bird Island Arrival Dock facing north.

4.4 Area 3: Bird Island (`bird_island`, 80 x 60 tiles — Main Sandbox)
Generated procedurally from `world_seed`. Tile (x, y), origin top-left, y grows southward.
Fixed geography:
- North cliff wall: rows 0-5 (0-2 high ground top, 3-5 rock face). Impassable.
- East/West coastal cliffs: columns 0-3 and 76-79, rows 0-56 (0-1 & 78-79 top, 2-3 & 76-77 slanted
  side face; rows 50-56 rocky headlands running into sea). Impassable.
- Upper terrace: rows 6-17, columns 4-75. Walkable grass.
- Terrace face: rows 18-19, columns 4-75. Impassable rock face except two staircases at columns
  20-21 and 58-59 (walkable).
- Lowland: rows 20-49, columns 4-75. Walkable grass.
- Beach & Sea: rows 50-54 dry sand, row 55 wet sand (walkable), row 56 foam (impassable except
  dock), row 57 shallow sea, rows 58-59 deep sea.
- Bird Island Arrival Dock: x 40-42, y 54-57 (walkable wooden planks overriding sand/foam/shallow
  water). Initial arrival spawn at (41, 56) facing north. Interacting at the south tip (41, 57)
  displays: "The city lies far across the sea. (Return flights coming soon.)"
  # TODO(HOOK): Return flight travel back to city_exterior.
- Pond: rows 6-12, columns 40-48, 1-tile sand rim. 2-tile animated waterfall on north cliff face
  at columns 43-44.
- Uncle's Nest (Player's Home): footprint x 14-18, y 24-26. Door tile (16, 26). Outside spawn
  (16, 27). Shipping crate at (19, 27). Mailbox at (13, 27) (HOOK: letters).
- Starter Welcome Pack: sits beside the front door at (15, 27) until opened once (grants Uncle's
  starter tools, 5 turnip seeds, and 200 coins).
- Coastal Garden / Farm Plot: x 10-22, y 30-38, fenced, gate at (16, 30). Only these tiles are
  tillable.
- Perch Plaza (Village Square): paving x 38-45, y 30-35. Notice board (39, 30), market stall
  (42-44, 30), stone birdbath/well (41, 33).
- Bird Villager Lots (top-left of 5 x 3 footprint): (32, 23), (50, 23), (62, 23), (32, 40),
  (52, 40), (64, 40). Pick 3 at random from seed; unused lots remain grass.
- Dirt Paths (2 tiles wide, L-shaped): Uncle's Nest door -> Perch Plaza; Perch Plaza -> both
  staircases; Perch Plaza -> Arrival Dock (41, 54); every villager door -> Perch Plaza.

Organic cliff lines (no ruler-straight walls):
- Terrace face shifts -1/0/+1 north-south; north and side walls bulge 0/+1 inward. Offset changes
  at most once every 4 tiles, joined by diagonal corner tiles.
- Offsets locked to 0 within 3 tiles of staircases and across columns 38-50 (pond).
- North wall meets side walls in rounded inner corners. Pond uses diagonal corners. Diagonals are
  solid.

Seeded scatter (never on paths, paving, farm plot, lots, stairs, dock, or within 1 tile of doors):
- 6 fruit trees on upper terrace west of column 36 (>= 3 tiles apart).
- 40 leaf trees (>= 3 tiles apart, denser near cliffs and terrace).
- 8 rocks, 10 bushes (>= 2 tiles apart), 50 flowers in clusters of 3-6.

Reachability check: Flood-fill from Arrival Dock (41, 55). Every house door, Uncle's Nest, both
staircases, pond shore, Perch Plaza, and beach must be reachable; otherwise re-roll scatter with
seed + 1.

4.5 Interiors (`uncle_nest_interior` & `npc_house_interior`, 12 x 9 tiles)
Shared interior scene parameterized by owner data. Entering fades out, swaps active area, places
player on doormat facing north, fades in. Exiting places player 1 tile south of exterior door
facing south.
HOOK: rivers and bridges, additional islands, caves, outdoor furniture placement.

====================================================================================================
5. THE PLAYER (PUFFIN)
====================================================================================================
- Free 8-direction movement at 90 px/s; hold Shift to sneak at 40 px/s. 4 facings (last cardinal
  pressed). Corner slide <= 4 px.
- States (enum FSM in player.gd): IDLE, WALK, USE_TOOL (locked 0.35 s), HOLD_UP (locked 0.6 s),
  FISHING, IN_DIALOGUE, IN_MENU, IN_CUTSCENE.
- Target tile: tile containing the point 14 px ahead of feet. When a tool or seed is selected, draw
  a thin white target outline (red if invalid).
- Energy: 0-100, shown as a bar (hidden during City intro). Tools cost energy; at 0 energy tools
  cannot be used and walk speed drops to 50 px/s (no fail state or pass-out). Eating food or
  resting in Uncle's nest-bed restores energy.
- Currency: integer Coins (starts at 0 in City; Uncle's Welcome Pack grants 200 Coins + hoe,
  watering_can, axe, pickaxe, net, fishing_rod, and 5 turnip_seed).
- HOOK: short flutter-hop animation / gliding across small gaps.

Controls:
  WASD / Arrows  move            Shift (hold)   sneak
  E              interact        Space          use selected hotbar item
  1-8 / Wheel    select hotbar   Tab            inventory
  J              field guide     Esc            close panel / pause
  Mouse          UI only (click, drag, split)
  Debug (only if Config.DEBUG):
    F1  trigger next-day rollover (+24 h offset)
    F2  advance clock +1 hour
    F3  debug overlay (footprints, Y-sort lines, grid coords, current area)
    F4  noclip (walk through walls)
    F5  cycle season
    F6  toggle weather (clear / rain / snow)
    F7  give 1 of every item
    F8  skip intro & warp directly to Bird Island dock (with starter kit)

====================================================================================================
6. INTERACTION RULES
====================================================================================================
Two verbs cover everything:
- E = INTERACT: checks interactables in a 20 x 20 px box ahead of the player. Priority: ground item
  > NPC > object (ties -> nearest). Current target displays a compact world prompt bubble:
  Pick up, Talk, Shake, Enter, Rest, Open, Read, Ship, Shop, Harvest, Ride, Fly.
  Every interactable implements `get_prompt() -> String` and `interact(player: Node) -> void`.
- SPACE = USE HELD ITEM on target tile:
  tool -> tool action (section 8); seed -> plant on empty tilled soil; food -> eat (+energy, -1
  count); other -> nothing (HOOK: placeable furniture).
  If an entity occupies the target tile, call `on_tool(tool_id, player)` first; fallback to tile.
- In `accelerated` time mode, time pauses during dialogue/menus. In `realtime` mode, world clock
  follows real time while simulation ticks (critter despawns, bobber timers) pause safely inside
  menus/dialogue.

====================================================================================================
7. ITEMS, INVENTORY & FIELD GUIDE
====================================================================================================
- ItemDef Resource: id, display_name, description, category (tool, seed, crop, fruit, forage,
  material, critter, fish, misc), max_stack (99; tools 1), sell_price, energy (0 if inedible),
  art_key, tags.
- 32 slots: 8 hotbar + 24 backpack. Stack onto partial stacks first, then first empty slot (hotbar
  first). If full, item stays on ground + "Bag full" toast.
- Inventory panel (Tab): click to pick up/place/swap, right-click to split stack, hover tooltip
  (name, description, price). Dropping outside grid drops item at player's feet.
- Ground items clear at daily 05:00 rollover.
- Nest Chest (inside Uncle's Nest): 24 extra slots shown beside backpack.
- Field Guide / Collection Log (J): permanently records the first discovery date of every crop,
  fruit, forage item, shell, critter, and fish; displays found / total per category with icons.
  First discovery triggers the 0.6 s hold-up celebration pose.

Starter Item Catalog (id: price / energy):
  tools: hoe, watering_can, axe, pickaxe, net, fishing_rod (unsellable)
  seeds: turnip_seed 20, bean_seed 40, pumpkin_seed 60 (buy price; sell for half)
  crops: turnip 60/15, bean 45/12, pumpkin 220/30
  fruit: cherry 30/10 (spring), peach 35/10 (summer), apple 35/10 (fall), citrus 40/10 (winter)
  forage: wild_herb 20/5 (spring), berry 25/8 (summer), mushroom 30/8 (fall), pinecone 15/0 (winter)
  beach: spiral_shell 40/0, flat_shell 20/0
  materials: wood 10/0, stick 4/0, stone 8/0
  critters & fish: see section 11.
HOOK: item quality stars, crafting recipes, tool upgrades, furniture catalog.

====================================================================================================
8. TOOLS
====================================================================================================
0.35 s swing, energy cost, tile/entity effect, audio event. Swinging at empty air costs 0 energy.
- Hoe (2 energy): farm plot grass -> tilled soil. Unplanted tilled soil reverts after 3 days.
  Clears withered crops.
- Watering Can (1 energy): 20 charges (displayed on hotbar icon). Waters tilled soil. Refills to
  20 when used facing water or the stone birdbath/well.
- Axe (3 energy): leaf tree takes 3 hits -> drops 3 wood, becomes stump. Stump takes 1 hit -> 1
  wood, removed; regrows as full tree after 7 days. Fruit trees cannot be chopped (dull thunk +
  wobble).
- Pickaxe (3 energy): rock takes 2 hits -> 2 stone, removed. Rocks top up to 8 every Monday.
- Net (1 energy): catches nearest critter within target tile and 1 tile beyond (including over
  water).
- Fishing Rod (2 energy per cast): see section 11.
HOOK: charged swings, shovel, tool tiers.

====================================================================================================
9. NATURE: TREES, FORAGE, FLOWERS
====================================================================================================
Shaking (E on any tree, 0 energy): wobble + leaf particles.
- Fruit tree: holds 0-3 seasonal fruit dots on canopy. Shaking drops all fruit around the trunk.
  Regrows 1 per day up to 3.
- Leaf tree: once per day per tree, roll drop table: 55% nothing, 30% stick, 10% coin pouch (10-30
  coins), 5% seasonal tree critter drops out and flees. Subsequent shakes same day only wobble.
- Resting trunk critters flee if their tree is shaken.
Daily forage (spawned at 05:00 rollover): 6 seasonal forage items on free grass, 3 shells on sand.
Uncollected forage clears at next rollover.
Flowers are decorative, walkable, and anchor butterflies. Bushes are solid decoration.
HOOK: tree planting, flower cross-breeding, digging spots.

====================================================================================================
10. FARMING / COASTAL GARDENING
====================================================================================================
- CropDef Resource: id, seed_item, yield_item, seasons[], days_to_mature, regrow_days (0 = single),
  art_key.
- Flow: hoe farm tile -> plant seed (Space) -> water -> advances 1 growth day at daily rollover if
  watered -> ripe -> E to harvest.
- 4 evenly spaced growth sprites (seed mound, sprout, leafy, ripe). Regrowing crops revert to leafy.
- Rain waters all tilled soil automatically. Season change withers out-of-season crops (clear with
  hoe).
- Starter Crops: turnip (spring, 4d, single), bean (summer, 6d, regrows 3d), pumpkin (fall, 8d,
  single). Winter: nothing grows.
HOOK: fertilizer, sprinklers, quality tiers, scarecrows.

====================================================================================================
11. CRITTERS & FISH (COLLECTING)
====================================================================================================
Critters spawn by season, hour, weather, and habitat.
- CritterDef Resource: id, name, seasons[], hour_from, hour_to, habitat (flower, grass, trunk,
  water_surface, shore_air, light), needs_clear_weather, move_style (flutter, hop, sit, skate,
  hover), alert_radius_px, sell_price, art_key.
- Spawner: every 10 s on Bird Island, if < 6 alive, spawn a valid critter >= 6 tiles from player
  (prefer off-screen). Despawn after 120 s if off-screen.
- Behaviour: moves per move_style. Player within alert_radius (halved when sneaking) triggers flee.
  Missing a net swing inside alert_radius also scares it off.

  id               seasons          hours    habitat         move     alert  price
  meadow_butterfly spring, summer   08-17    flower          flutter  24 px   60
  grasshopper      summer, fall     08-19    grass           hop      40 px   80
  bark_beetle      summer           17-04    trunk           sit      20 px  200
  firefly          summer           19-04    shore_air       hover    28 px  120
  pond_skater      spring, summer   08-19    water_surface   skate    32 px  100
  dragonfly        summer, fall     09-18    shore_air       hover    48 px  180
  cricket          fall             17-04    grass           hop      36 px   90
  snow_moth        winter           18-04    light           flutter  24 px  150
  ("light" = within 2 tiles of a lit window; butterflies & dragonflies require clear weather)

Fishing: face water within 1 tile -> Space casts bobber 2 tiles out -> wait 2-6 s (1-3 s in rain)
-> bobber dips + "!" for 0.8 s -> Space catches; early/late loses fish; moving cancels.
- FishDef Resource: id, name, water (sea, pond), seasons[], hour_from, hour_to, weight, sell_price.

  shore_minnow   sea    all seasons     all day   weight 10   price  40
  pond_carp      pond   all seasons     all day   weight 10   price  70
  silver_darter  sea    spring, summer  06-12     weight  5   price 150
  night_eel      sea    fall, winter    19-04     weight  4   price 260
HOOK: visible fish shadows, bait, size records, Island Sanctuary Museum donations.

====================================================================================================
12. REAL-TIME CLOCK, CALENDAR, LIGHTING & WEATHER
====================================================================================================
- Intro Clock Lock: While `intro_completed == false`, clock displays Sunday, Spring, 08:00 AM
  (Clear) and does not advance.
- Island Clock Modes (`Config.TIME_MODE`):
  - `"realtime"` (DEFAULT): Reads OS system time (`Time.get_unix_time_from_system()`) plus
    `time_offset_seconds` (0 normally; incremented only by debug keys F1/F2/F5 so devs/players can
    test time-of-day and seasons cleanly). Uses real local weekday, month/day, and meteorological
    season (Mar-May Spring, Jun-Aug Summer, Sep-Nov Fall, Dec-Feb Winter).
  - `"accelerated"` (OPTIONAL CONFIG): 1 game minute = 0.7 real seconds, 28-day seasons.
- Full 24-Hour Outdoor Lighting Curve (CanvasModulate over outdoor world only, never UI; smoothly
  interpolated with midnight wrap):
  00:00 #232B58, 04:30 #2A3566, 06:00 #FFD9B0, 08:00 #FFFFFF, 17:00 #FFF1DC, 19:00 #FFA877,
  20:30 #5A5FA8, 22:30 #2A3566, 24:00 #232B58.
  Interiors use a constant warm tint; back-wall windows mirror outdoor sky tint.
- Daily Rollover Boundary: **05:00 AM** each calendar day.
  - Triggers live if the player crosses 05:00 AM, OR on game load if the current rollover-date
    differs from `last_rollover_date`, OR via debug F1.
  - Offline Catch-Up Safety: If `days_elapsed > 1`, advance fruit regrowth by `days_elapsed` (cap 3)
    and tree regrow timers by `days_elapsed`, advance watered crops by 1 day, and run ONE clean
    rollover pass (never punish or loop infinitely).
  - Rollover pipeline (single deterministic function, exact order):
    pay out shipping crate -> clear old ground items & uncollected forage -> update date/season ->
    roll daily weather -> grow watered crops -> reset watered soil -> wither out-of-season crops ->
    regrow fruit & chopped trees -> reset daily tree rolls -> top up rocks if Monday -> spawn daily
    forage & shells -> reset villager daily flags & generate requests/board tasks -> restore energy
    -> autosave -> show Morning Summary if crate had earnings or a new day rolled over.
- Resting in Uncle's Nest-Bed (E): opens prompt -> "Rest & Save" (restores energy to 100%, saves
  game; in `accelerated` mode also offers "Sleep until 06:00"). Zero penalties.
- Weather (rolled daily at 05:00; Arrival Day 1 is always Clear):
  Spring 25% rain, Summer 15% rain, Fall 30% rain, Winter 25% snow (visual). Rain: streak particles,
  15% darker tint, waters all tilled soil, faster fish bites, clear-weather critters paused,
  villagers stay near their own yards.
HOOK: weather forecasts, storms, seasonal festivals, villager birthdays.

====================================================================================================
13. UNCLE'S NEST (HOME)
====================================================================================================
- Outside: cozy nest-cottage, Welcome Pack (first visit), shipping crate, mailbox, fenced garden.
- Inside (12 x 9): woven nest-bed (rest/save), storage chest (24 slots), table with Uncle's Welcome
  Letter (readable with E), rug, window, doormat.
HOOK: grid furniture placement, wallpaper/flooring swaps, house expansions, cooking hearth.

====================================================================================================
14. BIRD VILLAGERS & AI DIALOGUE ARCHITECTURE
====================================================================================================
Three island bird villagers live in the 3 chosen lots; a fourth runs the market stall; Mom lives in
the city apartment.
- NpcDef Resource: id, display_name, species, primary_colour, accent_colour, beak_colour,
  roof_colour, personality (cheerful, gruff, dreamy, jovial, warm), likes[2], dislikes[1],
  persona_prompt (short character bio for future AI hook), dialogue{context: [lines]}.

Starter Bird Cast:
- Mom (Puffin — warm; city apartment only): encourages you on Sunday morning before flight.
- Pippa (Robin — cheerful; coral breast, warm brown back, red roof; likes cherry, spiral_shell;
  dislikes stone).
- Bram (Barn Owl — gruff/thoughtful; cream/ochre plumage, slate roof; likes pumpkin, pond_carp;
  dislikes berry).
- Lumi (Kingfisher — dreamy/curious; teal/rust plumage, blue roof; likes firefly, mushroom;
  dislikes stick).
- Gully (Pelican — jovial shopkeeper; white/grey plumage, yellow pouch beak; runs Market Stall
  09:00-17:00, no house in v1).

Autonomous AI Routines & Movement:
- 06:00-08:00 inside ("Still tucked in their nest..."); 08:00-12:00 own yard (wanders within 3
  tiles of door); 12:00-17:00 daily destination picked from Perch Plaza, beach, pond shore, or yard;
  17:00-21:00 own yard; 21:00-06:00 inside. Houses enterable 08:00-21:00.
- Pathfinding: `AStarGrid2D` built from `WorldGrid` walkability at 40 px/s; idle 2-5 s between
  wanders; pause and face player within 1.5 tiles.

Decoupled DialogueProvider (`scripts/npc/dialogue_provider.gd`):
- Interface method: `get_dialogue(npc_def: NpcDef, context: Dictionary) -> Array[String]`
  where `context` passes: `hour`, `season`, `weather`, `friendship`, `active_request`, `first_meet`,
  `recent_gift`, `last_line`.
- V1 Implementation (`LocalDialogueProvider`): selects from `NpcDef.dialogue` in priority order:
  active_request > first_meet > rain > time_of_day > season > generic (3 lines per context, never
  repeats the same line twice in a row).
- # TODO(HOOK): `AiDialogueProvider` — async LLM client consuming `npc_def.persona_prompt`,
  `context`, and persistent conversation memory, with instant fallback to `LocalDialogueProvider`
  when offline or timed out.

Friendship & Requests:
- Friendship 0-100 per villager (0-5 hearts in Field Guide/Journal, 20 pts each).
- First daily chat +2. One gift/day (talking with sellable/giftable item selected offers "Give
  [item]?"): liked +8, neutral +3, disliked -4 (with unique reaction lines; records known likes in
  Journal). Completed request +10.
- Requests: each morning rollover, 1 random villager without an active request asks for 1-5 of a
  currently obtainable item ("!" bubble overhead). Accept/decline; hand in for 2x sell value +
  friendship. Expires after 3 days.
HOOK: heart events, dynamic villager-to-villager chats, new birds moving into unused lots.

====================================================================================================
15. TASKS & FIELD GUIDE JOURNAL
====================================================================================================
Unified `TaskManager` listening to `EventBus` signals:
- TaskDef Resource: id, title, description, source (tutorial, board, npc), event, target_id,
  required, reward_coins, reward_items, giver_npc, expires_in_days.
- Tutorial Chain (one active at a time, gentle non-blocking guidance):
  1. Talk to Mom -> Take elevator to city -> Fly from the dock to Bird Island.
  2. Open Uncle's Welcome Pack at Uncle's Nest.
  3. Shake a tree -> Pick up 3 items -> Till, plant & water a seed -> Meet Pippa, Bram, and Lumi ->
     Ship 1 item -> Catch a critter -> Catch a fish -> Rest in Uncle's nest-bed.
- Notice Board (Perch Plaza): 2 daily tasks (forage, catch critters, catch fish, ship crops, chop
  wood); reward 50-200 coins.
- Journal / Field Guide (J): 3 tabs — Tasks (active + progress), Villagers (hearts, species, known
  likes), Collection (Field Guide grid with found / total per category).
HOOK: story milestones, island restoration goals, achievements.

====================================================================================================
16. ECONOMY
====================================================================================================
- Shipping Crate (beside Uncle's Nest): deposit/withdraw anytime before 05:00 rollover; pays 100%
  `sell_price` at rollover.
- Market Stall (Gully, 09:00-17:00, clear/snow weather): sells current season's seeds (Click = 1,
  Shift-click = 5); buys any sellable item instantly at 80% `sell_price`.
- Morning Summary Panel: date, weather, itemised crate earnings, total coins.
HOOK: additional stalls, catalog ordering, nest renovation shop.

====================================================================================================
17. UI (strictly fits 384 x 216, anchored—never hardcoded absolute positions)
====================================================================================================
- HUD:
  - Bottom-centre: 8-slot hotbar (18 px slots, active raised 2 px + bright border, stack counts,
    watering can charges). Hidden during City intro until Welcome Pack is opened.
  - Top-right: clock panel (weekday, season + date, live HH:MM clock, weather icon, coins).
  - Bottom-right: energy bar (hidden during City intro).
  - Top-left: single-line tracked task hint.
  - World-space interaction bubble above target; top-centre item toasts (max 3 stacked).
- Modal Panels (one at a time, Esc closes): Inventory (8 x 4), Nest Chest, Shipping Crate, Shop,
  Journal/Field Guide, Dialogue Box (384 x 56 bottom bar with choice buttons for Fly/No, Elevator,
  Gifts, Requests), Morning Summary, Pause (Resume, Save, Quit to Title).
- Title Screen: Continue (if `user://save.json` exists), New Game (optional world seed input),
  Quit.
- Fully mouse-clickable and keyboard-navigable.

====================================================================================================
18. AUDIO
====================================================================================================
`AudioManager.play(event_name)` exists from P0 and is called everywhere:
step, shake, pop, pickup, till, water, chop, rock_hit, net_swing, catch, cast, bite, door,
elevator, wing_flap, wind_whoosh, coin, ui_open, ui_click, task_done.
V1 generates distinct short procedural tones via `AudioStreamGenerator` (zero external audio files).
HOOK: layered ambient sea/wind soundscapes, bird vocal chirps, per-season/per-hour music.

====================================================================================================
19. SAVING
====================================================================================================
- Single slot: `user://save.json` with `"version": 1`. Autosaves at intro completion, daily
  rollover, and resting in bed; manual save from Pause menu.
- Saved state: world_seed, intro_completed, welcome_pack_opened, last_rollover_date,
  time_offset_seconds, weather, player (area, position, facing, energy, coins), inventory, chest,
  shipping_crate, per-cell soil state, crops, trees (kind, fruit, state, regrow timer, rolled
  today), rocks, ground_items, chosen_lots, npc_state (friendship, flags, active_request,
  known_likes, last_lines), tasks, collection_log.
- Loading reconstructs maps deterministically from `world_seed`, then overlays saved state.
- Every persistent entity uses a stable string id (e.g. `"tree_23_11"`).

====================================================================================================
20. GODOT ARCHITECTURE
====================================================================================================
Project Settings:
- Viewport 384 x 216; stretch mode "viewport", aspect "keep", scale mode "integer"; default window
  1152 x 648 (resizable); default texture filter Nearest; 2D transform & vertex pixel snapping ON.
- Input Actions: move_up/down/left/right, sneak, interact, use_item, hotbar_1..8, hotbar_next,
  hotbar_prev, inventory, journal, pause, debug_1..8.

Collision Layers:
1 terrain + solids, 2 player, 3 npc, 4 interactable (Area2D), 5 ground_item, 6 critter.

Autoloads:
Config, EventBus, Art, AudioManager, GameClock, Db, Inventory, TaskManager, SaveManager, Game.

Folders:
  res://scenes/      main, title, city_apartment, city_exterior, flight_cutscene, bird_island,
                     interior, player, npc, tree, rock, bush, house, city_building, ground_item,
                     critter, crop, bobber, plus one scene per UI panel
  res://scripts/     autoload/, player/, world/, entities/, npc/, ui/, util/
  res://data/        items/, crops/, critters/, fish/, npcs/, tasks/, drop_tables/
  res://docs/        GDD.md (this document)

Main Scene Tree:
  Main (Node)
    AreaRoot (Node2D)               <- active area (city_apartment / city_exterior /
                                       flight_cutscene / bird_island / interior)
      [ActiveArea] (Node2D)
        Ground (TileMapLayer)
        Overlay (TileMapLayer)      <- soil, paths, crosswalks, foam, decals
        CliffsOrWalls (TileMapLayer)<- cliffs/seawalls/interior walls with collision
        Entities (Node2D, y_sort_enabled)
        Critters (Node2D, y_sort_enabled)
        DayTint (CanvasModulate)
        Weather (CPUParticles2D / GPUParticles2D)
    UI (CanvasLayer)                <- HUD + modal panels
    Fade (CanvasLayer)              <- black transition rect

Technical Rules:
- Player and NPCs are `CharacterBody2D` (Floating motion mode, `move_and_slide`), origin at feet
  (bottom-centre of footprint) for automatic Y-sort.
- TileSet + atlas textures are generated in code from `Art`. Cliff, water, seawall, and foam tiles
  carry full-tile collision polygons. Buildings, fences, trees, rocks, furniture are `StaticBody2D`
  entities with footprint-only collision.
- Cliff autotiling via neighbour bitmask in code (top lip, face upper/base, east/west slanted
  faces, 4 outer diagonals, 4 inner diagonals).
- Camera2D is a child of Player, smoothing OFF, limits clamped to active area bounds.
- Interactables are `Area2D` on layer 4 in group `"interactable"`.
- Grid helper (`scripts/world/grid_util.gd`): `world_to_tile()`, `tile_to_world_center()`,
  `neighbours()`, `is_free(tile)`.
- Minimum EventBus signals:
  minute_tick(hour, minute), hour_changed(hour), day_ended, day_started(date_dict),
  rollover_triggered(days_elapsed), season_changed(season), weather_changed(kind),
  intro_completed, flight_started, flight_finished, area_changed(area_id),
  item_gained(id, count), item_lost(id, count), coins_changed(total), energy_changed(value),
  tree_shaken(id), tree_chopped(id), rock_broken(id), soil_tilled(tile), crop_planted(id, tile),
  crop_watered(tile), crop_harvested(id), critter_caught(id), fish_caught(id),
  forage_picked(id), item_shipped(id, count), npc_talked(id), gift_given(npc_id, item_id),
  request_completed(npc_id), task_updated(id), task_completed(id).

====================================================================================================
21. BUILD ORDER (one phase per request; each ends with its checks passing)
====================================================================================================
P0  Project setup, autoload skeletons, Art placeholder generator (puffin, bird villagers, apartment,
    city buildings/shop/bank, docks, island tiles, props), debug overlay (F3).
    Check: runs at 384 x 216 integer-scaled; displays a test sheet of every placeholder texture
    with its key, every sprite passing section 2.5 self-check; zero errors/warnings on headless boot.
P1  Bird Island generation: logical grid, tile layers, organic cliffs with diagonal corners,
    terrace, stairs, pond + waterfall, beach, Arrival Dock, paths, Perch Plaza, farm plot.
    Check: matches section 4.4; zero square cliff corners; flood-fill reachability passes 20 seeds.
P2  Player (Puffin): 8-dir movement, sneak, 4 facings, locked integer camera, feet collision,
    corner slide, Y-sort, shadow.
    Check: blocked by cliffs/water; climbs stairs; walks onto Arrival Dock; 24 x 13.5 tiles visible.
P3  Intro Chapter (City -> Flight -> Bird Island):
    - `city_apartment` (1 floor, 2 bedrooms, kitchen/living room, Mom Puffin auto-reminder, elevator)
    - `city_exterior` (urban plaza grid, closed Sunday Shop & Bank + filler buildings, ambient city
      birds, waterfront dock with Fly / No prompt)
    - `flight_cutscene` (scrolling sea, islands, clouds, flapping puffin) -> lands on Bird Island
      Arrival Dock and flips `intro_completed = true`. Add debug F8 fast-warp to island.
    Check: full playable flow from waking in bedroom -> talking to Mom -> elevator -> testing closed
    Shop/Bank doors -> Fly prompt -> flight animation -> landing on Bird Island dock.
P4  Bird Island scatter entities: leaf/fruit trees, rocks, bushes, flowers; canopy alpha fade.
    Check: walking north of trees/houses fades canopy/roof to 45% and hides player; F3 draws
    footprints and sort lines.
P5  Interaction system + ItemDef + Inventory + HUD hotbar + toasts; Welcome Pack; shaking trees;
    ground items.
    Check: Welcome Pack grants starter kit; shaking fruit tree drops fruit; collecting stacks in
    hotbar with arc + toast.
P6  Real-Time Clock (`TIME_MODE` realtime + accelerated), 24-hour lighting curve, calendar,
    05:00 AM daily rollover + offline catch-up, Uncle's nest-bed rest, Morning Summary, Save/Load
    (`save.json`), Title Screen (Continue / New Game / Quit).
    Check: real-time clock syncs cleanly; F1/F2 test lighting & rollover; quit and Continue restores
    exact area, clock offset, inventory, and island state.
P7  Tools, energy, farming/gardening, seasonal withering.
    Check: turnip seed watered across 4 rollovers (via F1) grows through 4 stages to harvest.
P8  Uncle's Nest & villager houses, doors, interiors, Uncle's Welcome Letter, chest, shipping crate,
    coins.
    Check: houses follow section 2.3; shipped items pay out on next rollover in Morning Summary.
P9  Bird Villagers (Pippa, Bram, Lumi) + `DialogueProvider` (local + AI hook): lots, schedules,
    `AStarGrid2D` pathfinding, contextual dialogue, friendship hearts, gifts.
    Check: two seeds pick different lots; schedules follow clock; gifts update friendship & Journal.
P10 Critters, bug net, fishing, daily forage, Field Guide / Collection Log.
    Check: critters spawn only in valid season/hour/weather/habitat (verify via F2/F5/F6); first
    catch triggers hold-up pose and logs in Field Guide.
P11 Tasks: full tutorial chain (City intro through Island basics), Perch Plaza notice board,
    villager requests, Journal UI (Tasks / Villagers / Collection).
P12 Market Stall (Gully), weather (clear/rain/snow), season palette swaps, procedural audio tones,
    pause menu.
P13 Game feel polish pass (waddle bob, particles, hit flashes, flight polish, audio cues), end-to-end
    smoke test (New Game -> City -> Flight -> Island -> Save/Reload), and report all remaining
    TODO(HOOK) extension points.
