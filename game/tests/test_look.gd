extends TestCase
## The shared pixel size, the mine wall and the forest clearing of the look test.


func test_pixels_are_whole_and_six_blocks_fit() -> void:
	for screen: Vector2i in [Vector2i(1080, 2340), Vector2i(720, 1280), Vector2i(1440, 3120),
			Vector2i(1080, 1920), Vector2i(412, 915)]:
		var pixel := PixelSize.on(screen)
		check(PixelSize.MINE_WIDTH * pixel <= screen.x, "6 blocks fit on %s" % screen)
	check(PixelSize.on(Vector2i(1080, 2340)) == 5, "a 1080 wide phone gets 5 by 5, as in the old game")


func test_blocks_get_darker_further_down() -> void:
	var wall := MineWall.new(LookScreen.content().mine)
	var found: Array[String] = []
	for row: int in [5, 6, 12, 19]:
		found.append(wall.picture_at(0, row).trim_suffix("_1").trim_suffix("_2").trim_suffix("_3"))
	check(found == ["blocks_top", "blocks_under", "blocks_deep", "blocks_deepest"], "got %s" % [found])
	wall.free()


func test_every_mine_picture_exists() -> void:
	var data: Dictionary = LookScreen.content().mine
	var wall := MineWall.new(data)
	for row: int in wall.rows:
		for column: int in MineWall.COLUMNS:
			var picture := wall.picture_at(column, row)
			check(picture.is_empty() or Art.picture(picture) != null, "%s is missing" % picture)
	for ore: Dictionary in data.ores:
		check(Art.picture(ore.picture) != null, "%s is missing" % ore.picture)
	wall.free()


func test_clearing_is_whole_and_workers_stay_on_land() -> void:
	var data: Dictionary = LookScreen.content().clearing
	var map := GroundMap.new(data)
	check(map.errors.is_empty(), "map: %s" % [map.errors])
	var luck := RandomNumberGenerator.new()
	luck.seed = 1
	for worker: Dictionary in data.workers:
		var wanderer := Wanderer.new(map, Vector2i(int(worker.at[0]), int(worker.at[1])), luck)
		var wrong := 0
		for step: int in 1200:
			wanderer.step(0.05)
			if not map.can_walk(floori(wanderer.foot.x), floori(wanderer.foot.z)):
				wrong += 1
		check(wrong == 0, "the %s Worker left the land" % worker.color)


func test_finger_glide_stops() -> void:
	var drag := FingerDrag.new()
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	drag.read(press)
	var move := InputEventMouseMotion.new()
	move.relative = Vector2(0.0, 40.0)
	drag.read(move)
	check(drag.take(0.016) == Vector2(0.0, 40.0), "the view follows the finger exactly")
	press.pressed = false
	drag.read(press)
	check(drag.take(0.016).y > 0.0, "it glides on")
	for step: int in 600:
		drag.take(0.016)
	check(drag.take(0.016) == Vector2.ZERO, "and stops")


func test_looks_only_change_known_settings() -> void:
	check(Looks.all().size() == 6, "the old look and five new ones")
	for look: Dictionary in Looks.all():
		for part: String in look:
			if part == "name":
				continue
			check(part in ["mine", "back", "forest"], "%s: %s is a place" % [look.name, part])
			for setting: String in look[part]:
				check(Looks.PLAIN.has(setting), "%s: %s is a setting" % [look.name, setting])


func test_next_look_goes_round() -> void:
	var before := Looks.chosen
	Looks.chosen = 0
	for look: int in Looks.all().size():
		Looks.next()
	check(Looks.chosen == 0, "after the last look comes the first")
	Looks.chosen = before


func test_lit_trees_keep_their_shape() -> void:
	for picture: String in TreeLight.LEAVES:
		var plain := Art.picture(picture).get_image()
		var lit := TreeLight.lit(picture).get_image()
		var changed := 0
		for y: int in plain.get_height():
			for x: int in plain.get_width():
				check((plain.get_pixel(x, y).a > 0.5) == (lit.get_pixel(x, y).a > 0.5), "%s keeps its edge" % picture)
				changed += int(not plain.get_pixel(x, y).is_equal_approx(lit.get_pixel(x, y)))
		check(changed > 20, "%s has light on it" % picture)
