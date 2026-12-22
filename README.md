# Sort Anything! 🍬🎃

A spooky-cozy, first-person **3D pixelated-style sorting game** built with **Godot 4**, **Blender 4**, and **FluidSynth**!

Start on a cozy, colorful **Start Menu (`Sort Anything!`)** overlaid live on **Your Personal Bedroom** — click **New Game** or **Load Game** and seamlessly step straight into control! Walk out your bedroom door into **The Sorting Hallway** and through **Door 1: Halloween Candy** into a **lived-in Halloween teenager's bedroom** overflowing with **10,000 pieces** of candy across **18 colorful varieties**!

---

## Features

- **Cozy Live Start Menu & Your Personal Bedroom (`PlayerBedroom.tscn`)**:
  - Colorful, non-Halloween **Sort Anything!** title screen (`New Game`, `Load Game`, `Settings`, `Exit`) seamlessly handing off straight into first-person control in your bedroom!
  - Expressive angsty androgynous teen bedroom with pink quilt/rug/fairy lights, **unmistakable spiky death-metal band posters**, **two sculpted edgy plushies** (pastel-pink spiked bunny & horned goth kitty), and a **retro CRT Computer + PC Tower**.
  - **18 open shelf & dresser spots** where every Trinket you earn from sorting rooms automatically pops up as a physical 3D decorative keepsake!
- **Clean Hallway Hub (`Hallway.tscn`)**:
  - **MY BEDROOM** door directly at the south end of the hall leading back to your room.
  - **Door 1: Halloween Candy** — Gothic dark-oak & wrought-iron door featuring a clean **2D wrapped pastel-rainbow candy emblem**, flanked by a glowing Jack-o'-Lantern on the left and a decorative **Glass Candy Jar on a wooden pedestal** on the right.
  - Physical 3D wooden door plaques (no floating popup clutter!) and 5 future themed teaser doors you can knock on, with cheerful non-Halloween hallway music (`bgm_hallway_cozy.ogg`).
- **Lived-In Gothic Teenager's Halloween Room (`CandyRoom.tscn`)**:
  - Cozy bed with patchwork quilt, pink throw pillow & sculpted edgy plushies; lava lamp nightstand, skateboard, vinyl crate, comic stack, toy blocks, shaggy rug, **6 jagged death-metal & horror posters**, and pink/purple/amber fairy lights.
  - Detailed coffered dark-wood plank ceiling with vintage chandelier, glow-in-the-dark ceiling stars, and **3 cute Jumping Spiders** safely exploring the recessed ceiling bays.
  - Alice wears the Halloween Goth Corset Costume in the candy room. Hold `C` or `Ctrl` to kneel while sorting.
  - **Retro Wall Telephone (`555-SORT`)**: Pick up the corded handset on the South wall (`[E]` / `[U]`) with DTMF dialing tones to phone in your upgrade orders!
  - **Old Retro CRT Static TV** (**strictly MUTED at 0% by default**; `[E]` turns volume dial) and **Animatronic Frankenstein** (`[E]` Try-Me button).
- **Tactile Finger-Sorting, Pure Piles & Hireable Helper Rats**:
  - **7 overflowing bags** stuffed solidly from base to brim + **14 messy candy mounds** strewn across the bedroom floor!
  - **Pick up & put down** individual physics-driven candies with your fingers (`LMB` / `RMB`), sort matching varieties into **pure same-type floor piles**, and **scoop whole pure piles** (`R` / `RMB`) straight into your cupped hands (`12 → 24` pieces with upgrades) to pour into the **18 Glass Candy Jars** organized on a tall **3-level vertical shelving unit**!
  - **Nimble Finger Pull Upgrade**: Hold `LMB` to pull `2 → 5` matching candies right into your fingers without needing a pile scoop!
  - **Hireable Helper Rats**: Walk up to a bedroom mouse-hole rat and press `[E]` to **pay Sugar Coins & pat them on the head** — they'll put on a cute bandana, look around at the candies, and slowly sort matching pieces into neat pure floor piles for you!
  - **Taking one back out**: `RMB` on a jar takes its top candy back into your hand, so you can show a rat (or a spider) what to fetch without hunting the floor for a piece.
  - **Telling the spiders what to web**: with Web-Sorting Spiders, aim up at a ceiling spider while holding a candy and press `[E]`; she webs up that kind (a little label says which) until there's none left on the floor, then goes back to picking the biggest pile. `[E]` with empty hands lets her choose again.
  - **Edible Golden King-Size Bars**: Find & eat all 8 hidden Golden Bars with a 3-bite crunching animation & cozy androgynous happy sigh (`+350 Coins` each!).
- **Rainy Moonlit 3D Delivery Window & Interactive Trinket Binder (`Tab`)**:
  - Look outside onto a full 3D rainy Halloween night: wooden front porch extending from the window, moonlit grassy yard, crooked fence, gnarled trees, glowing full moon, falling 3D rain, occasional lightning flashes & thunder, and an eagerly **peeking Trick-or-Treater kid**!
  - Carry any 100% sealed Glass Candy Jar to the window sill → a Trick-or-Treater takes their favorite candy with a *"Thank you!"* and leaves one of **18 unique Halloween Trinkets** — added both to your **Two-Page Trinket Binder (`Tab`)** AND as a **3D decoration in your Personal Bedroom**!

---

## Alice’s wardrobe

![Alice wearing all five outfits in the Godot bedroom](art_pipeline/alice_wardrobe_godot.png)

[View the Blender outfit sheet](art_pipeline/alice_wardrobe.png)

Plaid Goth Pajamas and Goth Band Tee & Plaid Skirt are available in the bedroom from the start.
Alice wears the Halloween Goth Corset Costume in the Halloween Candy Room, the Midnight Velvet Witch Dress in the Potion Pantry and the Mermaid Goth Diving Suit in the Aquarium Gallery.
Finish each room to unlock its outfit in the bedroom closet. The game remembers your bedroom selection.

The [Blender source](blender_src/alice_wardrobe.blend) opens in pajamas. Alice stands about 1.85 m tall without headwear. For another look, hide the pajamas and show the body and any sleeves or headwear with the matching outfit ID in the Outliner. Keep AliceFoundation, AliceHead and AliceArms visible. Show AliceFeet only for pajamas and the diving suit. The diving suit uses a sleeveless black lace bikini with goggles and a snorkel. The export script includes all outfits on the same skeleton, regardless of the preview selection.

Run the following from the project root to rebuild the GLB with Blender 3.6 and test it with Godot 4.7.

```sh
blender -b blender_src/alice_wardrobe.blend --python-exit-code 1 -P art_pipeline/export_alice_wardrobe.py
godot --headless --path . --import
godot --headless --path . --fixed-fps 60 res://tests/alice_wardrobe.tscn
```

## Alice’s body language

Alice is animated by a small procedural stack in `scripts/player/alice/` (driven by `AliceAvatar.gd`). Nothing in `alice_wardrobe.glb` or the `.blend` changed — the extra face shapes, mouth, hair bones and poses are all built at load time from the existing model.

| Script | What it does |
| :--- | :--- |
| `AliceRig.gd` | Skeleton toolkit: anatomical rotations, two-bone IK for legs & arms, clip sampling. Axes: Alice faces +Z, her left is +X. |
| `AliceLocomotion.gd` | 8-way walk / jog / run with planted feet, backpedal, strafe (lower body twists toward travel), crouch-walk, turn-in-place steps, jump tuck & reach, landing knee-bend, idle weight shifts & breathing. |
| `AliceFace.gd` + `AliceHeadMesh.gd` | Wink L/R, smirk L/R, frown, pout, pucker, mouth open, toothy grin, tongue out, eye gaze & blush — plus mouth interior, teeth and tongue meshes. Natural blinks (double blinks, blinks on fast turns) and micro-saccades. |
| `AliceHair.gd` | Re-skins her long hair onto 7 spring chains (roots keep their style, lengths hang under gravity, collide with head/neck/shoulders/back) and swings the skirt. Underwater the hair turns buoyant and drifts. |
| `AliceBehavior.gd` | Mannerisms as small keyframed actions: mirror faces & eye contact, nail checks, crossed arms, hand on hip, hair tuck, stretch & yawn, arm rubs, sighs, knee-hugging & phone scrolling on the bed, and a rare sneeze into her elbow. Player input interrupts idle actions instantly. |

Tuning tips: gait cadence/stride live in `AliceLocomotion._cadence()` and the `max_range` line; hair stiffness/hang in `AliceHair.update()`; how often she fidgets in the `_idle_cd` / `_mirror_cd` / `_sit_cd` / `_sneeze_cd` timers of `AliceBehavior.gd`. To try a specific action, call e.g. `behavior._start(behavior._mirror_action_named("wink"))`.

Swimming (aquarium) is hands-free: `AliceAvatar._apply_swim_kick()` keeps her arms along her sides (hidden from the first-person camera, so only the net is in view) and drives a flutter kick from the hips with pointed toes; it speeds up as she cruises and slows to a lazy tread when she hovers.

## The big aquarium

The main tank is 15.2 × 9.35 m and runs from a cavern floor two stories below the gallery up to 2.5 stories above it (about 3× the old tank). A sandy reef shelf sits behind the front glass; past its drop-off is a rocky underwater cave (`CaveRock.gd` builds the rock walls, buttresses, boulders and coral pillars, each with exact trimesh collision) that gets darker the deeper you swim. The hall is a story taller and a few metres deeper to fit it. Catwalks along both sides carry springy diving boards (jump from the end to launch; land on the end to bounce, hold jump while bouncing for a bigger launch). The outside ladders hang off the catwalk ends and the inside ones stand on the shelf: walk into a ladder to grab it, climb hand-over-hand (rung clanks, hands and feet on the rails/rungs), and you step off onto the deck at the top. Sounds come from `art_pipeline/generate_dive_and_ladder_sfx.py`.

The 500 fish (50 per species) are drawn with one `MultiMesh` per species (`assets/shaders/fish_swim_multi.gdshader` reads each fish's tail phase from the instance custom data), swim in schools of ~10 (shared goal + cohesion/alignment per school, grid-based separation), steer around the rock and ease away from Alice when she swims close. Tunables are the `FISH_*` / `SEP_*` constants at the top of `AquariumRoomController.gd`; wall exhibits count to 50 but draw at most `EXHIBIT_VISIBLE_MAX` fish. Tests: `res://tests/aquarium_cavern.tscn`.

**Mermaid's Water Door** (25 Doubloons, first on Captain Clink's Dive gear page): opens a gold-arched doorway with a water curtain in the front glass, between the first two mullions left of centre, with a little ramp up onto the reef shelf. Walk straight in and swim back out the same way. **Glowing exhibits**: the exhibit for each kind of fish in your basket pulses in that fish's colour; a kind with no exhibit yet lights the nearest open one (`MatchGlow.gd`, `assets/shaders/match_glow.gdshader`). Swimming now pushes off the sand when you start moving, so you can't wedge yourself on the shelf edge.

Her new voice sounds (sneezes, sigh, yawn, giggle) are synthesized by `python3 art_pipeline/generate_alice_voice.py`.

## Grandma White's button parlour (Door 4)

`ButtonRoom.tscn` is a quaint living room with a mad tea party laid out down the middle. Grandma White rocks in her chair behind her sewing table, stitching away, and looks up to chat when Alice comes near; her White Rabbit sits on the table in a plaid waistcoat, twitching his ears and checking his pocket watch (`[E]` to pat him). `[E]` at her table (or `[T]` anywhere) opens her shop, which takes **Thimbles**: one for every button jarred, plus 50 for each full jar. Upgrades are Nimble Fingers (pull matching neighbours along), Apron Pockets (carry more), Teacup Scoop (`R`), Grandma's Spectacles (`Q` makes every loose button of a kind glow) and the Rabbit's Pocket Watch (he hops buttons into jars that already have their kind).

There are **18,650 buttons**: 25 kinds × 746 (`ButtonCatalog.gd`), in many colours, shapes (round with 2 or 4 holes, domes, hearts, card suits, stars, flowers, squares, hexagons, teardrops, rosettes, toggles, ovals) and sizes. Each kind is one `MultiMesh` with meshes built in `ButtonShapes.gd`; `ButtonManager.gd` keeps them in a grid for aiming and pick-ups. They sit in eight heaps on the rugs, scattered across the floor, on the tea table and cushions, and in six blue cookie tins (`[E]` tips one out). The first kind poured into one of the hutch's 25 jam jars claims it. Saving keeps the jar contents and which tins are poured.

The Wonderland nods: flamingo figurines on the mantel and a flamingo lamp, flamingo croquet mallets (and a hedgehog) in the umbrella stand, a card-soldier plush on the sofa, the Dormouse asleep in a teapot, the Hatter's hat (10/6) on the head chair, a Cheshire grin over the fireplace, a "We're all mad here" sampler, half-painted roses, the Caterpillar on a mushroom, a teacup chandelier, a clock stuck at tea-time and a very small door. The slice of cake marked **EAT ME** can be eaten as often as you like: it makes Alice 2.4× taller, too big to stand under the ceiling (or to leave through the door), so she crawls until she drinks the **DRINK ME** bottle or her shrink elixir `[1]`. A sip of DRINK ME at normal size shrinks her; the cake grows her back.

The drawer for the buttons in your hands glows (the nearest empty drawer for a kind with none yet), the same as the aquarium exhibits.

Models: `art_pipeline/parlour.py` (Blender 5, vertex-coloured, writes `assets/models/parlour/`). Music and sound effects: `art_pipeline/generate_parlour_audio.py`. Tests: `res://tests/button_room.tscn`. (The potion room's cat is now called Cheshire.)

## The Arcade Prize Vault (Door 5)

`ArcadeRoom.tscn` is a bank vault turned after-hours arcade: cosmic carpet, neon, marquee bulbs, a mirror ball, and a mountain of **9,999 prizes**. There are 30 kinds in six categories, each wearing a coloured ticket tag: **Plush** (pink), **Toys** (blue), **Sweets** (orange), **Gags** (green), **Bling** (purple) and **Retro** (gold). The other 99 are jackpots that live in the claw machines.

The sorting works differently from the other rooms:

1. **Prize Vac**: hold LMB on the floor to suck up a mixed sackful.
2. **Sort-O-Tron 9000**: step behind the TOSS LINE and the sack empties into the hopper, which hands you one bundle at a time (NEXT UP in the bottom-right corner).
3. **Prize Toss**: aim and click to throw each bundle into the matching neon hoop on the backboard. Every hit pays tickets and builds a combo (x1 to x5); 25 in a row sets off **FEVER** (double tickets, bigger hoops). A wrong hoop or a miss breaks the combo, and the prize rolls back into the hopper through the ball return. Sorted prizes fly up glass pneumatic tubes into the category display cases.
4. **Keeping it fresh**: as the vault empties, the hoops start sliding, and every so often the board flashes red and the hoops **SHUFFLE**. A **bonus UFO** drifts across now and then; anything through its beam pays x5.

**Claw machines** (25 tickets a play): WASD steers, Space or click drops. Each one holds 33 of one jackpot (Golden Trophy, Jumbo Unicorn, Crystal Crown).

**TIX-E**, the CRT-headed ticket robot, runs the prize counter (`[E]` or `[T]`). His upgrades are Turbo Prize Vac, Prize Sack, Bundle Bags (up to 25 of a kind per toss), Magnet Hoops, Grippy Claw and TIX-E Overtime (he tosses from the hopper for you).

The high-score cabinet by the door keeps your best combo, tickets won and jackpots, and it knows a certain famous code.

Files:
- Models: `art_pipeline/arcade.py` and `arcade_props.py` (Blender 5; `*_glow.glb` pieces render as neon).
- Icons and TIX-E's portrait: `art_pipeline/arcade_icons.gd`.
- Audio (chiptune loop and SFX): `art_pipeline/generate_arcade_audio.py`.
- Tests: `res://tests/arcade_room.tscn`.

## How this room works (room guides)

The first time Alice walks into a sorting room (candy, potions, aquarium, buttons, prize vault, bookshop, Dad's garage) a short card explains the goal and the controls in 4–5 steps, with key chips. It pauses the game until you close it. **Pause → Controls → How this room works** shows it again any time. Which rooms have been explained is saved (`GameState.guides_seen`, cleared on a new game). The text lives in `scripts/ui/RoomGuide.gd` (`GUIDES`); write keys as `{LMB}`. Test: `tests/feedback_round.tscn` (with the jar, spider, glow and Water Door changes).

## Colorblind support

Pause menu → **Color Vision**: pick a type with ◀ ▶ and set **Filter Strength** (0–200%, 100% recommended). It's saved with the game and applies everywhere, including the UI.

| Type | Vision |
| :--- | :--- |
| Deuteranomaly / Deuteranopia | green-weak / green-blind (the most common) |
| Protanomaly / Protanopia | red-weak / red-blind |
| Tritanomaly / Tritanopia | blue-weak / blue-blind |
| Achromatomaly / Achromatopsia | partial / total color blindness |

How it works: `scripts/autoload/ColorVision.gd` draws one full-screen pass (`assets/shaders/color_vision.gdshader`) on top of everything. In Oklab it moves the color differences a viewer can't see onto ones they can (red-green → lightness + blue-yellow, blue-yellow → lightness + red-green, and for monochromacy hue → brightness). The amounts were fitted to the candy, potion and fish palettes. The classic "daltonize" correction made these palettes *more* confusable, so it isn't used. **Preview** (not saved) simulates the chosen type so anyone can check it. At 0% you see the uncorrected view; at 100% you see what the corrected game looks like to that player. Tests: `res://tests/color_vision.tscn`.

## The story: memories, Dad's garage and Mom's call

The six doors are fantasies Alice builds to cope; the garage and Mom's House are real. The full design is in `docs/STORY.md`.

- **Seven memories** are hidden across the rooms: the two Polaroids, Helen's prescription (the mirrored cabinet in the Potion Pantry, opened with the key from a Prize Vault claw machine), a soaked note with a phone number (the corner tank in the Aquarium turns murky once it's complete), *Alice's Adventures in Wonderland* (glows on Grandma White's top shelf once the parlour is done), the bookmark inside it (shelve the book in the one gap left in the finished Bookshop: 2,401 / 2,400), and the divorce folder in Dad's garage. The binder's stats page tracks them and says which rooms still hide one.
- **Outside**: the living room's front door leads to the front yard, Alice's car and Dad's garage. The keypad on the big door takes the date underlined on the bookmark.
- **Dad's garage** (`scenes/GarageRoom.tscn`): 628 real things to put away or throw out and 8 stains to clean, no shopkeeper. Putting things away earns *ideas*, and better ways to sort occur to Alice as she struggles ([T] notebook): both hands, a muffin tin for screws, masking-tape labels, a traced pegboard, contractor bags, a magnet, kitty litter, a work light. [LMB]/[E] pick up and put away, hold [E] to clean, [RMB] put down.
- **Mom's call**: finding the seventh memory makes Alice's phone ring, from the number in the tank. Afterwards Alice's car drives to Mom's House (`scenes/MomsHouse.tscn`, `docs/moms_house_design.md`), and leaving brings her back by the car.
- **The shadow** follows Alice out of the bedroom. In the Potion Pantry, Aquarium, Button Parlour, Bookshop and Prize Vault she can turn up at the edge of your vision, rarely (a 45% roll every 2–4 minutes, and only where she can stand at the edge of the screen), with a faint breath and a stuttering lamp; look at her and she's gone. She never appears in Dad's garage. At the story beats she's unmissable: the lights stutter, she stands there and cocks her head at Alice, the lights cut out, and when they come back the beat has landed. That happens when the corner tank turns murky, when the mirrored cabinet opens, when the Wonderland book starts to glow, when the book goes into the gap on the shelf, and when Alice steps back from the claw machine with the key (`scripts/story/StoryScare.gd`, `PeripheralHaunt.gd`). Test: `tests/shadow_scares.tscn`.
- **Content note**: shown over the title screen at launch (depression, a parent's mental illness, medication, hoarding, divorce, and the flickers and the figure), with "Don't show this again" (`scripts/ui/ContentNote.gd`).
- Art and sound for all of this are generated: `art_pipeline/garage.py` (models), `story_notes.py` (close-ups; replace any PNG in `assets/textures/story/` with real art under the same name) and `story_audio.py`. Tests: `tests/story_chain.tscn`, `tests/garage_room.tscn`.

## Loading & performance

Moving between rooms should take about as long as the fade itself:

- **Background warm-up** (`scripts/Main.gd`): after the first room fades in, every area's scene, models, textures and shaders load on background threads, two at a time. The list comes from `scripts/utils/PreloadManifest.gd`. When you walk through a door, that room jumps to the front of the queue. Loaded resources stay in memory (roughly 190 MB), so going back to a room doesn't read from disk again.
- **One Alice for every room**: the rigged avatar, which includes the wardrobe, hair and face, is built once. When you leave a room she's handed to the next room's player instead of being rebuilt (`AliceAvatar.stash / take_spare`).
- **Shared materials**: `AssetHelper.enforce_nearest_filter` uses one pixel-filtered copy of each material. Before, every model instance got its own copy. If you want to recolor one instance, duplicate its material first.
- **Potion vials**: each small bottle is a single merged mesh (`AssetHelper.instantiate_merged`). Hover and hint rings are only created the first time they're needed. Creating 1,000 vials went from about 1.4 s to 0.12 s.
- **Buttons**: hidden and buried buttons drop out of the visible MultiMesh range, so the GPU stops drawing them. Heaps keep only their top layer visible, and buttons underneath appear as the ones above are picked up.
- **Cave rocks**: rock meshes and their collision are built once and reused when you come back to the aquarium.

**Graphics setting** (Pause → Game & display → Graphics ◀ ▶): *High* is everything as made. *Medium* renders 3D at 85% with FSR upscaling, uses smaller shadow maps, harder shadow edges and cheaper ambient occlusion, and drops detail sooner. *Low* renders at 67%, also turns off shadows from lamps (the sun keeps its own) and screen effects, and drops detail sooner still. The setting is saved, applies straight away, and is applied to every room as it loads (`scripts/shared/GraphicsQuality.gd`).

If you add a lot of new assets to a room, re-record the warm-up list with `python3 tools/record_preload_manifest.py /path/to/godot`. A list that's out of date only means those assets load when the room opens; nothing breaks. Test: `res://tests/load_flow.tscn`.

## Controls (Also Available Anytime in `Esc` Pause Menu)

| Input | Action |
| :--- | :--- |
| `W A S D` / Arrows | Walk around |
| `Shift` / `Space` / `C` | Sprint / Hop / **Kneel & Crouch** close to floor piles |
| `Left-Click` | Pick up candy with fingers (hold to Finger-Pull `2–5` matching once upgraded!) / Deposit into Shelf Jar |
| `Right-Click` / `F` | Put down held candy onto the floor to build a pure sorting pile |
| `R` / `Right-Click` (empty hands) | **Scoop Pure Pile** (2+ candies of the exact same type, up to `12–24` pcs!) |
| `E` | Wall Phone (`555-SORT`) / Pay & Pat Bedroom Rat / Carry Sealed Jar / Window Delivery / Pick up Trinket / Shake Bag / CRT TV / Frankenstein / Doors |
| `Tab` | Open **Interactive Two-Page Trinket Binder** |
| `U` | Dial **Sorting Hotline (`555-SORT`)** |
| `Q` | **Candy Radar Ping** |
| `Esc` | Pause, Settings & Controls Guide |

---

## How to Run in Godot 4.7+

1. Pull/clone this repo and open `project.godot` in **Godot 4.7.2** (or newer).
2. Press **F5 (Play)**!
