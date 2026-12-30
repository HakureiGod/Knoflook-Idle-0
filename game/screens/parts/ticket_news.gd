class_name TicketNews
extends PanelContainer
## Drops in at the top when you get a Worker ticket. It waits while a window is open.

const STAYS := 4.0
const FALLS_FOR := 0.25
const STEPS := 6.0

var _waiting := 0
var _left := 0.0
var _picture := TextureRect.new()
var _title := Label.new()
var _where := Label.new()


func _init() -> void:
	theme_type_variation = "WindowPanel"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	var row := HBoxContainer.new()
	add_child(row)
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(_picture)
	var words := VBoxContainer.new()
	words.theme_type_variation = "TightBox"
	row.add_child(words)
	_title.add_theme_color_override("font_color", GameWindow.HEAD_COLOR)
	words.add_child(_title)
	_where.text = "Open it in your Barracks"
	words.add_child(_where)
	for part: Control in [row, words, _picture, _title, _where]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE


func fit(pixel: int) -> void:
	_picture.texture = PixelTheme.enlarged(Art.picture("worker_ticket"), pixel)


func tell() -> void:
	_waiting += 1


## top: where it hangs, in real pixels.
func pass_time(delta: float, is_covered: bool, top: float) -> void:
	if is_covered:
		visible = false
		return
	if _waiting > 0 and _left <= 0.0:
		_title.text = "A Worker ticket!" if _waiting == 1 else "%d Worker tickets!" % _waiting
		_waiting = 0
		_left = STAYS
		Sounds.play("bonus")
		Input.vibrate_handheld(80)
	_left -= delta
	visible = _left > 0.0
	if visible:
		reset_size()
		var falls := maxf(0.0, 1.0 - (STAYS - _left) / FALLS_FOR)
		position = Vector2(roundf((get_parent_area_size().x - size.x) / 2.0), top - roundf(falls * STEPS) / STEPS * (top + size.y))
