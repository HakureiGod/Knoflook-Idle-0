class_name BookPage
extends VBoxContainer
## Your collection book: every set with its bonus, dark shapes for what you still miss, and your trophies.

## You want to fight this boss again.
signal fight_wanted(boss: String)

const DARK := Color(0.0, 0.0, 0.0, 0.55)
const PLACE := Vector2(24, 15)  # art pixels
const MOST_HEIGHT := 0.5  # of the screen, then it scrolls
const FULL_COLOR := Color(0.55, 0.9, 0.5)

var _book: Book
var _name := Label.new()
var _scroll := ScrollContainer.new()
var _rows := VBoxContainer.new()


## can_fight: not while you are busy with something else in the mine.
func _init(book: Book, pixel: int, can_fight: bool) -> void:
	_book = book
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.scroll_deadzone = 4 * pixel
	_rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.add_child(_rows)
	add_child(_scroll)
	for boss: String in Book.trophies():
		if book.has_trophy(boss):
			_add_trophy(boss, pixel, can_fight)
	for id: String in Book.sets():
		if not book.is_known(id):
			continue
		var content: Dictionary = Book.sets()[id]
		var head := _add_label("%s %d/%d" % [content.name, book.count(id), content.finds.size()])
		head.add_theme_color_override("font_color", FULL_COLOR if book.is_full(id) else GameWindow.HEAD_COLOR)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 0)
		for find: String in content.finds:
			row.add_child(_make_place(find, pixel))
		_add_label(content.text)
		_rows.add_child(row)
	_name = _add_label("Tap a find")
	_name.reparent(self, false)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD
	_name.add_theme_color_override("font_color", GameWindow.HEAD_COLOR)


func _add_trophy(boss: String, pixel: int, can_fight: bool) -> void:
	var trophy := _book.trophy(boss)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 5 * pixel)
	var picture := TextureRect.new()
	picture.texture = PixelTheme.enlarged(Art.picture(Book.trophies()[boss].picture), pixel)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(picture)
	_rows.add_child(row)
	var words := _add_label("%s\nBest %s, %d win%s" % [Book.trophies()[boss].name, NumberText.clock(trophy.best),
		trophy.wins, "" if trophy.wins == 1 else "s"])
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	words.reparent(row)
	var again := Button.new()
	again.text = "Fight"
	again.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	again.disabled = not can_fight
	again.modulate.a = 1.0 if can_fight else 0.4
	again.pressed.connect(fight_wanted.emit.bind(boss))
	row.add_child(again)


func _make_place(find: String, pixel: int) -> Button:
	var place := Button.new()
	place.flat = true
	place.custom_minimum_size = PLACE * pixel
	var picture := TextureRect.new()
	picture.texture = PixelTheme.enlarged(Art.picture(find), pixel)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.self_modulate = Color.WHITE if _book.has(find) else DARK
	place.add_child(picture)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		place.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	place.pressed.connect(func() -> void: _tell(find))
	return place


func _process(_delta: float) -> void:
	_scroll.custom_minimum_size.y = minf(_rows.get_combined_minimum_size().y, get_viewport_rect().size.y * MOST_HEIGHT)


func _tell(find: String) -> void:
	_name.text = "Not found yet"
	if _book.has(find):
		_name.text = Book.find_name(find) + ("\n" + Book.text_of(find) if Book.text_of(find) != "" else "")


func _add_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rows.add_child(label)
	return label
