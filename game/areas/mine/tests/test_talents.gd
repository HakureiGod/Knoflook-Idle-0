extends MineCase
## The levels and talents of your Workers.


func test_levels_give_speed_and_strength_in_turns() -> void:
	var worker := _worker("strong_arms")
	var speed := worker.speed()
	var damage := worker.damage()
	for level: int in range(2, 51):
		worker.experience = Worker.total_for(level)
		check_equal(worker.level(), level, "level")
		check((worker.speed() > speed) == (level % 2 == 0), "faster at %d" % level)
		check((worker.damage() > damage) == (level % 2 == 1), "stronger at %d" % level)
		speed = worker.speed()
		damage = worker.damage()
	check(is_equal_approx(speed, 1.75) and is_equal_approx(damage, 1.72), "at the highest level")
	worker.experience *= 2
	check(worker.level() == 50 and worker.progress().needs == 0, "no further")


func test_small_strength_counts() -> void:
	var mine := _with(["", "", "", ""], "quick_hands")
	mine.helper.worker().experience = Worker.total_for(21)
	mine.pickaxe.sharpened = 1
	var total: Array[int] = [0, 0]
	mine.helper.struck.connect(func(hit: Dictionary) -> void:
		total[0] += hit.damage
		total[1] += 1)
	for hit: int in 60:
		if mine.ground.blocks_left() < 6:
			mine.skip_rooms(1)
		mine.helper._hit()
		mine.helper.column = mine.helper._best_column()
	check(absf(float(total[0]) / total[1] - 2.6) < 0.05, "30% of 2 is not lost")


func test_choosing_and_changing() -> void:
	var worker := _worker("golden_touch")
	var bag := Bag.new()
	check(not worker.has_choice() and not worker.choose_talent(0, "whole_row", bag), "not yet")
	worker.experience = Worker.total_for(10)
	check(worker.has_choice() and not worker.choose_talent(0, "rock_throw", bag), "only what belongs here")
	check(not worker.choose_talent(1, "rock_throw", bag), "not at 20 yet")
	check(worker.choose_talent(0, "nose_for_ore", bag) and not worker.has_choice(), "the first one is free")
	check(not worker.choose_talent(0, "whole_row", bag), "changing costs gold")
	bag.add(Bag.GOLD, 60)
	check(worker.choose_talent(0, "whole_row", bag), "with gold it goes")
	check_equal(bag.amount(Bag.GOLD), 10, "paid")
	var loaded := Worker.from_data(JSON.parse_string(JSON.stringify(worker.to_data())))
	check_equal(loaded.talents, worker.talents, "saved")
	check_equal(Worker.from_data({"trait": "quick_hands"}).talents.size(), 4, "a Worker from before there were talents")


func test_every_talent_is_there() -> void:
	var content := Content.file("workers")
	for id: String in content.traits:
		var worker := _worker(id)
		for step: int in 4:
			for talent: String in worker.choices(step):
				var text := Worker.talent_text(talent)
				check("{" not in text and ".0" not in text, "%s has all its numbers" % talent)
			check(worker.choices(step)[0] != worker.choices(step)[1], "two of them")


## With every talent: rooms get done, nobody gets stuck, your column is yours, and the last block stays when it must.
func test_talents_never_break_a_room() -> void:
	for id: String in Content.file("workers").talents:
		for number: int in [3, 8]:
			var mine := _with([id, "", "", ""], "golden_touch", number)
			mine.pickaxe.sharpened = 4
			var words: Dictionary[String, bool] = {}
			mine.helper.struck.connect(func(hit: Dictionary) -> void:
				words[hit.talent] = true
				check(hit.damage > 0, "%s hits" % id)
				check(mine.arm.is_on or hit.cell.x != mine.last_column or mine.ground.dirt_left().all(func(cell: Vector2i) -> bool: return cell.x == hit.cell.x),
					"%s leaves your column alone" % id))
			for room: int in 3:
				check(_clear(mine), "%s clears a room" % id)
			mine.caves.ask_here()
			mine.arm.is_on = true
			Clock.advance([mine] as Array[AreaRules], 220.0)
			check_equal(mine.ground.blocks_left(), 1, "%s keeps the last block" % id)


func test_what_talents_do() -> void:
	var seen: Dictionary[String, int] = {}
	for id: String in ["whole_row", "rock_throw", "quick_feet", "crushing_blow", "shatter", "follow_through", "quake"]:
		var mine := _with([id, "", "", ""], "strong_arms", 5)
		mine.pickaxe.sharpened = 4
		mine.arm.is_on = true
		mine.helper.struck.connect(func(hit: Dictionary) -> void: seen[hit.talent] = seen.get(hit.talent, 0) + 1)
		Clock.advance([mine] as Array[AreaRules], 70.0)
		check(seen.has(id), "%s shows up" % id)
	var usual := _blocks_with("")
	for id: String in ["double_tap", "rhythm", "whirlwind", "second_wind", "nose_for_ore"]:
		check(_blocks_with(id) > usual, "%s is faster" % id)
	var mine := _with(["team_spirit", "", "", ""], "quick_hands")
	mine.charges.fill_all()
	check(not mine.helper.talents.is_fast(), "not by itself")
	mine.strike(MineCharges.DOWN, Vector2i(2, 0))
	check(mine.helper.talents.is_fast(), "after your power move")
	mine = _with(["gold_dust", "treasure", "lucky_vein", ""], "golden_touch", 5)
	mine.arm.is_on = true
	mine.pickaxe.sharpened = 6
	var gems: Array[String] = []
	mine.helper.found_gem.connect(func(gem: String, _at: Vector2i) -> void: gems.append(gem))
	Clock.advance([mine] as Array[AreaRules], 200.0)
	check(mine.bag.amount(Bag.GOLD) > 0 and mine.helper.worker().blocks >= 50, "gold from ore")
	check(not gems.is_empty() and mine.bag.amount(gems[0]) > 0, "and a gem")


func test_your_mine_tells_about_levels() -> void:
	var mine := _with(["", "", "", ""], "quick_hands")
	mine.helper.worker().experience = Worker.total_for(10) - 1
	var told: Array[int] = []
	mine.helper.leveled.connect(told.append)
	mine.arm.is_on = true
	Clock.advance([mine] as Array[AreaRules], 20.0)
	check_equal(told, [10] as Array[int], "once")
	check(mine.crew.has_choice(), "and there is a talent to choose")


func _blocks_with(id: String) -> int:
	var mine := _with([id, "", "", ""], "golden_touch", 5)
	mine.pickaxe.sharpened = 4
	mine.arm.is_on = true
	Clock.advance([mine] as Array[AreaRules], 60.0)
	return mine.helper.worker().blocks


## Digs a room together, and goes on to the next one.
func _clear(mine: MineRules) -> bool:
	var room := mine.ground.room
	var block := MineRules.NOWHERE
	for step: int in 900:
		if mine.caves.holds_floor():
			mine.caves.skip(mine)
		if mine.ground.room > room:
			return true
		if not mine.can_dig(block):
			block = mine.go_on(block)
		if mine.can_dig(block):
			mine.dig(block)
		Clock.advance([mine] as Array[AreaRules], 0.36)
		check(mine.is_open_cell(mine.digger) and mine.is_open_cell(mine.helper.cell()), "nobody is stuck")
	return false


func _worker(trait_id: String) -> Worker:
	var worker := Crew.make(1, 4)[0]
	worker.trait_id = trait_id
	worker.job = MineHelper.AREA
	return worker


func _with(talents: Array[String], trait_id: String, number := 0) -> MineRules:
	var mine := _mine(number)
	var worker := _worker(trait_id)
	worker.talents = talents
	mine.crew.add(worker)
	mine.helper.is_on = true
	return mine
