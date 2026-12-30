class_name MineCase
extends TestCase
## What the tests of the mine share: a mine to dig in, and quick ways to dig it.

## The blocks of a whole room.
const ROOM := 60

var _hits_done := 0


func _finger_event(at: Vector2, presses := false) -> InputEvent:
	var event: InputEventMouse = InputEventMouseButton.new() if presses else InputEventMouseMotion.new()
	if presses:
		(event as InputEventMouseButton).button_index = MOUSE_BUTTON_LEFT
		(event as InputEventMouseButton).pressed = true
	event.position = at
	return event


func _break(mine: MineRules, block: Vector2i) -> void:
	while mine.can_dig(block):
		mine.dig(block)


## A mine without ores, with these parts, and sharpened this many times.
func _with_parts(parts: Array, sharpened: int) -> MineRules:
	var mine := _mine()
	mine._luck.seed = 7
	mine.pickaxe.sharpened = sharpened
	for part: String in parts:
		mine.pickaxe.make(part)
	return mine


## A narrow shaft down from where you are.
func _shaft(mine: MineRules, rows: int) -> void:
	for row: int in rows:
		_break(mine, mine.digger + Vector2i.DOWN)


## Digs like your Worker while you hold: always the next block. False when that doesn't work out.
func _clear_room(mine: MineRules) -> bool:
	var room := mine.ground.room
	var block := MineRules.NOWHERE
	for step: int in 4000:
		if mine.ground.blocks_left() == 0:
			return true
		if not mine.can_dig(block):
			block = mine.go_on(block)
		if mine.can_dig(block):
			mine.dig(block)
			_hits_done += 1
		if mine.ground.blocks_left() > 0:
			mine.run(0.1)
		if mine.ground.room != room:
			return false
	return false


## Any block that can be dug, or NOWHERE.
func _any_block(mine: MineRules, luck: RandomNumberGenerator) -> Vector2i:
	var blocks := mine.ground.dirt_left().filter(mine.can_dig)
	return MineRules.NOWHERE if blocks.is_empty() else blocks[luck.randi_range(0, blocks.size() - 1)]


func _ore_count(mine: MineRules) -> int:
	var count := 0
	for item: String in mine.bag.items():
		count += mine.bag.amount(item)
	return count


## A mine with this seed. 0 has no ores.
func _mine(number := 0) -> MineRules:
	var game := Game.new()
	game.add_area(AreaList.make_rules("mine"))
	var mine: MineRules = game.area("mine")
	mine.set_seed(number)
	return mine


## With everything the gate needs.
func _get_ready(mine: MineRules) -> void:
	mine.gate.has_handle = true
	mine.skills.add(MineRules.SKILL, maxi(0, Skills.total_for(MineGate.needed_level()) - mine.skills.experience(MineRules.SKILL)))


## Opens the side cave of this room and takes everything. Returns the kinds of things in it.
func _empty_cave(mine: MineRules) -> Array[String]:
	var crack := mine.caves.crack()
	mine.charges.fill_all()
	mine.strike(Vector2i(crack.side, 0), Vector2i(2, crack.row))
	var kinds: Array[String] = []
	while not mine.caves.next().is_empty():
		var kind: String = mine.caves.next().kind
		if kind not in kinds:
			kinds.append(kind)
		mine.caves.do_next(mine)
	mine.caves.leave(mine)
	return kinds
