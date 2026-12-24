class_name ArtBoard
extends Control
## Draws every picture in rows under its sheet's title, with a coloured line that says who made it.
## All sizes here are art pixels times `pixel`, so every picture has the same pixel size.

signal picture_tapped(name: String, entry: Dictionary)

const LINE_COLORS: Dictionary[String, Color] = {
	"yours": Color(0.39, 0.78, 0.3),
	"changed": Color(0.17, 0.62, 0.96),
	"placeholder": Color(0.95, 0.6, 0.2),
}
const TITLE_COLOR := Color(0.957, 0.925, 0.847)
const FONT_SIZE := 9
const MARGIN := 6
const GAP := 6
const TITLE_HEIGHT := 18
## A finger that moves further than this is scrolling, not tapping.
const MOVED := 4
## A line of letters in each of the old game's own fonts.
const FONTS: Dictionary[String, Font] = {
	"BiggerNumbers": preload("res://assets/fonts/bigger_numbers.ttf"),
	"BigFont": preload("res://assets/fonts/big_font.ttf"),
	"SmallFont": preload("res://assets/fonts/small_font.ttf"),
}
const FONT_SIZES: Dictionary[String, int] = {"BiggerNumbers": 11, "BigFont": 9, "SmallFont": 7}
const FONT_LINES: Array[String] = ["ABCDEFGHIJKLM", "NOPQRSTUVWXYZ", "0123456789"]

var _pixel := 1
var _places: Array[Dictionary] = []
var _titles: Array[Dictionary] = []
var _font_top := 0
var _chosen := ""
var _pressed_at := Vector2.ZERO


## Lays everything out for this width, both in screen pixels.
func lay_out(width: int, pixel: int) -> void:
	_pixel = pixel
	_places.clear()
	_titles.clear()
	var right := floori(float(width) / pixel) - MARGIN
	var top := MARGIN
	for sheet: Dictionary in Art.sheets():
		_titles.append({"text": sheet.title, "at": Vector2i(MARGIN, top)})
		top = _lay_out_sheet(sheet, top + TITLE_HEIGHT, right) + GAP * 2
	_titles.append({"text": "Letters", "at": Vector2i(MARGIN, top)})
	_font_top = top + TITLE_HEIGHT
	var fonts_height := 0
	for font_name: String in FONTS:
		fonts_height += (FONT_SIZES[font_name] + GAP) * FONT_LINES.size() + GAP
	custom_minimum_size = Vector2(width, (_font_top + fonts_height + MARGIN) * pixel)
	queue_redraw()


## The picture at this spot of the board (in screen pixels), or an empty name.
func name_at(spot: Vector2) -> String:
	var art_spot := Vector2i((spot / _pixel).floor())
	for place: Dictionary in _places:
		var rect: Rect2i = place.rect
		if rect.grow(2).has_point(art_spot):
			return place.name
	return ""


func _lay_out_sheet(sheet: Dictionary, top: int, right: int) -> int:
	var pictures: Dictionary = sheet.pictures
	var row: Array[Dictionary] = []
	var x := MARGIN
	var height := 0
	for picture_name: String in pictures:
		var entry: Dictionary = pictures[picture_name]
		var picture_size := Art.region(entry).size
		if x > MARGIN and x + picture_size.x > right:
			_stand_on_line(row, top + height)
			top += height + GAP
			row.clear()
			x = MARGIN
			height = 0
		var place := {"name": picture_name, "entry": entry, "rect": Rect2i(Vector2i(x, 0), picture_size)}
		row.append(place)
		_places.append(place)
		x += picture_size.x + GAP
		height = maxi(height, picture_size.y)
	_stand_on_line(row, top + height)
	return top + height


func _stand_on_line(row: Array[Dictionary], bottom: int) -> void:
	for place: Dictionary in row:
		var rect: Rect2i = place.rect
		rect.position.y = bottom - rect.size.y
		place.rect = rect


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		_pressed_at = click.global_position
		return
	if click.global_position.distance_to(_pressed_at) > MOVED * _pixel:
		return  # the finger was scrolling
	_chosen = name_at(click.position)
	queue_redraw()
	for place: Dictionary in _places:
		if place.name == _chosen:
			picture_tapped.emit(_chosen, place.entry)


func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(_pixel, _pixel))
	for place: Dictionary in _places:
		var rect: Rect2i = place.rect
		var entry: Dictionary = place.entry
		if place.name == _chosen:
			draw_rect(rect.grow(2), Color(1, 1, 1, 0.25))
		draw_texture_rect(Art.picture(place.name), rect, false)
		draw_rect(Rect2i(rect.position.x, rect.end.y + 1, rect.size.x, 1), LINE_COLORS[entry.from])
	# Letters are drawn at their real size: scaling them would blur them.
	draw_set_transform(Vector2.ZERO)
	var font := get_theme_default_font()
	for title: Dictionary in _titles:
		var at: Vector2i = title.at
		draw_string(font, Vector2(at.x, at.y + 10) * _pixel, title.text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE * _pixel, TITLE_COLOR)
	var baseline := _font_top
	for font_name: String in FONTS:
		for line: String in FONT_LINES:
			baseline += FONT_SIZES[font_name]
			draw_string(FONTS[font_name], Vector2(MARGIN, baseline) * _pixel, line,
				HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZES[font_name] * _pixel)
			baseline += GAP
		baseline += GAP
