class_name TrinketCatalog
extends RefCounted

## 18 Collectible Halloween Trinkets gifted by Trick-or-Treater Kids at the Delivery Window!
## Indexed 0..17 matching CandyCatalog's 18 candy varieties 1-to-1.

static var _trinkets: Array[Dictionary] = [
	{
		"id": "tin_bat",
		"name": "Tin Bat Charm",
		"kid": "Toby (Vampire Cape)",
		"quote": "WHOA! Snockers Bars are my ALL-TIME favorite! Thank you!!",
		"flavor": "Stamped from shiny midnight tin. Its tiny wings rattle when flicked!",
		"interact_msg": "*clink-flutter!* The tin bat's little wings jingle happily!",
		"pitch": 1.25,
		"color": Color(0.62, 0.56, 0.85),
	},
	{
		"id": "skeleton_key",
		"name": "Brass Skeleton Key",
		"kid": "Maya (Witch Hat)",
		"quote": "Spooky Peanut Cups?! You're the BEST house on the block! Thank you!",
		"flavor": "An antique candy-vault key that smells faintly of peanut butter.",
		"interact_msg": "*chime-clank!* Unlocked +100% cozy gothic vibes!",
		"pitch": 0.92,
		"color": Color(1.0, 0.80, 0.28),
	},
	{
		"id": "witch_hat",
		"name": "Tiny Witch Hat Pin",
		"kid": "Leo (Mini Wizard)",
		"quote": "Zom-B-Gummies!! YES!! Those are my favorite! Thank you!!",
		"flavor": "Velvety miniature purple hat with a tiny orange buckle.",
		"interact_msg": "*poof!* Tiny purple sparkles puff out of the brim!",
		"pitch": 1.35,
		"color": Color(0.75, 0.36, 1.0),
	},
	{
		"id": "mini_pumpkin",
		"name": "Glowing Mini Jack",
		"kid": "Chloe (Pumpkin Hoodie)",
		"quote": "Swirl-O-Pops!! Look at the rainbow swirls! Thank you so much!!",
		"flavor": "A thumb-sized pumpkin lantern that flickers with warm autumn light.",
		"interact_msg": "*flicker-glow!* Its tiny carved grin shines extra bright!",
		"pitch": 1.05,
		"color": Color(1.0, 0.52, 0.12),
	},
	{
		"id": "crescent_moon",
		"name": "Silver Crescent Moon",
		"kid": "Sam (Sheet Ghost)",
		"quote": "I actually LOVE Hexa-Corn! Don't tell my friends! Thank you!!",
		"flavor": "Polished sterling moon with a dangling golden star.",
		"interact_msg": "*ting!* A soft moonlight shimmer ripples across the page!",
		"pitch": 1.52,
		"color": Color(0.84, 0.90, 1.0),
	},
	{
		"id": "crystal_ball",
		"name": "Mini Crystal Ball",
		"kid": "Zoe (Fortune Teller)",
		"quote": "BRAINZ Jawbreakers! This'll last till next October! Thank you!",
		"flavor": "Swirling icy-blue glass orb mounted on a tiny brass pedestal.",
		"interact_msg": "Fortune reads: 'More sweet sorting combos lie in your future!'",
		"pitch": 1.42,
		"color": Color(0.45, 0.88, 1.0),
	},
	{
		"id": "ghost_bell",
		"name": "Ghost Bell Charm",
		"kid": "Owen (Skeleton Hoodie)",
		"quote": "Fizz-Rocket Rolls!! My tongue is already tingling! Thank you!!",
		"flavor": "A polite porcelain ghost with a golden brass clapper inside.",
		"interact_msg": "*ding-a-ling!* The little ghost bell sings a sweet ghostly note!",
		"pitch": 1.65,
		"color": Color(0.95, 0.92, 1.0),
	},
	{
		"id": "black_cat_coin",
		"name": "Black Cat Medallion",
		"kid": "Nora (Black Cat Ears)",
		"quote": "Wicked Sour Belts!! I can handle maximum pucker! Thank you!!",
		"flavor": "Heavy gold-rimmed medallion with glowing emerald cat eyes.",
		"interact_msg": "*prrrr~* You swear you just heard a tiny lucky purr!",
		"pitch": 1.12,
		"color": Color(0.48, 0.98, 0.38),
	},
	{
		"id": "firefly_vial",
		"name": "Jarred Firefly Vial",
		"kid": "Eli (Mad Scientist)",
		"quote": "Eyeball Gumballs! Gross AND delicious! Thank you!!",
		"flavor": "A corked mini bottle filled with friendly dancing autumn fireflies.",
		"interact_msg": "*bzz-blink!* Four tiny fireflies swirl excitedly inside the glass!",
		"pitch": 1.58,
		"color": Color(0.86, 1.0, 0.34),
	},
	{
		"id": "ghost_plush",
		"name": "Boo-Mallow Charm",
		"kid": "Lily (Fairy Wings)",
		"quote": "Boo-Mallows are the cutest candy EVER! Thank you so much!!",
		"flavor": "Squishy embroidered felt ghost with tiny rosy pixel cheeks.",
		"interact_msg": "*squeak!* Ultra squishy! It blushes even pinker!",
		"pitch": 1.48,
		"color": Color(1.0, 0.72, 0.88),
	},
	{
		"id": "spellbook_locket",
		"name": "Tiny Spellbook Locket",
		"kid": "Max (Astronaut)",
		"quote": "Astro-Crunch!! Out of this world! Thank you!!",
		"flavor": "A fingernail-sized violet grimoire embossed with a gold diamond.",
		"interact_msg": "*flip-sparkle!* Opens to Page 1: 'Spell for Unlimited Candy!'",
		"pitch": 1.18,
		"color": Color(0.82, 0.42, 0.98),
	},
	{
		"id": "candycorn_pin",
		"name": "Candy Corn Enamel Pin",
		"kid": "Ruby (Clown Hat)",
		"quote": "Taffy Squish!! Worth every stuck wrapper! Thank you!!",
		"flavor": "Glossy tri-color enamel pin trimmed in vintage gold.",
		"interact_msg": "*clack-gleam!* Shines like a freshly unwrapped piece of taffy!",
		"pitch": 1.32,
		"color": Color(1.0, 0.68, 0.16),
	},
	{
		"id": "poison_apple",
		"name": "Poison Apple Bead",
		"kid": "Clara (Evil Queen)",
		"quote": "Caramel Crunch Pops!! Crunch-tastic! Thank you!!",
		"flavor": "Ruby glass bead dripping with neon-green caramel glaze.",
		"interact_msg": "*glint!* Don't worry—it's 100% sour-apple flavored!",
		"pitch": 0.98,
		"color": Color(0.95, 0.25, 0.35),
	},
	{
		"id": "vampire_fang",
		"name": "Vampire Fang Pendant",
		"kid": "Victor (Count Dracula)",
		"quote": "Vamp-Licorice! I vant to chew it all! Thank you!!",
		"flavor": "Two pearly miniature plastic fangs on a crimson clasp.",
		"interact_msg": "*chomp-clink!* Gives a friendly little theatrical nibble!",
		"pitch": 0.88,
		"color": Color(1.0, 0.32, 0.44),
	},
	{
		"id": "web_filigree",
		"name": "Spiderweb Filigree Coin",
		"kid": "Iris (Spider Princess)",
		"quote": "Witch's Mint Discs! So refreshingly spooky! Thank you!!",
		"flavor": "Delicate silver spiderweb lace spun inside a tiny metal hoop.",
		"interact_msg": "*shimmer!* Dewdrops sparkle along the silver silk threads!",
		"pitch": 1.60,
		"color": Color(0.76, 0.85, 0.98),
	},
	{
		"id": "mini_cauldron",
		"name": "Mini Cauldron Charm",
		"kid": "Finn (Pirate Captain)",
		"quote": "Goblin Gold Coins! Real chocolate doubloons! Thank you!!",
		"flavor": "Cast-iron miniature cauldron bubbling with glowing green brew.",
		"interact_msg": "*bloop-bloop!* Tiny emerald bubbles pop with a fizzy sound!",
		"pitch": 0.84,
		"color": Color(0.35, 0.98, 0.45),
	},
	{
		"id": "neon_skull",
		"name": "Neon Skull Keychain",
		"kid": "Kai (Punk Skeleton)",
		"quote": "Acid Skull Drops!! Radically sour! Thank you!!",
		"flavor": "Electric-violet skull charm whose toxic-green eyes glow in the dark.",
		"interact_msg": "*rattle-clack!* Grins wildly and rattles its tiny jawbone!",
		"pitch": 1.22,
		"color": Color(0.72, 0.34, 1.0),
	},
	{
		"id": "amber_moth",
		"name": "Amber Moth Brooch",
		"kid": "Hazel (Mothman)",
		"quote": "Butter-Spell Drops!! Cozy golden magic! Thank you!!",
		"flavor": "Warm translucent amber wings with tiny violet eye-spots.",
		"interact_msg": "*flutter-ting!* Drawn straight to the lamp light on your desk!",
		"pitch": 1.38,
		"color": Color(1.0, 0.72, 0.22),
	},
]


static func get_all() -> Array[Dictionary]:
	return _trinkets


static func get_for_candy_type(type_idx: int) -> Dictionary:
	if type_idx >= 0 and type_idx < _trinkets.size():
		return _trinkets[type_idx]
	return {}


static func get_icon_path(trinket_id: String) -> String:
	return "res://assets/textures/trinkets/%s.png" % trinket_id
