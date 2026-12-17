extends CanvasLayer
## Color-vision accessibility filter (autoload "ColorVision").
##
## A full-screen pass drawn above every other layer (3D view + all UI). The player picks their
## color vision type and a strength in the pause menu; settings live in GameState and are saved.
## "Preview" additionally simulates the chosen type, so anyone can see what a colorblind player
## sees — with Strength at 0% that's the uncorrected view, at 100% it's the corrected one.
##
## Correction amounts (alpha/beta) were fitted by measuring how many candy / potion / fish color
## pairs become hard to tell apart (CIELAB ΔE < 10) for each simulated viewer. Simulation uses the
## Machado et al. (2009) dichromat matrices; the "-anomaly" (weak) types use 60% of that shift.

const LAYER := 128

## Order shown in the settings menu (◀ ▶ cycles through it).
const ORDER: Array[String] = [
	"off", "deuteranomaly", "deuteranopia", "protanomaly", "protanopia",
	"tritanomaly", "tritanopia", "achromatomaly", "achromatopsia",
]

const _PROTAN := [Vector3(0.152286, 1.052583, -0.204868), Vector3(0.114503, 0.786281, 0.099216), Vector3(-0.003882, -0.048116, 1.051998)]
const _DEUTAN := [Vector3(0.367322, 0.860646, -0.227968), Vector3(0.280085, 0.672501, 0.047413), Vector3(-0.011820, 0.042940, 0.968881)]
const _TRITAN := [Vector3(1.255528, -0.076749, -0.178779), Vector3(-0.078411, 0.930809, 0.147602), Vector3(0.004733, 0.691367, 0.303900)]
const _MONO := [Vector3(0.2126, 0.7152, 0.0722), Vector3(0.2126, 0.7152, 0.0722), Vector3(0.2126, 0.7152, 0.0722)]
const _PARTIAL_MONO := [Vector3(0.618, 0.320, 0.062), Vector3(0.163, 0.775, 0.062), Vector3(0.163, 0.320, 0.516)]

## axis: 1 = red-green, 2 = blue-yellow, 3 = monochromacy (see color_vision.gdshader)
const TYPES := {
	"off": {"name": "Off", "desc": "Standard colors.", "axis": 0, "alpha": 0.0, "beta": 0.0, "sim": [], "severity": 0.0},
	"protanomaly": {"name": "Protanomaly", "desc": "Red-weak: reds look dull and dark.", "axis": 1, "alpha": -0.50, "beta": -0.70, "sim": _PROTAN, "severity": 0.6},
	"protanopia": {"name": "Protanopia", "desc": "Red-blind: no red cones; reds and greens blur together.", "axis": 1, "alpha": -0.40, "beta": -0.30, "sim": _PROTAN, "severity": 1.0},
	"deuteranomaly": {"name": "Deuteranomaly", "desc": "Green-weak: the most common type; reds and greens look alike.", "axis": 1, "alpha": -0.50, "beta": -0.10, "sim": _DEUTAN, "severity": 0.6},
	"deuteranopia": {"name": "Deuteranopia", "desc": "Green-blind: no green cones; reds, greens and browns blur together.", "axis": 1, "alpha": -0.70, "beta": -1.00, "sim": _DEUTAN, "severity": 1.0},
	"tritanomaly": {"name": "Tritanomaly", "desc": "Blue-weak: blues look greener, yellows look paler.", "axis": 2, "alpha": -0.30, "beta": -0.50, "sim": _TRITAN, "severity": 0.6},
	"tritanopia": {"name": "Tritanopia", "desc": "Blue-blind: no blue cones; blue/green and yellow/pink blur together.", "axis": 2, "alpha": 0.30, "beta": 0.20, "sim": _TRITAN, "severity": 1.0},
	"achromatomaly": {"name": "Achromatomaly", "desc": "Partial color blindness: colors look faded and washed out.", "axis": 3, "alpha": 0.00, "beta": -0.80, "sim": _PARTIAL_MONO, "severity": 1.0},
	"achromatopsia": {"name": "Achromatopsia", "desc": "Total color blindness: sees in shades of gray. Hues become brightness differences.", "axis": 3, "alpha": -2.75, "beta": -0.40, "sim": _MONO, "severity": 1.0},
}

var preview := false # session-only: never saved, so a player can't get stuck in the simulated view
var _rect: ColorRect
var _mat: ShaderMaterial


func _ready() -> void:
	layer = LAYER
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.name = "ColorVisionFilter"
	_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://assets/shaders/color_vision.gdshader")
	_rect.material = _mat
	add_child(_rect)
	GameState.settings_changed.connect(apply)
	apply()


func type_info(id: String) -> Dictionary:
	return TYPES.get(id, TYPES["off"])


func cycle(id: String, step: int) -> String:
	var i := ORDER.find(id)
	if i < 0:
		i = 0
	return ORDER[posmod(i + step, ORDER.size())]


func set_preview(on: bool) -> void:
	preview = on
	apply()


func apply() -> void:
	var id: String = GameState.colorblind_mode
	var t := type_info(id)
	var strength := clampf(GameState.colorblind_strength, 0.0, 2.0)
	var correcting := int(t["axis"]) > 0 and strength > 0.0
	var simulating := preview and int(t["axis"]) > 0
	visible = correcting or simulating
	if not visible:
		return
	_mat.set_shader_parameter("axis", int(t["axis"]) if correcting else 0)
	_mat.set_shader_parameter("alpha_amt", float(t["alpha"]))
	_mat.set_shader_parameter("beta_amt", float(t["beta"]))
	_mat.set_shader_parameter("strength", strength)
	_mat.set_shader_parameter("simulate", simulating)
	if simulating:
		var sim: Array = t["sim"]
		var sev := float(t["severity"])
		var rows := [Vector3.RIGHT, Vector3.UP, Vector3.BACK]
		for r in 3:
			rows[r] = (rows[r] as Vector3).lerp(sim[r], sev)
		_mat.set_shader_parameter("sim_r", rows[0])
		_mat.set_shader_parameter("sim_g", rows[1])
		_mat.set_shader_parameter("sim_b", rows[2])
