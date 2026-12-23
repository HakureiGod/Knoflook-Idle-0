class_name MineView
extends AreaView
## The mine on the screen: tap or hold to dig, drag to look back.

const BLOCK := PixelSize.BLOCK
## A finger that stays this long without moving starts digging, in seconds. Shorter is a tap.
const HOLD_FROM := 0.18
## Where you are on the screen, as a share of its height.
const EYES := 0.42
const FOLLOWS := 7.0  # higher follows faster
const LOOK_ABOVE := 6  # rows
const LOOK_BELOW := 4
const SHAKE := 0.12
const VIBRATE := 12  # milliseconds

enum Finger { UP, WAITING, HOLDING, LOOKING }

var _wall: MineWall
var _digger: MineDigger
var _bits: MineBits
var _front := Node2D.new()

var _finger := Finger.UP
var _finger_at := Vector2.ZERO
var _finger_for := 0.0
## The next hit to do: {block, wait}. {} for none.
var _next: Dictionary = {}
var _rest := 0.0  # until you can hit again
var _camera := 0.0
var _looked_away := 0.0
var _glide := FingerDrag.new()
var _shake := 0.0


func set_rules(area_rules: AreaRules) -> void:
	super(area_rules)
	_wall = MineWall.new(rules)
	_digger = MineDigger.new(rules)
	_bits = MineBits.new(rules)
	view.add_world(_wall)
	view.add_world(_front)
	_front.draw.connect(func() -> void:
		_bits.draw(_front, _corner())
		_digger.draw(_front, _corner()))


func _fit_world(world_size: Vector2i) -> void:
	_wall.fit(world_size)
	_camera = _camera_goal()


func _gui_input(event: InputEvent) -> void:
	_glide.read(event)
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT:
		_finger_at = button.position
		if button.pressed:
			_finger = Finger.WAITING
			_finger_for = 0.0
			_pressed_at = button.position
		else:
			if _finger == Finger.WAITING:
				_want(rules.tap_seconds())
			_finger = Finger.UP
	var motion := event as InputEventMouseMotion
	if motion and _finger != Finger.UP:
		_finger_at = motion.position
		if _finger == Finger.WAITING and _finger_at.distance_to(_pressed_at) > TAP_ROOM * pixel:
			_finger = Finger.LOOKING


func _process(delta: float) -> void:
	_rest = maxf(0.0, _rest - delta)
	_finger_for += delta
	if _finger == Finger.WAITING and _finger_for >= HOLD_FROM:
		_finger = Finger.HOLDING
	if _finger == Finger.HOLDING and _next.is_empty() and _rest <= 0.0:
		_want(rules.hold_seconds())
	_dig_when_ready()
	_digger.pass_time(delta)
	_bits.pass_time(delta)
	_move_camera(delta)
	_shake = maxf(0.0, _shake - delta)
	_wall.look_from(_corner())
	_wall.light([_digger.middle()])
	_front.queue_redraw()


## Remembers one hit on the block under your finger, and walks there.
func _want(wait: float) -> void:
	var block: Vector2i = rules.meant_by(_cell_at(_finger_at))
	if block == MineRules.NOWHERE:
		return
	_next = {"block": block, "wait": wait}
	_looked_away = 0.0


func _dig_when_ready() -> void:
	if _next.is_empty() or _rest > 0.0 or not _digger.is_there():
		return
	var block: Vector2i = _next.block
	if not rules.can_dig(block):
		_next = {}
		return
	var stand: Vector2i = rules.stand_for(block)
	if stand != rules.digger:
		_digger.go_to(rules.digger, stand)
		rules.digger = stand
		return
	_rest = _next.wait
	_next = {}
	var picture := Art.picture(_wall.picture_at(block))
	var result: Dictionary = rules.dig(block)
	_digger.swing_at(block, stand)
	_bits.hit(block, picture, stand - block, result)
	_wall.redraw()
	Sounds.play("break" if result.broke else "hit")
	if result.broke:
		_shake = SHAKE
		Input.vibrate_handheld(VIBRATE)


## Follows you down, unless you are looking around.
func _move_camera(delta: float) -> void:
	var moved := _glide.take(delta)
	if _finger == Finger.LOOKING or (_finger == Finger.UP and _looked_away != 0.0):
		_looked_away -= moved.y / pixel
	else:
		_glide.stop()
	var goal := _camera_goal()
	var highest := -LOOK_ABOVE * BLOCK - goal
	var lowest: float = maxf(0.0, (rules.deepest + LOOK_BELOW) * BLOCK - size.y / pixel * 0.7 - goal)
	_looked_away = clampf(_looked_away, minf(0.0, highest), lowest)
	goal += _looked_away
	if _finger == Finger.LOOKING:
		_camera = goal
	else:
		_camera = lerpf(_camera, goal, 1.0 - exp(-FOLLOWS * delta))


func _camera_goal() -> float:
	return _digger.middle().y - size.y / pixel * EYES


## The art pixel of the mine at the top left of the picture.
func _corner() -> Vector2i:
	var shaken := Vector2i.ZERO
	if _shake > 0.0:
		shaken = Vector2i(randi_range(-1, 1), randi_range(-2, 2))
	return Vector2i(-(view.world_size().x - PixelSize.MINE_WIDTH) / 2, floori(_camera)) + shaken


func _cell_at(at: Vector2) -> Vector2i:
	var corner := Vector2(-(view.world_size().x - PixelSize.MINE_WIDTH) / 2, floori(_camera))
	var cell := Vector2i(((at / pixel + corner) / BLOCK).floor())
	return Vector2i(clampi(cell.x, 0, MineRules.COLUMNS - 1), cell.y)
