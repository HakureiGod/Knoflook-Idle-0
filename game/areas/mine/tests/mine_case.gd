class_name MineCase
extends TestCase
## What the tests of the mine share: a mine to dig in, and quick ways to dig it.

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


## Digs like a player who touches whatever is left. False when that doesn't work out.
func _clear_room(mine: MineRules, from_top := false) -> bool:
	var room := mine.ground.room
	for hit: int in 2000:
		if mine.ground.blocks_left() == 0:
			return true
		var touched := MineRules.NOWHERE
		for row: int in range(mine.ground.top(), mine.ground.floor_row()):
			for column: int in MineRules.COLUMNS:
				if mine.can_dig(Vector2i(column, row)) and (touched == MineRules.NOWHERE or not from_top):
					touched = Vector2i(column, row)
		mine.dig(mine.meant_by(touched))
		_hits_done += 1
		if mine.ground.blocks_left() > 0:
			mine.run(0.2)
		if mine.ground.room != room:
			return false
	return false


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
