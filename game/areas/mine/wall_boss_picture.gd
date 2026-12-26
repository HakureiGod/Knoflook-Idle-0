class_name MineWallBossPicture
extends MineBossPicture
## How the boss in the back wall looks: a face of loose stones, and two hands on arms of separate stones. Everything is
## seen from the floor: 0 is its top, and up is less.

const Hand := MineWallBoss.Hand
const MIDDLE := MineRules.COLUMNS * BLOCK / 2.0
## The stones of the face, in the order they come out of the wall: where the top left of each is.
const STONES: Dictionary[String, Vector2] = {
	"golem_stone_3": Vector2(-16, -137), "golem_stone_1": Vector2(-44, -128), "golem_stone_2": Vector2(13, -129),
	"golem_stone_4": Vector2(-51, -108), "golem_stone_5": Vector2(29, -108), "golem_stone_6": Vector2(-42, -83),
	"golem_stone_7": Vector2(18, -83), "golem_stone_8": Vector2(-15, -103),
}
const BROWS: Dictionary[String, Vector2] = {"golem_brow_left": Vector2(-37, -120), "golem_brow_right": Vector2(9, -120)}
const CRACKS_AT := Vector2(-72, -150)
const EYES_AT: Array[Vector2] = [Vector2(-22, -101), Vector2(22, -101)]
const MOUTH_AT := Vector2(-22, -74)
const SHOULDERS: Array[Vector2] = [Vector2(-52, -84), Vector2(52, -84)]
const SIDES: Array[String] = ["left", "right"]
const PARTS := 5
## In waking up: when the last stone is out, the eyes open, and the hands come.
const STONES_TAKE := 1.8  # seconds
const EYES_FROM := 2.0
const EYES_TAKE := 0.5
const HANDS_FROM := 2.9
const FLOATS := 3.0
const HAND_HOME := Vector2(60, -52)  # from the middle, to its side
const HIGH := -92.0
const ON_FLOOR := -17.0
const BLOCKED_AT := -40.0
const FALLS_FOR := 0.1  # seconds, a fist
const COMES_CLOSER := 32.0
const FOLLOWS := 11.0  # higher follows faster
const GRAVITY := 520.0
const GEM := Color("b4f6ff")
## The crystal of a mirror copy, in the dark.
const DULL := Color(0.45, 0.5, 0.62)
const SPIKES_FOR := 0.55
const BEAM_FOR := 0.3

var lights: MineWallBossLights

var _golem: MineWallBoss
## For each hand, its own place and that of the stones of its arm: {at, speed}. The first is the hand.
var _arms: Array[Array] = [[], []]
var _close := 0.0
var _copies_for := 9.0
## Crystals that stand on the floor now, and how long.
var _spikes: Array = []
var _spikes_for := 9.0
## The beam: from both eyes to here, and how long ago. It went back when you parried it.
var _beam_at := 0.0
var _beam_for := 9.0
var _beam_is_back := false
var _stopped_for := 9.0
## The art pixel of the mine that the middle of the floor is at.
var _floor_at := Vector2.ZERO


func _init(rules: MineRules, boss: MineBoss, gate: MineGateShow = null) -> void:
	super(rules, boss, gate)
	_golem = boss
	_reset()


func wake() -> void:
	super()
	_reset()


func _reset() -> void:
	_close = 0.0
	_spikes_for = 9.0
	_beam_for = 9.0
	_copies_for = 9.0
	for number: int in 2:
		_arms[number].clear()
		for part: int in PARTS + 1:
			_arms[number].append({"at": SHOULDERS[number], "speed": 0.0})


func land(attack: Dictionary) -> void:
	if attack.outcome == MineBoss.HURT:
		_hurt_for = 0.0
		jump(30.0)
	_stopped_for = 0.0 if attack.outcome == MineBoss.BLOCKED else 9.0
	match attack.kind:
		MineWallBoss.SPIKES:
			_spikes = attack.columns
			_spikes_for = 0.0
		MineWallBoss.BEAM:
			_beam_at = _middle_of(attack.columns)
			_beam_for = 0.0
			_beam_is_back = attack.outcome == MineBoss.PARRIED


func strike(is_strong: bool) -> void:
	_struck_for = 0.0
	if _boss.is_stunned() or _hand_is_high():
		jump(30.0 if is_strong else 16.0, 0.3 if is_strong else 0.2)


func _hand_is_high() -> bool:
	var number := _golem.target()
	return number != MineWallBoss.NONE and _golem.hands[number].mode == Hand.HOME


func break_loose() -> void:
	super()
	lights.loose_for = 0.0


## Where the numbers of a hit appear.
func row() -> int:
	return _rules.ground.floor_row() - 2


## Where a hand is now, in the mine.
func hand_place(number: int) -> Vector2:
	return _arms[number][0].at + Vector2(MIDDLE, _rules.ground.floor_row() * BLOCK)


func face_place() -> Vector2:
	return Vector2(MIDDLE, _rules.ground.floor_row() * BLOCK - 92.0 + _close)


func pass_time(delta: float) -> void:
	super(delta)
	lights.pass_time(delta)
	_floor_at = Vector2(MIDDLE, _rules.ground.floor_row() * BLOCK)
	_spikes_for += delta
	_beam_for += delta
	_stopped_for += delta
	_copies_for = _copies_for + delta if _boss.attack == MineWallBoss.MIRROR else 0.0
	var close := COMES_CLOSER if _boss.is_stunned() or _boss.state == State.WON else 0.0
	_close = lerpf(_close, close, 1.0 - exp(-9.0 * delta))
	if not _boss.is_here():
		return
	for number: int in 2:
		_move_arm(number, delta)


## In the beginning they are still in the wall.
func hands_are_out() -> bool:
	return _boss.state != State.WAKING or (not _boss.is_asleep and awake_for >= HANDS_FROM)


func _move_arm(number: int, delta: float) -> void:
	var arm: Array = _arms[number]
	if _golem.hands[number].mode == Hand.BROKEN or lights.won_for >= MineWallBossLights.BURSTS:
		for part: int in arm.size():
			var stone: Dictionary = arm[part]
			stone.speed += GRAVITY * delta
			stone.at.y += stone.speed * delta
			var lowest := ON_FLOOR + (3.0 if part == 0 else 9.0)
			if stone.at.y > lowest:
				stone.at.y = lowest
				stone.speed *= -0.3
		return
	var goal := _goal_of(number)
	var is_fast: bool = _boss.attack in [MineWallBoss.FIST, MineWallBoss.SWEEP] and number == _golem.acting or _boss.attack == MineWallBoss.TWO_FISTS
	var share := 1.0 - exp(-(FOLLOWS * 4.0 if is_fast else FOLLOWS) * delta)
	arm[0].at = arm[0].at.lerp(goal, share)
	if (_boss.attack == MineWallBoss.TWO_FISTS or (_boss.attack == MineWallBoss.FIST and number == _golem.acting)) and _boss.hits[0].in < FALLS_FOR:
		arm[0].at.y = lerpf(HIGH - 8.0, ON_FLOOR, 1.0 - _boss.hits[0].in / FALLS_FOR)
	var from := SHOULDERS[number] + Vector2(0.0, _close)
	if _golem.attack == MineWallBoss.MIRROR:
		from = Vector2(arm[0].at.x, HIGH - 34.0)
	var to: Vector2 = arm[0].at
	var bend := (from + to) / 2.0 + Vector2(18.0 if number == 1 else -18.0, -8.0)
	for part: int in range(1, arm.size()):
		var along := part / (PARTS + 0.9)
		var place := from.lerp(bend, along).lerp(bend.lerp(to, along), along)
		arm[part].at = arm[part].at.lerp(place, 1.0 - exp(-FOLLOWS * 3.0 * delta))
		arm[part].speed = 0.0
	arm[0].speed = 0.0


## Where this hand wants to be.
func _goal_of(number: int) -> Vector2:
	var hand := _golem.hands[number]
	var side := -1.0 if number == 0 else 1.0
	var home := Vector2(HAND_HOME.x * side, HAND_HOME.y + FLOATS * sin(_time * 2.6 + number * 1.9))
	if not hands_are_out():
		return SHOULDERS[number]
	match hand.mode:
		Hand.HOME when _boss.is_stunned():
			return home + Vector2(4.0 * side, 14.0)
		Hand.ABOVE:
			if _boss.attack == MineWallBoss.MIRROR:
				return _mirror_place(_golem.real_place)
			var share := _boss.warning_share(hand.column)
			return Vector2(_x_of(hand.column), HIGH - 8.0 * share)
		Hand.SLIDING:
			return Vector2(_slide(), ON_FLOOR)
		Hand.FLOOR:
			var x := _x_of(hand.column)
			if _boss.attack == MineWallBoss.SPIKES:
				return Vector2(x, ON_FLOOR if _boss.hits.is_empty() or _boss.warning_share(_boss.hits[0].columns[0]) > 0.2 else HIGH)
			if hand.column % 2 == 0 and _copies_for == 0.0 and _golem.last_attack == MineWallBoss.MIRROR:
				x += BLOCK / 2.0
			return Vector2(x, BLOCKED_AT if _stopped_for < 0.4 else ON_FLOOR)
		Hand.HIDDEN:
			return SHOULDERS[number]
	return home


## A hand on the floor goes from one side to the other, and is in a column at the moment that counts.
func _slide() -> float:
	if _boss.hits.is_empty():
		return _x_of(_golem.hands[_golem.acting].column)
	var every := float(_boss.content().attacks.sweep.every) * lerpf(float(_boss.content().fastest), 1.0, float(_boss.health) / _boss.most_health())
	var next := _x_of(_boss.hits[0].columns[0])
	return next - _golem.way * minf(BLOCK * 0.9, BLOCK * _boss.hits[0].in / every)


func _mirror_place(place: int) -> Vector2:
	return Vector2((place - 1) * 2.0 * BLOCK, -62.0 + FLOATS * sin(_time * 2.6 + place * 2.1))


func _x_of(column: int) -> float:
	return (column + 0.5) * BLOCK - MIDDLE


func _middle_of(columns: Array) -> float:
	return (_x_of(columns[0]) + _x_of(columns[-1])) / 2.0


func draw(on: CanvasItem, corner: Vector2i) -> void:
	if _boss.is_asleep or lights.is_black():
		return
	var floor_middle := Vector2(MIDDLE, _rules.ground.floor_row() * BLOCK) - Vector2(corner)
	var shaken := Vector2.ZERO
	if _boss.state in [State.WAKING, State.WON] or lights.is_blowing():
		shaken = Vector2(randi_range(-1, 1), 0)
	_draw_stones(on, floor_middle + shaken + Vector2(roundf(sin(_time * 5.0) * 2.0) if _boss.is_stunned() else 0.0, roundf(_close)))
	lights.draw_air(on, floor_middle + MOUTH_AT + Vector2(22.0, 8.0))
	_draw_beam(on, floor_middle)
	_draw_spikes(on, floor_middle)
	var is_mirror := _boss.attack == MineWallBoss.MIRROR
	for number: int in 2:
		if hands_are_out() and (_golem.hands[number].mode != Hand.HIDDEN or not is_mirror):
			_draw_arm(on, floor_middle, number, is_mirror)
	if is_mirror:
		for place: int in 3:
			if place != _golem.real_place:
				_draw_copy(on, floor_middle, place)
	if lights.won_for >= MineWallBossLights.CHEST:
		var chest := Art.picture("chest_closed")
		var hop := roundf(10.0 * maxf(0.0, 1.0 - (lights.won_for - MineWallBossLights.CHEST) / 0.2))
		on.draw_texture(chest, floor_middle - Vector2(9.0, chest.get_height() - 1.0 + hop))


## The face. Its stones come out of the wall one after the other.
func _draw_stones(on: CanvasItem, at: Vector2) -> void:
	var is_waking := _boss.state == State.WAKING
	var tint := STRUCK if _struck_for < 0.05 and _boss.is_stunned() else Color.WHITE
	on.draw_texture(Art.picture("golem_cracks"), at + CRACKS_AT - Vector2(0.0, roundf(_close)), _lit(Vector2(0, -95)))
	var count := 0
	for id: String in STONES:
		var share := 1.0
		if is_waking:
			share = clampf((awake_for - count * STONES_TAKE / STONES.size()) / 0.18, 0.0, 1.0)
		if share > 0.0:
			var picture := Art.picture(id)
			var place := STONES[id] - Vector2(0.0, roundf(5.0 * sin(share * PI)))
			if _boss.state == State.WON:  # it falls down, the lowest stones first
				place.y = minf(place.y + lights.fallen(STONES.size() - 1 - count), 3.0 - picture.get_height() - roundf(_close))
			on.draw_texture(picture, (at + place).round(), tint * _lit(place + picture.get_size() / 2.0 + Vector2(0.0, _close)))
		count += 1
	if (is_waking and awake_for < STONES_TAKE) or lights.won_for >= MineWallBossLights.FALLS:
		return
	var is_open := not is_waking or awake_for > EYES_FROM + EYES_TAKE
	var is_dizzy := _boss.is_stunned()
	for eye: Vector2 in EYES_AT:
		if lights.gloom > 0.5:
			_draw_glow(on, at + eye, 15.0)
		var picture := Art.picture("golem_eye" if is_open else "golem_eye_shut")
		on.draw_texture(picture, at + eye - Vector2(11, 9))
		if is_open:
			_draw_iris(on, at + eye)
	var angry := 2.0 if _boss.attack != "" else -3.0 if is_dizzy else 0.0
	for id: String in BROWS:
		on.draw_texture(Art.picture(id), at + BROWS[id] + Vector2(0.0, angry), _lit(BROWS[id] + Vector2(14, 8)))
	var is_wide := is_dizzy or lights.is_blowing() or _boss.attack != "" or _boss.state == State.WON
	on.draw_texture(Art.picture("golem_mouth_open" if is_wide else "golem_mouth"), at + MOUTH_AT, _lit(MOUTH_AT + Vector2(22, _close)))
	lights.draw_bursts(on, at - Vector2(0.0, 92.0))
	if is_dizzy:
		_draw_stars(on, at - Vector2(MIDDLE, 142.0))


## How much light falls here, seen from the middle of the floor.
func _lit(at: Vector2) -> Color:
	return lights.tint(_floor_at + at)


## Something that shines by itself in the dark.
func _draw_glow(on: CanvasItem, at: Vector2, wide: float) -> void:
	for number: int in 2:
		on.draw_circle(at.round(), roundf(wide - number * 5.0 + sin(_time * 4.0)), Color(GEM, 0.13))


func _draw_iris(on: CanvasItem, middle: Vector2) -> void:
	var at := middle + (_look * Vector2(4, 2)).round()
	var is_beam := _boss.attack == MineWallBoss.BEAM
	if is_beam:
		on.draw_circle(at, 6.0 + roundf(5.0 * _boss.warning_share(_boss.hits[0].columns[0])), Color(GEM, 0.4))
	on.draw_texture(Art.picture("golem_iris"), at - Vector2(4, 4), MineBossSigns.NOW if is_beam else Color.WHITE)


func _where_you_are() -> Vector2:
	var way := super()
	return way if _boss.is_stunned() else Vector2(way.x, 1.0)


func _draw_arm(on: CanvasItem, middle: Vector2, number: int, is_mirror: bool) -> void:
	var arm: Array = _arms[number]
	for part: int in range(1, arm.size()):
		_draw_part(on, middle + arm[part].at, part, _lit(arm[part].at))
		if is_mirror and fmod(_time * 1.6 + part * 0.2, 1.0) < 0.35:
			_draw_shine(on, middle + arm[part].at, part)
	var hand := _golem.hands[number]
	var at: Vector2 = (middle + arm[0].at).round()
	if hand.mode in [Hand.ABOVE, Hand.HOME]:
		var wide := 13.0 + 8.0 * clampf(1.0 + arm[0].at.y / 110.0, 0.0, 1.0)
		if is_mirror or hand.mode == Hand.ABOVE:
			on.draw_rect(Rect2(at.x - wide, middle.y - 1.0, wide * 2.0, 4.0), MineBossSigns.SHADOW)
	var is_fist: bool = hand.mode in [Hand.SLIDING, Hand.FLOOR] or (hand.mode == Hand.ABOVE and not is_mirror)
	var picture := Art.picture("golem_%s_%s" % ["fist" if is_fist else "hand", SIDES[number]])
	var is_struck := _struck_for < 0.05 and number == _golem.target() and not _boss.is_stunned()
	on.draw_texture(picture, at - Vector2(28, 13), (STRUCK if is_struck else Color.WHITE) * _lit(arm[0].at))
	if lights.gloom > 0.0 and lights.won_for < MineWallBossLights.BURSTS:
		_draw_glow(on, at, 13.0)
		on.draw_texture(Art.picture("golem_gem"), at - Vector2(28, 13))
	var gone := 1.0 - float(hand.health) / _golem.hand_health()
	if gone > 0.25 and hand.mode != Hand.BROKEN:
		var stage := clampi(ceili(gone * 3.0), 1, 3)
		on.draw_texture_rect_region(MineCracks.picture(stage, number + 1), Rect2(at - Vector2(11, 7), Vector2(22, 14)), Rect2(5, 9, 22, 14))
	if is_mirror:
		_draw_shine(on, at + Vector2(0, 2), 0)


func _draw_part(on: CanvasItem, at: Vector2, part: int, color := Color.WHITE) -> void:
	on.draw_texture(Art.picture("golem_part_%d" % (part % 3 + 1)), (at - Vector2(9, 9)).round(), color)


func _draw_shine(on: CanvasItem, at: Vector2, part: int) -> void:
	var picture := Art.picture("sparkle_%d" % (int(_time * 9.0 + part) % 3 + 1))
	on.draw_texture(picture, (at - picture.get_size() / 2.0).round(), GEM)


## A mirror copy: the same hand, but nothing on it shines, and it has no shadow.
func _draw_copy(on: CanvasItem, middle: Vector2, place: int) -> void:
	var goal := _mirror_place(place)
	var grown := clampf(_copies_for / 0.3, 0.0, 1.0)
	var at := middle + Vector2(goal.x, lerpf(HIGH - 34.0, goal.y, grown))
	var from := middle + Vector2(goal.x, HIGH - 34.0)
	var side := -1.0 if _golem.acting == 0 else 1.0
	for part: int in range(1, PARTS + 1):
		var along := part / (PARTS + 0.9)
		_draw_part(on, from.lerp(at, along) + Vector2(18.0 * side * 2.0 * along * (1.0 - along), 0.0), part, _lit(from.lerp(at, along) - middle))
	on.draw_texture(Art.picture("golem_copy_%s" % SIDES[_golem.acting]), (at - Vector2(28, 13)).round(), _lit(at - middle))
	if lights.gloom > 0.0:
		on.draw_texture(Art.picture("golem_gem"), (at - Vector2(28, 13)).round(), DULL)


## Crystals shoot up, and sink back.
func _draw_spikes(on: CanvasItem, middle: Vector2) -> void:
	if _spikes_for >= SPIKES_FOR:
		return
	var picture := Art.picture("golem_spikes")
	var high := roundf(picture.get_height() * minf(1.0, _spikes_for / 0.06) * minf(1.0, (SPIKES_FOR - _spikes_for) / 0.2))
	for column: int in _spikes:
		on.draw_texture_rect_region(picture, Rect2(middle + Vector2(_x_of(column) - 15.0, -high), Vector2(picture.get_width(), high)),
			Rect2(0, 0, picture.get_width(), high))


func _draw_beam(on: CanvasItem, middle: Vector2) -> void:
	if _beam_for >= BEAM_FOR:
		return
	var wide := roundf(12.0 * (1.0 - _beam_for / BEAM_FOR))
	var to := middle + Vector2(_beam_at, 0.0)
	var from := to - Vector2(0.0, 24.0) if _beam_is_back else to
	for eye: Vector2 in EYES_AT:
		for part: Array in [[wide, Color("3a98d6")], [wide * 0.6, Color("62d6f2")], [wide * 0.25, Color.WHITE]]:
			if part[0] >= 1.0:
				on.draw_line((middle + eye).round(), from.round(), part[1], roundf(part[0]))
	on.draw_circle(to.round(), wide * (0.8 if _beam_is_back else 1.4), GEM)
