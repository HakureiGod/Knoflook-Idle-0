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


## Called once, before the view is shown.
func set_rules(area_rules: AreaRules) -> void:
	rules = area_rules
