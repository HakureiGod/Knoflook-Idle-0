extends TestCase
## The pictures: every line in content/art.json points at a real picture on its sheet.


func test_every_picture_is_on_its_sheet() -> void:
	var names: Dictionary[String, bool] = {}
	check(not Art.sheets().is_empty(), "there are sheets")
	for sheet: Dictionary in Art.sheets():
		var texture: Texture2D = load(Art.SHEET_FOLDER + str(sheet.id) + ".png")
		check(texture != null, "%s has a sheet" % sheet.id)
		var image := texture.get_image()
		var whole := Rect2i(Vector2i.ZERO, image.get_size())
		var pictures: Dictionary = sheet.pictures
		for name: String in pictures:
			var entry: Dictionary = pictures[name]
			var region := Art.region(entry)
			check(not names.has(name), "%s is used once" % name)
			names[name] = true
			check(whole.encloses(region), "%s lies on the sheet" % name)
			check(not image.get_region(region).is_invisible(), "%s is not empty" % name)
			check(entry.from in Art.MADE_BY, "%s says who made it" % name)


## Pixel art has no half see-through pixels.
func test_no_smoothed_edges() -> void:
	for sheet: Dictionary in Art.sheets():
		var texture: Texture2D = load(Art.SHEET_FOLDER + str(sheet.id) + ".png")
		var image := texture.get_image()
		image.convert(Image.FORMAT_RGBA8)
		var data := image.get_data()
		var smooth := 0
		for at: int in range(3, data.size(), 4):
			if data[at] != 0 and data[at] != 255:
				smooth += 1
		check_equal(smooth, 0, "half see-through pixels on %s" % sheet.id)


func test_pictures_are_found_by_name() -> void:
	var ore := Art.picture("ore_copper")
	check(ore != null, "the copper ore is there")
	check_equal(ore.get_size(), Vector2(9, 10), "its size")


func test_the_board_finds_a_tapped_picture() -> void:
	var board := ArtBoard.new()
	board.lay_out(1080, 5)
	var place: Dictionary = board._places[3]
	var rect: Rect2i = place.rect
	check_equal(board.name_at(Vector2(rect.get_center() * 5)), place.name, "the picture under the finger")
	for other: Dictionary in board._places:
		var other_rect: Rect2i = other.rect
		check(other_rect.end.x * 5 <= 1080, "%s fits on the screen" % other.name)
	board.free()
