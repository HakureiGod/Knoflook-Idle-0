class_name DrillGauge
extends Control
## How much coal is in the tank of the Drill. Red when it is almost empty.

const SIZE := Vector2(24, 5)  # art pixels
const FULL := Color("fee761")
const LOW := Color("ff5a3c")
const EMPTY := Color("333941")

var _drill: MineDrill
var _pixel := 1


func _init(drill: MineDrill) -> void:
	_drill = drill
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func fit(pixel: int, wide := SIZE.x) -> void:
	_pixel = pixel
	custom_minimum_size = Vector2(wide, SIZE.y) * pixel
	size = custom_minimum_size


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	draw_on(self, Rect2(Vector2.ZERO, size), _drill, _pixel)


static func draw_on(on: CanvasItem, place: Rect2, drill: MineDrill, pixel: float) -> void:
	on.draw_rect(place, Color.BLACK)
	var inside := place.grow(-pixel)
	on.draw_rect(inside, EMPTY)
	var share := clampf(drill.coal / drill.tank(), 0.0, 1.0)
	on.draw_rect(Rect2(inside.position, Vector2(ceilf(inside.size.x * share / pixel) * pixel, inside.size.y)), LOW if drill.is_low() else FULL)
