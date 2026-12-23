class_name MineButtons
extends HBoxContainer
## The buttons over the bottom of the mine: your bag, and a sharper pickaxe. Each shows up once you need it.

signal bag_pressed
signal sharpen_pressed

const EDGE := 4  # art pixels to the sides of the screen
const TOO_EXPENSIVE := Color(0.6, 0.6, 0.65)
const GLOW := Color(1.0, 0.8, 0.3)
const GLOWS_EVERY := 1.0  # seconds
const POPS_FOR := 0.45

var _rules: MineRules
## Your chest, without the frame around it.
var _bag := TabButton.new("Bag", "tab_inventory", Rect2i(5, 5, 26, 23))
var _sharpen := TabButton.new("", "prof_mining")
var _time := 0.0


func _init(rules: MineRules) -> void:
	_rules = rules
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var space := Control.new()
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	space.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [_bag, space, _sharpen]:
		add_child(part)
	for button: TabButton in [_bag, _sharpen]:
		button.size_flags_horizontal = Control.SIZE_FILL
		button.visible = false
	_sharpen.outline_picture()
	_bag.pressed.connect(bag_pressed.emit)
	_sharpen.pressed.connect(sharpen_pressed.emit)


func fit(pixel: int) -> void:
	for button: TabButton in [_bag, _sharpen]:
		button.fit(pixel)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, EDGE * pixel)
	grow_vertical = Control.GROW_DIRECTION_BEGIN


func _process(delta: float) -> void:
	_time = fmod(_time + delta, GLOWS_EVERY)
	var gold := _rules.bag.amount(Bag.GOLD)
	_show(_bag, _rules.bag.was_used())
	_bag.show_dot(_rules.bag.has_new())
	_show(_sharpen, gold > 0 or _rules.sharpened > 0)
	_sharpen.text = "%s gold" % NumberText.short(_rules.sharpen_cost())
	var glow := 0.5 - 0.5 * cos(_time / GLOWS_EVERY * TAU)
	_sharpen.modulate = Color.WHITE.lerp(GLOW, glow) if gold >= _rules.sharpen_cost() else TOO_EXPENSIVE


## The first time, it pops up with a small bounce.
func _show(button: TabButton, needed: bool) -> void:
	if button.visible == needed:
		return
	button.visible = needed
	if needed and _rules.broken > 0:
		button.pivot_offset = button.size / 2.0
		button.scale = Vector2.ZERO
		create_tween().tween_property(button, "scale", Vector2.ONE, POPS_FOR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
