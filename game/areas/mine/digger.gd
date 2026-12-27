class_name MineDigger
extends RefCounted
## You on the screen: leaps, hops and falls through the shaft, and swings the pickaxe. Only looks; the
## rules decide.

## You came down after the stone floor broke.
signal landed

const BLOCK := PixelSize.BLOCK
## Seconds to come up through falling dirt.
const POP := 0.15
const SINK_SPEED := 460.0  # art pixels per second, when the block under you gets lower
## A bigger step down than this is a real fall.
const FALLS_FROM := 15.0
const FLOOR_GRAVITY := 700.0
const LANDING := 4.0  # art pixels of squash
const LANDING_FOR := 0.12
const SWING := 0.16
const RAISED := deg_to_rad(-70.0)
const DOWN := deg_to_rad(65.0)
## What is left of a block under your feet, in art pixels lower than a whole one, by its stage.
const SINKS: Array[int] = [0, 8, 18, 28, 32]
const MIDDLE_UP := 11.0
const SOAR := 0.36  # seconds for the high leap of a shock
const SOAR_OVER := 70.0  # art pixels
const DASH := 0.17
const SLAM := 750.0  # speed at the start, in art pixels per second
## Shadows of yourself behind you in a power move.
const GHOSTS := 5
const GLOW_COLOR := Color("5ff2c8")
const WALK_SPEED := 150.0  # art pixels per second, in a side cave
const STEP := 14.0
const STEP_HEIGHT := 3.0
const TRAIL := 4  # pieces
const LONG_GRIP := 4.0

## The feet, in art pixels of the mine.
var feet := Vector2.ZERO

var _rules: MineRules
## The moves still to do. The first one is going on.
var _moves: Array[Dictionary] = []
var _move_for := 0.0
var _move_from := Vector2.ZERO
var _fall_speed := 0.0
var _floor_broke := false
var _rides: Callable
var _rides_for := 0.0
var _ride_from := Vector2.ZERO
## In a side cave you walk over its floor, to this place.
var _in_cave := false
var _walks_to := Vector2.ZERO
var _squash := 0.0
var _landed_for := LANDING_FOR
var _swing := 1.0  # 0 at the start of a swing, 1 when it is over
var _swing_takes := SWING
var _aim := Vector2i.DOWN
var _faces_right := true
var _bodies: Dictionary[bool, Texture2D] = {}
var _pickaxe: Texture2D
var _glow: Texture2D
var _time := 0.0
## Where your feet were just now, while a power move goes on.
var _ghosts: Array[Vector2] = []
var _leaves_ghosts := false
var _trail := Color.TRANSPARENT
## How far up the handle you hold it, in art pixels.
var _grip := 0.0


func _init(rules: MineRules) -> void:
	_rules = rules
	_dress()
	if rules.gear:
		rules.gear.changed.connect(_dress)
	feet = _ground(_cell())
	rules.pickaxe.changed.connect(_take_pickaxe)
	_take_pickaxe()


## Goes to this cell, from where the rules say you are.
## Also halfway another move: then you change your direction in the air.
func go_to(from: Vector2i, to: Vector2i) -> void:
	var here := Vector2i(floori(feet.x / BLOCK), ceili(feet.y / BLOCK) - 1)
	if not _moves.is_empty() and _rules.is_open_cell(here):
		from = here
	_start(MineMoves.plan(from, _rules.path(from, to), _rules.has_floor))


func is_riding() -> bool:
	return _rides.is_valid()


## A very high leap, to come down hard.
func soar(to: Vector2i) -> void:
	_start([{"kind": MineMoves.Kind.LEAP, "to": to, "rows": 0, "seconds": SOAR, "over": SOAR_OVER}])
	_leaves_ghosts = true


## Straight through a whole row, from one wall towards the other.
func dash(from: Vector2i, to: Vector2i) -> void:
	_start([{"kind": MineMoves.Kind.DASH, "to": from, "rows": 0, "seconds": DASH * 0.4},
		{"kind": MineMoves.Kind.DASH, "to": to, "rows": 0, "seconds": DASH}])
	_leaves_ghosts = true


## Down through a column that just broke.
func slam() -> void:
	_moves.clear()
	_fall_speed = SLAM
	_leaves_ghosts = true


func is_moving() -> bool:
	return not _moves.is_empty()


## From here on you walk through a side cave, until you leave it.
func enter_cave(at: Vector2) -> void:
	_moves.clear()
	_fall_speed = 0.0
	_leaves_ghosts = false
	_in_cave = true
	feet = at
	_walks_to = at


func walk(to_x: float, floor_y: float) -> void:
	_walks_to = Vector2(to_x, floor_y)


func is_walking() -> bool:
	return _in_cave and feet != _walks_to


func look_to(side: int) -> void:
	_faces_right = side > 0


func leave_cave() -> void:
	_in_cave = false


func is_there() -> bool:
	return not is_riding() and _moves.is_empty() and _ground(_cell()).y - feet.y < FALLS_FROM


## You are where you should be, at once.
func settle_now() -> void:
	if not _in_cave:
		stop()
		_rides = Callable()
		_fall_speed = 0.0
		_floor_broke = false
		feet = _ground(_cell())


## The floor is gone: you fall, slowly at first.
func drop() -> void:
	_moves.clear()
	_fall_speed = 0.0
	_floor_broke = true


## You come down into another room from this many blocks up.
func drop_in(blocks: float) -> void:
	_rides = Callable()
	feet = _ground(_cell()) - Vector2(0.0, blocks * BLOCK)
	drop()


## Dirt falls where you are: you pop out on top and ride down on it. height_left: how far it still has to go.
func ride(height_left: Callable) -> void:
	_moves.clear()
	_fall_speed = 0.0
	_rides = height_left
	_rides_for = 0.0
	_ride_from = feet


## The ground moved while you were on your way there.
func stop() -> void:
	_moves.clear()


## The ground under you, in art pixels of the mine. A jump doesn't change it, so the view stays calm.
func ground_height() -> float:
	if _in_cave:
		return _walks_to.y
	var cell := _cell()
	while not _rules.has_floor(cell):
		cell += Vector2i.DOWN
	return _ground(cell).y


## takes: seconds for the whole swing.
func swing_at(block: Vector2i, stand: Vector2i, takes := SWING) -> void:
	_swing_takes = takes
	_aim = block - stand
	if _aim.x != 0:
		_faces_right = _aim.x > 0
	_swing = 0.0


func middle() -> Vector2:
	return feet - Vector2(0.0, MIDDLE_UP)


func pass_time(delta: float) -> void:
	_time += delta
	if _leaves_ghosts:
		_ghosts.push_front(feet)
	_ghosts = _ghosts.slice(0, GHOSTS if _leaves_ghosts else _ghosts.size() - 1)
	_swing = minf(1.0, _swing + delta / _swing_takes)
	_landed_for += delta
	_squash = LANDING * maxf(0.0, 1.0 - _landed_for / LANDING_FOR)
	if _in_cave:
		_walk(delta)
		return
	if _rides.is_valid():
		_ride(delta)
		return
	if _moves.is_empty():
		_settle(delta)
		_leaves_ghosts = _leaves_ghosts and _fall_speed > 0.0
		return
	_move_for += delta
	while not _moves.is_empty():
		var move := _moves[0]
		var to := _ground(move.to)
		var takes: float = move.get("seconds", MineMoves.seconds(move, _move_from, to))
		if absf(to.x - _move_from.x) > 1.0:
			_faces_right = to.x > _move_from.x
		if _move_for < takes:
			var share := _move_for / takes
			feet = MineMoves.feet(move.kind, _move_from, to, share, move.get("over", MineMoves.OVER))
			_squash = maxf(_squash, 0.0) + MineMoves.squash(move.kind, share)
			return
		_move_for -= takes
		_move_from = to
		feet = to
		_moves.pop_front()
		if move.kind == MineMoves.Kind.FALL and not _rules.has_floor(move.to):
			_fall_speed = MineMoves.GRAVITY * takes  # you hit the block on your way down
		elif move.kind in [MineMoves.Kind.LEAP, MineMoves.Kind.FALL]:
			_land()


func draw(on: CanvasItem, corner: Vector2i) -> void:
	var body := _bodies[_faces_right]
	var at := (feet - Vector2(corner)).round()
	for number: int in range(_ghosts.size() - 1, -1, -1):
		var ghost := (_ghosts[number] - Vector2(corner)).round()
		var shade := GLOW_COLOR.darkened(0.15 + 0.15 * number)
		on.draw_circle(ghost - Vector2(0.0, MIDDLE_UP - 1.0), 10.0 - number * 1.6, shade)
	var size := body.get_size() + Vector2(1.0, -1.0) * roundf(_squash)
	on.draw_texture_rect(body, Rect2(at - Vector2(floorf(size.x / 2.0), size.y - 1.0), size), false)
	_draw_tool(on, at)


## The pickaxe turns around your hand. Mirrored when you face left.
func _draw_tool(on: CanvasItem, at: Vector2) -> void:
	var side := 1.0 if _faces_right else -1.0
	var hand := at + Vector2(7.0 * side, -8.0 + roundf(_squash / 2.0)) + _stretch()
	if _trail.a > 0.0 and _swing < 1.0:
		for number: int in TRAIL:
			var tip := Vector2(0.0, 4.0 + _grip - _pickaxe.get_height()).rotated(_turn(_swing - 0.09 * (number + 1)))
			var dot := float(TRAIL - number)
			on.draw_rect(Rect2((hand + tip * Vector2(side, 1.0)).round(), Vector2(dot, dot)), _trail)
	on.draw_set_transform(hand, _turn(_swing) * side, Vector2(side, 1.0))
	_draw_glow(on)
	on.draw_texture(_pickaxe, Vector2(-floorf(_pickaxe.get_width() / 2.0), _grip - _pickaxe.get_height()))
	on.draw_set_transform(Vector2.ZERO)


## Where they are now for the rules.
func _cell() -> Vector2i:
	return _rules.digger


func _dress() -> void:
	for right: bool in [false, true]:
		_bodies[right] = Outline.around(_picture("right" if right else "left"), Color.BLACK)


func _picture(look: String) -> Texture2D:
	return WorkerPicture.you(look, _rules.gear)


## With a charge ready, your pickaxe has a bright edge. More charges make it stay on longer, all of them always.
func _draw_glow(on: CanvasItem) -> void:
	var ready := _rules.charges.count()
	if ready == 0 or fmod(_time, 0.6) / 0.6 > float(ready) / _rules.charges.most():
		return
	on.draw_texture(_glow, Vector2(-floorf(_glow.get_width() / 2.0), _grip + 1.0 - _glow.get_height()))


func _take_pickaxe() -> void:
	var gem := _rules.pickaxe.worn(MinePickaxe.GEM)
	var handle := _rules.pickaxe.worn(MinePickaxe.HANDLE)
	_pickaxe = MinePickaxePicture.make(_rules.pickaxe.worn(MinePickaxe.HEAD), handle, gem, _rules.pickaxe.metal(), _rules.pickaxe.wood())
	_glow = Outline.around(_pickaxe, GLOW_COLOR)
	_trail = MinePickaxePicture.gem_color(gem)
	_grip = LONG_GRIP if _rules.pickaxe.reach() > 1 else 0.0


## How far the pickaxe is turned at this share of a swing.
func _turn(swing: float) -> float:
	if swing >= 1.0:
		return deg_to_rad(15.0)
	var turn := lerpf(RAISED, DOWN, 1.0 - pow(1.0 - maxf(0.0, swing), 3.0))
	if _aim.x == 0:
		turn += deg_to_rad(55.0) if _aim.y > 0 else deg_to_rad(-45.0)
	return turn


## With a long handle you throw your arm out to a block that is further away.
func _stretch() -> Vector2:
	var far := Vector2(_aim).length() - 1.0
	if _swing >= 1.0 or far < 0.5:
		return Vector2.ZERO
	return (Vector2(_aim).normalized() * far * BLOCK * sin(_swing * PI)).round()


func _start(moves: Array[Dictionary]) -> void:
	_moves = moves
	_move_for = 0.0
	_move_from = feet
	_fall_speed = 0.0


func _walk(delta: float) -> void:
	if feet == _walks_to:
		return
	_faces_right = _walks_to.x > feet.x if _walks_to.x != feet.x else _faces_right
	feet.x = move_toward(feet.x, _walks_to.x, WALK_SPEED * delta)
	feet.y = _walks_to.y - roundf(absf(sin((_walks_to.x - feet.x) / STEP * PI)) * STEP_HEIGHT)
	if feet.x == _walks_to.x:
		feet = _walks_to


func _ride(delta: float) -> void:
	_rides_for += delta
	var height: float = _rides.call()
	var place := _ground(_cell()) - Vector2(0.0, height)
	var share := minf(1.0, _rides_for / POP)
	feet = _ride_from.lerp(place, 1.0 - pow(1.0 - share, 2.0))
	_squash = -3.0 * (1.0 - share)
	if share >= 1.0 and height <= 0.0:
		_rides = Callable()
		_land()


## Falls to the ground, or sinks along with the block you are digging away under you.
func _settle(delta: float) -> void:
	var goal := _ground(_cell())
	feet.x = move_toward(feet.x, goal.x, SINK_SPEED * delta)
	if feet.y == goal.y:
		return
	if _fall_speed == 0.0 and not _floor_broke and goal.y - feet.y < FALLS_FROM:
		feet.y = move_toward(feet.y, goal.y, SINK_SPEED * delta)
		return
	_fall_speed += (FLOOR_GRAVITY if _floor_broke else MineMoves.GRAVITY) * delta
	feet.y = move_toward(feet.y, goal.y, _fall_speed * delta)
	_squash = minf(_squash, -2.0)
	if feet.y == goal.y:
		_fall_speed = 0.0
		_land()
		if _floor_broke:
			_floor_broke = false
			landed.emit()


func _land() -> void:
	_landed_for = 0.0
	_squash = LANDING


## Where your feet are in a cell: on what is left of the block under it, or at the bottom of an open one.
func _ground(cell: Vector2i) -> Vector2:
	var below := cell + Vector2i.DOWN
	var sinks := 0 if _rules.is_open_cell(below) else SINKS[_rules.ground.stage(below)]
	return Vector2((cell.x + 0.5) * BLOCK, (cell.y + 1) * BLOCK + sinks)
