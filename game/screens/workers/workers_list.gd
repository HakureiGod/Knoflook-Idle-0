class_name WorkersList
extends ScrollContainer
## The Workers tab: a card for everyone in your crew, with their face, trait, level and job.

const PLACE := 26  # art pixels, for the picture
const SOFT_COLOR := Color(0.584, 0.624, 0.741)
const NAME_COLOR := Color(0.949, 0.788, 0.298)

var _cards := VBoxContainer.new()
var _pixel := 1
## What changes while you look: {worker, level, bar, done}.
var _live: Array[Dictionary] = []


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_cards)


func fit(pixel: int) -> void:
	_pixel = pixel
	scroll_deadzone = 4 * pixel
	refresh()


## Makes the cards again, such as after someone joins.
func refresh() -> void:
	_live.clear()
	for card: Node in _cards.get_children():
		card.queue_free()
	for worker: Worker in Session.game.crew.workers:
		_cards.add_child(_card(worker))
	var home := Session.game.crew.at_home
	if not home.is_empty():
		var names := " and ".join(home.map(func(worker: Worker) -> String: return worker.name))
		_text(_cards, "%s went home. Later you can hire them." % names, SOFT_COLOR)


func _process(_delta: float) -> void:
	for card: Dictionary in _live:
		var worker: Worker = card.worker
		card.level.text = "Level %d" % worker.level()
		card.bar.value = worker.level_share()
		card.done.text = "%s blocks, %s ore" % [NumberText.short(worker.blocks), NumberText.short(worker.ores)]


func _card(worker: Worker) -> Control:
	var card := PanelContainer.new()
	card.theme_type_variation = "WindowPanel"
	card.mouse_filter = Control.MOUSE_FILTER_PASS
	var row := HBoxContainer.new()
	card.add_child(row)
	var picture := TextureRect.new()
	picture.texture = PixelTheme.enlarged(Outline.around(WorkerPicture.make(worker.color, worker.face, "stand"), Color.BLACK), _pixel)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.custom_minimum_size.x = PLACE * _pixel
	row.add_child(picture)
	var words := VBoxContainer.new()
	words.theme_type_variation = "TightBox"
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(words)
	_text(words, worker.name, NAME_COLOR)
	_text(words, worker.rarity_data().name, Color(worker.rarity_data().color))
	_text(words, "%s: %s" % [worker.trait_data().name, worker.trait_data().text.to_lower()], PixelTheme.TEXT_COLOR)
	var level := _text(words, "", PixelTheme.TEXT_COLOR)
	var bar := ProgressBar.new()
	bar.max_value = 1.0
	bar.step = 0.001
	bar.show_percentage = false
	bar.custom_minimum_size.y = 5 * _pixel
	words.add_child(bar)
	_text(words, "Digs in the mine" if worker.job == "mine" else "Has no job yet", SOFT_COLOR)
	_live.append({"worker": worker, "level": level, "bar": bar, "done": _text(words, "", SOFT_COLOR)})
	return card


func _text(into: Control, text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD
	label.add_theme_color_override("font_color", color)
	into.add_child(label)
	return label
