class_name MineDeepGateShow
extends MineGateShow
## The gate at 250 m on the screen: cold stone around a seal of crystal. When it has all it asks for, the seal lights up
## and something behind it moves.

const COLD: Dictionary[Color, Color] = {Color8(104, 107, 114): Color("4a5d7c"), Color8(53, 54, 88): Color("1e2842")}
const SEAL_TOP := 6.0
const BEATS_EVERY := 2.4  # seconds
const GLOW := Color(0.45, 0.9, 1.0, 0.16)
const SHAKES_FOR := 0.5

static var _stone: Texture2D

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


## Both sockets are full, so the seal is lit.
func is_awake() -> bool:
	return _gate.needs().all(func(need: String) -> bool: return _gate.is_filled(need) and need not in _flying)


## His floor of the first gate, in cold blue.
static func stone() -> Texture2D:
	if _stone == null:
		_stone = MineLook.recolored(Art.picture("boss_block"), COLD)
	return _stone


func _draw_closed(on: CanvasItem, at: Vector2, bright: float) -> void:
	var shade := Color(bright, bright, bright)
	on.draw_texture(stone(), at, shade)
	var is_lit := is_awake()
	var seal := Art.picture("gate_crystals_lit" if is_lit else "gate_crystals")
	var place := at + Vector2(roundf((MineGatePicture.WIDTH - seal.get_width()) / 2.0), SEAL_TOP)
	if is_lit:
		var beat := pow(maxf(0.0, 1.0 - _beat / BEATS_EVERY * 1.6), 2.0)
		for number: int in 3:
			on.draw_circle((place + seal.get_size() / 2.0).round(), roundf(24.0 + number * 9.0 + beat * 8.0), GLOW)
		shade = Color.WHITE
	on.draw_texture(seal, place, shade)
	draw_sockets(on, at, 1.0 if is_lit else bright)


func _on_knocked(filled: Array) -> void:
	super(filled)
	if _gate.is_boss_next():
		noted.emit("Something behind it moves")


func _missing_note() -> String:
	if not _gate.has(MineDeepGate.GEAR):
		return "It needs a bronze gear"
	return "It needs 2 Workers, level %d" % int(_gate.content().level)


func _on_refilled() -> void:
	Sounds.play("rumble", MineArmShow.LOUD if _rules.arm.is_on else 1.0)
	shaken.emit(3.0, 0.6)
