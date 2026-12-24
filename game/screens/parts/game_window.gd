class_name GameWindow
extends ColorRect
## A window in the middle of the screen, with the rest darkened. There is never more than one.

signal closed

const BEHIND := Color(0.0, 0.0, 0.0, 0.6)
const WIDTH := 176  # in art pixels
const HEAD_COLOR := Color(0.949, 0.788, 0.298)

var pixel := 1

## Put the window's content in here.
var lines := VBoxContainer.new()
var close_button := Button.new()


func _init(title: String, pixel_size: int, button_text: String) -> void:
	pixel = pixel_size
	color = BEHIND
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var panel := PanelContainer.new()
	panel.theme_type_variation = "WindowPanel"
	panel.custom_minimum_size.x = WIDTH * pixel
	middle.add_child(panel)
	var all := VBoxContainer.new()
	panel.add_child(all)
	all.add_child(_text(title))
	all.get_child(0).theme_type_variation = "TitleLabel"
	all.add_child(lines)
	close_button.text = button_text
	close_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	close_button.pressed.connect(close)
	all.add_child(close_button)


func close() -> void:
	closed.emit()
	queue_free()


func add_text(text: String) -> Label:
	var label := _text(text)
	lines.add_child(label)
	return label


func add_head(text: String) -> void:
	add_text(text).add_theme_color_override("font_color", HEAD_COLOR)


func add_item(item: String, number: String) -> ItemLine:
	var line := ItemLine.new(item)
	line.fit(pixel)
	line.show_number(number)
	lines.add_child(line)
	return line


func _text(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	return label
