class_name MineBossPicture
extends RefCounted
## How the boss looks: a stone floor with a face, that later hangs above you. It pulls back before a slam, and its
## fists come out through the cracks. The rest of the fight is drawn by MineBossSigns.

const BLOCK := PixelSize.BLOCK
const State := MineBoss.State
const SHADE := Color(0.8, 0.76, 0.86)
const STRUCK := Color(1.35, 1.3, 1.3)
const SINKS := 9.0  # art pixels before a slam
const JUMPS := 9.0
const FIST_UP := 0.06  # seconds
const FIST_STAYS := 0.22
const FIST_DOWN := 0.22
const PEEKS := 5.0  # art pixels of the fist you see just before it comes
const HURT_FOR := 0.8
const DROPS_IN := 0.1  # seconds, for a slam from above
const HELD_UP := 26.0  # art pixels between the boss and the floor when you stop its slam
## Where it hangs: this far above the floor, from the top of the boss.
const HANGS := 4 * BLOCK
const SHAKES_LOOSE := 0.8  # seconds, then it flies up
const FLIES_FOR := 0.7

## The middle of both eyes in each face.
const EYES: Dictionary[String, Array] = {
	"boss_face": [Vector2(20, 8), Vector2(54, 8)],
	"boss_face_approach": [Vector2(12, 8), Vector2(47, 8)],
	"boss_face_attack": [Vector2(20, 9), Vector2(52, 9)],
}
## The pupils in the picture itself. They are painted over, because the eyes follow you.
const OLD_PUPILS: Array[Vector2] = [Vector2(20, 7), Vector2(50, 7)]
const LOOKS := Vector2(4, 3)  # art pixels from the middle of an eye
const EYE_SPEED := 12.0  # higher follows faster

var _rules: MineRules
var _boss: MineBoss
var _time := 0.0
var _awake_for := 0.0
var _struck_for := 1.0
var _slammed_for := 9.0
var _slam_stopped := false
## Fists that are out: {column, age, most}.
var _fists: Array[Dictionary] = []
var _loose_for := 0.0
var _lift_for := 9.0
var _lift := 0.0
var _lift_takes := 0.42
var _hurt_for := HURT_FOR
## Where both eyes look, from -1 to 1.
var _look := Vector2.ZERO
var _is_out := false


func _init(rules: MineRules) -> void:
	_rules = rules
	_boss = rules.boss


func wake() -> void:
	_awake_for = 0.0
	_is_out = false
	_slammed_for = 9.0
	_fists.clear()
	_lift_for = 9.0
	_hurt_for = HURT_FOR


## It tears itself out of the floor, and throws you up a little.
func break_loose() -> void:
	_loose_for = 0.0
	_fists.clear()


func land(attack: Dictionary) -> void:
	var is_stopped: bool = attack.outcome in [MineBoss.PARRIED, MineBoss.BLOCKED]
	if attack.outcome == MineBoss.HURT:
		_hurt_for = 0.0
	if attack.kind == MineBoss.SLAM:
		_slammed_for = 0.0
		_slam_stopped = is_stopped
	elif attack.kind != MineBoss.ROCKS:
		var most := float(BLOCK) if not _boss.is_above else float(HANGS - 2 * BLOCK)
		if is_stopped:
			most = 12.0 if not _boss.is_above else most - HELD_UP
		_fists.append({"column": attack.columns[0], "age": 0.0, "most": most})
	if not _boss.is_above and (attack.outcome == MineBoss.HURT or attack.kind == MineBoss.SLAM):
		jump(34.0 if attack.outcome == MineBoss.HURT else 14.0)


func strike(is_strong: bool) -> void:
	_struck_for = 0.0
	if _boss.is_above:
		jump(34.0 if is_strong else 20.0, 0.3 if is_strong else 0.2)


## You fly up out of sight, or stay down when it hangs above you.
func knock_out() -> void:
	_is_out = true
	_lift_for = 0.0


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_awake_for += delta
	_look = _look.lerp(_where_you_are(), 1.0 - exp(-EYE_SPEED * delta))
	_struck_for += delta
	_slammed_for += delta
	_loose_for += delta
	for fist: Dictionary in _fists:
		fist.age += delta
	_fists = _fists.filter(func(fist: Dictionary) -> bool: return fist.age < FIST_UP + FIST_STAYS + FIST_DOWN)
	_lift_for += delta
	_hurt_for += delta


func lift() -> int:
	if _is_out:
		return 0 if _boss.is_above else roundi(_lift_for * 420.0)
	var share := _lift_for / _lift_takes
	return roundi(_lift * 4.0 * share * (1.0 - share)) if share < 1.0 else 0


func jump(pixels: float, takes := 0.42) -> void:
	_lift = pixels
	_lift_takes = takes
	_lift_for = 0.0


## The first moments after you were hit.
func is_hurt() -> bool:
	return _hurt_for < HURT_FOR


## The row of blocks that the lower half of the boss is in.
func row() -> int:
	return _rules.ground.floor_row() - (3 if _boss.is_above else 0)


## After a hit you blink for a moment.
func is_blinking() -> bool:
	if _is_out and _boss.is_above:
		return fmod(_lift_for, 0.3) > 0.15
	return _hurt_for < HURT_FOR and fmod(_hurt_for, 0.14) > 0.07


func draw(on: CanvasItem, corner: Vector2i) -> void:
	var floor_top := Vector2(0, _rules.ground.floor_row() * BLOCK) - Vector2(corner)
	if not _boss.is_above and _boss.state != State.BREAKING_LOOSE:
		on.draw_rect(Rect2(floor_top, Vector2(MineRules.COLUMNS * BLOCK, 2 * BLOCK)), Color.BLACK)
	var top := floor_top - Vector2(0, _height())
	_draw_fists(on, top)
	var at := (top + _moved()).round()
	on.draw_texture(Art.picture("boss_block"), at, STRUCK if _struck_for < 0.05 else SHADE)
	_draw_cracks(on, at)
	_draw_face(on, at)
	if _boss.is_stunned():
		_draw_stars(on, at)


## How far above the floor it is: 0 while it is the floor.
func _height() -> float:
	if _boss.state == State.BREAKING_LOOSE:
		var share := clampf((_loose_for - SHAKES_LOOSE) / FLIES_FOR, 0.0, 1.0)
		return HANGS * (1.0 - pow(1.0 - share, 2.0) * cos(share * 2.0))
	return float(HANGS) if _boss.is_above else 0.0


## How far it is from its place.
func _moved() -> Vector2:
	var moved := Vector2.ZERO
	if _boss.state == State.WAKING:
		moved.x = randi_range(-1, 1)
	if _boss.state == State.WON:
		moved = Vector2(randi_range(-2, 2), randi_range(0, 3))
	if _boss.state == State.BREAKING_LOOSE and _loose_for < SHAKES_LOOSE:
		moved = Vector2(randi_range(-2, 2), randi_range(-2, 1))
	if _boss.attack == MineBoss.ROCKS:
		moved.x = randi_range(-1, 1)
	var away := -1.0 if _boss.is_above else 1.0
	var falls := HANGS - 2.0 * BLOCK
	if _boss.attack == MineBoss.SLAM:
		moved.y = SINKS * away * _boss.warning_share(0)
		if _boss.is_above and _boss.time_to(0) < DROPS_IN:
			moved.y = lerpf(moved.y, falls - (HELD_UP if _boss.is_shielded() else 0.0), 1.0 - _boss.time_to(0) / DROPS_IN)
	elif _boss.is_above and _slammed_for < 0.55:
		moved.y = (falls - (HELD_UP if _slam_stopped else 0.0)) * minf(1.0, (0.55 - _slammed_for) / 0.4)
	elif _slammed_for < 0.25:
		moved.y = -JUMPS * (1.0 - _slammed_for / 0.25)
	if _struck_for < 0.08:
		moved.y += away
	if _boss.is_stunned():
		moved.x += roundf(sin(_time * 5.0) * 2.0)
	return moved


## The less health, the more cracks.
func _draw_cracks(on: CanvasItem, at: Vector2) -> void:
	var gone := 1.0 - float(_boss.health) / _boss.most_health()
	for column: int in MineRules.COLUMNS:
		var stage := clampi(floori(gone * 5.0 - absf(column - 2.5) * 0.45), 0, 3)
		if stage > 0:
			on.draw_texture(MineCracks.picture(stage, column % 3 + 1), at + Vector2(column * BLOCK, 0.0))


func _draw_face(on: CanvasItem, at: Vector2) -> void:
	var shown := clampf((_awake_for - 0.5) / 0.6, 0.0, 1.0) if _boss.state == State.WAKING else 1.0
	var id := "boss_face"
	if _boss.is_stunned() or _boss.is_over():
		id = "boss_face_approach"
	elif _boss.attack == MineBoss.SLAM or _slammed_for < 0.3 or _boss.state == State.BREAKING_LOOSE:
		id = "boss_face_attack"
	var face := Art.picture(id)
	var place := at + Vector2(roundf((MineRules.COLUMNS * BLOCK - face.get_width()) / 2.0), 6.0)
	# It opens from its middle, in whole pixels.
	var height := roundf(face.get_height() * shown)
	var from := roundf((face.get_height() - height) / 2.0)
	if height > 0.0:
		on.draw_texture_rect_region(face, Rect2(place + Vector2(0.0, from), Vector2(face.get_width(), height)),
			Rect2(0.0, from, face.get_width(), height))
	if shown == 1.0:
		_draw_pupils(on, id, place)


## Both look the same way. They light up in an attack, and are white in the moment to parry.
func _draw_pupils(on: CanvasItem, id: String, place: Vector2) -> void:
	if id == "boss_face_attack":
		for old: Vector2 in OLD_PUPILS:
			on.draw_rect(Rect2(place + old, Vector2(3, 3)), Color.BLACK)
	var is_now := _boss.is_parry_time(_rules.digger.x)
	var color := MineBossSigns.NOW if is_now else MineBossSigns.DANGER
	for eye: Vector2 in EYES[id]:
		var middle := place + eye + (_look * LOOKS).round()
		if _boss.attack != "":
			on.draw_rect(Rect2(middle - Vector2(1, 1), Vector2(3, 3)), color)
		on.draw_rect(Rect2(middle - Vector2(1, 0), Vector2(3, 1)), color)
		on.draw_rect(Rect2(middle - Vector2(0, 1), Vector2(1, 3)), color)
		on.draw_rect(Rect2(middle, Vector2.ONE), Color.WHITE)


## Seen from the boss. While it is stunned, its eyes roll.
func _where_you_are() -> Vector2:
	if _boss.is_stunned():
		return Vector2.from_angle(_time * 9.0)
	var side := (_rules.digger.x + 0.5) / (MineRules.COLUMNS / 2.0) - 1.0
	return Vector2(side, 1.0 if _boss.is_above else -1.0)


## A fist peeks out just before it comes. From above it has an arm.
func _draw_fists(on: CanvasItem, top: Vector2) -> void:
	for hit: Dictionary in _boss.hits:
		if _boss.attack in [MineBoss.PUNCH, MineBoss.WAVE] and _boss.is_parry_time(hit.columns[0]):
			_draw_fist(on, top, hit.columns[0], PEEKS)
	for fist: Dictionary in _fists:
		_draw_fist(on, top, fist.column, fist.most * minf(1.0, fist.age / FIST_UP)
			* clampf((FIST_UP + FIST_STAYS + FIST_DOWN - fist.age) / FIST_DOWN, 0.0, 1.0))


func _draw_fist(on: CanvasItem, top: Vector2, column: int, far: float) -> void:
	var left := roundf(far)
	if left < 1.0:
		return
	var is_above := _boss.is_above
	var edge := top + Vector2(column * BLOCK, 2 * BLOCK if is_above else 0)
	while left > 0.0:  # the fist itself first, then its arm
		var size := Vector2(BLOCK, minf(left, BLOCK))
		var at := edge + Vector2(0.0, left - size.y if is_above else -left)
		on.draw_texture_rect_region(Art.picture("boss_punch"), Rect2(at, size),
			Rect2(Vector2(0.0, BLOCK - size.y if is_above else 0.0), size), SHADE)
		left -= size.y


func _draw_stars(on: CanvasItem, at: Vector2) -> void:
	for number: int in 6:
		var angle := _time * 5.0 + number * TAU / 6.0
		var picture := Art.picture("sparkle_%d" % (int(_time * 9.0 + number) % 3 + 1))
		var place := at + Vector2(MineRules.COLUMNS * BLOCK / 2.0 + cos(angle) * 46.0, 12.0 + sin(angle) * 9.0)
		on.draw_texture(picture, (place - picture.get_size() / 2.0).round())
