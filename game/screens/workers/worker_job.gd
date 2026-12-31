class_name WorkerJob
extends VBoxContainer
## On the page of a Worker, once the Forest is open: where they work, and in the Forest also which trees they chop and
## at how many logs they stop.

signal changed

const FOREST := "forest"
const MINE := "mine"

var _worker: Worker
var _pixel := 1
var _forest: ForestRules


func _init(worker: Worker, pixel: int) -> void:
	_worker = worker
	_pixel = pixel
	_forest = Session.game.area(FOREST)
	WorkersList.add_text(self, "Job", WorkersList.NAME_COLOR)
	var jobs := _row()
	_choice(jobs, "Mine", worker.job == MINE, func() -> void: _take(MINE))
	_choice(jobs, "Forest", worker.job == FOREST, func() -> void: _take(FOREST))
	if Session.game.gear.has(MineDrill.GEAR):
		_choice(jobs, "Drill", worker.job == MineDrill.JOB, func() -> void: _take(MineDrill.JOB))
	_tell_swap()
	if worker.job == FOREST:
		_add_orders()


## There is only something to choose once the Forest is there.
static func is_needed() -> bool:
	return Session.game.area(FOREST).is_open()


## In the mine and on the Drill is room for one, so they swap.
func _take(job: String) -> void:
	if _worker.job == job:
		return
	if job == FOREST:
		Session.game.crew.set_job(_worker, job)
	else:
		Session.game.crew.swap(_worker, job)
	Sounds.play("make")
	changed.emit()


func _tell_swap() -> void:
	var there: PackedStringArray = []
	for job: String in [MINE, MineDrill.JOB]:
		for other: Worker in Session.game.crew.working_in(job):
			if other != _worker:
				there.append("%s %s" % [other.name, "digs in the mine" if job == MINE else "rides the Drill"])
	if not there.is_empty():
		WorkersList.add_text(self, "%s. They swap if you choose that job." % " and ".join(there), WorkersList.SOFT_COLOR)


func _add_orders() -> void:
	var order := ForestHelpers.order(_worker)
	var trouble := _forest.helpers.trouble_text(_worker)
	if trouble != "":
		WorkersList.add_text(self, trouble, WorkerPage.WARN_COLOR)
	WorkersList.add_text(self, "Where", WorkersList.NAME_COLOR)
	var places := _row()
	for clearing: Dictionary in _forest.clearings():
		var is_open := _forest.is_clearing_open(clearing.id)
		_choice(places, clearing.name if is_open else "Closed", order.clearing == clearing.id, _tell.bind("clearing", clearing.id)).disabled = not is_open
		if not is_open:
			break  # what lies behind it, you find out later
	var all := _forest.kinds_in(order.clearing)
	if all.size() > 1:
		WorkersList.add_text(self, "Which trees", WorkersList.NAME_COLOR)
	var kinds := _row() if all.size() > 1 else null
	for kind: String in all if kinds else []:
		_choice(kinds, AreaList.content(FOREST).trees[kind].name, order.tree == kind, _tell.bind("tree", kind))
	var log_name := Content.item_name(AreaList.content(FOREST).trees[order.tree].log).to_lower()
	WorkersList.add_text(self, "Stop when you have this many %ss" % log_name, WorkersList.NAME_COLOR)
	var limits := _row()
	for limit: int in _forest.log_limits():
		_choice(limits, str(limit) if limit > 0 else "Never", int(order.limit) == limit, _tell.bind("limit", limit))


func _tell(part: String, value: Variant) -> void:
	_forest.helpers.tell(_worker, part, value)
	Sounds.play("pick")
	changed.emit()


func _row() -> HFlowContainer:
	var row := HFlowContainer.new()
	for way: String in ["h_separation", "v_separation"]:
		row.add_theme_constant_override(way, 2 * _pixel)
	add_child(row)
	return row


func _choice(row: HFlowContainer, word: String, is_chosen: bool, does: Callable) -> Button:
	var button := TabButton.new(word, "")
	button.fit(_pixel)
	button.make_narrow(_pixel, 3)
	button.show_chosen(is_chosen)
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	button.pressed.connect(does)
	row.add_child(button)
	return button
