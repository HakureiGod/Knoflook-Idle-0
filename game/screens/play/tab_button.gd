class_name TabButton
extends Button
## A tab at the bottom: a picture with a word under it, and a red dot when there is something new.

const NARROW := 4  # art pixels
const DOT := 5  # in art pixels
const DOT_COLOR := Color(0.9, 0.2, 0.2)
const CHOSEN_COLOR := Color(0.949, 0.788, 0.298)

var _art: Texture2D
var _dot := TextureRect.new()


## part: only this part of the picture, or all of it.
func _init(word: String, picture: String, part := Rect2i()) -> void:
	text = word
	_art = Art.picture(picture) if picture != "" else null
	if part.has_area():
		_art = ImageTexture.create_from_image(_art.get_image().get_region(part))
	icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dot.visible = false
	add_child(_dot)


func set_picture(picture: Texture2D) -> void:
	_art = picture


## A light line around the picture, for one that is too dark to see.
func outline_picture() -> void:
	_art = Outline.around(_art, PixelTheme.TEXT_COLOR)


func fit(pixel: int) -> void:
	icon = PixelTheme.enlarged(_art, pixel) if _art else null
	_dot.texture = PixelTheme.enlarged(dot_picture(), pixel)
	_dot.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_dot.position += Vector2(-6, 6) * pixel


func show_chosen(chosen: bool) -> void:
	for state: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		add_theme_color_override(state, CHOSEN_COLOR if chosen else PixelTheme.TEXT_COLOR)


## Less room beside the word, so more of them fit in a row.
func make_narrow(pixel: int, room := NARROW) -> void:
	make_box_narrow(self, pixel, room)


static func make_box_narrow(button: Button, pixel: int, room := NARROW) -> void:
	if not button.is_node_ready():
		await button.ready
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		button.remove_theme_stylebox_override(state)
		var box: StyleBox = button.get_theme_stylebox(state).duplicate()
		box.content_margin_left = room * pixel
		box.content_margin_right = room * pixel
		button.add_theme_stylebox_override(state, box)


func show_dot(shown: bool) -> void:
	_dot.visible = shown


static func dot_picture() -> ImageTexture:
	var image := Image.create_empty(DOT, DOT, false, Image.FORMAT_RGBA8)
	image.fill_rect(Rect2i(1, 0, DOT - 2, DOT), DOT_COLOR)
	image.fill_rect(Rect2i(0, 1, DOT, DOT - 2), DOT_COLOR)
	return ImageTexture.create_from_image(image)
