class_name BookCatalog
extends RefCounted

## Catalog of 12 Fantasy Bookshop genres (200 volumes each = 2,400 books!) for Door 6: The Moon & Moth Bookshop!
## Forms: "grimoire", "scroll", "folio", "pocket"

const BOOKS_PER_GENRE := 200
const TIERS_PER_BOOKCASE := 5
const BOOKS_PER_TIER := 40

const GENRES: Array[Dictionary] = [
	{
		"id": "grimoires",
		"name": "Obsidian Grimoires",
		"short": "Grimoire",
		"form": "grimoire",
		"color": Color("4a2878"),
		"trim": Color("d5a6ff"),
		"sample": "Compendium of Midnight Wards",
	},
	{
		"id": "ancient_scrolls",
		"name": "Ancient Scrolls",
		"short": "Scroll",
		"form": "scroll",
		"color": Color("e2c790"),
		"trim": Color("c8343e"),
		"sample": "Scroll of the Third Eclipse",
	},
	{
		"id": "witchcraft",
		"name": "Witchcraft & Herbalism",
		"short": "Witchcraft",
		"form": "grimoire",
		"color": Color("2a6b48"),
		"trim": Color("8ce8a4"),
		"sample": "Belladonna & Moon-Moss",
	},
	{
		"id": "fairy_tales",
		"name": "Fairy Tales & Fables",
		"short": "Fairy Tale",
		"form": "folio",
		"color": Color("c84a7c"),
		"trim": Color("ffd480"),
		"sample": "The Glass Spindle & The Fox",
	},
	{
		"id": "star_charts",
		"name": "Star Charts & Astrology",
		"short": "Star Chart",
		"form": "folio",
		"color": Color("1e3a7a"),
		"trim": Color("ffe28a"),
		"sample": "Atlas of Wandering Comets",
	},
	{
		"id": "alchemy_runes",
		"name": "Alchemy & Runes",
		"short": "Alchemy",
		"form": "grimoire",
		"color": Color("b86a1c"),
		"trim": Color("ffdf7a"),
		"sample": "Transmutation for Beginners",
	},
	{
		"id": "dragon_lore",
		"name": "Dragon Lore & Bestiaries",
		"short": "Bestiary",
		"form": "grimoire",
		"color": Color("9e2624"),
		"trim": Color("ffb266"),
		"sample": "Field Notes on Wyvern Scales",
	},
	{
		"id": "ghost_verse",
		"name": "Ghost Stories & Verse",
		"short": "Gothic",
		"form": "pocket",
		"color": Color("323648"),
		"trim": Color("c8d4f0"),
		"sample": "Sonnets for a Lantern Moth",
	},
	{
		"id": "feywild_botany",
		"name": "Feywild Botany",
		"short": "Botany",
		"form": "folio",
		"color": Color("2c8c78"),
		"trim": Color("a4ffe0"),
		"sample": "Pressed Petals of the Hollow",
	},
	{
		"id": "clockwork",
		"name": "Clockwork & Tinkering",
		"short": "Clockwork",
		"form": "pocket",
		"color": Color("7c4c28"),
		"trim": Color("f0c472"),
		"sample": "Brass Gears & Pocket Owls",
	},
	{
		"id": "sea_legends",
		"name": "Sea Legends & Maps",
		"short": "Sea Lore",
		"form": "scroll",
		"color": Color("7cc6c8"),
		"trim": Color("ffe082"),
		"sample": "Charts of the Sunken Bell",
	},
	{
		"id": "apocrypha",
		"name": "Forbidden Apocrypha",
		"short": "Apocrypha",
		"form": "grimoire",
		"color": Color("641c4a"),
		"trim": Color("ff6cb4"),
		"sample": "The Velvet Ledger of Whispers",
	},
]


static func get_genre(idx: int) -> Dictionary:
	if idx < 0 or idx >= GENRES.size():
		return GENRES[0]
	return GENRES[idx]


static func get_total_books() -> int:
	return GENRES.size() * BOOKS_PER_GENRE


static func color(idx: int) -> Color:
	return get_genre(idx)["color"] as Color


static func trim(idx: int) -> Color:
	return get_genre(idx)["trim"] as Color


static func display_name(idx: int) -> String:
	return str(get_genre(idx)["name"])


static func form_glb(form: String) -> String:
	match form:
		"scroll": return "res://assets/models/bookshop/book_scroll.glb"
		"folio": return "res://assets/models/bookshop/book_folio.glb"
		"pocket": return "res://assets/models/bookshop/book_pocket.glb"
	return "res://assets/models/bookshop/book_grimoire.glb"


static func draw_book_icon(canvas: CanvasItem, center: Vector2, sz: float, genre_idx: int) -> void:
	var g := get_genre(genre_idx)
	var col: Color = g["color"]
	var tr: Color = g["trim"]
	var form: String = str(g["form"])
	var h := sz * 0.44
	var w := sz * 0.34
	if form == "scroll":
		canvas.draw_rect(Rect2(center - Vector2(h * 0.85, w * 0.52), Vector2(h * 1.7, w * 1.04)), col)
		canvas.draw_rect(Rect2(center - Vector2(h * 0.96, w * 0.62), Vector2(h * 0.16, w * 1.24)), Color("6a3a22"))
		canvas.draw_rect(Rect2(center + Vector2(h * 0.80, -w * 0.62), Vector2(h * 0.16, w * 1.24)), Color("6a3a22"))
		canvas.draw_circle(center, w * 0.36, tr)
	else:
		var rect := Rect2(center - Vector2(w, h), Vector2(w * 2.0, h * 2.0))
		canvas.draw_rect(rect, col)
		canvas.draw_rect(Rect2(rect.position, Vector2(w * 0.34, h * 2.0)), col.darkened(0.28))
		canvas.draw_rect(Rect2(rect.position + Vector2(w * 0.34, h * 0.25), Vector2(w * 1.66, 2.2)), tr)
		canvas.draw_rect(Rect2(rect.position + Vector2(w * 0.34, h * 1.62), Vector2(w * 1.66, 2.2)), tr)
		canvas.draw_circle(center + Vector2(w * 0.16, 0.0), w * 0.28, tr)
