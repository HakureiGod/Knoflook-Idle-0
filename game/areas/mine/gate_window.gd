class_name GateWindow
extends GameWindow
## The next gate: how far it is, what it needs, and where you get that.

const DONE_COLOR := Color("5ff2c8")
const BAR := Vector2(140, 7)  # art pixels
const PICTURE := 22


func _init(rules: MineRules, pixel_size: int) -> void:
	super("The gate", pixel_size, "Close")
	var gate := rules.gate
	var content := gate.content()
	gate.mark_seen()
	if gate.is_beaten():
		add_text("The gate to %s is open." % content.name)
		add_head("Next: %s" % content.next.name)
		_add_depth(rules.depth(), int(content.next.depth))
		var thing: Dictionary = AreaList.content("workshop").gear[content.next.gear]
		var has_it := rules.gear.has(content.next.gear)
		_add_need(GearPicture.of(content.next.gear), thing.name, "You have it" if has_it else "Forge it in the Workshop", has_it)
		add_text("The gate itself is not built yet.\nYou can dig on for now.")
		return
	add_head("To %s" % content.name)
	_add_depth(rules.depth(), gate.depth())
	_add_need(MineGatePicture.handle(), "Old gate handle", _handle_tip(gate), gate.has_handle)
	var level := gate.level()
	_add_need(Art.picture(AreaList.content("mine").picture), "Mining level %d" % MineGate.needed_level(),
		"You have it" if gate.has_level() else "You are level %d. Every block you break helps" % level, gate.has_level())
	if not gate.is_ready():
		add_text("With both, something in the gate wakes up.")
	else:
		add_text("You have it all! " + ("Clear the room at the gate." if not gate.offers_fight() else "Press Fight the boss."))


func _handle_tip(gate: MineGate) -> String:
	if gate.has_handle:
		return "You have it"
	if gate.is_here():
		return "Clear this room, then look for a crack in the wall"
	if gate.is_near_handle():
		return "In the next side cave you open. Look for a crack"
	return "In a side cave deeper than %d m" % int(gate.content().handle_from)


func _add_depth(depth: int, goal: int) -> void:
	add_text("%d of %d m" % [mini(depth, goal), goal])
	var back := ColorRect.new()
	back.color = Color.WHITE
	back.custom_minimum_size = (BAR + Vector2(4, 4)) * pixel
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lines.add_child(back)
	var share := clampf(float(depth) / goal, 0.0, 1.0)
	for part: Array in [[1, BAR + Vector2(2, 2), Color("1a1420")], [2, Vector2(roundf(BAR.x * share), BAR.y), HEAD_COLOR]]:
		var bar := ColorRect.new()
		bar.position = Vector2.ONE * part[0] * pixel
		bar.size = part[1] * pixel
		bar.color = part[2]
		back.add_child(bar)


func _add_need(picture: Texture2D, title: String, text: String, is_done: bool) -> void:
	var row := HBoxContainer.new()
	lines.add_child(row)
	var shown := TextureRect.new()
	shown.texture = PixelTheme.enlarged(picture, pixel)
	shown.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	shown.custom_minimum_size.x = PICTURE * pixel
	shown.modulate = Color.WHITE if is_done else Color(0.45, 0.45, 0.5)
	row.add_child(shown)
	var words := VBoxContainer.new()
	words.theme_type_variation = "TightBox"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	for line: String in [title, text]:
		var label := Label.new()
		label.text = line
		label.autowrap_mode = TextServer.AUTOWRAP_WORD
		if is_done:
			label.add_theme_color_override("font_color", DONE_COLOR)
		words.add_child(label)
