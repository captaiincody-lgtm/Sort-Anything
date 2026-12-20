class_name StoryHotspot
extends StaticBody3D

## A self-contained [E] interaction for story objects, so each room only has to place one.
## It runs its own aim check against the room's FirstPersonController and draws its own prompt,
## which keeps the story layer out of every room's input code.
##
##   var h := StoryHotspot.make(Vector3(0.5, 0.6, 0.2), prompt_fn, use_fn)
##   h.position = ...; add_child(h)
##
## prompt_fn() -> Array: [] while the hotspot is inactive, else [title, action line].
## use_fn() is called when Alice presses [E] (or clicks) while aiming at it.

const Ribbon := preload("res://scripts/ui/RibbonHUD.gd")
const REACH := 3.2

static var _prompt_layer: CanvasLayer
static var _prompt_owner: StoryHotspot
static var _prompt_title: Label
static var _prompt_sub: Label

var prompt_fn := Callable()
var use_fn := Callable()
var reach := REACH
var accent := Color("ffcf7a")
var _player: FirstPersonController
var _cooldown := 0.0


static func make(size: Vector3, prompt: Callable, use: Callable, center := Vector3.ZERO) -> StoryHotspot:
	var h := StoryHotspot.new()
	h.prompt_fn = prompt
	h.use_fn = use
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	cs.shape = box
	cs.position = center
	h.add_child(cs)
	return h


func _ready() -> void:
	collision_layer = 1 | 4
	collision_mask = 0
	set_meta("story_hotspot", true)


func _exit_tree() -> void:
	if _prompt_owner == self:
		_hide_prompt()


func _find_player() -> FirstPersonController:
	if _player and is_instance_valid(_player):
		return _player
	var root := get_tree().current_scene if get_tree().current_scene else get_tree().root
	for n in root.find_children("*", "CharacterBody3D", true, false):
		if n is FirstPersonController:
			_player = n
			return _player
	return null


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	var p := _find_player()
	var aimed := false
	var info: Array = []
	if p and not p.input_locked and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not MemoryViewer.is_open() and prompt_fn.is_valid():
		var hit := p.get_aim_ray(reach)
		if not hit.is_empty() and hit.get("collider") == self:
			info = prompt_fn.call()
			aimed = not info.is_empty()
	if not aimed:
		if _prompt_owner == self:
			_hide_prompt()
		return
	_show_prompt(str(info[0]), str(info[1]) if info.size() > 1 else "")
	if _cooldown <= 0.0 and (Input.is_action_just_pressed("interact") or Input.is_action_just_pressed("primary_action")):
		_cooldown = 0.6
		_hide_prompt()
		if use_fn.is_valid():
			use_fn.call()


func _show_prompt(title: String, sub: String) -> void:
	if _prompt_layer == null or not is_instance_valid(_prompt_layer):
		_prompt_layer = CanvasLayer.new()
		_prompt_layer.layer = 12
		var anchor := CenterContainer.new()
		anchor.anchor_left = 0.0
		anchor.anchor_right = 1.0
		anchor.anchor_top = 0.6
		anchor.anchor_bottom = 0.6
		anchor.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_prompt_layer.add_child(anchor)
		var panel := PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_theme_stylebox_override("panel", Ribbon.panel_style(accent, 18, 8))
		anchor.add_child(panel)
		var col := VBoxContainer.new()
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_theme_constant_override("separation", 2)
		panel.add_child(col)
		_prompt_title = Ribbon.label(col, 17, Color("fff1d8"), true)
		_prompt_sub = Ribbon.label(col, 13, accent)
		get_tree().root.add_child(_prompt_layer)
	_prompt_owner = self
	_prompt_layer.visible = true
	_prompt_title.text = title
	_prompt_sub.text = sub
	_prompt_sub.visible = sub != ""


static func _hide_prompt() -> void:
	_prompt_owner = null
	if _prompt_layer and is_instance_valid(_prompt_layer):
		_prompt_layer.visible = false
