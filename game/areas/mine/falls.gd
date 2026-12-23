class_name MineFalls
extends RefCounted
## The show when dirt comes down: it trembles, falls block by block, and lands with a squash.
## The rules have already moved the blocks; this only shows them on their way.

## count: how many blocks came down together. is_first: the lowest one, which hits hardest.
signal landed(count: int, is_first: bool)

const BLOCK := PixelSize.BLOCK
const GRAVITY := 1000.0  # art pixels per second, per second
const NEXT_AFTER := 0.05  # seconds between one block and the one above it
const SQUASH := 5.0
const SQUASH_FOR := 0.14
## Blocks further up are out of sight, and move along with the last one.
const MOST_SHOWN := 16
const TRICKLE_CHANCE := 14.0  # per second

var _rules: MineRules
var _wall: MineWall
var _bits: MineBits
## Each: {column, by, rows, time, landed}
var _falls: Array[Dictionary] = []


func _init(rules: MineRules, wall: MineWall, bits: MineBits) -> void:
	_rules = rules
	_wall = wall
	_bits = bits
	rules.fell.connect(_on_fell)


func is_falling(column: int) -> bool:
	return _falls.any(func(fall: Dictionary) -> bool: return fall.column == column)


func pass_time(delta: float) -> void:
	var moving: Dictionary[Vector2i, Dictionary] = {}
	for column: int in MineRules.COLUMNS:
		if _rules.is_loose(column) and not is_falling(column):
			_tremble(column, delta, moving)
	if _rules.floor_cracks() > 0.0:
		var row := _rules.ground.floor_row()
		for column: int in MineRules.COLUMNS:
			moving[Vector2i(column, row)] = {"offset": Vector2(0.0, randi_range(0, 1)), "squash": 0.0}
	for fall: Dictionary in _falls:
		fall.time += delta
		_move(fall, moving)
	_falls = _falls.filter(func(fall: Dictionary) -> bool: return not fall.done)
	_wall.move_blocks(moving)


func _on_fell(fall: Dictionary) -> void:
	if not fall.rows.is_empty():
		_falls.append({"column": fall.column, "by": fall.by, "rows": fall.rows, "time": 0.0, "landed": 0, "done": false})


func _tremble(column: int, delta: float, moving: Dictionary[Vector2i, Dictionary]) -> void:
	var bottom := _rules.hanging(column)
	if bottom == MineGround.NONE:
		return
	for number: int in MOST_SHOWN:
		var cell := Vector2i(column, bottom - number)
		if not _rules.ground.is_solid(cell):
			break
		moving[cell] = {"offset": Vector2(randi_range(-1, 1), 0.0), "squash": 0.0}
	if randf() < TRICKLE_CHANCE * delta:
		_bits.trickle(Vector2i(column, bottom), Art.picture("blocks_under_1"))


func _move(fall: Dictionary, moving: Dictionary[Vector2i, Dictionary]) -> void:
	var height := float(fall.by * BLOCK)
	var falls_for := sqrt(2.0 * height / GRAVITY)
	var count: int = fall.rows.size()
	var still := true
	for number: int in count:
		var time: float = fall.time - NEXT_AFTER * mini(number, MOST_SHOWN)
		var after := time - falls_for
		if after >= SQUASH_FOR:
			continue
		still = false
		var cell := Vector2i(fall.column, fall.rows[number])
		if after < 0.0:
			var fallen := 0.5 * GRAVITY * pow(maxf(0.0, time), 2.0)
			moving[cell] = {"offset": Vector2(0.0, roundf(fallen - height)), "squash": 0.0}
		else:
			moving[cell] = {"offset": Vector2.ZERO, "squash": roundf(SQUASH * sin(after / SQUASH_FOR * PI))}
		if number >= fall.landed and after >= 0.0 and number < MOST_SHOWN:
			fall.landed = number + 1
			_bits.landing(cell, 1.0 if number == 0 else 0.0)
			landed.emit(count, number == 0)
	fall.done = still
