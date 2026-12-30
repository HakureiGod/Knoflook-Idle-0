class_name AlbumPage
extends VBoxContainer
## The Worker album: a row for each rarity, with dark shapes for who you never had. Tap one to read their trait.

const PLACE := Vector2(24, 23)  # art pixels

var _album: Album
var _name := Label.new()


func _init(album: Album, pixel: int) -> void:
	_album = album
	theme_type_variation = "TightBox"
	for rarity: String in Content.file("workers").rarities:
		var data: Dictionary = Content.file("workers").rarities[rarity]
		var head := "%s %d/%d" % [data.name, album.count(rarity), Crew.traits_for(rarity).size()]
		_add_label(self, head + (", full: +%d%%" % Album.bonus(rarity) if album.is_full(rarity) else ""), Color(data.color))
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 0)
		for id: String in Crew.traits_for(rarity):
			row.add_child(_make_place(rarity, id, pixel))
		add_child(row)
	_name = _add_label(self, "Workers learn %d%% faster. Fill a row for more" % album.percent(), PixelTheme.TEXT_COLOR)
	_name.autowrap_mode = TextServer.AUTOWRAP_WORD


func _make_place(rarity: String, id: String, pixel: int) -> Button:
	var first := _album.first(rarity, id)
	var place := Button.new()
	place.flat = true
	place.custom_minimum_size = PLACE * pixel
	var picture := TextureRect.new()
	picture.texture = PixelTheme.enlarged(WorkerPicture.make(first.get("color", "blue"), first.get("face", 1), "stand"), pixel)
	picture.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.self_modulate = BookPage.DARK if first.is_empty() else Color.WHITE
	place.add_child(picture)
	for state: String in ["normal", "hover", "pressed", "focus", "disabled"]:
		place.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	place.pressed.connect(func() -> void: _name.text = tells(rarity, id))
	return place


## What a tap on this one says.
func tells(rarity: String, id: String) -> String:
	var who := Worker.new()
	who.rarity = rarity
	who.trait_id = id
	var first := _album.first(rarity, id)
	return "%s: %s. %s" % [who.trait_data().name, who.trait_text(), "Not found yet" if first.is_empty() else "First: %s" % first.name]


static func _add_label(into: Control, text: String, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	into.add_child(label)
	return label
