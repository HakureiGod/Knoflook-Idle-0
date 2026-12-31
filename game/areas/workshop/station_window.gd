class_name StationWindow
extends GameWindow
## Choose what the Furnace or the Sawmill makes, and put in what it needs. It works on by itself.

const SHORT_COLOR := Color(0.95, 0.45, 0.4)
const OFF := Color(0.5, 0.5, 0.55)
const SOFT_COLOR := Color(0.584, 0.624, 0.741)
const COUNTS: Array[int] = [1, 5]

var _station: WorkshopStation
var _bag: Bag
var _title := ""
## A line about your skill, or null.
var _skill: Label
var _chosen := ""
## Three in a row, so they fit on a narrow phone.
var _kinds := GridContainer.new()
var _name: Label
var _cost := HBoxContainer.new()
var _about: Label
var _adds: Array[Button] = []
var _state: Label
var _empty := Button.new()


## title: its name, such as "Furnace". take_out: what the button says that gives you back what is in it.
func _init(rules: WorkshopRules, station: WorkshopStation, title: String, take_out: String, pixel_size: int) -> void:
	super(title, pixel_size, "Close")
	_station = station
	_bag = rules.bag
	_title = title
	_chosen = station.making() if station.is_busy() else station.makes()[0]
	if station is WorkshopSawmill:
		_skill = add_text("")
		_skill.add_theme_color_override("font_color", HEAD_COLOR)
	_kinds.columns = 3 if station.makes().size() > 4 else station.makes().size()
	_kinds.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for way: String in ["h_separation", "v_separation"]:
		_kinds.add_theme_constant_override(way, 2 * pixel)
	lines.add_child(_kinds)
	_name = add_text("")
	_name.add_theme_color_override("font_color", HEAD_COLOR)
	lines.add_child(_cost)
	_about = add_text("")
	_about.custom_minimum_size.y = 22 * pixel  # room for two lines, so nothing jumps
	_about.add_theme_color_override("font_color", SOFT_COLOR)
	var row := HBoxContainer.new()
	lines.add_child(row)
	for box: HBoxContainer in [_cost, row]:
		box.alignment = BoxContainer.ALIGNMENT_CENTER
	for count: int in COUNTS + [station.most()]:
		var add := Button.new()
		add.text = "+%d" % count if count < station.most() else "Fill it"
		add.pressed.connect(_on_add.bind(count))
		row.add_child(add)
		_adds.append(add)
	_state = add_text("")
	_state.custom_minimum_size.y = 22 * pixel
	_empty.text = take_out
	_empty.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_empty.pressed.connect(func() -> void:
		_station.empty()
		_refresh())
	lines.add_child(_empty)
	_refresh()
	_bag.changed.connect(_on_changed)


func _exit_tree() -> void:
	_bag.changed.disconnect(_on_changed)


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


func _process(_delta: float) -> void:
	if _station.is_busy():
		_state.text = "%d of %d in the %s\nAll done in %s" % [_station.left(), _station.most(), _title, NumberText.clock(_station.lasts())]
	else:
		_state.text = "The %s is empty" % _title


func _on_add(count: int) -> void:
	if _station.fill(_chosen, count) > 0:
		Sounds.play("chop" if _station is WorkshopSawmill else "hit_coal")
	_refresh()


func _refresh() -> void:
	var data := _station.recipe(_chosen)
	clear(_kinds)
	for id: String in _station.makes():
		var cell := TabButton.new("%s" % NumberText.short(_bag.amount(id)), Content.item(id).picture)
		cell.fit(pixel)
		cell.show_chosen(id == _chosen)
		cell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.custom_minimum_size.x = 42 * pixel
		cell.pressed.connect(func() -> void:
			_chosen = id
			_refresh.call_deferred())
		_kinds.add_child(cell)
	_name.text = Content.item_name(_chosen)
	show_needs(_cost, data.needs, _bag, pixel)
	_about.text = "%d seconds each" % ceili(_station.seconds_for(_chosen))
	if _skill:
		_show_skill()
	if data.has("tip") and _bag.amount(data.tip_until) == 0:
		_about.text = data.tip
	elif _station.missing_level(_chosen) > 0:
		_about.text = "Opens at Crafting level %d. Everything you saw helps" % _station.missing_level(_chosen)
	elif _station.is_busy() and _station.making() != _chosen:
		_about.text = "First the %ss have to be done" % Content.item_name(_station.making()).to_lower()
	var room := _station.room_for(_chosen)
	for number: int in _adds.size():
		var needed: int = COUNTS[number] if number < COUNTS.size() else 1
		switch(_adds[number], room >= needed)
	switch(_empty, _station.is_busy())
	_process(0.0)


func _show_skill() -> void:
	var skills: Skills = Session.game.skills
	var progress := skills.progress(WorkshopSawmill.SKILL)
	_skill.text = "Crafting level %d" % skills.level(WorkshopSawmill.SKILL)
	if progress.needs > 0:
		_skill.text += "   %s/%s" % [NumberText.short(progress.have), NumberText.short(progress.needs)]


## What something needs, as have/need. Red for what is short.
static func show_needs(row: Container, needs: Dictionary, bag: Bag, pixel: int) -> void:
	clear(row)
	for item: String in needs:
		var line := ItemLine.new(item, false)
		line.fit(pixel)
		line.show_number("%s/%s" % [NumberText.short(bag.amount(item)), NumberText.short(int(needs[item]))])
		if bag.amount(item) < int(needs[item]):
			line.color_number(SHORT_COLOR)
		row.add_child(line)


static func switch(button: Button, on: bool) -> void:
	button.disabled = not on
	button.modulate = Color.WHITE if on else OFF


static func clear(row: Node) -> void:
	for old: Node in row.get_children():
		row.remove_child(old)
		old.queue_free()
