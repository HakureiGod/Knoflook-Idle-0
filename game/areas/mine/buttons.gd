class_name MineButtons
extends HBoxContainer
## The buttons over the bottom of the mine: your bag, your charges, and your pickaxe. Each shows up once you need it.

signal bag_pressed
signal pickaxe_pressed

const EDGE := 4  # art pixels to the sides of the screen
const GLOW := Color(1.0, 0.8, 0.3)
const GLOWS_EVERY := 1.0  # seconds
const POPS_FOR := 0.45

## In a fight they are away.
var are_off := false

var _rules: MineRules
## Your chest, without the frame around it.
var _bag := TabButton.new("Bag", "tab_inventory", Rect2i(5, 5, 26, 23))
var _pickaxe := TabButton.new("Pickaxe", "prof_mining")
var _crystals: MineCrystals
var _time := 0.0
var _pixel := 0


func _init(rules: MineRules) -> void:
	_rules = rules
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crystals = MineCrystals.new(rules.charges)
	_crystals.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for part: Control in [_bag, _crystals, _pickaxe]:
		add_child(part)
	for button: TabButton in [_bag, _pickaxe]:
		button.size_flags_horizontal = Control.SIZE_FILL
		button.visible = false
	_rules.pickaxe.changed.connect(_show_pickaxe)
	_show_pickaxe()
	_bag.pressed.connect(bag_pressed.emit)
	_pickaxe.pressed.connect(pickaxe_pressed.emit)


## The button shows the pickaxe you really have.
func _show_pickaxe() -> void:
	var worn := MinePickaxe.SLOTS.map(_rules.pickaxe.worn)
	_pickaxe.set_picture(MinePickaxePicture.make(worn[0], worn[1], worn[2], _rules.pickaxe.metal(), _rules.pickaxe.wood()))
	_pickaxe.outline_picture()
	if _pixel > 0:
		_pickaxe.fit(_pixel)


func fit(pixel: int) -> void:
	_pixel = pixel
	for button: TabButton in [_bag, _pickaxe]:
		button.fit(pixel)
	_crystals.fit(pixel)
	set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, EDGE * pixel)
	grow_vertical = Control.GROW_DIRECTION_BEGIN


func _process(delta: float) -> void:
	_time = fmod(_time + delta, GLOWS_EVERY)
	_show(_bag, not are_off and (_rules.bag.was_used() or not _rules.book.is_empty()))
	_bag.show_dot(_rules.bag.has_new() or _rules.book.has_new())
	_show(_pickaxe, not are_off and (_pickaxe.visible or _rules.bag.amount(Bag.GOLD) > 0 or _rules.pickaxe.sharpened > 0 or _can_improve()))
	var glow := 0.5 - 0.5 * cos(_time / GLOWS_EVERY * TAU)
	_pickaxe.modulate = Color.WHITE.lerp(GLOW, glow) if _can_improve() else Color.WHITE


## If you can pay for something better.
func _can_improve() -> bool:
	var pickaxe := _rules.pickaxe
	return (_rules.arm.can_improve() or (pickaxe.can_sharpen() and _rules.bag.amount(Bag.GOLD) >= pickaxe.sharpen_cost())
		or pickaxe.all_parts().any(func(part: String) -> bool: return MineBench.can_make(_rules, part)))


## The first time, it pops up with a small bounce.
func _show(button: TabButton, needed: bool) -> void:
	if button.visible == needed:
		return
	button.visible = needed
	if needed and _rules.broken > 0:
		button.pivot_offset = button.size / 2.0
		button.scale = Vector2.ZERO
		create_tween().tween_property(button, "scale", Vector2.ONE, POPS_FOR).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
