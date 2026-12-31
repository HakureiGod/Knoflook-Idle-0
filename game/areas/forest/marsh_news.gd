class_name ForestMarshNews
extends Node
## What you hear, feel and read at the bridge and in the Willow marsh. A node of the view, so it stops listening when the
## view goes.

const GOOD := Color("ffd23f")
const STEPS_EACH := 0.32  # seconds between two splashes
const HAMMERS_EACH := 0.45

var _view: ForestView
var _rules: ForestRules
var _you: ForestYou
var _world: ForestWorld
var _effects: ForestEffects
var _steps_in := 0.0
var _hammers_in := 0.0
var _was_wet := false
var _was_there := false


func _init(view: ForestView, rules: ForestRules, you: ForestYou, world: ForestWorld, effects: ForestEffects) -> void:
	_view = view
	_rules = rules
	_you = you
	_world = world
	_effects = effects
	_was_there = _is_there()
	rules.bridge.finished.connect(_on_finished)
	world.bridge.laid.connect(_on_laid)


func _is_there() -> bool:
	return _you.at.x >= float(AreaList.content("forest").marsh.from)


func _process(delta: float) -> void:
	if not _view.is_visible_in_tree() or _view.is_covered:
		return
	_wade(delta)
	_hammer(delta)
	if _is_there() != _was_there:
		_was_there = not _was_there
		if _was_there:
			_view.noted.emit(AreaList.content("forest").marsh.name)


## Every step in the water splashes.
func _wade(delta: float) -> void:
	_steps_in -= delta
	var is_wet: bool = _rules.is_wading(_you.at)
	if is_wet and (not _was_wet or (_you.is_walking() and _steps_in <= 0.0)):
		_steps_in = STEPS_EACH
		_effects.splash(_you.at, 4 if _was_wet else 9)
		Sounds.play("splash", 0.25 if _was_wet else 0.5)
	_was_wet = is_wet


func _hammer(delta: float) -> void:
	_hammers_in -= delta
	if _hammers_in > 0.0 or not _rules.bridge.is_building():
		return
	_hammers_in = HAMMERS_EACH
	var area := ForestBridge.area()
	_effects.chips(Vector2(lerpf(area.position.x, area.end.x, _rules.bridge.share()), area.get_center().y + randf_range(-0.8, 0.8)), 1, 4)
	Sounds.play("chop", 0.5)


func _on_laid(at: Vector2) -> void:
	if _view.is_visible_in_tree():
		_effects.chips(at, 1, 6)
		Sounds.play("make", 0.4)
		Input.vibrate_handheld(20)


func _on_finished() -> void:
	if not _view.is_visible_in_tree():
		return
	Sounds.play("bonus")
	Input.vibrate_handheld(150)
	_effects.say(ForestBridge.place(), 30.0, "The bridge is whole!", GOOD)
