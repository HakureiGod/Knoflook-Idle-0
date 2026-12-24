class_name BookPage
extends VBoxContainer
## Your collection book: every set with its bonus, and dark shapes for what you still miss.

const DARK := Color(0.0, 0.0, 0.0, 0.55)
const PLACE := Vector2(24, 18)  # art pixels
const SPACE := 2
const FULL_COLOR := Color(0.55, 0.9, 0.5)

var _book: Book
var _name := Label.new()


func _init(book: Book, pixel: int) -> void:
	_book = book
	for id: String in Book.sets():
		var content: Dictionary = Book.sets()[id]
		var head := _add_label("%s %d/%d" % [content.name, book.count(id), content.finds.size()])
		head.add_theme_color_override("font_color", FULL_COLOR if book.is_full(id) else GameWindow.HEAD_COLOR)
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 0)
		for find: String in content.finds:
			row.add_child(_make_place(find, pixel))
		_add_label(content.text)
		add_child(row)
		var space := Control.new()
		space.custom_minimum_size.y = SPACE * pixel
		add_child(space)
	_name = _add_label("Tap a find")
	_name.add_theme_color_override("font_color", GameWindow.HEAD_COLOR)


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
	place.pressed.connect(func() -> void: _name.text = Book.find_name(find) if _book.has(find) else "Not found yet")
	return place


func _add_label(text: String) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	return label
