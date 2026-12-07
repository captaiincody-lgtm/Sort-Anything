# Sort Anything! 🍬🎃

A cozy, colorful, first-person **3D pixelated-style sorting game** built with **Godot 4** and **Blender 4**.

Start in **The Sorting Hallway** — a whimsical room-select corridor lined with themed doors — and step through **Door 1: Halloween Candy** to sort **2,500 pieces** of overflowing, silly fake Halloween candy across **18 colorful varieties** into towering, neat stacks!

---

## Features

- **First-Person Mode-Selection Hallway (`Hallway.tscn`)**:
  - Walk up to **Door 1: Halloween Candy** (flanked by glowing Jack-o'-Lanterns) to begin sorting.
  - Peek and knock on **5 future themed teaser doors** (*Retro Toy Box*, *Wizard's Potion Pantry*, *Grandma's Button Tin*, *Arcade Prize Vault*, *Cozy Bookshop*).
- **2,500 Overflowing 3D Pixel-Art Candies (`CandyRoom.tscn`)**:
  - Powered by a custom `MultiMeshInstance3D` engine so all **2,500 candies** run smoothly at 60–120+ FPS.
  - **5 Giant Patterned Halloween Bags** heaped to overflowing on a cozy checkered rug — press `E` on any bag to shake and pour a cascading candy waterfall!
  - **18 Hilarious Fake Candy Varieties**, each with a custom Blender 3D mesh, nearest-neighbor pixel-art texture, and HUD icon:
    *Snockers Bar, Spooky Peanut Cup, Zom-B-Gummies, Swirl-O-Pop, Hexa-Corn, BRAINZ Jawbreaker, Fizz-Rocket Roll, Wicked Sour Belt, Eyeball Gumball, Boo-Mallow, Astro-Crunch, Taffy Squish, Caramel Crunch Pop, Vamp-Licorice, Witch's Mint Disc, Goblin Gold Coin, Acid Skull Drop, and Butter-Spell Drop* — plus **5 hidden Golden King-Size Collector Bars**!
- **Tactile Cozy Sorting Mechanics (Zero Pressure, Maximum Flow)**:
  - **Auto-Claiming Sorting Trays**: Drop any candy onto an empty wooden tray to claim it for that variety — build your candy shop layout however you like!
  - **Exact Multi-Layer Stacking**: Candies fly from your held Pumpkin Bucket in juicy arcs and snap into neat stacked pyramids & columns.
  - **Pentatonic ASMR Audio Combos**: Rapidly stacking candies climbs a joyful C-major pentatonic marimba scale and multiplies your **Sugar Coins** (`x1` to `x5`).
  - **Smart Same-Type Magnet (`Right-Click`)**: Pull ONLY matching candies from a wide upgradeable radius.
  - **Candy Radar (`Q`)**: Makes stray candies hop up and shine with golden vertical light pillars so you never lose the last few pieces!
  - **Candy Shop Upgrade Cart (`Tab` / `U` or `E` at the Cart)**: Upgrade your *Jumbo Pumpkin Bucket* (18 → 125 capacity), *Turbo Candy Scoop*, *Sugar-Sort Magnet*, *Sweet-Tooth Radar+*, *Sugar-Rush Sneakers*, and *Golden Pet Treat Jar*.
- **Random Chaos Pet Events (Dog & Cat!)**:
  - **Barnaby the Zoomies Pup** and **Mochi the Chaos Cat** periodically burst into the room and zoom through the **unsorted** candy bags, sending loose candies flying in colorful fountains across the room!
  - **Sorted trays are always safe!** Press `E` near Barnaby or Mochi to pet them / give a Golden Treat for a heart explosion and bonus Sugar Coins. (Press `P` or open `Esc` Settings to summon a pet anytime — or toggle Pet Chaos Events OFF for pure zen mode!)
- **Toggleable Retro Pixel-Art Camera Shader & Auto-Save**:
  - Toggle the retro pixel post-process shader, audio/music, and pet chaos anytime in `Esc` Settings. Progress auto-saves every 30 seconds and on exit.

---

## Controls

| Input | Action |
| :--- | :--- |
| `W A S D` / Arrows | Walk around |
| `Shift` | Sprint |
| `Space` | Cozy hop |
| `C` / `Ctrl` | Crouch close to floor candy |
| `Left-Click` (Hold) | Scoop loose candy into Pumpkin Bucket / Rapid-stack onto Sorting Tray |
| `Right-Click` (Hold) | **Smart Magnet**: vacuum ONLY matching candy variety |
| `Mouse Wheel` / `1–9` | Switch active candy in your Pumpkin Bucket |
| `E` | Shake overflowing bag / Pet Barnaby or Mochi / Open Cart / Open Doors |
| `Q` | **Candy Radar Ping** (highlights stray loose candies!) |
| `Tab` / `U` | Open Candy Shop Upgrades anywhere |
| `P` | Summon Barnaby or Mochi immediately (for fun!) |
| `Esc` | Pause & Cozy Settings |

---

## How to Run in Godot 4

1. Open **Godot 4.3+** (tested with Godot 4.7.2).
2. Click **Import** and select `project.godot` in this folder.
3. Wait a few seconds for Godot to import the `.glb` models, pixel textures, and `.wav` sounds, then press **F5 (Play)**!

## Regenerating the Blender 3D Art & Audio

All 3D assets are generated reproducibly with Blender 4 (`blender_src/*.blend` source files are also included):

```bash
python3 art_pipeline/generate_textures.py
python3 art_pipeline/generate_audio.py
blender --background --python art_pipeline/generate_blender_assets.py
```
