class_name ChooseWindow
extends GameWindow
## Three Workers you freed. Tap one to look at them, and then take them along.

signal chosen(number: int)

var _take := Button.new()
var _buttons: Array[Button] = []
var _number := -1


func _init(workers: Array[Worker], pixel_size: int) -> void:
	super("Who joins you?", pixel_size, "Look again")
	for number: int in workers.size():
		var worker := workers[number]
		var button := Button.new()
		button.icon = PixelTheme.enlarged(Outline.around(WorkerPicture.make(worker.color, worker.face, "stand"), Color.BLACK), pixel)
		button.text = "%s\n%s\n%s" % [worker.name, worker.trait_data().name, worker.trait_data().text]
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.autowrap_mode = TextServer.AUTOWRAP_WORD
		button.add_theme_constant_override("h_separation", 6 * pixel)
		button.pressed.connect(_look_at.bind(number, worker.name))
		_buttons.append(button)
		lines.add_child(button)
	add_text("The other two go home.\nHire them later.")
	_take.visible = false
	_take.pressed.connect(func() -> void:
		chosen.emit(_number)
		close())
	lines.add_child(_take)


func _look_at(number: int, name_of: String) -> void:
	_number = number
	_take.text = "Take %s along" % name_of
	_take.visible = true
	for index: int in _buttons.size():
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			_buttons[index].add_theme_color_override(state, HEAD_COLOR if index == number else PixelTheme.TEXT_COLOR)
