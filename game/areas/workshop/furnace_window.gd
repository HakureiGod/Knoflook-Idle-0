class_name FurnaceWindow
extends GameWindow
## Choose a bar, and put ore for it in the Furnace. It burns on by itself.

const SHORT_COLOR := Color(0.95, 0.45, 0.4)
const OFF := Color(0.5, 0.5, 0.55)
const SOFT_COLOR := Color(0.584, 0.624, 0.741)
const COUNTS: Array[int] = [1, 5]

var _rules: WorkshopRules
var _chosen := ""
var _bars := HBoxContainer.new()
var _name: Label
var _cost := HBoxContainer.new()
var _about: Label
var _adds: Array[Button] = []
var _state: Label
var _empty := Button.new()


func _init(rules: WorkshopRules, pixel_size: int) -> void:
	super("Furnace", pixel_size, "Close")
	_rules = rules
	_chosen = rules.burning() if rules.is_burning() else rules.bars()[0]
	lines.add_child(_bars)
	_name = add_text("")
	_name.add_theme_color_override("font_color", HEAD_COLOR)
	lines.add_child(_cost)
	_about = add_text("")
	_about.custom_minimum_size.y = 22 * pixel  # room for two lines, so nothing jumps
	_about.add_theme_color_override("font_color", SOFT_COLOR)
	var row := HBoxContainer.new()
	lines.add_child(row)
	for box: HBoxContainer in [_bars, _cost, row]:
		box.alignment = BoxContainer.ALIGNMENT_CENTER
	for count: int in COUNTS + [rules.most_bars()]:
		var add := Button.new()
		add.text = "+%d" % count if count < rules.most_bars() else "Fill it"
		add.pressed.connect(_on_add.bind(count))
		row.add_child(add)
		_adds.append(add)
	_state = add_text("")
	_state.custom_minimum_size.y = 22 * pixel
	_empty.text = "Take the ore out"
	_empty.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_empty.pressed.connect(func() -> void:
		_rules.empty()
		_refresh())
	lines.add_child(_empty)
	_refresh()
	_rules.bag.changed.connect(_on_changed)


func _exit_tree() -> void:
	_rules.bag.changed.disconnect(_on_changed)


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


func _process(_delta: float) -> void:
	if _rules.is_burning():
		_state.text = "%d of %d in the Furnace\nAll done in %s" % [_rules.bars_left(), _rules.most_bars(), NumberText.clock(_rules.burns_for())]
	else:
		_state.text = "The Furnace is empty"


func _on_add(count: int) -> void:
	if _rules.fill(_chosen, count) > 0:
		Sounds.play("hit_coal")
	_refresh()


func _refresh() -> void:
	var data := _rules.bar(_chosen)
	clear(_bars)
	for id: String in _rules.bars():
		var cell := TabButton.new("%s" % NumberText.short(_rules.bag.amount(id)), Content.item(id).picture)
		cell.fit(pixel)
		cell.show_chosen(id == _chosen)
		cell.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		cell.custom_minimum_size.x = 46 * pixel
		cell.pressed.connect(func() -> void:
			_chosen = id
			_refresh.call_deferred())
		_bars.add_child(cell)
	_name.text = Content.item_name(_chosen)
	show_needs(_cost, data.needs, _rules.bag, pixel)
	_about.text = "%d seconds each" % int(data.seconds)
	if data.has("tip") and _rules.bag.amount(data.tip_until) == 0:
		_about.text = data.tip
	elif _rules.is_burning() and _rules.burning() != _chosen:
		_about.text = "First the %ss have to be done" % Content.item_name(_rules.burning()).to_lower()
	var room := _rules.room_for(_chosen)
	for number: int in _adds.size():
		var needed: int = COUNTS[number] if number < COUNTS.size() else 1
		switch(_adds[number], room >= needed)
	switch(_empty, _rules.is_burning())
	_process(0.0)


## What something needs, as have/need. Red for what is short.
static func show_needs(row: HBoxContainer, needs: Dictionary, bag: Bag, pixel: int) -> void:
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
