class_name BenchWindow
extends GameWindow
## Everything you can make at the Anvil or the workbench: what it does, what it needs and how long it takes.

const DONE_COLOR := Color("5ff2c8")

var _rules: WorkshopRules
var _bench: WorkshopBench
var _title: String
var _chosen := ""
var _kind := ""
var _tabs := HFlowContainer.new()
var _things := HFlowContainer.new()
var _name: Label
var _about: Label
var _cost := HBoxContainer.new()
var _time: Label
var _make := Button.new()


func _init(rules: WorkshopRules, bench: WorkshopBench, title: String, pixel_size: int) -> void:
	super(title, pixel_size, "Close")
	_rules = rules
	_bench = bench
	_title = title
	_open(_first_kind())
	lines.add_child(_tabs)
	lines.add_child(_things)
	_name = add_text("")
	_name.add_theme_color_override("font_color", HEAD_COLOR)
	_about = add_text("")
	_about.custom_minimum_size.y = 33 * pixel  # room for three lines, so nothing jumps
	lines.add_child(_cost)
	_cost.custom_minimum_size.y = 13 * pixel
	_tabs.alignment = FlowContainer.ALIGNMENT_CENTER
	_things.alignment = FlowContainer.ALIGNMENT_CENTER
	_cost.alignment = BoxContainer.ALIGNMENT_CENTER
	for way: String in ["h_separation", "v_separation"]:
		_tabs.add_theme_constant_override(way, 2 * pixel)
		_things.add_theme_constant_override(way, 2 * pixel)
	_time = add_text("")
	_make.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_make.pressed.connect(_on_make)
	lines.add_child(_make)
	_refresh()
	_rules.bag.changed.connect(_on_changed)
	_bench.finished.connect(_on_finished)


func _exit_tree() -> void:
	_rules.bag.changed.disconnect(_on_changed)
	_bench.finished.disconnect(_on_finished)


## Of what you work on, or where you can make something, or where you miss something.
func _first_kind() -> String:
	if _bench.making() != "":
		return _bench.gear_data(_bench.making()).kind
	for kind: Dictionary in _bench.tabs():
		if _can_make(kind.id):
			return kind.id
	return _bench.tabs()[0].id


func _can_make(kind: String) -> bool:
	return _bench.shown(kind).any(_bench.can_make)


func _open(kind: String) -> void:
	_kind = kind
	var all := _bench.shown(kind)
	_chosen = all[0]
	for id: String in all:
		if id == _bench.making():
			_chosen = id
			return
	for id: String in all:
		if not _bench.is_done(id):
			_chosen = id
			return


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


## You take it from the place itself.
func _on_finished(_id: String) -> void:
	close()


func _process(_delta: float) -> void:
	if _bench.is_busy() and _chosen == _bench.making():
		_time.text = "Ready in %s" % NumberText.clock(_bench.ready_in())


func _on_make() -> void:
	if _bench.make(_chosen):
		Sounds.play("make")
		close()


func _refresh() -> void:
	StationWindow.clear(_tabs)
	for kind: Dictionary in _bench.tabs():
		var tab := TabButton.new(kind.name, "")
		tab.show_chosen(kind.id == _kind)
		tab.show_dot(_can_make(kind.id))
		tab.fit(pixel)
		tab.make_narrow(pixel)
		tab.pressed.connect(func() -> void:
			_open(kind.id)
			_refresh.call_deferred())
		_tabs.add_child(tab)
	StationWindow.clear(_things)
	for id: String in _bench.shown(_kind):
		var cell := TabButton.new(_word(id), "")
		cell.set_picture(GearPicture.of(id))
		cell.fit(pixel)
		cell.show_chosen(id == _chosen)
		cell.show_dot(_bench.can_make(id))
		cell.size_flags_vertical = Control.SIZE_FILL
		cell.make_narrow(pixel)
		cell.pressed.connect(func() -> void:
			_chosen = id
			_refresh.call_deferred())
		_things.add_child(cell)
	var data := _bench.gear_data(_chosen)
	var is_done := _bench.is_done(_chosen)
	var is_busy := _chosen == _bench.making()
	_name.text = data.name
	_about.text = data.text
	var level := _bench.missing_level(_chosen)
	if is_done or is_busy:
		StationWindow.clear(_cost)
	else:
		StationWindow.show_needs(_cost, data.needs, _rules.bag, pixel)
	_time.text = "" if is_busy else "One lies ready on the Workers tab" if is_done and data.get("piece", "") == WorkshopBench.AXE else "Every Worker has one" if is_done and data.kind == "workers" else "" if is_done \
		else "The %s is busy" % _title if _bench.making() != "" else "Needs Crafting level %d" % level if level > 0 else "First make the %s" % _bench.gear_data(_bench.missing_before(_chosen)).name.to_lower() if _bench.missing_before(_chosen) != "" else "Takes %s" % NumberText.clock(float(data.seconds))
	_make.text = "Busy" if is_busy else "Yours" if is_done else "Make"
	StationWindow.switch(_make, _bench.can_make(_chosen))
	_process(0.0)


## Under its picture. How many you have, of the things you can have more of.
func _word(id: String) -> String:
	if id == _bench.making():
		return "Busy"
	var have: int = _rules.bag.amount(id) if _bench.gear_data(id).has("is_item") else _rules.gear.amount(id)
	if _bench.gear_data(id).has("is_item") or _bench.gear_data(id).kind == "workers":
		return "Have %d" % have
	return "Yours" if have > 0 else "Make"
