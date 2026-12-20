extends RefCounted

const VINYL_TRACKS: Array[Dictionary] = [
	{
		"id": "vinyl_punk_sk8r",
		"title": "Pink Plaid Riot",
		"genre": "2000s Pop-Punk",
		"color": Color(1.0, 0.14, 0.56),
		"cover": "res://assets/textures/vinyls/vinyl_punk_sk8r.png",
	},
	{
		"id": "vinyl_metal_crypt",
		"title": "Velvet Crypt",
		"genre": "Gothic Heavy Metal",
		"color": Color(0.76, 0.08, 0.22),
		"cover": "res://assets/textures/vinyls/vinyl_metal_crypt.png",
	},
	{
		"id": "vinyl_emo_anthem",
		"title": "Black Eyeliner",
		"genre": "Emo / Post-Hardcore",
		"color": Color(0.62, 0.16, 0.92),
		"cover": "res://assets/textures/vinyls/vinyl_emo_anthem.png",
	},
	{
		"id": "vinyl_kawaii_pop",
		"title": "Strawberry Ribbon",
		"genre": "Cutesy Kawaii Pop",
		"color": Color(1.0, 0.54, 0.82),
		"cover": "res://assets/textures/vinyls/vinyl_kawaii_pop.png",
	},
	{
		"id": "vinyl_dreamy_girl",
		"title": "Plushie Daydream",
		"genre": "Cute Bedroom Pop",
		"color": Color(0.74, 0.62, 1.0),
		"cover": "res://assets/textures/vinyls/vinyl_dreamy_girl.png",
	},
]

const DOWNLOADS := [
	{"id":"mix_lace", "title":"Lacewing", "genre":"Darkwave", "note":"Raven sent this at 2 am. Got to the bass line and had to get up and dance."},
	{"id":"mix_bus", "title":"Last Bus Home", "genre":"Garage punk", "note":"Mika drums the whole thing on my dashboard. She gets every fill."},
	{"id":"mix_moth", "title":"Porch Light", "genre":"Dream pop", "note":"I put this on when Dad's almost home. You can hear the tires on the gravel between notes."},
	{"id":"mix_cherry", "title":"Cherry Static", "genre":"Bubblegum synth", "note":"Yes, the pink one is mine. Yes, I know the dance."}
]
const SLEEVE_NOTES := [
	"The first record I bought with my own money. Still has the price sticker.",
	"Headphones on. Lights out. The low end rattles the kitchen cupboards.",
	"Chloe did my eyeliner to this. Only one side came out sharp so we took pictures in profile.",
	"I filed this under metal for six months. Nobody was fooled.",
	"Best played flat on the rug with a cat on your ribs."
]
