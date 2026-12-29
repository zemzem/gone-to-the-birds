# Gone to the Birds

A cozy, open-ended, classic 3/4 top-down oblique 2D life simulation sandbox built in **Godot 4.4+** (typed GDScript, 2D only, zero addons, zero external image or audio files).

Play as a young puffin waking up in your family's city high-rise apartment on a bright Sunday morning, ride the elevator down to a quiet Sunday city, soar across the sea from the waterfront dock, and begin your open-ended island life on **Bird Island**.

## Design Specification
See [docs/GDD.md](docs/GDD.md) for the complete Master Game Design + Build Spec.

## Controls
- **WASD / Arrows**: Move (8-direction, corner slide)
- **Shift (hold)**: Sneak (halves critter alert radius)
- **E**: Interact (Pick up, Talk, Shake, Enter, Rest, Open, Read, Ship, Shop, Harvest, Ride, Fly)
- **Space**: Use selected hotbar item (Tools, Seeds, Food)
- **1–8 / Mouse Wheel**: Select hotbar slot
- **Tab**: Backpack Inventory (click move/swap, right-click split, click outside to drop)
- **J**: Journal & Field Guide (Tasks, Villagers, Collection)
- **Esc**: Close modal / Pause Menu (Resume, Save, Audio Mute, Quit to Title)

### Debug Shortcuts (`Config.DEBUG = true`)
- **F1**: Trigger next-day rollover (+24 h)
- **F2**: Advance clock +1 hour
- **F3**: Debug overlay (footprints, Y-sort lines, grid coordinates, active area)
- **F4**: Noclip
- **F5**: Cycle season (Spring / Summer / Fall / Winter palette swap)
- **F6**: Cycle weather (Clear / Rain / Snow)
- **F7**: Give 1 of every item
- **F8**: Skip intro & warp directly to Bird Island dock with starter kit

## Running & Headless Verification
Open the project in **Godot 4.4+** and run `scenes/main.tscn`, or run a headless boot check:
```bash
godot --headless --path . --quit-after 300
```
