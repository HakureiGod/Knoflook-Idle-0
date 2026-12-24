class_name VaultWindow
extends GameWindow
## The vault behind the mystery door: take the gold, or dig for more and risk getting nothing.

const RED := Color(0.95, 0.5, 0.42)

var _rules: MineRules
var _picture: VaultPicture
var _text_line: Label
var _small_line: Label
var _take := Button.new()
var _dig := Button.new()
var _digs_for := 0.0


func _init(rules: MineRules, pixel_size: int) -> void:
	super("A hidden vault", pixel_size, "Step out")
	_rules = rules
	_picture = VaultPicture.new(rules.pickaxe, pixel)
	lines.add_child(_picture)
	_text_line = add_text("Take it, or dig for more?")
	_text_line.add_theme_color_override("font_color", HEAD_COLOR)
	_take.text = "Take %s gold\nAlways safe" % NumberText.short(rules.door.safe_gold(rules.book))
	_dig.text = "Dig for more\n1 in %d: %s gold + gem" % [rules.door.one_in(), NumberText.short(rules.door.risky_gold(rules.book))]
	for button: Button in [_take, _dig]:
		lines.add_child(button)
	_small_line = add_text("Else it caves in, and you get nothing.")
	_small_line.custom_minimum_size.y = 22 * pixel
	_take.pressed.connect(_on_take)
	_dig.pressed.connect(_on_dig)


## The back button works at any moment. Once you are digging, you get what you find.
func close() -> void:
	if _digs_for > 0.0:
		_finish()
	super()


func _process(delta: float) -> void:
	if _digs_for > 0.0:
		_digs_for -= delta
		if _digs_for <= 0.0:
			_finish()


func _on_take() -> void:
	var result := _rules.door.choose(false, _rules)
	_picture.take()
	Sounds.play("coins")
	_show("+%s gold" % NumberText.short(result.gold), HEAD_COLOR, "You leave with the gold.")


func _on_dig() -> void:
	_digs_for = VaultPicture.DIG_FOR
	_picture.dig()
	_hide_choices()
	close_button.disabled = true
	close_button.modulate.a = 0.0
	_text_line.text = "Digging..."
	_small_line.text = ""


func _finish() -> void:
	_digs_for = 0.0
	var result := _rules.door.choose(true, _rules)
	_picture.show_result(result.won, result.gem)
	if result.won:
		Sounds.play("bonus")
		Sounds.play("coins")
		_show("+%s gold and a gem!" % NumberText.short(result.gold), HEAD_COLOR, "You found the rest of the treasure.")
	else:
		Sounds.play("event_cave_in")
		Input.vibrate_handheld(250)
		_show("It caved in!", RED, "Nothing this time. You keep all you had.")


func _show(text: String, color: Color, small: String) -> void:
	_hide_choices()
	close_button.disabled = false
	close_button.modulate.a = 1.0
	close_button.text = "Go on"
	_text_line.text = text
	_text_line.add_theme_color_override("font_color", color)
	_small_line.text = small


## The window keeps its size, so the picture stays in its place.
func _hide_choices() -> void:
	lines.custom_minimum_size.y = maxf(lines.custom_minimum_size.y, lines.size.y)
	_take.visible = false
	_dig.visible = false
