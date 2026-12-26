class_name GateIcon
extends Control
## Beside your depth: a small gate, with a dot when something about it changed. Tap it to see what it still needs.

signal pressed

const REACH := Vector2(52, 16)  # art pixels around it where a tap counts too: your depth, and under it

var _rules: MineRules
var _mine: Control
var _picture := TextureRect.new()
var _dot := TextureRect.new()
var _pixel := 1


## mine: the icon is only there while you see this.
func _init(rules: MineRules, mine: Control) -> void:
	_rules = rules
	_mine = mine
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for part: TextureRect in [_picture, _dot]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)


func fit(pixel: int) -> void:
	_pixel = pixel
	var picture := Art.picture("gate")
	_picture.texture = PixelTheme.enlarged(picture, pixel)
	_dot.texture = PixelTheme.enlarged(TabButton.dot_picture(), pixel)
	custom_minimum_size = picture.get_size() * pixel
	_dot.position = Vector2(picture.get_width() - 3, -2) * pixel


func _process(_delta: float) -> void:
	visible = _mine.visible and _rules.gate.is_known()
	_dot.visible = _rules.gate.has_news() or _rules.deep_gate.has_news()


func _has_point(point: Vector2) -> bool:
	return Rect2(-REACH.x * _pixel, -REACH.y * _pixel, size.x + (REACH.x + 6) * _pixel, size.y + 1.5 * REACH.y * _pixel).has_point(point)


func _gui_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
