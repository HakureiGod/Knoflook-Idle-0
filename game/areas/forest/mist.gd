class_name ForestMist
extends RefCounted
## Banks of mist that slowly drift over one part of the Forest. Flat pieces, no soft edges.

const COLOR := Color(0.86, 0.93, 0.95, 0.2)
const BANKS := 40
const DRIFTS := 0.35  # metres per second
## Each bank is a few flat strips on each other: from its middle, and half as wide as this, in art pixels.
const STRIPS: Array[Vector2i] = [Vector2i(8, 20), Vector2i(-6, 38), Vector2i(4, 50), Vector2i(-10, 33)]
const STRIP_HIGH := 4

var _area: Rect2
var _time := 0.0


func _init(area: Array) -> void:
	_area = Rect2(area[0], area[1], area[2], area[3])


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 3600.0)


func draw(on: CanvasItem, world: ForestWorld, dark: float) -> void:
	var seen := Rect2(Vector2.ZERO, on.get_viewport_rect().size).grow(60.0)
	var color := Color(COLOR, COLOR.a * (1.0 - 0.45 * dark))
	for number: int in BANKS:
		var x := fposmod(number * 7.31 + _time * DRIFTS * (0.7 + number % 3 * 0.3), _area.size.x)
		var place := _area.position + Vector2(x, fposmod(number * 4.77, _area.size.y))
		var middle := (world.on_screen(place)).round()
		if not seen.has_point(middle):
			continue
		# It gets thin at both ends, so it never appears at once.
		var share := roundf(minf(1.0, minf(x, _area.size.x - x) / 5.0) * 6.0) / 6.0
		for strip: int in STRIPS.size():
			var half := roundf(STRIPS[strip].y * share * (0.8 + number % 4 * 0.15))
			var sway := roundf(sin(_time * 0.4 + number + strip) * 3.0)
			on.draw_rect(Rect2(middle.x + STRIPS[strip].x + sway - half, middle.y - 14.0 + strip * STRIP_HIGH, half * 2.0, STRIP_HIGH), color)
