class_name PixelTheme
extends RefCounted
## The look of texts and buttons at the shared pixel size. One theme per pixel size, made once.

const TEXT_FONT := preload("res://assets/fonts/clear_font.woff2")
const TITLE_FONT := preload("res://assets/fonts/bigger_numbers.ttf")
## At these sizes one pixel of the letters is exactly one art pixel.
const TEXT_SIZE := 9
const TITLE_SIZE := 11
const TEXT_COLOR := Color(0.957, 0.925, 0.847)
const BAR_COLOR := Color(0.31, 0.68, 0.36)
const PANEL_COLOR := Color(0.067, 0.071, 0.094)

const BUTTON_PICTURE := "blank_card"
const BUTTON_CORNER := 8
const BUTTON_ROOM := Vector2i(9, 6)
const PRESSED_SHADE := Color(0.62, 0.66, 0.78)

static var _made: Dictionary[int, Theme] = {}


static func at(pixel: int) -> Theme:
	if not _made.has(pixel):
		_made[pixel] = _build(pixel)
	return _made[pixel]


## A picture made larger by whole pixels, for the places where Godot can't do that itself.
static func enlarged(picture: Texture2D, pixel: int) -> ImageTexture:
	var image := picture.get_image()
	image.convert(Image.FORMAT_RGBA8)
	image.resize(image.get_width() * pixel, image.get_height() * pixel, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(image)


static func _build(pixel: int) -> Theme:
	var theme := Theme.new()
	theme.default_font = TEXT_FONT
	theme.default_font_size = TEXT_SIZE * pixel
	theme.set_color("font_color", "Label", TEXT_COLOR)
	theme.set_constant("line_spacing", "Label", 3 * pixel)
	theme.set_type_variation("TitleLabel", "Label")
	theme.set_font("font", "TitleLabel", TITLE_FONT)
	theme.set_font_size("font_size", "TitleLabel", TITLE_SIZE * pixel)
	theme.set_color("font_color", "TitleLabel", Color.WHITE)

	var normal := _button_box(pixel, Color.WHITE)
	for state: String in ["normal", "hover", "disabled"]:
		theme.set_stylebox(state, "Button", normal)
	theme.set_stylebox("pressed", "Button", _button_box(pixel, PRESSED_SHADE))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	var panel := StyleBoxFlat.new()
	panel.bg_color = PANEL_COLOR
	panel.set_content_margin_all(4 * pixel)
	theme.set_stylebox("panel", "PanelContainer", panel)
	theme.set_type_variation("WindowPanel", "PanelContainer")
	theme.set_stylebox("panel", "WindowPanel", _button_box(pixel, Color.WHITE))
	for part: String in ["background", "fill"]:
		var bar := StyleBoxFlat.new()
		bar.bg_color = BAR_COLOR if part == "fill" else PANEL_COLOR
		theme.set_stylebox(part, "ProgressBar", bar)
	for direction: String in ["h_separation", "v_separation"]:
		theme.set_constant(direction, "GridContainer", 4 * pixel)
	theme.set_type_variation("TightBox", "VBoxContainer")
	theme.set_constant("separation", "TightBox", 0)
	for box: String in ["VBoxContainer", "HBoxContainer"]:
		theme.set_constant("separation", box, 4 * pixel)
	return theme


static func _button_box(pixel: int, shade: Color) -> StyleBoxTexture:
	var box := StyleBoxTexture.new()
	box.texture = enlarged(Art.picture(BUTTON_PICTURE), pixel)
	box.set_texture_margin_all(BUTTON_CORNER * pixel)
	box.content_margin_left = BUTTON_ROOM.x * pixel
	box.content_margin_right = BUTTON_ROOM.x * pixel
	box.content_margin_top = BUTTON_ROOM.y * pixel
	box.content_margin_bottom = BUTTON_ROOM.y * pixel
	box.modulate_color = shade
	return box
