# Mom's House — Final Mission Design Document

> **Role in the Game:** The grounded, real-world climax of *Sort Anything!*. No fantasy shopkeeper, no magic helpers, no whimsical currency — just Alice driving over after Helen's phone call to tackle a decade of depression and hoarding, one room at a time, together.

---

## 1. Emotional & Visual Contrast

| Element | The 6 Fantasy Doors | Mom's House (Final Mission) |
|---|---|---|
| **Atmosphere** | Warm jewel tones, magical particles, cozy stylized music | Overcast late-afternoon autumn light, pale slate-amber sky, quiet ambient wind & distant neighborhood hum |
| **Scale & Architecture** | Fantastical single giant rooms | Realistic modest 1970s/80s single-story suburban ranch (`~18m × 15m`) on a quiet street |
| **Echoes of the Fantasies** | Idealized orderly worlds Alice built to cope | The real rooms those fantasies came from (see Room Map below) |
| **Core Verbs** | Collect & sort (everything is worth keeping) | **Sort + Discard + Clean + Collaborate** (Trash bags → Dumpster, Keep/Donate/Toss with Helen, Sweep/Mop/Scrub) |
| **NPC** | Whimsical shopkeepers behind counters | **Helen** — Alice's mother, present in the house, tired, guarded, and involved in letting things go |

---

## 2. Floor Plan & Fantasy-Room Echoes (Section 1 — Built First, Clutter-Free Shell)

Single-story ranch layout (`X ∈ [-9.0, +9.0]`, `Z ∈ [-7.5, +7.5]`, ceiling `y = 2.75m`):

1. **Driveway, Front Yard & Porch (`Z > +7.5`)**
   - Overgrown patchy grass & unclipped hedges contrasting with neatly mowed neighboring yards.
   - Alice's older dark-slate hatchback parked in the driveway (`X = +5.6, Z = +11.6`).
   - Big forest-green rental **roll-off dumpster** parked at the top of the driveway (`X = +7.4, Z = +7.2`) with twin hinged lids — the physical destination for every trash bag Alice hauls out.
   - Weathered concrete front steps, porch railing, rusty mailbox at the curb.
2. **Entryway & Living Room (`X ∈ [-9.0, +1.0]`, `Z ∈ [+1.0, +7.5]`)** — *Echoes the Button Parlour & Bookshop*
   - Worn beige carpet, wide front picture window with dusty vertical blinds, brick fireplace mantel, built-in sagging oak bookshelves along the west wall, old CRT TV console, worn sofa & armchair (where Helen starts).
3. **Kitchen & Dining Nook (`X ∈ [+1.0, +9.0]`, `Z ∈ [+0.5, +7.5]`)** — *Echoes the Potion Pantry*
   - Scuffed checkerboard/linoleum tile, dated honey-oak upper & lower cabinets, double stainless sink under a side window, electric coil stove, refrigerator (later: packed with expired food & sticky spills), dining table nook, and back door out to the **Utility Porch & Deep Freezer**.
4. **Back Utility Porch & Side Yard (`X ∈ [+3.5, +9.0]`, `Z ∈ [-3.0, +0.5]` & exterior)**
   - Chest **deep freezer** plugged into the porch wall (later: frostbitten decade-old food packages), indoor/outdoor trash cans, direct side-yard path to the **dumpster**.
5. **Central Hallway (`X ∈ [-2.0, +1.0]`, `Z ∈ [-7.5, +1.0]`)**
   - Connects Living Room, Kitchen, Bathroom, Alice's Old Bedroom, and Helen's Master Bedroom. Faded floral wallpaper, crooked picture-frame nail holes, linen closet.
6. **Bathroom (`X ∈ [+1.0, +4.2]`, `Z ∈ [-7.5, -3.0]`)** — *Echoes the Potion Pantry Medicine Cabinet*
   - Pale mint tile, vanity sink with mirrored medicine cabinet, toilet (later: scrubbing mechanic), alcove tub/shower with faded curtain.
7. **Alice's Childhood Bedroom (`X ∈ [-9.0, -2.0]`, `Z ∈ [-7.5, -1.5]`)** — *Echoes the Candy Room & Aquarium*
   - Peeling pale-lavender star-print accent wall, twin bed frame, closet, window facing the quiet backyard, and the empty corner stand where the neglected fish tank sat.
8. **Helen's Master Bedroom (`X ∈ [+4.2, +9.0]`, `Z ∈ [-7.5, -3.0]`)** — *The Emotional Peak*
   - Heavy drawn curtains, queen bed, dresser, armchair by the window. Cleared last.

---

## 3. Helen (First Full 3D NPC)

- **Appearance**: Late 40s / early 50s, `~1.64m` tall (slightly taller than Alice). Shares Alice's facial geometry (soft pointed chin, expressive eyes) with subtle tired under-eye shadows. Dark hair with faint silver streaks pulled into a loose low bun with stray wisps. Oversized faded sage-green cardigan over a worn cream shirt, dark sweatpants, soft house slippers.
- **Behavior**:
  - Section 1: Present in the Living Room with breathing idle, natural blinking, soft head-tracking when Alice approaches, and grounded `[E]` introductory dialogue.
  - Later Sections: Moves room-to-room as Alice clears spaces (never magically vanishing, taking breaks on the porch or armchair). Participates in **Keep / Donate / Toss** prompts on sentimental or personal items — sometimes agreeing, sometimes pushing back ("Not that one, Alice. Just leave it in the keep box.").

---

## 4. Phased Rollout Plan

- **Section 1 (Current Milestone):**
  - Clean architectural shell of all 7 rooms + porches + working hinged doors + key fixtures (fridge, deep freezer, toilet, tub, vanity, cabinets, bookshelves, sofa, beds).
  - Full overcast autumn suburban neighborhood exterior (neighboring houses, street, curbs, mailboxes, trees, fences, power lines, Alice's parked car, rental dumpster).
  - Helen 3D NPC (`helen.glb` + `HelenNPC.gd`) with idle life & `[E]` conversation foundation.
- **Section 2 — Trash, Dumpster & Basic Cleaning Loop:**
  - Trash bags (`[LMB]` fill bag, carry full bag outside & toss into dumpster), indoor trash cans, cardboard box breakdown, broom sweeping & wet mop floor-stain scrubbing.
- **Section 3 — Living Room & Entryway Hoard + Helen Collaboration:**
  - Overwhelming mail stacks, newspapers, boxes, old magazines, knick-knacks, and sentimental items that trigger Helen's Keep / Donate / Toss dialogue.
- **Section 4 — Kitchen, Fridge & Deep Freezer:**
  - Countertop dishes & expired pantry goods, interactive openable refrigerator & chest deep freezer packed with expired food + sticky shelf wiping.
- **Section 5 — Bathroom & Alice's Old Bedroom:**
  - Toilet/tub/sink scrubbing, medicine cabinet echoes, sorting Alice's own childhood things left behind.
- **Section 6 — Helen's Master Bedroom & Ending Sequence:**
  - Quietest, heaviest room; final conversation on the front porch as the sun breaks slightly through the overcast clouds — not a magic cure, but Helen agreeing to make the appointment, and Alice promising to come back next weekend.
