class_name WaitingButton
extends TabButton
## At the side of the mine: how many events wait for you. It is only there when you can start one.

const PLACE := Vector2(4, 26)  # art pixels
const HOPS_FOR := 0.4

var _rules: MineRules
var _pixel := 1
var _hopped_for := HOPS_FOR


func _init(rules: MineRules) -> void:
	super("", "map")
	_rules = rules
	visible = false
	rules.events.saved.connect(func(_kind: String) -> void: _hopped_for = 0.0)


func fit(pixel: int) -> void:
	super(pixel)
	_pixel = pixel


func _process(delta: float) -> void:
	_hopped_for += delta
	var count := _rules.events.waiting.size()
	visible = count > 0 and _rules.gate.can_fight()
	text = str(count)
	var hop := roundf(6.0 * absf(sin(_hopped_for / HOPS_FOR * TAU))) if _hopped_for < HOPS_FOR else 0.0
	position = (PLACE - Vector2(0.0, hop)) * _pixel
