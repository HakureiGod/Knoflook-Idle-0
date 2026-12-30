class_name BarracksPage
extends VBoxContainer
## In the window of the Barracks: who lives there, your tickets, and firing someone when all beds are taken.

## It needs the whole window for a question, or not any more.
signal took_over(all: bool)
## A ticket was opened, and this one came out.
signal opened(worker: Worker)
signal asked

var _rules: ForestRules
var _pixel := 1
var _is_choosing := false
var _is_album := false
## Who you want to fire, or null.
var _leaves: Worker


func _init(rules: ForestRules, pixel: int) -> void:
	_rules = rules
	_pixel = pixel
	refresh()


func is_asking() -> bool:
	return _is_choosing or _is_album


func refresh() -> void:
	StationWindow.clear(self)
	if not _rules.tickets.can_fire():
		_is_choosing = false
		_leaves = null
	took_over.emit(is_asking())
	if _is_album:
		_show_album()
	elif _leaves:
		_ask_sure()
	elif _is_choosing:
		_choose()
	else:
		_show_all()


func _show_all() -> void:
	var crew := _rules.crew
	var tickets := _rules.tickets
	_say("%d of %d beds in use" % [crew.workers.size(), _rules.base.rooms()], WorkersList.SOFT_COLOR)
	var head := HBoxContainer.new()
	head.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(head)
	var picture := TextureRect.new()
	picture.texture = PixelTheme.enlarged(Art.picture("worker_ticket"), _pixel)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.modulate = Color.WHITE if tickets.count > 0 else Color(0.5, 0.5, 0.55)
	head.add_child(picture)
	var label := Label.new()
	label.text = "No Worker tickets" if tickets.count == 0 else "%d Worker ticket%s" % [tickets.count, "" if tickets.count == 1 else "s"]
	label.add_theme_color_override("font_color", GameWindow.HEAD_COLOR if tickets.count > 0 else WorkersList.SOFT_COLOR)
	head.add_child(label)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	if tickets.count == 0:
		_say("Bosses, every 10th level, side caves, and now and then a block or a tree", WorkersList.SOFT_COLOR)
	elif tickets.is_full():
		_say("All beds are taken. Someone has to leave first.", WorkerPage.WARN_COLOR)
		_button(buttons, "Who leaves?", func() -> void:
			_is_choosing = true
			refresh.call_deferred())
	else:
		if tickets.left_experience() > 0:
			_say("Starts at level %d" % Worker.level_for(tickets.left_experience()), WorkerPage.DONE_COLOR)
		_button(buttons, "Open a ticket", func() -> void:
			var worker := tickets.open()
			if worker:
				opened.emit(worker))
	_button(buttons, "Album", func() -> void:
		_is_album = true
		refresh.call_deferred())
	add_child(buttons)
	_add_chances()
	if _rules.can_ask():
		for number: int in crew.at_home.size():
			_add_friend(number)


## Always beside the button, so you know what you can get.
func _add_chances() -> void:
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 6 * _pixel)
	row.add_theme_constant_override("v_separation", 0)
	for id: String in Content.file("workers").rarities:
		var rarity: Dictionary = Content.file("workers").rarities[id]
		var label := Label.new()
		label.text = "%s %d%%" % [rarity.name, int(rarity.chance)]
		label.add_theme_color_override("font_color", Color(rarity.color))
		row.add_child(label)
	add_child(row)


func _add_friend(number: int) -> void:
	var who := _rules.crew.at_home[number]
	var button := _button(self, "%s, %s\nAsk them to join" % [who.name, who.trait_data().name.to_lower()], func() -> void:
		if _rules.ask(number):
			Sounds.play("bonus")
			asked.emit())
	button.icon = WorkersList.face_of(who, _pixel)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.size_flags_horizontal = Control.SIZE_FILL
	button.add_theme_constant_override("h_separation", 4 * _pixel)


func _show_album() -> void:
	add_child(AlbumPage.new(_rules.tickets.album, _pixel))
	_button(self, "Back", func() -> void:
		_is_album = false
		refresh.call_deferred())


func _choose() -> void:
	_say("Who leaves?", GameWindow.HEAD_COLOR)
	for who: Worker in _rules.crew.workers:
		var row := HBoxContainer.new()
		add_child(row)
		row.add_child(WorkersList.picture_of(who, _pixel))
		var words := VBoxContainer.new()
		words.theme_type_variation = "TightBox"
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(words)
		WorkersList.add_text(words, "%s, level %d" % [who.name, who.level()], PixelTheme.TEXT_COLOR)
		WorkersList.add_text(words, who.rarity_data().name, Color(who.rarity_data().color))
		_button(row, "Fire", func() -> void:
			_leaves = who
			refresh.call_deferred())
	_button(self, "Nobody", func() -> void:
		_is_choosing = false
		refresh.call_deferred())


func _ask_sure() -> void:
	add_child(WorkersList.picture_of(_leaves, _pixel))
	_say("Fire %s?" % _leaves.name, WorkerPage.WARN_COLOR)
	_say("%s, level %d. %s" % [_leaves.rarity_data().name, _leaves.level(), _leaves.trait_data().name], Color(_leaves.rarity_data().color))
	_say("They leave for good. Their tools and helmet come back to you.", PixelTheme.TEXT_COLOR)
	_say("Who comes next starts with half of their experience: level %d." % Worker.level_for(_leaves.experience / 2), WorkerPage.DONE_COLOR)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)
	_button(row, "Keep them", func() -> void:
		_leaves = null
		refresh.call_deferred())
	_button(row, "Yes, fire", func() -> void:
		Sounds.play("door")
		_rules.tickets.fire(_leaves)
		refresh.call_deferred())


func _say(text: String, color: Color) -> void:
	WorkersList.add_text(self, text, color).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


func _button(into: Container, text: String, does: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(does)
	into.add_child(button)
	return button
