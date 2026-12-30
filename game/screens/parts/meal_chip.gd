class_name MealChip
extends Button
## The meal that helps you now, with a line for how long it still does. Tap it to read what it does.

signal asked(text: String)

const BAR := Vector2(18, 2)  # art pixels
const ROOM := 2
const COLOR := Color("5ff2c8")
const LOW := Color("ff9d3f")
const LOW_FROM := 60.0  # seconds

var _meals: Meals
var _pixel := 1


func _init(meals: Meals) -> void:
	_meals = meals
	flat = true
	focus_mode = Control.FOCUS_NONE
	visible = false
	pressed.connect(func() -> void:
		if _meals.now != "":
			asked.emit("%s: %s, still %s" % [Meals.data(_meals.now).name, Meals.data(_meals.now).text.to_lower(), NumberText.clock(_meals.left)]))


func fit(pixel: int) -> void:
	_pixel = pixel
	custom_minimum_size = Vector2(BAR.x + ROOM * 2, 15 + ROOM * 3 + BAR.y) * pixel
	size = custom_minimum_size


func _process(_delta: float) -> void:
	visible = _meals.now != ""
	if visible:
		queue_redraw()


func _draw() -> void:
	if _meals.now == "":
		return
	var picture := Art.picture(Meals.data(_meals.now).picture)
	var room := Vector2(ROOM, ROOM) * _pixel
	draw_texture_rect(picture, Rect2(room, picture.get_size() * _pixel), false)
	var bar := Rect2(room + Vector2(0.0, 16.0) * _pixel, BAR * _pixel)
	draw_rect(bar.grow(_pixel), Color.BLACK)
	var share := minf(1.0, _meals.left / (float(Meals.data(_meals.now).minutes) * 60.0))
	draw_rect(Rect2(bar.position, Vector2(ceilf(BAR.x * share), BAR.y) * _pixel), LOW if _meals.left < LOW_FROM else COLOR)
