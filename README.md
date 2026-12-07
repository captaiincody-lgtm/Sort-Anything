# Sort Anything! 🍬🎃

A spooky-cozy, first-person **3D pixelated-style sorting game** built with **Godot 4**, **Blender 4**, and **FluidSynth**!

Start in **The Sorting Hallway** — a whimsical room-select corridor with its own lighthearted soundtrack — and step through the sleek gothic **Door 1: Halloween Candy** to sort **10,000 pieces** of overflowing Halloween candy across **18 colorful varieties** into glass apothecary candy jars, seal them, deliver them to smiling trick-or-treaters at the moonlit window, and build your interactive **Trinket Binder**!

---

## Features

- **Gothic Mode-Selection Hallway (`Hallway.tscn`)**:
  - **Door 1: Halloween Candy** — Sleek dark-oak & wrought-iron gothic door with a built-in stained-glass candy-jar emblem, flanked by a glowing pedestal display jar and Jack-o'-Lantern.
  - 5 future themed teaser doors you can walk up and knock on (*Retro Toy Box, Potion Pantry, Grandma's Button Tin, Arcade Prize Vault, Cozy Bookshop*).
  - Cheerful non-Halloween hallway music (`bgm_hallway_cozy.ogg`).
- **Organic 3-Tier Glass Apothecary Candy Jars (`CandyRoom.tscn`)**:
  - All **18 Glass Candy Jars** are arranged in **3 gently curved, staggered tiers of 6 jars** on a crescent apothecary counter—so the only running around is collecting scattered candy from **7 overflowing Halloween bags**!
  - Pouring candy into a jar fills it visibly inside the clear glass; when a jar reaches **100% full**, a vintage **brass & cork lid drops and seals shut**!
  - Ultra-compact icon+count Pumpkin Bucket HUD holds up to **900 candies** (upgradable from 40) and cleanly fits all 18 varieties inside the screen without overflowing.
- **Moonlit Left-Wall Trick-or-Treat Delivery Window & Interactive Trinket Binder (`Tab`)**:
  - Pick up any sealed 100% full Candy Jar (`E` / Click) and carry it to the **Left-Wall Window Sill**.
  - A smiling pixelated-3D **Trick-or-Treater Kid** whose favorite candy matches that jar arrives outside in the moonlight, cheers *"Thank you!"*, takes the jar, and leaves one of **18 unique Halloween Trinkets** on the window sill!
  - Pick up the trinket to add it to your **Leather-Bound Two-Page Trinket Binder (`Tab`)**, where every trinket hangs from a **segmented metal chain with physics-driven pendulum swinging**, metallic jingles, and custom click interactions!
- **Creepy-Cozy Gothic Room Atmosphere**:
  - Creepy mossy cobblestone brick floor, dark Victorian damask walls, draped pixel spiderwebs, crisp un-pixelated 2D world labels, and moody candlelight + moonlight.
  - **Animatronic Frankenstein** in the corner (`[E]` to press the Try-Me button!).
  - **Old Retro CRT Static TV** (`[E]` to turn the volume dial — **strictly MUTED at 0% by default** so it never makes noise unless you turn it up!).
  - **3 Cute Ceiling Jumping Spiders** hopping gently across the ceiling rafters.
  - **Mischievous Scurrying Rats** that dart out of mouse-holes and carry loose candies to new spots (never touching your Candy Jars!).
  - **Random Chaos Pet Events** (Barnaby the Zoomies Pup & Mochi the Chaos Cat — toggleable in `Esc` Settings).
- **Upbeat Studio-Synthesized Soundtracks**:
  - Composed in Python MIDI and rendered through **FluidSynth + FluidR3_GM SoundFont** (`bgm_halloween_upbeat.ogg` & `bgm_hallway_cozy.ogg`).

---

## Controls

| Input | Action |
| :--- | :--- |
| `W A S D` / Arrows | Walk around |
| `Shift` / `Space` / `C` | Sprint / Hop / Crouch close to floor candy |
| `Left-Click` (Hold) | Scoop loose candy into Pumpkin Bucket / Pour into Glass Candy Jar |
| `Right-Click` (Hold) | **Smart Magnet**: vacuum ONLY matching candy variety (or set down carried jar) |
| `Mouse Wheel` / `1–9` | Switch active candy in your Pumpkin Bucket |
| `E` | Carry full sealed jar / Place jar at Window / Pick up Trinket / Shake Bag / CRT TV Dial / Frankenstein / Pet / Doors |
| `Tab` | Open **Interactive Two-Page Trinket Binder** |
| `U` | Open **Candy Shop Upgrade Cart** |
| `Q` | **Candy Radar Ping** (highlights stray loose candies!) |
| `P` | Summon Barnaby or Mochi immediately |
| `Esc` | Pause & Cozy Settings |

---

## How to Run in Godot 4.7+

1. Pull/clone this repo and open `project.godot` in **Godot 4.7.2** (or newer).
2. Press **F5 (Play)**!

## Regenerating Art & Music

```bash
python3 art_pipeline/generate_textures.py
python3 art_pipeline/generate_gothic_assets.py
python3 art_pipeline/generate_audio.py
python3 art_pipeline/generate_halloween_music.py
blender --background --python art_pipeline/generate_blender_assets.py
blender --background --python art_pipeline/generate_gothic_blender.py
```
