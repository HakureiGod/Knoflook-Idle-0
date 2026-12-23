class_name AwayWindow
extends ColorRect
## The window when you come back: how long you were away, and what came in for each area.

const BEHIND := Color(0.0, 0.0, 0.0, 0.6)
const WIDTH := 176  # in art pixels
const AREA_COLOR := Color(0.949, 0.788, 0.298)


func _init(report: Dictionary, pixel: int) -> void:
	color = BEHIND
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var middle := CenterContainer.new()
	middle.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var panel := PanelContainer.new()
	panel.theme_type_variation = "WindowPanel"
	panel.custom_minimum_size.x = WIDTH * pixel
	middle.add_child(panel)
	var lines := VBoxContainer.new()
	panel.add_child(lines)
	_add_text(lines, "Welcome back").theme_type_variation = "TitleLabel"
	_add_text(lines, "You were away for %s" % NumberText.time(report.seconds))
	if report.seconds > report.counted + 60.0:
		_add_text(lines, "Workers stop after %s" % NumberText.time(report.counted))
	for area: Dictionary in report.areas:
		_add_text(lines, area.title).add_theme_color_override("font_color", AREA_COLOR)
		for item: String in area.items:
			var count: int = area.items[item]
			var line := ItemLine.new(item)
			line.fit(pixel)
			line.show_number(("+" if count >= 0 else "") + NumberText.short(count))
			lines.add_child(line)
	var button := Button.new()
	button.text = "Go on"
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(queue_free)
	lines.add_child(button)


func _add_text(lines: Control, text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lines.add_child(label)
	return label
