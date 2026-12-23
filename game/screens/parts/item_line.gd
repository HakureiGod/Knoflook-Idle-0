class_name ItemLine
extends HBoxContainer
## One line with an item's picture, its name and a number, or only the picture and the number.

## Every picture gets a place this wide, so the names line up, in art pixels.
const PLACE_WIDTH := 14

var _place := CenterContainer.new()
var _picture := TextureRect.new()
var _name := Label.new()
var _number := Label.new()
var _art: Texture2D


func _init(item: String, with_name := true) -> void:
	_art = Art.picture(Content.item(item).get("picture", "ore_copper"))
	_picture.texture = _art
	_name.text = Content.item_name(item)
	_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_name.visible = with_name
	_picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_SCALE
	_place.add_child(_picture)
	for part: Control in [_place, _name, _number]:
		add_child(part)


func show_number(text: String) -> void:
	_number.text = text


func color_number(color: Color) -> void:
	_number.add_theme_color_override("font_color", color)


## The picture in whole pixels of the shared size.
func fit(pixel: int) -> void:
	_place.custom_minimum_size.x = PLACE_WIDTH * pixel
	_picture.custom_minimum_size = _art.get_size() * pixel
