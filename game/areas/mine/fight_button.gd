class_name FightButton
extends Button
## At the top of the mine: down to the boss for another fight, whenever you want. Away from where you dig, so you
## don't press it by accident.

const TOP := 30.0  # art pixels
const GLOW := Color(1.0, 0.7, 0.6)
const GLOWS_EVERY := 1.4  # seconds

var _rules: MineRules
var _time := 0.0
var _pixel := 1


func _init(rules: MineRules) -> void:
	_rules = rules
	text = "Fight the boss"
	visible = false
	pressed.connect(func() -> void: (rules.gate if rules.gate.offers_fight() else rules.gate_here()).fight())


func fit(pixel: int) -> void:
	_pixel = pixel


func _process(delta: float) -> void:
	_time = fmod(_time + delta, GLOWS_EVERY)
	visible = _rules.gate.offers_fight() or _rules.deep_gate.offers_fight()
	position = Vector2((get_parent_control().size.x - size.x) / 2.0, TOP * _pixel).round()
	modulate = Color.WHITE.lerp(GLOW, 0.5 - 0.5 * cos(_time / GLOWS_EVERY * TAU))
