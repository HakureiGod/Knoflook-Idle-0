extends MineCase
## The boss in the back wall at 250 m: its hands, its attacks, and what comes before and after the fight.

const STEP := 0.02
const HEARTS := 6
const NONE := MineWallBoss.NONE


func test_the_gate_wakes_it() -> void:
	var mine := _ready_mine()
	mine.skip_rooms(41)
	check_equal(mine.arm.kept_for(), "boss", "your arm leaves the last block for you")
	check(_clear_room(mine), "clear its room")
	check(mine.wall_boss.is_here() and mine.wall_boss.is_asleep, "the gate takes your things first")
	check(mine.is_waiting() and not mine.boss.is_here(), "the shaft waits, and it is not the first boss")
	mine.run(60.0)
	check_equal(mine.wall_boss.hearts, HEARTS, "time away doesn't hurt you")
	_run(mine, 10.0)
	check_equal(mine.wall_boss.state, MineBoss.State.FIGHTING, "then it wakes up")


func test_losing_and_fighting_again() -> void:
	var mine := _fight()
	for step: int in 20000:
		if mine.wall_boss.is_over():
			break
		mine.wall_boss.run(STEP)
	check_equal(mine.wall_boss.state, MineBoss.State.LOST, "standing still doesn't work")
	check(mine.wall_boss.content().attacks.has(mine.wall_boss.worst()), "it knows what hit you")
	mine.wall_boss.leave()
	check(mine.ground.room == 41 and mine.ground.blocks_left() == 30, "new dirt in the same room")
	check(mine.deep_gate.offers_fight(), "with a button to fight again")
	mine.pickaxe.sharpened = 60
	check(_clear_room(mine), "dig there")
	check(not mine.wall_boss.is_here(), "digging doesn't wake it again")
	for time: int in 3:
		mine.run(1.0)
	check_equal(mine.ground.blocks_left(), 30, "but there is new dirt")
	var loaded := _mine()
	loaded.book.add_trophy(MineGate.TROPHY, 60.0)
	loaded.from_data(JSON.parse_string(JSON.stringify(mine.to_data())))
	check(loaded.deep_gate.has_fought, "saved")
	mine.deep_gate.fight()
	check(mine.wall_boss.is_here() and mine.ground.blocks_left() == 0, "the button does")


func test_each_attack() -> void:
	for kind: String in ["fist", "sweep", "beam", "spikes", "mirror"]:
		var hurts := int(_content().attacks[kind].hurt)
		var blocked := int(_content().attacks[kind].get("blocked", 0))
		for how: String in ["hurt", "blocked", "parried"]:
			var mine := _fight()
			var seen := _until(mine, kind)
			if kind == "mirror":
				mine.digger.x = mine.wall_boss.real_place * 2
			_answer(mine, how)
			var what := "%s %s" % [kind, how]
			check_equal(seen.filter(func(hit: Dictionary) -> bool: return hit.outcome != "missed")[0].outcome, how, what)
			check_equal(mine.wall_boss.hearts, HEARTS - {"hurt": hurts, "blocked": blocked, "parried": 0}[how], what)
			check_equal(mine.wall_boss.is_stunned(), how == "parried" and kind != "beam", "%s: a hand falls apart" % what)


func test_a_fist_follows_you_and_then_stops() -> void:
	var mine := _fight()
	var boss := mine.wall_boss
	var seen := _until(mine, "fist")
	mine.digger.x = 4
	boss.run(STEP)
	check_equal(boss.hits[0].columns, [4], "it follows")
	while boss.hits[0].in > float(_content().attacks.fist.locks) - 0.1:
		boss.run(STEP)
	check(boss.dash(-1), "away")
	_answer(mine, "nothing")
	check_equal(seen[-1].outcome, "missed", "too late for it")
	check_equal(boss.hands[boss.hands.find_custom(func(hand: Dictionary) -> bool: return hand.mode == MineWallBoss.Hand.FLOOR)].column, 4, "it lies there for a moment")


func test_a_parried_beam_goes_back() -> void:
	var mine := _fight()
	_until(mine, "beam")
	_answer(mine, "parried")
	check_equal(mine.wall_boss.most_health() - mine.wall_boss.health, mine.pickaxe.boss_power() * int(_content().attacks.beam.back), "into its own eyes")


func test_hits_stop_a_sweep() -> void:
	var mine := _fight()
	var boss := mine.wall_boss
	_until(mine, "sweep")
	mine.digger.x = 1 if boss.way > 0 else 4
	for hit: int in 3:
		check_equal(boss.attack, "sweep", "hit %d" % hit)
		boss._hurt_it(1, false)
	check_equal(boss.attack, "", "stopped")
	check_equal(boss.hearts, HEARTS, "before it got to you")


func test_there_is_always_a_place_without_spikes() -> void:
	var mine := _fight()
	for time: int in 200:
		var you := time % MineRules.COLUMNS
		var places := mine.wall_boss._spike_places(you)
		check(you in places and places.size() == 4, "where you are, and three more")
		check([clampi(you - 2, 0, 5), clampi(you + 2, 0, 5)].any(func(to: int) -> bool: return to not in places), "one flick away from %d" % you)


func test_a_beaten_hand_brings_the_face_close() -> void:
	var mine := _fight()
	var boss := mine.wall_boss
	mine.digger.x = 1
	check_equal(boss.target(), 0, "the left hand is near you")
	boss._hurt_it(100, false)
	check_equal([boss.hands[0].health, boss.health], [boss.hand_health() - 100, boss.most_health() - 100], "both feel it")
	boss._hurt_it(boss.hand_health(), false)
	check(boss.is_stunned() and boss.hands[0].mode == MineWallBoss.Hand.BROKEN, "it falls apart")
	var health := boss.health
	boss._hurt_it(10, false)
	check_equal(boss.health, health - 20, "the face takes double")
	boss.hands[1].health = 700
	_run(mine, float(_content().stun_seconds) + 0.1)
	check_equal([boss.hands[0].mode, boss.hands[0].health], [MineWallBoss.Hand.HOME, boss.hand_health()], "a whole hand again")
	check_equal(boss.hands[1].health, 700, "the other one keeps its cracks")


func test_the_mirror_trick() -> void:
	var mine := _fight()
	var boss := mine.wall_boss
	_until(mine, "mirror")
	mine.digger.x = boss.real_place * 2 + 1
	var health := boss.health
	boss._hurt_it(5, false)
	check(boss.is_stunned() and health - boss.health == 10, "the real one falls apart")
	mine = _fight()
	boss = mine.wall_boss
	var seen := _until(mine, "mirror")
	mine.digger.x = ((boss.real_place + 1) % 3) * 2
	health = boss.health
	boss._hurt_it(5, false)
	check_equal([boss.attack, boss.health], ["shards", health], "a copy throws shards")
	_answer(mine, "hurt")
	check_equal([seen[-1].kind, boss.hearts], ["shards", HEARTS - 1], "at you")


func test_half_way_it_stops() -> void:
	var mine := _fight()
	var boss := mine.wall_boss
	mine.digger.x = 1
	while not boss.is_over():
		boss._hurt_it(500, false)
	check(boss.state == MineBoss.State.WON and boss.health == boss.most_health() / 2, "for now")
	check(not mine.deep_gate.is_beaten(), "no trophy yet")
	boss.leave()
	check(mine.ground.blocks_left() == 30 and mine.deep_gate.offers_fight(), "and you dig on")


func test_a_hit_in_the_air() -> void:
	var mine := _fight()
	var boss := mine.wall_boss
	mine.charges.fill_all()
	var full := mine.charges.count()
	_until(mine, "fist")
	mine.digger.x = 2 if boss.acting == 0 else 3
	boss.hands[boss.acting].column = mine.digger.x
	for hand: Dictionary in boss.hands:
		hand.mode = MineWallBoss.Hand.ABOVE
	check_equal(boss.target(), NONE, "nothing near you")
	check(not boss.strike() and mine.charges.count() == full, "you keep your crystal")


func _content() -> Dictionary:
	return AreaList.content("mine").wall_boss


func _ready_mine() -> MineRules:
	var mine := _mine()
	mine.book.add_trophy(MineGate.TROPHY, 60.0)
	mine.pickaxe.sharpened = 60
	mine.gear.add("bronze_gear")
	for worker: Worker in Crew.make(2, 3):
		worker.experience = Worker.total_for(10)
		mine.crew.add(worker)
	return mine


## In the fight, with a small pickaxe.
func _fight() -> MineRules:
	var mine := _ready_mine()
	mine.pickaxe.sharpened = 4
	mine.skip_rooms(41)
	mine.deep_gate.fight()
	while mine.wall_boss.state != MineBoss.State.FIGHTING:
		mine.wall_boss.run(STEP)
	return mine


func _run(mine: MineRules, seconds: float) -> void:
	for step: int in roundi(seconds / STEP):
		mine.wall_boss.run(STEP)


## Lets this attack come now. The list gets what lands after that.
func _until(mine: MineRules, kind: String) -> Array[Dictionary]:
	var boss := mine.wall_boss
	boss._content = boss._content.duplicate()
	boss._content.picks = {kind: 1}
	boss._content.mirror_from = 1.0
	while boss.attack != kind:
		boss.run(STEP)
	var seen: Array[Dictionary] = []
	boss.landed.connect(seen.append)
	return seen


func _answer(mine: MineRules, how: String) -> void:
	var boss := mine.wall_boss
	if how == "blocked":
		boss.raise_shield()
	while boss.attack != "":
		if how == "parried" and boss.is_parry_time(mine.digger.x):
			boss.raise_shield()
		boss.run(STEP)
