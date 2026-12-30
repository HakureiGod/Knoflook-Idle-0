class_name ChestWindow
extends GameWindow
## You beat the boss: a big chest to open with a reel, and then all that was in it, one thing after the other.

const NEXT_AFTER := 0.4  # seconds between two things
const ITEMS_IN_ROW := 3
## You may still be tapping when it opens, so the button waits a moment.
const WAITS := 0.8

var _rules: MineRules
var _gate: MineGate
var _picture: ChestPicture
var _open := Button.new()
var _chances := HFlowContainer.new()
var _show: ChestShow
var _found: Dictionary = {}
var _open_for := 0.0
var _is_open := false
## What still has to show up.
var _hidden: Array[Control] = []
var _next_in := 0.0


func _init(rules: MineRules, gate: MineGate, pixel_size: int, name: String) -> void:
	super("You won!", pixel_size, "Go on")
	_rules = rules
	_gate = gate
	add_head(name)
	_picture = ChestPicture.new(pixel)
	lines.add_child(_picture)
	_open.text = "Open the chest"
	_open.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_open.pressed.connect(_on_open)
	lines.add_child(_open)
	_add_chances()
	for button: Button in [_open, close_button]:
		_show_ready(button, false)
	close_button.visible = false


## The back button opens it, too.
func close() -> void:
	if is_instance_valid(_show) and not _show.is_queued_for_deletion():
		_show.close()
	elif not _is_open:
		_on_open()
	else:
		super()


## Always beside the button, so you know what you can get.
func _add_chances() -> void:
	_chances.alignment = FlowContainer.ALIGNMENT_CENTER
	_chances.add_theme_constant_override("h_separation", 6 * pixel)
	_chances.add_theme_constant_override("v_separation", 0)
	for prize: Dictionary in _gate.prizes():
		var label := Label.new()
		label.text = "%s %d%%" % [MineChestPrizes.text(prize), int(prize.chance)]
		label.add_theme_color_override("font_color", PrizeShow.rarity_color(prize.rank))
		_chances.add_child(label)
	lines.add_child(_chances)


func _process(delta: float) -> void:
	_open_for += delta
	if not _is_open:
		_show_ready(_open, _open_for >= WAITS and not is_instance_valid(_show))
		return
	_next_in -= delta
	if _next_in > 0.0:
		return
	_next_in = NEXT_AFTER
	if _hidden.is_empty():
		_show_ready(close_button, true)
	else:
		_hidden.pop_front().modulate.a = 1.0
		Sounds.play("pick")


func _on_open() -> void:
	if is_instance_valid(_show):
		return
	_show = ChestShow.new(_gate.prize(), _gate.prizes(), pixel)
	# Only now it is yours, because your gold at the top would give it away.
	_show.landed.connect(func() -> void:
		_found = _gate.open_chest()
		_show.rest.assign(_found.items.keys()))
	_show.closed.connect(func() -> void:
		if _found.is_empty():
			_found = _gate.open_chest()
		_show_inside(_found))
	add_child(_show)


func _show_inside(found: Dictionary) -> void:
	_is_open = true
	_next_in = NEXT_AFTER * 2.0
	_picture.open()
	_open.visible = false
	_chances.visible = false
	close_button.visible = true
	Sounds.play("chest")
	Sounds.play("coins")
	Input.vibrate_handheld(60)
	_add_thing(ChestShow.picture_of(found.prize), "Your prize\n%s" % MineChestPrizes.text(found.prize))
	var row: HBoxContainer
	for number: int in found.items.size():
		if number % ITEMS_IN_ROW == 0:
			row = _add_row()
		var item: String = found.items.keys()[number]
		var line := ItemLine.new(item, false)
		line.fit(pixel)
		line.show_number("+%s" % NumberText.short(found.items[item]))
		row.add_child(line)
	if found.part != "":
		var part := _rules.pickaxe.part(found.part)
		_add_thing(MinePickaxePicture.of_part(part.slot, found.part), "%s\n%s" % [part.name, part.text])
	if found.is_first and _gate == _rules.deep_gate:
		_add_thing(Art.picture("shield_mirror"), "Mirror shield\nA parry gives you a crystal")
	elif found.is_first:
		_add_thing(MineCrystals.picture(true), "A fourth crystal\nYours for good")
	var time := "Your time: %s" % NumberText.clock(found.seconds)
	_add_thing(Art.picture(Book.trophies()[_gate.trophy()].picture), "%s\n%s" % [
		"A trophy in your book" if found.is_first else "Your best time!" if found.is_best else "Best: %s" % _best(), time])


func _best() -> String:
	return NumberText.clock(_rules.book.trophy(_gate.trophy()).best)


func _add_row() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 6 * pixel)
	row.modulate.a = 0.0
	lines.add_child(row)
	_hidden.append(row)
	return row


func _add_thing(picture: Texture2D, text: String) -> void:
	var row := _add_row()
	var shown := TextureRect.new()
	shown.texture = PixelTheme.enlarged(picture, pixel)
	shown.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	shown.custom_minimum_size.x = 20 * pixel
	row.add_child(shown)
	var words := Label.new()
	words.text = text
	words.custom_minimum_size.x = 134 * pixel
	words.autowrap_mode = TextServer.AUTOWRAP_WORD
	row.add_child(words)


func _show_ready(button: Button, is_ready: bool) -> void:
	button.disabled = not is_ready
	button.modulate.a = 1.0 if is_ready else 0.4
