# Sort Anything — Story, memories & final missions

A copy of the design doc kept in Claude (Cody's "Sort Anything — Story, memories & final missions"). Updated 2026-12-20.

## Story spine

The six door rooms are fantasies Alice builds to cope. The Garage and Mom's House are real. Each fantasy room is an orderly version of a place from her childhood. She is working through what life was like when her mother was around, and imagining herself doing the opposite of what her mother did.

- **Alice** lives with depression. Her mother left when she was young. Her dad is busy and stretched thin.
- **Helen**, her mother, has spiralled for about ten years. She has depression and hoards. The shadow that haunts the fantasy rooms is Helen.
- **The Garage** is her dad's. It's the first room with no fantasy and no shopkeeper: Alice cleans it to help him.
- **Mom's House** is the final mission. Helen calls and begs for help, and Alice drives over to clean and organize the whole house.

The lesson: a clean, ordered space helps Alice's mental health, and it's something she values because of where she comes from. Along the way she learns that her mother has the same illness she does.

The ending is not a happy one. Cleaning the house doesn't fix Helen, and the relationship stays strained. It's the start of healing something bigger that the player doesn't see play out.

## Memory secrets

Seven memories unlock the ending. Each is a real object that slipped into one of Alice's rooms. Finding the last one, in any order, makes Mom call. The joke secrets (Konami code, Eat Me cake) stay badges and don't count.

| # | Memory | Room | How it's found | What Alice takes from it |
| --- | --- | --- | --- | --- |
| 1 | Polaroid under the bed | Alice's Bedroom | Crawl under the bed | October 30. Alice holds her lavender rabbit beside the unfinished bat wings. Someone is in the doorway. |
| 2 | Halloween window Polaroid | Halloween Candy | After completion, follow the silhouette outside | October 31. Seven-year-old Alice wears the finished wings. The silhouette rests a hand on her shoulder. |
| 3 | Helen's prescription | Potion Pantry | Locked mirror cabinet; opens with the claw-machine key | Sertraline 50 mg, the same as Alice's. The name on it is Helen |
| 4 | The soaked note | Aquarium Gallery | After completion, the corner tank turns murky; reach in | 573-042-2576. She doesn't know whose number it is |
| 5 | Alice's Adventures in Wonderland | Button Parlour | After completion, it glows on Grandma White's top shelf | The copy from home. It has a bookmark in it |
| 6 | The bookmark | Cozy Bookshop | After completion, the last gap on a shelf; shelve the book | Mom's party list: Level Arcade, 10:30 AM, 05/04 underlined twice |
| 7 | The divorce folder | Dad's Garage | After the garage is spotless, where the big heap was | Divorce papers and a photo of all three of them, no silhouette |

**Binder.** The stats page has a Memories card with seven slots. Found memories show their picture and open on click; empty slots show "?", and the line underneath names the rooms that still hide one.

**Unlock check.** Recording the seventh memory sets the call as due (`GameState.helen_call_due()`). The call waits until no other overlay is open, the game isn't paused and no room is loading, and it survives a reload. Answering it sets `helen_called`, so `GameState.is_moms_house_unlocked()` is true.

**The call.** The phone shows 573-042-2576. Helen apologizes, says she can't find the floor anymore and asks Alice to come over. Alice says she's coming. A text follows, and the car in the driveway becomes the way to Mom's House.

## How the rooms connect

Every chain ends in a memory; all seven bring Mom's call.

- Alice's bedroom → crawl under the bed → **Memory 1**. Halloween room done → follow the silhouette → **Memory 2**.
- Prize Vault done → a key in the first claw machine (free play, tag says H) → mirrored cabinet in the Potion Pantry → **Memory 3**.
- Button Parlour done → the Wonderland book glows → **Memory 5** (carried) → Bookshop done, one gap on a shelf (2,401 / 2,400) → **Memory 6**, the bookmark with 05/04 → keypad 0504 on the big garage door → clean the garage → **Memory 7**.
- Aquarium done → the corner tank turns murky → **Memory 4**, the number.
- All seven → Mom calls from that number → Mom's House unlocked (Alice's car, out front).

## The shadow (Helen) outside the bedroom

- **Sightings**: in the five fantasy rooms after the candy room, she can stand at the edge of Alice's vision now and then. The timer runs 110–240 s, then she shows with a 45% chance (otherwise half a timer more), and only at a spot that sits at the edge of the screen in clear line of sight. A faint breath plays and the nearest lamp stutters. Looking at her makes her dart away. Held off while paused, in menus, during a close-up or a scripted scare.
- **Story beats** (`StoryScare`): the lights stutter (0.75 s) → the lights sink low and she's standing in view, cocking her head at Alice (about 2 s; sting and breath) → the lights cut out with a pop → they come back, she's gone, and the beat has landed:
  - Aquarium: the corner tank is murky, with dead fish and the note.
  - Potion Pantry: the mirrored cabinet creaks open, and she's beside it, before Alice sees the bottle.
  - Button Parlour: a few seconds after the last button, she's by Grandma's bookshelf, and when the lights come back the book glows.
  - Bookshop: after the book goes into the gap, she's at the end of the aisle.
  - Prize Vault: when Alice steps back from the claw machine with the key, she's beside it.
- **Never in the garage.** That room is real, and the folder's photo has no silhouette.

## The Garage

No fantasy, no shopkeeper, no magic helpers. A separate map behind the big door: 7.2 x 8 m, two shop lights (one flickers) and a bare bulb over the bench. Room tone only.

**Getting in.** Out the front door, to the big door, 0504 on the keypad. Inside, the door to the house unlocks from the garage side; after that the living-room door is a shortcut.

| Kind of thing | Count | Where it goes | Rule |
| --- | --- | --- | --- |
| Hand tools (6 kinds) | 72 | Pegboard, 6 zones of 12 hooks | A zone belongs to the first tool kind hung there |
| Screws, nails, bolts, nuts, washers | 300 | Parts organizer, 5 clear drawers | Handfuls from mixed spills; an empty drawer takes the kind there's most of |
| Car and paint (4 kinds) | 32 | Car shelf, one level per kind | Same claiming rule |
| Sports (4 kinds) | 24 | Sports shelf | Same |
| Yard and garden (4 kinds) | 24 | Garden shelf | Same |
| Trash (5 kinds) | 164 | Trash can | The only things that get thrown out |
| Keepsakes | 12 | KEEP box | Alice says a line the first time she keeps each kind |
| Oil stains and sawdust | 8 | Hold E to scrub or sweep | 3 s oil, 1.6 s sawdust |

**Ideas instead of money.** Putting things away earns ideas (2 per tool/jug/sports/garden item, 1 per trash, 4 per keepsake or cleaned spot, 1 per 4 fasteners). Ideas appear in Alice's notebook ([T]) after she struggles with what they fix, and cost ideas to think through:

| Idea | Appears after | Cost | What it does |
| --- | --- | --- | --- |
| Use both hands | Picking up 6 things | 8 | Carry 3 of a kind; bigger fastener handfuls |
| A muffin tin for the screws | 25 fasteners by hand | 14 | Scoop only the kind you aim at, and more of it |
| Masking tape and a marker | 4 things in the wrong spot | 18 | Labels; any drawer files every fastener, any shelf level files to the right level |
| Trace the tools on the pegboard | 8 tools hung | 18 | Outlines; aim anywhere on the board; +1 idea per tool |
| Contractor bags | 12 trash thrown out | 10 | Sweep up to 12 pieces of trash at once |
| A magnet on a stick | 80 fasteners by hand | 20 | Fasteners come from much farther |
| Kitty litter on the oil | First oil stain | 8 | Oil cleans 3x faster |
| Clip on a work light | Picking up 30 things | 6 | Things of the kind in your hand glow |

**The folder.** Once everything is put away and clean, a dirty manila folder lies where the big heap was: the seventh memory.

## Mom's House (not built yet)

The final mission and the biggest room: ten years of hoarding. The size is the point; it's the emotional peak, not a victory lap.

- After the call, Alice's car drives there (`scenes/MomsHouse.tscn`, built in sections; see `docs/moms_house_design.md`). Leaving brings her back out by the car.
- **Letting go is the core mechanic.** Every item is keep, donate or toss, and Alice can't decide alone for Helen's things. Helen can say no; pushing makes her shut down for a while, letting her keep a thing and moving on works. Some items carry memories and stop the work for a moment. Reward patience and working together, not speed.
- **Room by room, each with a story beat** (entry, kitchen, living room, Alice's old bedroom, Helen's bedroom, bathroom), each ending in a short scene between Alice and Helen.
- **Each fantasy room came from this house:** Halloween Candy → Alice's childhood bedroom; Potion Pantry → kitchen and medicine cabinet; Aquarium → a neglected living-room fish tank; Button Parlour → Helen's sewing box and the good china; Bookshop → Helen's books stacked everywhere; Prize Vault → boxes of Alice's childhood toys.
- **The ending:** not happy, not a cure. Helen admits she has depression, like Alice. The relationship stays strained, Helen agrees to keep going, Alice says she'll come back. The game ends on that beginning.

Open questions: how Helen is shown; whether Dad appears at the end; whether there's any currency here; how big before it's tiring in the wrong way.

## Implementation map

| Piece | Where it lives |
| --- | --- |
| Memories, story items, flags, unlock check | `scripts/autoload/GameState.gd` (`MEMORY_DEFS`, `record_memory`, `all_memories_collected`, `is_moms_house_unlocked`) |
| Close-ups and note pages | `scripts/story/MemoryViewer.gd` |
| One-off interactions in any room | `scripts/story/StoryHotspot.gd` |
| Mom's call | `scripts/story/HelenCall.gd` (under Main) |
| Cabinet / murky tank / Wonderland book / shelf gap | `scripts/story/MirrorCabinet.gd`, `MurkyTank.gd`, `WonderlandBook.gd`, `ShelfGap.gd` |
| Claw key | `ClawMachine.add_key`, `ArcadeRoomController._sync_story_key` |
| Front yard, car, garage door, keypad, living-room door | `scripts/hallway/HouseExterior.gd`, `scripts/ui/KeypadUI.gd` |
| The garage | `scenes/GarageRoom.tscn`, `scripts/garage_room/` |
| The shadow: sightings / story-beat scares | `scripts/story/PeripheralHaunt.gd`, `scripts/story/StoryScare.gd` (built on `scripts/shared/ShadowHauntingController.gd`, `VeiledVisitor.gd`) |
| Content note | `scripts/ui/ContentNote.gd` |
| Models / close-up images / sounds | `art_pipeline/garage.py`, `story_notes.py`, `story_audio.py` |
| Tests | `tests/story_chain.tscn`, `tests/garage_room.tscn`, `tests/shadow_scares.tscn` |

## Photo continuity

The two childhood photos are a day apart. Either can be found first. The lavender rabbit, Halloween bucket and crooked wings also turn up at Helen's. In the garage, the player turns over the print clipped to the papers. Helen's face is visible for the first time. Her hand is on Alice's shoulder again.

The print is an enclosure in the folder, so it can be revisited in the binder without adding an eighth memory. Keep the five authored textures separate from the generated stationery. The Polaroids live in `assets/textures/props/`, and `divorce_folder.png`, `family_photo.png` and `halloween_mantel.png` live in `assets/textures/story/`.

Helen kept the Halloween print on the mantel. In her copy, Alice can see her mother's face. The last conversation takes place on that same step. Alice can name her anger and their shared depression without promising to make either go away. Helen will call the clinic herself. Alice offers an hour on Sunday for coffee.
