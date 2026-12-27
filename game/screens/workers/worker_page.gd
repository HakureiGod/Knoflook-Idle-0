class_name WorkerPage
extends ScrollContainer
## Everything about one Worker: who they are, how good they are, and the path with their talents.

signal left
## Something changed, such as a new talent or other gear.
signal changed

const BIG := 2  # times the normal size of a picture
const DONE_COLOR := Color("5ff2c8")
const WARN_COLOR := Color("ff9d3f")
const DIM := Color(0.62, 0.64, 0.7)

var _worker: Worker
var _pixel := 1
var _lines := VBoxContainer.new()
var _level := Label.new()
var _bar := ProgressBar.new()
var _facts := Label.new()
var _shown_level := 0
## The talent you tapped on: {step, id}.
var _picked: Dictionary = {}


func _init(worker: Worker, pixel: int) -> void:
	_worker = worker
	_pixel = pixel
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll_deadzone = 4 * pixel
	_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_lines)
	for part: Control in [_level, _facts]:
		(part as Label).autowrap_mode = TextServer.AUTOWRAP_WORD
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size.y = 6 * pixel
	refresh()


func refresh() -> void:
	_shown_level = _worker.level()
	for part: Control in [_level, _bar, _facts]:
		if part.get_parent():
			part.get_parent().remove_child(part)
	for line: Node in _lines.get_children():
		line.queue_free()
	var back := Button.new()
	back.text = "Back"
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.pressed.connect(left.emit)
	_lines.add_child(back)
	_lines.add_child(_about())
	if WorkerJob.is_needed():
		var job := WorkerJob.new(_worker, _pixel)
		job.changed.connect(func() -> void:
			changed.emit()
			refresh.call_deferred())
		_lines.add_child(job)
	if WorkerGear.is_needed(Session.game.gear):
		var gear := WorkerGear.new(_worker, _pixel)
		gear.changed.connect(func() -> void:
			changed.emit()
			refresh.call_deferred())
		_lines.add_child(gear)
	for step: int in _worker.talents.size():
		_add_step(step)


func _process(_delta: float) -> void:
	if _worker.level() != _shown_level:
		refresh()
	var progress := _worker.progress()
	_level.text = "Level %d" % _worker.level() + ("" if progress.needs == 0 else "   %s of %s" % [
		NumberText.short(progress.have), NumberText.short(progress.needs)])
	_bar.value = 1.0 if progress.needs == 0 else float(progress.have) / progress.needs
	if _worker.job == WorkerJob.FOREST:
		var helpers: ForestHelpers = Session.game.area("forest").helpers
		_facts.text = "Speed %d%% of yours\nStrength %d%%\n%s tree%s, %s logs" % [roundi(100.0 / helpers.hit_seconds(_worker)),
			roundi(helpers.damage(_worker) * 100.0), NumberText.short(_worker.trees), "" if _worker.trees == 1 else "s", NumberText.short(_worker.logs)]
		return
	var speed := float(AreaList.content("mine").helper.percent) * _worker.speed()
	_facts.text = "Speed %d%% of yours\nStrength %d%%\n%s blocks, %s ore" % [
		roundi(speed), roundi(_worker.damage() * 100.0), NumberText.short(_worker.blocks), NumberText.short(_worker.ores)]


func _about() -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = "WindowPanel"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	card.add_child(row)
	row.add_child(WorkersList.picture_of(_worker, _pixel * BIG))
	var words := VBoxContainer.new()
	words.theme_type_variation = "TightBox"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	WorkersList.add_text(words, _worker.name, WorkersList.NAME_COLOR)
	WorkersList.add_text(words, _worker.rarity_data().name, Color(_worker.rarity_data().color))
	WorkersList.add_text(words, "%s: %s" % [_worker.trait_data().name, _worker.trait_text().to_lower()], PixelTheme.TEXT_COLOR)
	for part: Control in [_level, _bar, _facts]:
		words.add_child(part)
	return card


## A level of the path, with the two talents beside each other.
func _add_step(step: int) -> void:
	var is_reached := _worker.is_reached(step)
	var chosen := _worker.talents[step]
	var head := "Level %d" % Worker.talent_level(step)
	if is_reached and chosen == "":
		head += ": choose a talent!"
	WorkersList.add_text(_lines, head, WorkersList.NAME_COLOR if is_reached else WorkersList.SOFT_COLOR)
	var row := HBoxContainer.new()
	_lines.add_child(row)
	for id: String in _worker.choices(step):
		row.add_child(_talent(step, id, is_reached))
	if _picked.get("step", -1) == step:
		_add_choose(step, _picked.id)


func _talent(step: int, id: String, is_reached: bool) -> Button:
	var button := Button.new()
	button.text = "%s\n%s" % [Worker.talent_data(id).name, Worker.talent_text(id, _worker.job)]
	button.autowrap_mode = TextServer.AUTOWRAP_WORD
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.x = 1.0
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	TabButton.make_box_narrow(button, _pixel)
	button.disabled = not is_reached
	var is_mine := _worker.talents[step] == id
	var is_picked: bool = _picked.get("id", "") == id
	var color := PixelTheme.TEXT_COLOR
	if is_mine:
		color = DONE_COLOR
	elif is_picked:
		color = WorkersList.NAME_COLOR
	elif not is_reached or _worker.talents[step] != "":
		color = DIM
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color", "font_focus_color"]:
		button.add_theme_color_override(state, color)
	button.pressed.connect(func() -> void:
		_picked = {} if is_mine else {"step": step, "id": id}
		refresh.call_deferred())
	return button


func _add_choose(step: int, id: String) -> void:
	var cost := _worker.talent_cost(step)
	var button := Button.new()
	button.text = "Choose %s" % Worker.talent_data(id).name if cost == 0 else "Change for %d gold" % cost
	button.disabled = Session.game.bag.amount(Bag.GOLD) < cost
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void:
		if _worker.choose_talent(step, id, Session.game.bag):
			Sounds.play("make")
			_picked = {}
			changed.emit()
			refresh.call_deferred())
	_lines.add_child(button)
	if button.disabled:
		WorkersList.add_text(_lines, "You don't have enough gold", WorkersList.SOFT_COLOR).horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
