# Sort Anything! 🍬🎃

A spooky-cozy, first-person **3D pixelated-style sorting game** built with **Godot 4**, **Blender 4**, and **FluidSynth**!

Start in **The Sorting Hallway** — a whimsical room-select corridor with physical 3D wooden signs and lighthearted music — and step through the gothic **Door 1: Halloween Candy** into a **lived-in Halloween teenager's bedroom** overflowing with **10,000 pieces** of candy across **18 colorful varieties**!

---

## Features

- **Clean Hallway Hub (`Hallway.tscn`)**:
  - **Door 1: Halloween Candy** — Gothic dark-oak & wrought-iron door featuring a pastel-rainbow wrapped candy emblem.
  - Physical 3D wooden door plaques (no floating popup clutter!) and 5 future themed teaser doors you can knock on.
  - Cheerful non-Halloween hallway music (`bgm_hallway_cozy.ogg`).
- **Lived-In Gothic Teenager's Bedroom (`CandyRoom.tscn`)**:
  - Cozy bed with patchwork quilt, pillows, stuffed bat plushie & retro controller; glowing lava lamp nightstand; skateboard, vinyl crate, comic stack, toy blocks, shaggy bedroom rug, **6 edgy band & horror posters**, and warm fairy string lights!
  - Detailed coffered dark-wood plank ceiling with vintage chandelier, glow-in-the-dark ceiling stars, and **3 cute Jumping Spiders** safely exploring the recessed ceiling bays.
  - **Visible First-Person Character Body** in comfy plaid PJs, **barefoot with glossy black toenails**, and articulated first-person hands!
  - **Old Retro CRT Static TV** (**strictly MUTED at 0% by default**; `[E]` turns volume dial) and **Animatronic Frankenstein** (`[E]` Try-Me button).
- **Tactile Finger-Sorting, Pure Piles & Hireable Helper Rats**:
  - **7 overflowing bags** stuffed solidly from base to brim + **14 messy candy mounds** strewn across the bedroom floor!
  - **Pick up & put down** individual physics-driven candies with your fingers (`LMB` / `RMB`), sort matching varieties into **pure same-type floor piles**, and **scoop whole pure piles** (`R` / `RMB`) straight into your cupped hands (`12 → 24` pieces with upgrades) to pour into the **18 Glass Candy Jars** organized on a tall **3-level vertical shelving unit**!
  - **Nimble Finger Pull Upgrade**: Hold `LMB` to pull `2 → 5` matching candies right into your fingers without needing a pile scoop!
  - **Hireable Helper Rats**: Walk up to a bedroom mouse-hole rat and press `[E]` to **pay Sugar Coins & pat them on the head** — they'll put on a cute bandana, look around at the candies, and slowly sort matching pieces into neat pure floor piles for you!
  - **Edible Golden King-Size Bars**: Find & eat all 8 hidden Golden Bars with a 3-bite crunching animation & cozy androgynous happy sigh (`+350 Coins` each!).
- **Rainy Moonlit 3D Delivery Window & Interactive Trinket Binder (`Tab`)**:
  - Look outside onto a full 3D rainy Halloween night: wooden front porch extending from the window, moonlit grassy yard, crooked fence, gnarled trees, glowing full moon, falling 3D rain, occasional lightning flashes & thunder, and an eagerly **peeking Trick-or-Treater kid**!
  - Carry any 100% sealed Glass Candy Jar to the window sill → a Trick-or-Treater takes their favorite candy with a *"Thank you!"* and leaves one of **18 unique Halloween Trinkets** to hang on physics-driven metal chains in your **Two-Page Trinket Binder (`Tab`)**!

---

## Controls (Also Available Anytime in `Esc` Pause Menu)

| Input | Action |
| :--- | :--- |
| `W A S D` / Arrows | Walk around |
| `Shift` / `Space` / `C` | Sprint / Hop / Crouch close to floor piles |
| `Left-Click` | Pick up candy with fingers (hold to Finger-Pull `2–5` matching once upgraded!) / Deposit into Shelf Jar |
| `Right-Click` / `F` | Put down held candy onto the floor to build a pure sorting pile |
| `R` / `Right-Click` (empty hands) | **Scoop Pure Pile** (2+ candies of the exact same type, up to `12–24` pcs!) |
| `E` | Pay & Pat Bedroom Rat / Carry Sealed Jar / Window Delivery / Pick up Trinket / Shake Bag / CRT TV / Frankenstein / Doors |
| `Tab` | Open **Interactive Two-Page Trinket Binder** |
| `U` | Open **Upgrade Shop** |
| `Q` | **Candy Radar Ping** |
| `Esc` | Pause, Settings & Controls Guide |

---

## How to Run in Godot 4.7+

1. Pull/clone this repo and open `project.godot` in **Godot 4.7.2** (or newer).
2. Press **F5 (Play)**!
