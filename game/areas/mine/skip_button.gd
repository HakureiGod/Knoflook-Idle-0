class_name SkipButton
extends Button
## In an empty room where a side cave still waits: leave the cave, and go on down.

const TOP := 26.0  # art pixels, as high as it can be: you flick lower down
const UNDER_FIGHT := 58.0  # when the button for the fight is there, too

var _rules: MineRules
var _pixel := 1


func _init(rules: MineRules) -> void:
	_rules = rules
	text = "Skip the cave"
	visible = false
	pressed.connect(func() -> void: rules.caves.skip(rules))


func fit(pixel: int) -> void:
	_pixel = pixel


func _process(_delta: float) -> void:
	visible = _rules.caves.holds_floor()
	var top := UNDER_FIGHT if _rules.gate.offers_fight() else TOP
	position = Vector2((get_parent_control().size.x - size.x) / 2.0, top * _pixel).round()
