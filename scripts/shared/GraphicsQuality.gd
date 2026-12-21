class_name GraphicsQuality
extends RefCounted

## The "Graphics" setting: High (as authored), Medium, Low.
##
## Applied to the whole window and to whatever room is loaded. Rooms keep building themselves
## exactly as before; this just trims the expensive parts afterwards (and remembers what it
## trimmed, so going back up to High restores it):
##   - 3D render scale (FSR upscaling below 100%)
##   - shadow map sizes, and on Low the shadows from lamps (omni/spot) — the sun keeps its own
##   - screen-space effects in the room's Environment (SSAO, SSIL, SSR, SDFGI, volumetric fog)
##   - mesh detail distance (LOD)
##
## Call GraphicsQuality.apply(room) after a room loads, and again when the setting changes.

const LEVELS := ["low", "medium", "high"]
const NAMES := {"low": "Low", "medium": "Medium", "high": "High"}
const HINTS := {
	"low": "For older laptops: lower resolution, no lamp shadows or screen effects.",
	"medium": "A little softer, much lighter on the graphics card.",
	"high": "Everything as made.",
}

const SCALE := {"low": 0.67, "medium": 0.85, "high": 1.0}
const SHADOW_ATLAS := {"low": 1024, "medium": 2048, "high": 4096}
const SUN_SHADOW := {"low": 1024, "medium": 2048, "high": 4096}
const LOD := {"low": 4.0, "medium": 2.0, "high": 1.0}


static func cycle(level: String, step: int) -> String:
	var i := LEVELS.find(level)
	if i < 0:
		i = 2
	return LEVELS[wrapi(i + step, 0, LEVELS.size())]


static func apply(root: Node, level := "") -> void:
	if level == "":
		level = GameState.graphics_quality
	if not SCALE.has(level):
		level = "high"
	if root == null or not root.is_inside_tree():
		return
	var vp := root.get_tree().root
	vp.scaling_3d_scale = SCALE[level]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR if level == "high" else Viewport.SCALING_3D_MODE_FSR
	vp.fsr_sharpness = 0.35
	vp.positional_shadow_atlas_size = SHADOW_ATLAS[level]
	vp.mesh_lod_threshold = LOD[level]
	RenderingServer.directional_shadow_atlas_set_size(SUN_SHADOW[level], true)
	RenderingServer.environment_set_ssao_quality(
		RenderingServer.ENV_SSAO_QUALITY_MEDIUM if level == "high" else RenderingServer.ENV_SSAO_QUALITY_VERY_LOW,
		level == "high", 0.5, 2, 50.0, 300.0)
	RenderingServer.positional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_LOW if level == "high" else RenderingServer.SHADOW_QUALITY_HARD)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		RenderingServer.SHADOW_QUALITY_SOFT_LOW if level == "high" else RenderingServer.SHADOW_QUALITY_HARD)

	for n in root.find_children("*", "Light3D", true, false):
		var l := n as Light3D
		if l is DirectionalLight3D:
			continue
		if not l.has_meta("gq_shadow"):
			l.set_meta("gq_shadow", l.shadow_enabled)
		l.shadow_enabled = bool(l.get_meta("gq_shadow")) and level != "low"
	for n in root.find_children("*", "WorldEnvironment", true, false):
		_environment((n as WorldEnvironment).environment, level)
	for n in root.find_children("*", "Camera3D", true, false):
		_environment((n as Camera3D).environment, level)


static func _environment(env: Environment, level: String) -> void:
	if env == null:
		return
	if not env.has_meta("gq_orig"):
		env.set_meta("gq_orig", {
			"ssao": env.ssao_enabled, "ssil": env.ssil_enabled, "ssr": env.ssr_enabled,
			"sdfgi": env.sdfgi_enabled, "vfog": env.volumetric_fog_enabled,
			"ssr_steps": env.ssr_max_steps,
		})
	var o: Dictionary = env.get_meta("gq_orig")
	var low := level == "low"
	env.ssao_enabled = o["ssao"] and not low
	env.ssil_enabled = o["ssil"] and level == "high"
	env.ssr_enabled = o["ssr"] and not low
	env.ssr_max_steps = int(o["ssr_steps"]) if level == "high" else mini(int(o["ssr_steps"]), 32)
	env.sdfgi_enabled = o["sdfgi"] and level == "high"
	env.volumetric_fog_enabled = o["vfog"] and not low
