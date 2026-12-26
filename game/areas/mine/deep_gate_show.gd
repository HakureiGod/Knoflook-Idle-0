class_name MineDeepGateShow
extends MineGateShow
## The gate at 250 m on the screen: cold stone around a seal of crystal. When it has all it asks for, the seal lights up
## and something behind it moves.

const COLD: Dictionary[Color, Color] = {Color8(104, 107, 114): Color("4a5d7c"), Color8(53, 54, 88): Color("1e2842")}
const SEAL_TOP := 6.0
const BEATS_EVERY := 2.4  # seconds
const GLOW := Color(0.45, 0.9, 1.0, 0.16)
const IN_DARK := 0.2
const PIECE := 6  # art pixels
const SHAKES_FOR := 0.5

static var _stone: Texture2D

## While its boss is here, the lights can be out.
var lights: MineWallBossLights

var _beat := 0.0


func pass_time(delta: float) -> void:
	super(delta)
	if _rules.deep_gate.was_deeper:
		_rules.deep_gate.was_deeper = false
		noted.emit("Back up at the 250 m gate")
	if not _gate.is_here() or not is_awake():
		return
	_beat += delta
	if _beat >= BEATS_EVERY:
		_beat = 0.0
		if _rules.ground.blocks_left() <= MineRules.COLUMNS * 2 and not _rules.is_waiting():
			Sounds.play("rumble", 0.25)
			shaken.emit(1.0, SHAKES_FOR)


## Both sockets are full, so the seal is lit. Once its boss is beaten, only while you fight it again.
func is_awake() -> bool:
	return (_gate.is_beaten() and _rules.wall_boss.is_here()) or _gate.needs().all(func(need: String) -> bool: return _gate.is_filled(need) and need not in _flying)


## His floor of the first gate, in cold blue.
static func stone() -> Texture2D:
	if _stone == null:
		_stone = MineLook.recolored(Art.picture("boss_block"), COLD)
	return _stone


func _draw_closed(on: CanvasItem, at: Vector2, bright: float) -> void:
	var is_dark := lights.gloom > 0.0
	bright = minf(bright, lerpf(1.0, 0.0 if lights.is_black() else IN_DARK, lights.gloom))
	var shade := Color(bright, bright, bright)
	if is_dark:
		_draw_in_dark(on, at)
	else:
		on.draw_texture(stone(), at, shade)
	var is_lit := is_awake() and not is_dark
	var seal := Art.picture("gate_crystals_lit" if is_lit else "gate_crystals")
	var place := at + Vector2(roundf((MineGatePicture.WIDTH - seal.get_width()) / 2.0), SEAL_TOP)
	if is_lit:
		var beat := pow(maxf(0.0, 1.0 - _beat / BEATS_EVERY * 1.6), 2.0)
		for number: int in 3:
			on.draw_circle((place + seal.get_size() / 2.0).round(), roundf(24.0 + number * 9.0 + beat * 8.0), GLOW)
		shade = Color.WHITE
	on.draw_texture(seal, place, shade)
	draw_sockets(on, at, 1.0 if is_lit else bright)


## Piece by piece, so your light falls on it.
func _draw_in_dark(on: CanvasItem, at: Vector2) -> void:
	var top := _rules.ground.floor_row() * BLOCK
	for x: int in range(0, stone().get_width(), PIECE):
		for y: int in range(0, stone().get_height(), PIECE):
			var piece := Rect2(x, y, PIECE, PIECE)
			on.draw_texture_rect_region(stone(), Rect2(at + piece.position, piece.size), piece, lights.tint(Vector2(x, top + y) + piece.size / 2.0))


func _on_knocked(filled: Array) -> void:
	super(filled)
	if _gate.is_boss_next():
		noted.emit("Something behind it moves")


func _missing_note() -> String:
	if _gate.is_beaten():
		return "It needs oak beams"
	if not _gate.has(MineDeepGate.GEAR):
		return "It needs a bronze gear"
	return "It needs 2 Workers, level %d" % int(_gate.content().level)


func _on_refilled() -> void:
	Sounds.play("rumble", MineArmShow.LOUD if _rules.arm.is_on else 1.0)
	shaken.emit(3.0, 0.6)
