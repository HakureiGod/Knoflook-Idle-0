class_name AnvilWindow
extends GameWindow
## Everything you can forge: what it does, what it needs and how long it takes.

const DONE_COLOR := Color("5ff2c8")

var _rules: WorkshopRules
var _chosen := ""
var _things := HBoxContainer.new()
var _name: Label
var _about: Label
var _cost := HBoxContainer.new()
var _time: Label
var _make := Button.new()


func _init(rules: WorkshopRules, pixel_size: int) -> void:
	super("Anvil", pixel_size, "Close")
	_rules = rules
	_chosen = _first()
	lines.add_child(_things)
	_name = add_text("")
	_name.add_theme_color_override("font_color", HEAD_COLOR)
	_about = add_text("")
	_about.custom_minimum_size.y = 33 * pixel  # room for three lines, so nothing jumps
	lines.add_child(_cost)
	_cost.custom_minimum_size.y = 13 * pixel
	for row: HBoxContainer in [_things, _cost]:
		row.alignment = BoxContainer.ALIGNMENT_CENTER
	_things.add_theme_constant_override("separation", 2 * pixel)
	_time = add_text("")
	_make.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_make.pressed.connect(_on_make)
	lines.add_child(_make)
	_refresh()
	_rules.bag.changed.connect(_on_changed)
	_rules.finished.connect(_on_finished)


func _exit_tree() -> void:
	_rules.bag.changed.disconnect(_on_changed)
	_rules.finished.disconnect(_on_finished)


## What you work on, or the first thing you don't have.
func _first() -> String:
	if _rules.forging() != "":
		return _rules.forging()
	for id: String in _rules.gears():
		if not _rules.gear.has(id):
			return id
	return _rules.gears()[0]


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


## You take it from the anvil itself.
func _on_finished(_id: String) -> void:
	close()


func _process(_delta: float) -> void:
	if _rules.is_forging() and _chosen == _rules.forging():
		_time.text = "Ready in %s" % NumberText.clock(_rules.forges_for())


func _on_make() -> void:
	if _rules.forge(_chosen):
		Sounds.play("make")
		close()


func _refresh() -> void:
	FurnaceWindow.clear(_things)
	for id: String in _rules.gears():
		var word := "Yours" if _rules.gear.has(id) else "Busy" if id == _rules.forging() else "Make"
		var cell := TabButton.new(word, "")
		cell.set_picture(GearPicture.of(id))
		cell.fit(pixel)
		cell.show_chosen(id == _chosen)
		cell.show_dot(_rules.can_forge(id))
		cell.size_flags_vertical = Control.SIZE_FILL
		cell.make_narrow(pixel)
		cell.pressed.connect(func() -> void:
			_chosen = id
			_refresh.call_deferred())
		_things.add_child(cell)
	var data := _rules.gear_data(_chosen)
	var before := _rules.missing_before(_chosen)
	var is_yours := _rules.gear.has(_chosen)
	var is_busy := _chosen == _rules.forging()
	_name.text = data.name
	_about.text = data.text
	if is_yours or is_busy:
		FurnaceWindow.clear(_cost)
	else:
		FurnaceWindow.show_needs(_cost, data.needs, _rules.bag, pixel)
	_time.text = "" if is_yours else "First make the %s" % _rules.gear_data(before).name.to_lower() if before != "" \
		else "The Anvil is busy" if _rules.forging() != "" else "Takes %s" % NumberText.clock(float(data.seconds))
	_make.text = "Yours" if is_yours else "Busy" if is_busy else "Make"
	FurnaceWindow.switch(_make, _rules.can_forge(_chosen))
	_process(0.0)
