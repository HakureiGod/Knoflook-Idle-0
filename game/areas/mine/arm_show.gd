class_name MineArmShow
extends RefCounted
## Tells when you dig by yourself: a moment after you let go of the screen. Also says why it stops.

signal noted(text: String)

const REASONS: Dictionary[String, String] = {
	"crack": "The crack waits for you", "door": "The last block is for you", "boss": "The last block is for you"}
const SWING := 0.34  # seconds, slower than your own
const LOUD := 0.4

var _rules: MineRules
var _still_for := 0.0
var _told_room := -1


func _init(rules: MineRules) -> void:
	_rules = rules
	rules.arm.is_on = false


## is_busy: something else goes on, such as a fight.
func pass_time(delta: float, finger: MineFinger.State, is_busy: bool) -> void:
	_still_for = 0.0 if finger != MineFinger.State.UP or is_busy else _still_for + delta
	_rules.arm.is_on = _rules.arm.level > 0 and _still_for >= _rules.arm.starts_after()
	if _rules.arm.rests() and _told_room != _rules.ground.room:
		_told_room = _rules.ground.room
		noted.emit(REASONS[_rules.arm.waits_for()])


func wants_hit() -> bool:
	return _rules.arm.is_on and not _rules.arm.rests()
