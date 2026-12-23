class_name MineCracks
extends RefCounted
## Cracks over a block that holds up others: more of them each time. A placeholder made in code.

const SIZE := 32
const COLOR := Color("2b1614")
## Lines from point to point. Each step shows one more group.
const LINES: Array[Array] = [
	[[Vector2(15, 0), Vector2(13, 6), Vector2(17, 11), Vector2(14, 17)], [Vector2(17, 11), Vector2(23, 13)]],
	[[Vector2(14, 17), Vector2(18, 23), Vector2(16, 31)], [Vector2(14, 17), Vector2(7, 19), Vector2(3, 25)]],
	[[Vector2(23, 13), Vector2(27, 19), Vector2(31, 20)], [Vector2(13, 6), Vector2(6, 8), Vector2(0, 7)],
		[Vector2(18, 23), Vector2(25, 26)]],
]

static var _made: Dictionary[Vector2i, ImageTexture] = {}


## stage: 1 to 3. kind: 1 to 3, mirrored in a different way each.
static func picture(stage: int, kind: int) -> ImageTexture:
	var key := Vector2i(stage, kind)
	if not _made.has(key):
		_made[key] = _make(stage, kind)
	return _made[key]


static func _make(stage: int, kind: int) -> ImageTexture:
	var image := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	for group: int in stage:
		for line: Array in LINES[group]:
			for part: int in line.size() - 1:
				var from: Vector2 = line[part]
				var to: Vector2 = line[part + 1]
				var steps := int(maxf(absf(to.x - from.x), absf(to.y - from.y)))
				for step: int in steps + 1:
					var at := Vector2i(from.lerp(to, float(step) / steps).round())
					image.set_pixelv(at, COLOR)
					if stage == 3 and step % 3 != 0 and at.x < SIZE - 1:
						image.set_pixelv(at + Vector2i.RIGHT, COLOR)
	if kind == 2:
		image.flip_x()
	elif kind == 3:
		image.flip_y()
	return ImageTexture.create_from_image(image)
