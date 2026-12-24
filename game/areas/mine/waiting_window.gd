class_name WaitingWindow
extends GameWindow
## The events that came up while you dug by yourself. Choose one, and it starts in the room you are in.


func _init(rules: MineRules, pixel_size: int) -> void:
	super("Waiting for you", pixel_size, "Later")
	var content: Dictionary = AreaList.content("mine").events
	add_text("Tap one to start it here.")
	for number: int in rules.events.waiting.size():
		var kind: String = rules.events.waiting[number]
		var button := Button.new()
		button.text = "%s\n%s" % [content.names[kind], content.hints[kind]]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD
		for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
			button.add_theme_color_override(state, MineEventShow.COLORS[kind])
		button.pressed.connect(func() -> void:
			rules.events.start_waiting(number)
			close())
		lines.add_child(button)
