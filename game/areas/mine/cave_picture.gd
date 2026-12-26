class_name MineCavePicture
extends RefCounted
## Draws the glowing crack of a side cave, and the sparkles around what lies in there.

const GLOW := Color("ffd75e")
const GLOW_EDGE := Color("c8641e")
## The crack from its top to its bottom: how far it goes into the wall, in art pixels.
const CRACK: Array[Vector2] = [
	Vector2(1, 3), Vector2(6, 8), Vector2(2, 13), Vector2(8, 18), Vector2(4, 23), Vector2(9, 29)]
const SIDE_CRACKS: Array[Vector2] = [Vector2(6, 8), Vector2(11, 6), Vector2(8, 18), Vector2(12, 21)]


## Light from the cave shines through the crack, and flickers. start: the top of its block, at the wall.
static func draw_crack(on: CanvasItem, start: Vector2, side: int, time: float) -> void:
	var flip := Vector2(side, 1.0)
	var is_bright := fmod(time, 1.1) < 0.7
	for look: Array in [[Color.BLACK, 6.0], [GLOW_EDGE, 4.0], [GLOW if is_bright else GLOW_EDGE.lightened(0.2), 2.0]]:
		for number: int in CRACK.size() - 1:
			on.draw_line(start + CRACK[number] * flip, start + CRACK[number + 1] * flip, look[0], look[1])
		for number: int in range(0, SIDE_CRACKS.size(), 2):
			on.draw_line(start + SIDE_CRACKS[number] * flip, start + SIDE_CRACKS[number + 1] * flip, look[0], look[1] - 1.0)
	for number: int in 3:  # rays into the shaft
		var length := roundf(5.0 + 3.0 * sin(time * 5.0 + number * 2.0))
		var from := start + Vector2(-2.0, 7.0 + number * 9.0) * flip
		on.draw_line(from, from - Vector2(length * side, 0.0), GLOW if is_bright else GLOW_EDGE, 1.0)
	sparkle(on, start + Vector2(-4.0, 16.0) * flip, 9.0, time)


static func sparkle(on: CanvasItem, at: Vector2, away: float, time: float) -> void:
	for number: int in 3:
		var beat := int(time * 7.0 + number * 2.3) % 6
		if beat < 3:
			var picture := Art.picture("sparkle_%d" % (beat + 1))
			var way := Vector2.from_angle(number * 2.2 + floorf(time * 7.0 / 6.0 + number * 0.38))
			on.draw_texture(picture, (at + way * away - picture.get_size() / 2.0).round())
