class_name CookWindow
extends GameWindow
## The campfire: choose a meal, see what it needs and does, and cook it.

const OFF := Color(0.5, 0.5, 0.55)
const GOOD_COLOR := Color("5ff2c8")
const SOFT_COLOR := Color(0.584, 0.624, 0.741)
const COLUMNS := 3

var _meals: Meals
var _bag: Bag
var _chosen := ""
var _grid := GridContainer.new()
var _name: Label
var _does: Label
var _cost := HFlowContainer.new()
var _cook := Button.new()
var _state: Label


func _init(rules: ForestRules, pixel_size: int) -> void:
	super("Campfire", pixel_size, "Close")
	_meals = rules.meals
	_bag = rules.bag
	_chosen = _best()
	_grid.columns = COLUMNS
	_grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	lines.add_child(_grid)
	_name = add_text("")
	_name.add_theme_color_override("font_color", HEAD_COLOR)
	_does = add_text("")
	_does.custom_minimum_size.y = 22 * pixel  # room for two lines, so nothing jumps
	_cost.alignment = FlowContainer.ALIGNMENT_CENTER
	lines.add_child(_cost)
	_cook.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_cook.pressed.connect(func() -> void:
		if _meals.cook(_chosen):
			Sounds.play("cook")
			Input.vibrate_handheld(40)
		_refresh())
	lines.add_child(_cook)
	_state = add_text("")
	_state.custom_minimum_size.y = 22 * pixel
	_refresh()
	_bag.changed.connect(_on_changed)


func _exit_tree() -> void:
	_bag.changed.disconnect(_on_changed)


func _on_changed(_item: String) -> void:
	_refresh.call_deferred()


## What you eat now, or else the best one you can cook.
func _best() -> String:
	var ids := Meals.ids()
	var ready := ids.filter(_meals.can_cook)
	return _meals.now if _meals.now != "" else ids[0] if ready.is_empty() else ready[-1]


func _process(_delta: float) -> void:
	if _meals.now == "":
		_state.text = "A meal helps you while you play"
		_state.add_theme_color_override("font_color", SOFT_COLOR)
	else:
		_state.text = "%s: still %s" % [Meals.data(_meals.now).name, NumberText.clock(_meals.left)]
		_state.add_theme_color_override("font_color", GOOD_COLOR)


## How often you can cook it with what you have.
func _times(meal: String) -> int:
	var needs: Dictionary = Meals.data(meal).needs
	return needs.keys().map(func(item: String) -> int: return _bag.amount(item) / int(needs[item])).min()


func _refresh() -> void:
	StationWindow.clear(_grid)
	for id: String in Meals.ids():
		var cell := TabButton.new("%dx" % _times(id), Meals.data(id).picture)
		cell.fit(pixel)
		cell.custom_minimum_size.x = 40 * pixel
		cell.show_chosen(id == _chosen)
		cell.modulate = Color.WHITE if _bag.has(Meals.data(id).needs) or id == _meals.now else OFF
		cell.pressed.connect(func() -> void:
			_chosen = id
			_refresh.call_deferred())
		_grid.add_child(cell)
	var data := Meals.data(_chosen)
	_name.text = data.name
	_does.text = "%s, for %d minutes" % [data.text, data.minutes]
	StationWindow.show_needs(_cost, data.needs, _bag, pixel)
	_cook.text = "You have enough" if _meals.is_enough(_chosen) else "Cook more" if _meals.now == _chosen else "Cook"
	StationWindow.switch(_cook, _meals.can_cook(_chosen))
	_process(0.0)
