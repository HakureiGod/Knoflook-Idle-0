class_name AwayWindow
extends GameWindow
## What happened while you were away: how deep they went, what came in, who gained levels and why they stopped.
## The numbers count up, so you can follow it. See AwayReport.

const COUNTS_FOR := 1.3
const GOOD_COLOR := Color("5ff2c8")
const SOFT_COLOR := Color(0.584, 0.624, 0.741)

## Who dug: your Workers, or only you.
var _who := "They"
var _age := 0.0
## What counts up: {line: ItemLine, count}.
var _counts: Array[Dictionary] = []
var _strips: Array[DepthStrip] = []


func _init(report: Dictionary, crew: Crew, pixel_size: int) -> void:
	super("Welcome back", pixel_size, "Go on")
	lines.theme_type_variation = "TightBox"
	add_text("Away for %s" % NumberText.time(report.seconds)).add_theme_color_override("font_color", SOFT_COLOR)
	for area: Dictionary in report.areas:
		if not area.story.has("from"):
			add_head(area.title)
			_add_items(lines, area.items)
			for told: Dictionary in area.story.get("crew", []):
				_add_worker(crew.workers[int(told.number)], int(told.was))
				if told.trouble != "":
					add_text(told.trouble).add_theme_color_override("font_color", WorkerPage.WARN_COLOR)
			for made: String in AwayReport.ready_in(area.story):
				add_text("%s is ready!" % AreaList.content(area.id).gear[made].name).add_theme_color_override("font_color", GOOD_COLOR)
		else:
			_tell(area, crew)
	var tickets := int(report.get("tickets", 0))
	if tickets > 0:
		add_text("%s Worker ticket%s! Open it in your Barracks" % ["A" if tickets == 1 else str(tickets), "" if tickets == 1 else "s"]).add_theme_color_override("font_color", GOOD_COLOR)
	if report.seconds > report.counted + 60.0 and _strips.is_empty():
		_add_soft("Work stopped after %s" % NumberText.time(report.counted))
	elif report.seconds > report.counted + 60.0:
		_add_soft("%s got tired after %s" % [_who, NumberText.time(report.counted)])


func _process(delta: float) -> void:
	_age += delta
	var share := 1.0 - pow(1.0 - minf(1.0, _age / COUNTS_FOR), 2.0)
	for count: Dictionary in _counts:
		count.line.show_number("+" + NumberText.short(roundi(count.count * share)))
	for strip: DepthStrip in _strips:
		strip.share = share


func _tell(area: Dictionary, crew: Crew) -> void:
	var story: Dictionary = area.story
	var items: Dictionary = area.items.duplicate()
	if not story.find.is_empty():
		add_head("%s found something!" % ("They" if story.workers.is_empty() else crew.workers[int(story.workers[0].number)].name))
		_add_items(lines, {story.find.item: story.find.count})
		items[story.find.item] = int(items[story.find.item]) - int(story.find.count)
	_who = "You" if story.workers.is_empty() else "They"
	var row := HBoxContainer.new()
	lines.add_child(row)
	var strip := DepthStrip.new(int(story.from), int(story.to), pixel)
	_strips.append(strip)
	row.add_child(strip)
	var came_in := VBoxContainer.new()
	came_in.theme_type_variation = "TightBox"
	came_in.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	came_in.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(came_in)
	_add_items(came_in, items)
	for told: Dictionary in story.workers:
		_add_worker(crew.workers[int(told.number)], int(told.was))
	if story.has("drill"):
		_add_soft("The Drill ran out of coal after %s" % NumberText.time(float(story.drill.stopped)))
	if story.gate:
		_add_soft("The gate stopped %s" % _who.replace("They", "them").to_lower())
	_add_soft("%s dug in the walls" % ("Then " + _who.to_lower() if story.to > story.from else _who))


func _add_items(into: Control, items: Dictionary) -> void:
	var names := items.keys().filter(func(item: String) -> bool: return int(items[item]) != 0)
	names.sort_custom(func(one: String, other: String) -> bool: return int(items[one]) > int(items[other]))
	for item: String in names:
		var line := ItemLine.new(item)
		line.fit(pixel)
		into.add_child(line)
		_counts.append({"line": line, "count": int(items[item])})


func _add_worker(worker: Worker, was: int) -> void:
	var row := HBoxContainer.new()
	lines.add_child(row)
	row.add_child(WorkersList.picture_of(worker, pixel))
	var words := VBoxContainer.new()
	words.theme_type_variation = "TightBox"
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	WorkersList.add_text(words, worker.name, HEAD_COLOR)
	WorkersList.add_text(words, "Level %d" % was if worker.level() == was else "Level %d to %d" % [was, worker.level()], PixelTheme.TEXT_COLOR)
	if worker.has_choice():
		WorkersList.add_text(words, "Choose a talent!", GOOD_COLOR)


func _add_soft(text: String) -> void:
	add_text(text).add_theme_color_override("font_color", SOFT_COLOR)
