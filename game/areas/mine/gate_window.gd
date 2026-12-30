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
		_show_deep(rules)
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


## The gate at 250 m: what wakes its boss, and what it needs after that.
func _show_deep(rules: MineRules) -> void:
	var gate := rules.deep_gate
	var content := gate.content()
	gate.mark_seen()
	add_head("To the %s" % content.name)
	_add_depth(rules.depth(), gate.depth())
	if gate.is_beaten():
		add_text("What is behind this gate is still being made. It stays closed until a later update, also when you have all this:")
		_add_need(MineGatePicture.deep_need(MineDeepGate.BEAMS), "%d oak beams" % content.beams, _beams_text(rules, int(content.beams)), false)
		_add_need(MineGatePicture.deep_need(MineDeepGate.WOODCUTTING), "Woodcutting level %d" % content.woodcutting, "You have it" if gate.has(MineDeepGate.WOODCUTTING) else "You are level %d. Chop trees in the Forest" % rules.skills.level(MineDeepGate.WOODCUTTING), gate.has(MineDeepGate.WOODCUTTING))
		add_text("Its boss is beaten. You can fight it again from your book, in your bag.")
		return
	var has_gear := gate.has(MineDeepGate.GEAR)
	_add_need(MineGatePicture.deep_need(MineDeepGate.GEAR), AreaList.content("workshop").gear[content.gear].name,
		"You have it" if has_gear else "Forge it on the Anvil", has_gear)
	var ready := mini(gate.workers_ready(), int(content.workers))
	_add_need(MineGatePicture.deep_need(MineDeepGate.WORKERS), "%d Workers, level %d" % [content.workers, content.level],
		"You have them" if ready == int(content.workers) else "%d of %d. %s" % [ready, content.workers, _closest(rules, int(content.level))], ready == int(content.workers))
	add_head("After its boss")
	add_text("%d oak beams and Woodcutting %d. They come from the Forest. The way down opens in a later update." % [content.beams, content.woodcutting])
	if gate.is_ready():
		add_text("You have it all! " + ("Press Fight the boss." if gate.has_fought else "Clear the room at the gate."))


func _beams_text(rules: MineRules, needed: int) -> String:
	var have := rules.bag.amount("oak_beam")
	return "%d of %d. Saw them at the Sawmill" % [have, needed] if have < needed else "You have them. Keep them for later"


## Who gets there next.
func _closest(rules: MineRules, level: int) -> String:
	var others := rules.crew.workers.filter(func(worker: Worker) -> bool: return worker.level() < level)
	if others.is_empty():
		return "You need one more Worker"
	others.sort_custom(func(one: Worker, other: Worker) -> bool: return one.experience > other.experience)
	return "%s is level %d" % [others[0].name, others[0].level()]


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
