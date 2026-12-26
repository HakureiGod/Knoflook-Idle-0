class_name AreaView
extends PixelPane
## The base of every area's view: draws what its rules say, and passes your taps on to them.

## Something short to show at the top of the screen.
signal noted(text: String)
signal bag_wanted
## You took what came in while you were away.
signal night_opened
## Show this window over the game.
signal window_wanted(window: GameWindow)

var rules: AreaRules
## Something that belongs beside the numbers at the top, or null.
var top_part: Control
## A window lies over the game.
var is_covered := false

var _listeners := Listeners.new()


## Call this once, before the view is shown.
func open(area_rules: AreaRules) -> void:
	_listeners.watch(area_rules, set_rules.bind(area_rules))


func _exit_tree() -> void:
	_listeners.stop(self)


## Makes the view. Every area adds its own parts here.
func set_rules(area_rules: AreaRules) -> void:
	rules = area_rules
