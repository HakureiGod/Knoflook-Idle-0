class_name TestMenu
extends GameScreen
## Shortcuts for testing: go deeper, gain levels, see the speed, start over. Not for the finished game.

const SURE_FOR := 3.0
const METRES := 25

var _sure_left := 0.0

@onready var _message: Label = %Message
@onready var _start_over: Button = %StartOver


func _ready() -> void:
	%Deeper.text = "%d m deeper" % METRES
	%Deeper.pressed.connect(func() -> void:
		var mine: MineRules = Session.game.area("mine")
		mine.jump_down(METRES)
		_message.text = "You are at %s" % mine.status())
	%Learn.pressed.connect(func() -> void:
		Session.game.skills.add(MineRules.SKILL, 50)
		_message.text = "Mining level %d" % Session.game.skills.level(MineRules.SKILL))
	%Speed.pressed.connect(func() -> void:
		PlayScreen.shows_speed = not PlayScreen.shows_speed
		_message.text = "The speed is %s" % ("shown" if PlayScreen.shows_speed else "hidden"))
	%Back.pressed.connect(go_back)
	_start_over.pressed.connect(_ask_start_over)
	super()


func _process(delta: float) -> void:
	if _sure_left > 0.0:
		_sure_left -= delta
		if _sure_left <= 0.0:
			_start_over.text = "Start over"


## The first tap asks, the second one within a few seconds does it.
func _ask_start_over() -> void:
	if _sure_left <= 0.0:
		_sure_left = SURE_FOR
		_start_over.text = "Sure? Tap again"
		return
	_sure_left = 0.0
	_start_over.text = "Start over"
	Session.start_over()
	_message.text = "A new game"
