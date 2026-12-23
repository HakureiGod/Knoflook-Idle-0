class_name AreaView
extends PixelPane
## The base of every area's view: draws what its rules say, and passes your taps on to them.

var rules: AreaRules


## Called once, before the view is shown.
func set_rules(area_rules: AreaRules) -> void:
	rules = area_rules
