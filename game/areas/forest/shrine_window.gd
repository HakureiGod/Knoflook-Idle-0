class_name ShrineWindow
extends GameWindow
## The shrine: what it needs to be whole again, and after that a blessing for today.

const GOOD_COLOR := Color("5ff2c8")
const SOFT_COLOR := Color(0.584, 0.624, 0.741)

var _rules: ForestRules
var _shrine: ForestShrine


func _init(rules: ForestRules, pixel_size: int) -> void:
	super("Shrine", pixel_size, "Close")
	_rules = rules
	_shrine = rules.shrine
	_refresh()


func _refresh() -> void:
	StationWindow.clear(lines)
	var picture := TextureRect.new()
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.texture = PixelTheme.enlarged(Art.picture("shrine_2" if _shrine.is_whole else "shrine_broken"), 2 * pixel)
	lines.add_child(picture)
	if not _shrine.is_whole:
		_ask_repair()
	elif _shrine.blessing == "":
		add_text("Choose one blessing. It helps until the next morning.")
		for id: String in ForestShrine.blessings():
			_add_blessing(id)
	else:
		var data: Dictionary = ForestShrine.blessings()[_shrine.blessing]
		add_head(data.name)
		add_text(data.text).add_theme_color_override("font_color", GOOD_COLOR)
		add_text("Until the morning, in %s. Then you can choose again." % NumberText.clock(_shrine.seconds_left())).add_theme_color_override("font_color", SOFT_COLOR)


func _ask_repair() -> void:
	add_text("It is very old, and it fell down. Repair it, and it gives you a blessing every day.")
	var cost := HFlowContainer.new()
	cost.alignment = FlowContainer.ALIGNMENT_CENTER
	lines.add_child(cost)
	StationWindow.show_needs(cost, _shrine.cost(), _rules.bag, pixel)
	var button := Button.new()
	button.text = "Repair it"
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void:
		if _shrine.repair():
			Sounds.play("make")
			Sounds.play("bless")
			Input.vibrate_handheld(150)
			_refresh.call_deferred())
	StationWindow.switch(button, _shrine.can_repair())
	lines.add_child(button)


func _add_blessing(id: String) -> void:
	var data: Dictionary = ForestShrine.blessings()[id]
	var button := Button.new()
	button.text = "%s\n%s" % [data.name, data.text]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD
	button.pressed.connect(func() -> void:
		if _shrine.choose(id):
			Sounds.play("bless")
			Input.vibrate_handheld(80)
			_refresh.call_deferred())
	lines.add_child(button)
