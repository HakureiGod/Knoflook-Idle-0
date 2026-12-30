class_name WorkersList
extends MarginContainer
## The Workers tab: a card for everyone in your crew, with their face, trait, level and job. Tap one for their page.

## Someone got a talent.
signal changed

const PLACE := 26  # art pixels, for the picture
const SOFT_COLOR := Color(0.584, 0.624, 0.741)
const NAME_COLOR := Color(0.949, 0.788, 0.298)

var _scroll := ScrollContainer.new()
var _cards := VBoxContainer.new()
var _page: WorkerPage
var _pixel := 1
## What changes while you look: {worker, level, job, bar, done, choice}.
var _live: Array[Dictionary] = []


func _init() -> void:
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_cards)
	add_child(_scroll)


func fit(pixel: int) -> void:
	_pixel = pixel
	_scroll.scroll_deadzone = 4 * pixel
	refresh()


## Back to all cards, such as when you open the tab.
func refresh() -> void:
	close_page()
	_live.clear()
	for card: Node in _cards.get_children():
		card.queue_free()
	for worker: Worker in Session.game.crew.workers:
		_cards.add_child(_card(worker))
	var home := Session.game.crew.at_home
	if not home.is_empty():
		var names := " and ".join(home.map(func(worker: Worker) -> String: return worker.name))
		add_text(_cards, ("%s went home. Ask them in your Barracks." if Session.game.base.level(Base.BARRACKS) > 0 else "%s went home. Later you can hire them.") % names, SOFT_COLOR)


func show_page(worker: Worker) -> void:
	close_page()
	_page = WorkerPage.new(worker, _pixel)
	_page.left.connect(refresh)
	_page.changed.connect(changed.emit)
	_scroll.visible = false
	add_child(_page)


## True when there was one.
func close_page() -> bool:
	if not is_instance_valid(_page) or _page.is_queued_for_deletion():
		return false
	_page.queue_free()
	_scroll.visible = true
	return true


func _process(_delta: float) -> void:
	for card: Dictionary in _live:
		var worker: Worker = card.worker
		var progress := worker.progress()
		card.level.text = "Level %d" % worker.level()
		card.bar.value = 1.0 if progress.needs == 0 else float(progress.have) / progress.needs
		card.done.text = "%s tree%s, %s logs" % [NumberText.short(worker.trees), "" if worker.trees == 1 else "s", NumberText.short(worker.logs)] if worker.job == WorkerJob.FOREST \
			else "%s blocks, %s ore" % [NumberText.short(worker.blocks), NumberText.short(worker.ores)]
		var trouble := _trouble(worker)
		card.job.text = trouble if trouble != "" else _job(worker)
		card.job.add_theme_color_override("font_color", SOFT_COLOR if trouble == "" else WorkerPage.WARN_COLOR)
		card.choice.visible = worker.has_choice()


func _card(worker: Worker) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = "WindowPanel"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(row)
	row.add_child(picture_of(worker, _pixel))
	var words := VBoxContainer.new()
	words.theme_type_variation = "TightBox"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	add_text(words, worker.name, NAME_COLOR)
	add_text(words, "%s, %s" % [worker.rarity_data().name, worker.trait_data().name.to_lower()], Color(worker.rarity_data().color))
	var level := add_text(words, "", PixelTheme.TEXT_COLOR)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size.y = 5 * _pixel
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_child(bar)
	var job := add_text(words, "", SOFT_COLOR)
	var done := add_text(words, "", SOFT_COLOR)
	var choice := add_text(words, "Choose a talent!", WorkerPage.DONE_COLOR)
	_live.append({"worker": worker, "level": level, "job": job, "bar": bar, "done": done, "choice": choice})
	# The whole card is a button.
	var button := Button.new()
	button.mouse_filter = Control.MOUSE_FILTER_PASS
	for state: String in ["normal", "hover", "pressed", "focus"]:
		button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	button.pressed.connect(show_page.bind(worker))
	card.add_child(button)
	return card


static func _job(worker: Worker) -> String:
	if worker.job == WorkerJob.FOREST:
		var forest: ForestRules = Session.game.area("forest")
		return "Chops %s" % forest.clearing(ForestHelpers.order(worker).clearing).where
	return "Digs in the mine" if worker.job == "mine" else "Rides the Drill" if worker.job == MineDrill.JOB else "Has no job yet"


## What is wrong in the Forest, or "".
static func _trouble(worker: Worker) -> String:
	return (Session.game.area("forest") as ForestRules).helpers.trouble_text(worker) if worker.job == WorkerJob.FOREST else ""


static func face_of(worker: Worker, pixel: int) -> Texture2D:
	return PixelTheme.enlarged(Outline.around(WorkerPicture.make(worker.color, worker.face, "stand", worker.armour()), Color.BLACK), pixel)


static func picture_of(worker: Worker, pixel: int) -> TextureRect:
	var picture := TextureRect.new()
	picture.texture = face_of(worker, pixel)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.custom_minimum_size.x = PLACE * pixel
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return picture


static func add_text(into: Control, text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.add_theme_color_override("font_color", color)
	into.add_child(label)
	return label
