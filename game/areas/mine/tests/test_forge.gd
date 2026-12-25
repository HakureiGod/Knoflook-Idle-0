extends MineCase
## Where the old forge is, and where tin lies.


func _enter(mine: MineRules, room: int) -> void:
	mine.skip_rooms(room - mine.ground.room)
	mine.arm.enter_room()


func test_a_cave_with_the_forge_from_45_m() -> void:
	for number: int in range(1, 8):
		var mine := _mine(number)
		mine.pickaxe.sharpened = 9
		_with_someone(mine)
		_enter(mine, 7)
		check(not mine.forge.is_near(), "not above 45 m")
		var room := 8
		while room < 13:
			_enter(mine, room)
			if not mine.caves.crack().is_empty():
				break
			room += 1
		check(room < 12, "soon there is a crack, not in room %d" % room)
		check("forge" in _empty_cave(mine), "with the forge")
		check(mine.forge.is_found() and mine.unlocks.is_open("workshop"), "the Workshop is open")
		_enter(mine, 13)
		mine.caves.ask_here()
		check("forge" not in _empty_cave(mine), "only once")


func test_the_handle_can_be_in_the_same_cave() -> void:
	var mine := _mine(3)
	_with_someone(mine)
	mine.skip_rooms(12)
	mine.caves.ask_here()
	var kinds := _empty_cave(mine)
	check("handle" in kinds and "forge" in kinds, "both")


func test_a_skipped_forge_comes_back() -> void:
	var mine := _mine(3)
	_with_someone(mine)
	var cracks := 0
	for room: int in range(8, 14):
		_enter(mine, room)
		cracks += 0 if mine.caves.crack().is_empty() else 1
	check(cracks >= 3, "again and again, %d times" % cracks)


func test_an_open_cave_is_saved() -> void:
	var mine := _mine(3)
	_with_someone(mine)
	mine.skip_rooms(9)
	mine.caves.ask_here()
	mine.charges.fill_all()
	mine.strike(Vector2i(mine.caves.crack().side, 0), Vector2i(2, mine.caves.crack().row))
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	var loaded: MineRules = game.area("mine")
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	while not loaded.caves.next().is_empty():
		loaded.caves.do_next(loaded)
	check(game.gear.has(MineForge.ANVIL), "yours")


func test_tin_only_behind_the_gate() -> void:
	var ores := MineOres.new(5, 5)
	var above := 0
	var below := 0
	for row: int in 600:
		for column: int in MineGround.COLUMNS:
			if ores.ore_at(Vector2i(column, row)) == "tin_ore":
				above += 1 if row < 96 else 0
				below += 1 if row >= 96 else 0
	check_equal(above, 0, "none above")
	check(below > 60, "enough below, %d" % below)
	var luck := RandomNumberGenerator.new()
	for number: int in 200:
		check(MineOres.pick(luck, MineOres.PLAIN, 50) != "tin_ore", "not in a chest above")


func _with_someone(mine: MineRules) -> void:
	var worker := Crew.make(1, 4)[0]
	worker.job = MineHelper.AREA
	mine.crew.add(worker)
