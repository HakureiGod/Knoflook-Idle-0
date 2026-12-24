class_name MineLoot
extends RefCounted
## Ores that pop out of a block, bounce, and are sucked into your Worker.

signal picked(ore: String)

const BLOCK := PixelSize.BLOCK
const FLIES_FREE := 0.45  # seconds before it comes to you
const PULL := 0.2
const GRAVITY := 520.0
const BOUNCE := 0.5
const SPARKLES: Array[Vector2] = [Vector2(-9, -5), Vector2(8, -8), Vector2(10, 4), Vector2(-7, 7)]
const SPARKLE_SPEED := 13.0  # pictures per second

var _bits: MineBits
var _ores: Array[Dictionary] = []


func _init(bits: MineBits) -> void:
	_bits = bits


func pop(ore: String, cell: Vector2i, count := 1) -> void:
	var middle := (Vector2(cell) + Vector2(0.5, 0.5)) * BLOCK
	for number: int in count:
		_ores.append({"ore": ore, "at": middle, "from": middle, "age": 0.0, "picture": Art.picture(Content.item(ore).picture),
			"speed": Vector2(randf_range(-35, 35), randf_range(-170, -130))})


## A coin from every block, while there is a gold rush.
func pop_gold(hit: Dictionary) -> void:
	if hit.gold > 0:
		pop(Bag.GOLD, hit.cell)


## to: where your Worker is.
func pass_time(delta: float, to: Vector2) -> void:
	for ore: Dictionary in _ores:
		ore.age += delta
		if ore.age < FLIES_FREE:
			ore.speed.y += GRAVITY * delta
			var next: Vector2 = ore.at + ore.speed * delta
			if _bits.is_free(Vector2(next.x, ore.at.y)):
				ore.at.x = next.x
			if _bits.is_free(Vector2(ore.at.x, next.y + 4.0)) or ore.speed.y < 0.0:
				ore.at.y = next.y
			else:
				ore.speed = Vector2(ore.speed.x * 0.5, -ore.speed.y * BOUNCE)
			ore.from = ore.at
		else:
			var share := minf(1.0, (ore.age - FLIES_FREE) / PULL)
			ore.at = ore.from.lerp(to, share * share)
			if share == 1.0:
				picked.emit(ore.ore)
	_ores = _ores.filter(func(ore: Dictionary) -> bool: return ore.age < FLIES_FREE + PULL)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	for ore: Dictionary in _ores:
		var picture: Texture2D = ore.picture
		on.draw_texture(picture, (ore.at - Vector2(corner) - picture.get_size() / 2.0).round())
		# Sparkles that blink around it, each in its own rhythm.
		for number: int in SPARKLES.size():
			var beat := int(ore.age * SPARKLE_SPEED + number * 1.7) % 4
			if beat < 3:
				var sparkle := Art.picture("sparkle_%d" % (beat + 1))
				on.draw_texture(sparkle, (ore.at + SPARKLES[number] - Vector2(corner) - sparkle.get_size() / 2.0).round())
