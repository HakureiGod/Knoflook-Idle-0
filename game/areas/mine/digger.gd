class_name MineDigger
extends RefCounted
## You on the screen: hops along the shaft, and swings the pickaxe. Only looks; the rules decide.

## You came down after the floor broke.
signal landed

const BLOCK := PixelSize.BLOCK
## Seconds for one cell, and at most for a whole way, so digging never has to wait long.
const HOP := 0.07
const LONGEST_WAY := 0.3
const GET_AWAY := 0.12
const HOP_HEIGHT := 5.0
const FALL_SPEED := 460.0  # art pixels per second
const DROP_GRAVITY := 700.0
const SWING := 0.16
const RAISED := deg_to_rad(-70.0)
const DOWN := deg_to_rad(65.0)
## What is left of a block under your feet, in art pixels lower than a whole one, by its stage.
const SINKS: Array[int] = [0, 8, 18, 28, 32]
const MIDDLE_UP := 11.0

## The feet, in art pixels of the mine.
var feet := Vector2.ZERO

var _rules: MineRules
var _way: Array[Vector2] = []
var _step_seconds := HOP
var _step := 0.0
var _from := Vector2.ZERO
var _falls_at := 0.0  # speed, only after the floor broke
var _is_dropping := false
var _swing := 1.0  # 0 at the start of a swing, 1 when it is over
var _aim := Vector2i.DOWN
var _faces_right := true
var _bodies: Dictionary[bool, Texture2D] = {}
var _pickaxe := Art.picture("prof_mining")


func _init(rules: MineRules) -> void:
	_rules = rules
	for right: bool in [false, true]:
		_bodies[right] = Outline.around(
			WorkerPicture.make("blue", 2, "right" if right else "left"), Color.BLACK)
	feet = _ground(rules.digger)


## Hops to this cell, from where the rules say you are.
func go_to(from: Vector2i, to: Vector2i) -> void:
	var cells := _rules.path(from, to)
	if cells.is_empty():
		return
	_way.clear()
	for cell: Vector2i in cells:
		_way.append(_ground(cell))
	_step_seconds = minf(HOP, LONGEST_WAY / cells.size())
	_step = 0.0
	_from = feet


## When dirt comes down in the column you are in, you jump straight to where the rules say you are.
func get_away(column: int) -> void:
	if floori(feet.x / BLOCK) != column and _rules.digger.x != column:
		return
	_way = [_ground(_rules.digger)]
	_step_seconds = GET_AWAY
	_step = 0.0
	_from = feet


func is_there() -> bool:
	return _way.is_empty() and not _is_dropping


## The floor is gone: you fall, slowly at first.
func drop() -> void:
	_way.clear()
	_is_dropping = true
	_falls_at = 0.0


func swing_at(block: Vector2i, stand: Vector2i) -> void:
	_aim = block - stand
	if _aim.x != 0:
		_faces_right = _aim.x > 0
	_swing = 0.0


func middle() -> Vector2:
	return feet - Vector2(0.0, MIDDLE_UP)


func pass_time(delta: float) -> void:
	_swing = minf(1.0, _swing + delta / SWING)
	if _way.is_empty():
		_settle(delta)
		return
	_step += delta / _step_seconds
	while _step >= 1.0 and not _way.is_empty():
		_step -= 1.0
		_from = _way.pop_front()
	if _way.is_empty():
		feet = _from
		return
	if absf(_way[0].x - _from.x) > 1.0:
		_faces_right = _way[0].x > _from.x
	feet = _from.lerp(_way[0], _step) - Vector2(0.0, sin(_step * PI) * HOP_HEIGHT)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	var body := _bodies[_faces_right]
	var at := (feet - Vector2(corner)).round()
	on.draw_texture(body, at - Vector2(floorf(body.get_width() / 2.0), body.get_height() - 1))
	# The pickaxe turns around your hand. Mirrored when you face left.
	var side := 1.0 if _faces_right else -1.0
	var eased := 1.0 - pow(1.0 - _swing, 3.0) if _swing < 1.0 else 0.0
	var turn := lerpf(RAISED, DOWN, eased) if _swing < 1.0 else deg_to_rad(15.0)
	if _swing < 1.0 and _aim == Vector2i.DOWN:
		turn += deg_to_rad(55.0)
	elif _swing < 1.0 and _aim == Vector2i.UP:
		turn -= deg_to_rad(45.0)
	on.draw_set_transform(at + Vector2(7.0 * side, -8.0), turn * side, Vector2(side, 1.0))
	on.draw_texture(_pickaxe, Vector2(-floorf(_pickaxe.get_width() / 2.0), -_pickaxe.get_height()))
	on.draw_set_transform(Vector2.ZERO)


## Drops to the ground when that got lower, such as after a hit on the block you stand on.
func _settle(delta: float) -> void:
	var goal := _ground(_rules.digger)
	feet.x = move_toward(feet.x, goal.x, FALL_SPEED * delta)
	if _is_dropping:
		_falls_at += DROP_GRAVITY * delta
		feet.y = move_toward(feet.y, goal.y, _falls_at * delta)
		if feet.y == goal.y:
			_is_dropping = false
			landed.emit()
		return
	feet.y = move_toward(feet.y, goal.y, FALL_SPEED * delta)


## Where your feet are in a cell: on what is left of the block under it, or hanging at the bottom.
func _ground(cell: Vector2i) -> Vector2:
	var below := cell + Vector2i.DOWN
	var sinks := 0 if _rules.is_open_cell(below) else SINKS[_rules.stage(below)]
	return Vector2((cell.x + 0.5) * BLOCK, (cell.y + 1) * BLOCK + sinks)
