class_name MineGateShow
extends RefCounted
## The gate on the screen: it sleeps under the last blocks, shows what you still miss, takes what you have, and
## opens when the boss is beaten.

signal shaken(pixels: float, seconds: float)
signal noted(text: String)

const BLOCK := PixelSize.BLOCK
const MISSING_FOR := 2.4  # seconds
const TURNS_FOR := 0.4  # share of the opening
const TURNS := 9.0  # pictures per second
const DARKEST := 0.22
const COLOR := Color("5ff2c8")
const FLIES := 0.7  # share of the time for one socket

var _rules: MineRules
var _gate: MineGate
var _digger: MineDigger
var _bits: MineBits
var _name := MineBigName.new()
var _time := 0.0
var _missing_for := MISSING_FOR
## What flies into its socket now, one after the other.
var _flying: Array = []
var _flies_for := 0.0
var _is_cracked := false


func _init(rules: MineRules, digger: MineDigger, bits: MineBits, gate: MineGate = null) -> void:
	_rules = rules
	_gate = gate if gate else rules.gate
	_digger = digger
	_bits = bits
	_gate.knocked.connect(_on_knocked)
	_gate.refilled.connect(_on_refilled)
	rules.floor_opened.connect(func(_row: int) -> void: _is_cracked = false)


func is_opening() -> bool:
	return _gate.is_opening()


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_missing_for += delta
	_name.pass_time(delta)
	if not _flying.is_empty():
		_flies_for += delta
		if _flies_for >= _gate.fill_seconds():
			_flies_for -= _gate.fill_seconds()
			_flying.pop_front()
		elif _flies_for >= _gate.fill_seconds() * FLIES and _flies_for - delta < _gate.fill_seconds() * FLIES:
			Sounds.play("make")
			Input.vibrate_handheld(80)
			shaken.emit(2.0, 0.2)
	if is_opening() and not _is_cracked and _rules.floor_cracks() > TURNS_FOR:
		_is_cracked = true
		Sounds.play("crack")
		Sounds.play("rumble")
		shaken.emit(4.0, _rules.seconds_to_next())


## The handle turns first.
func start_opening() -> void:
	Sounds.play("door")
	Sounds.play("rumble", 0.6)
	Input.vibrate_handheld(400)
	shaken.emit(1.5, 1.0)


## What to say when you drop into a new room, or "". is_through: you just came through the gate.
func room_note(is_through: bool) -> String:
	if is_through:
		_name.show(_gate.content().name, COLOR)
		Sounds.play("event_rush")
		return "Tougher dirt, twice the ore"
	if _rules.drill.is_near() and _rules.caves.is_in_room(_rules.ground.room):
		return "You smell oil. A machine?"
	if _gate.is_beaten():
		return "The gate! Clear this room" if _rules.deep_gate.is_here() else ""
	if _gate.is_here():
		return "The gate! Clear this room"
	if _rules.forge.is_near() and _rules.caves.is_in_room(_rules.ground.room):
		return "You smell old smoke. A forge?"
	return "Find the handle in a cave here" if _gate.is_first_with_handle() else ""


func draw_behind(on: CanvasItem, corner: Vector2i) -> void:
	if not _gate.is_here() or _rules.boss.is_here():
		return
	var at := _place(corner)
	if is_opening():
		var share := _rules.floor_cracks()
		MineGatePicture.draw_open(on, at, clampf((share - TURNS_FOR) / (1.0 - TURNS_FOR), 0.0, 1.0), _time)
		if share < TURNS_FOR:
			MineGatePicture.draw_face(on, at, 0.0)
			for need: String in MineGate.NEEDS:
				MineGatePicture.draw_socket(on, at, need, true, false, 1.0, int(_time * TURNS))
	elif not _gate.is_beaten():
		var away := _rules.ground.floor_row() - 1 - _digger.feet.y / BLOCK
		var bright := lerpf(1.0, DARKEST, clampf(away / 4.0, 0.0, 1.0))
		_draw_closed(on, at, bright)


func _draw_closed(on: CanvasItem, at: Vector2, bright: float) -> void:
	MineGatePicture.draw_floor(on, at, bright)
	MineGatePicture.draw_face(on, at, 0.0)
	draw_sockets(on, at, bright)
	_draw_snoring(on, at, bright)


func draw_sockets(on: CanvasItem, at: Vector2, bright := 1.0) -> void:
	for need: String in _gate.needs():
		var is_filled: bool = _gate.is_filled(need) and need not in _flying
		var blinks := _missing_for < MISSING_FOR and not _gate.is_filled(need) and fmod(_missing_for, 0.4) < 0.2
		MineGatePicture.draw_socket(on, at, need, is_filled, blinks, bright)


## Over your Worker: what flies to its socket.
func draw_over(on: CanvasItem, corner: Vector2i, width: int) -> void:
	_name.draw(on, width)
	if _flying.is_empty():
		return
	var share := clampf(_flies_for / (_gate.fill_seconds() * FLIES), 0.0, 1.0)
	var from := _digger.middle() - Vector2(corner)
	var to := _place(corner) + MineGatePicture.SOCKETS[_flying[0]]
	var at := from.lerp(to, share * share) - Vector2(0.0, sin(share * PI) * 40.0)
	if share < 1.0:
		MineGatePicture.draw_need(on, at.round(), _flying[0], Color.WHITE, int(_time * TURNS))
	else:
		on.draw_arc(to, 13.0 + 8.0 * (_flies_for / _gate.fill_seconds() - FLIES) / (1.0 - FLIES), 0.0, TAU, 24, COLOR, 2.0)


func _place(corner: Vector2i) -> Vector2:
	return Vector2(0, _rules.ground.floor_row() * BLOCK) - Vector2(corner)


func _draw_snoring(on: CanvasItem, at: Vector2, bright: float) -> void:
	for number: int in 3:
		var share := fmod(_time * 0.4 + number / 3.0, 1.0)
		var place := at + Vector2(134.0 + share * 10.0 + 3.0 * sin(share * 9.0), 8.0 - share * 34.0)
		on.draw_string(MineGatePicture.FONT, place.round(), "z", HORIZONTAL_ALIGNMENT_LEFT, -1, MineGatePicture.FONT_SIZE,
			Color(1.0, 1.0, 1.0, 1.0 if share < 0.8 or fmod(share, 0.06) < 0.03 else 0.0) * Color(bright, bright, bright))


## The room above the gate is empty.
func _on_knocked(filled: Array) -> void:
	_flying = filled.duplicate()
	_flies_for = 0.0
	if _gate.is_ready():
		return
	_missing_for = 0.0
	Sounds.play("boss_breath")
	Input.vibrate_handheld(100)
	noted.emit(_missing_note())


func _missing_note() -> String:
	return "It needs the old gate handle" if not _gate.has_handle else "It needs Mining level %d" % MineGate.needed_level()


func _on_refilled() -> void:
	Sounds.play("rumble", MineArmShow.LOUD if _rules.arm.is_on else 1.0)
	shaken.emit(3.0, 0.6)
	if not _gate.is_here():
		noted.emit("The boss waits below" if _rules.arm.is_on else "Dig here, or fight again")
