class_name SurfaceList
extends ScrollContainer
## The Surface tab: a card for every open area, with its picture, its name and what is happening there.

signal area_chosen(id: String)

const STATUS_COLOR := Color(0.584, 0.624, 0.741)

var _cards := VBoxContainer.new()
var _status: Dictionary[String, Label] = {}
var _pixel := 1


func _init() -> void:
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_cards.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(_cards)


func fit(pixel: int) -> void:
	_pixel = pixel
	scroll_deadzone = 4 * pixel
	refresh()


## Makes the cards again, such as after an area opens.
func refresh() -> void:
	_status.clear()
	for card: Node in _cards.get_children():
		card.queue_free()
	for area: AreaRules in Session.game.areas:
		if area.is_open() and not AreaList.has_own_tab(area.id):
			_cards.add_child(_card(area))


func _process(_delta: float) -> void:
	for area: AreaRules in Session.game.areas:
		if _status.has(area.id):
			_status[area.id].text = area.status()


func _card(area: AreaRules) -> Button:
	var card := Button.new()
	card.icon = PixelTheme.enlarged(Art.picture(AreaList.content(area.id).picture), _pixel)
	card.text = area.title + "\n "
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.add_theme_constant_override("h_separation", 8 * _pixel)
	card.pressed.connect(func() -> void: area_chosen.emit(area.id))
	# The second line of the card, in a softer colour.
	var status := Label.new()
	status.add_theme_color_override("font_color", STATUS_COLOR)
	status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	status.offset_left = card.icon.get_width() + (PixelTheme.BUTTON_ROOM.x + 8) * _pixel
	status.offset_top = -(PixelTheme.TEXT_SIZE + PixelTheme.BUTTON_ROOM.y + 2) * _pixel
	status.offset_bottom = -PixelTheme.BUTTON_ROOM.y * _pixel
	card.add_child(status)
	_status[area.id] = status
	return card
