class_name MineEffects
extends RefCounted
## What the parts of your pickaxe do to be seen: the thump of the Hammer, the crack of the Chisel,
## lightning, and the glow around a vein. The damage gets the colour of what it came from.

const BLOCK := PixelSize.BLOCK
const COLORS: Dictionary[String, Color] = {
	MinePickaxe.AROUND: Color("ff9d4d"), MinePickaxe.BELOW: Color("9fd8ff"), MinePickaxe.LIGHTNING: Color("ffe34d"),
}
const IRON := "iron_ore"
## Always on iron, so nobody takes it for coal: {from the middle of the block: its colour}.
const SHINE: Dictionary[Vector2, Color] = {Vector2(-3, 2): Color("e8f0fa"), Vector2(-2, 2): Color("aebccd"),
	Vector2(1, 5): Color("e8f0fa"), Vector2(2, 4): Color("aebccd"), Vector2(3, 0): Color("aebccd")}
const VEIN_COLOR := Color("c98aff")
const VEIN_BEAT := 1.1  # seconds
const CORNER := 7.0  # length of the glowing corners
const LINE_LIFE := 0.26
const LINE_GROWS := 0.09
const JAGGED := 5.0
const BEAM_LIFE := 0.22
const BEAM_WIDTH := 9.0
const GLINT_EVERY := 2.2  # seconds
const GLINT_FOR := 0.3

var _bits: MineBits
## Each: {points, color, age}
var _lines: Array[Dictionary] = []
var _beams: Array[Dictionary] = []
var _time := 0.0
var _glints := 0.0


func _init(bits: MineBits) -> void:
	_bits = bits


## hits: the extra hits that came with a hit on this block.
func show_hits(block: Vector2i, hits: Array) -> void:
	var middle := _middle(block)
	var lowest := block
	for hit: Dictionary in hits:
		var at := _middle(hit.cell)
		if hit.broke:
			_bits.hit(hit.cell, MineLook.at("blocks_under_1", hit.cell.y), Vector2i.ZERO, hit, COLORS[hit.from])
		else:
			_bits.say(at + Vector2(randf_range(-6, 4), 0), NumberText.short(hit.damage), COLORS[hit.from])
		if hit.from == MinePickaxe.LIGHTNING:
			_add_line(middle, at, COLORS[hit.from])
		elif hit.from == MinePickaxe.BELOW and hit.cell.y > lowest.y:
			lowest = hit.cell
	if lowest != block:
		_add_line(middle, _middle(lowest) + Vector2(0, 12), COLORS[MinePickaxe.BELOW])


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, VEIN_BEAT)
	_glints = fmod(_glints + delta, GLINT_EVERY)
	for line: Dictionary in _lines + _beams:
		line.age += delta
	_beams = _beams.filter(func(beam: Dictionary) -> bool: return beam.age < BEAM_LIFE)
	_lines = _lines.filter(func(line: Dictionary) -> bool: return line.age < LINE_LIFE)


func draw(on: CanvasItem, corner: Vector2i) -> void:
	_draw_beams(on, corner)
	for line: Dictionary in _lines:
		var points: PackedVector2Array = line.points
		var shown := clampi(ceili(points.size() * line.age / LINE_GROWS), 2, points.size())
		var color: Color = line.color if line.age < LINE_LIFE * 0.7 else line.color.darkened(0.4)
		for number: int in shown - 1:
			var from := (points[number] - Vector2(corner)).round()
			var to := (points[number + 1] - Vector2(corner)).round()
			on.draw_line(from + Vector2.RIGHT, to + Vector2.RIGHT, Color.BLACK, 1.0)
			on.draw_line(from, to, color, 1.0)


## Glowing corners around a block of a vein, with its ore in the middle. at: its top left on the picture.
func draw_vein_block(on: CanvasItem, at: Vector2, ore: String) -> void:
	var beat := 0.5 - 0.5 * cos(_time / VEIN_BEAT * TAU)
	var inset := roundf(1.0 + 2.0 * beat)
	var box := Rect2(at, Vector2(BLOCK, BLOCK)).grow(-inset)
	var color := VEIN_COLOR.lerp(Color.WHITE, roundf(beat * 2.0) / 4.0)
	for x: int in 2:
		for y: int in 2:
			var point := box.position + Vector2(x * (box.size.x - 1.0), y * (box.size.y - 1.0))
			on.draw_rect(Rect2(point - Vector2(x * (CORNER - 1.0), 0), Vector2(CORNER, 1)), color)
			on.draw_rect(Rect2(point - Vector2(0, y * (CORNER - 1.0)), Vector2(1, CORNER)), color)
	var picture := Art.picture(Content.item(ore).picture)
	on.draw_texture(picture, (at + (Vector2(BLOCK, BLOCK) - picture.get_size()) / 2.0).round())


func _middle(cell: Vector2i) -> Vector2:
	return (Vector2(cell) + Vector2(0.5, 0.5)) * BLOCK


## A thick straight line that is there at once and gets thinner.
func add_beam(from: Vector2, to: Vector2, color: Color) -> void:
	_beams.append({"from": from, "to": to, "color": color, "age": 0.0})


func _draw_beams(on: CanvasItem, corner: Vector2i) -> void:
	for beam: Dictionary in _beams:
		var wide := ceilf(BEAM_WIDTH * (1.0 - beam.age / BEAM_LIFE))
		var from: Vector2 = (beam.from - Vector2(corner)).round()
		var to: Vector2 = (beam.to - Vector2(corner)).round()
		on.draw_line(from, to, beam.color, wide)
		if wide > 3.0:
			on.draw_line(from, to, Color.WHITE, wide - 3.0)


## A glint now and then on ores you can see. Each in its own rhythm.
## In the dark they glint all the time.
func draw_glint(on: CanvasItem, at: Vector2, cell: Vector2i, is_dark := false) -> void:
	var every := GLINT_EVERY / 4.0 if is_dark else GLINT_EVERY
	var beat := fmod(_glints + absi(hash(cell)) % 100 / 100.0 * every, every) / GLINT_FOR
	if beat < 1.0:
		var picture := Art.picture("sparkle_%d" % (int(beat * 3.0) + 1))
		on.draw_texture(picture, (at + Vector2(21, 11) - picture.get_size() / 2.0).round())


func _add_line(from: Vector2, to: Vector2, color: Color) -> void:
	var points: PackedVector2Array = [from]
	var steps := maxi(2, roundi(from.distance_to(to) / 9.0))
	var across := (to - from).normalized().orthogonal()
	for step: int in range(1, steps):
		points.append(from.lerp(to, float(step) / steps) + across * randf_range(-JAGGED, JAGGED))
	points.append(to)
	_lines.append({"points": points, "color": color, "age": 0.0})


## What shows of the ores in the dirt: lit veins and glints.
func draw_ores(on: CanvasItem, rules: MineRules, wall: MineWall, corner: Vector2i, is_dark: bool) -> void:
	var place := func(cell: Vector2i) -> Vector2: return Vector2(cell * PixelSize.BLOCK - corner) + wall.offset_of(cell)
	var lit := rules.sight.lit()
	for cell: Vector2i in lit:
		draw_vein_block(on, place.call(cell), lit[cell])
	var seen := rules.sight.all() if is_dark else rules.sight.uncovered()
	seen.merge(rules.things.glinting())
	for cell: Vector2i in seen:
		draw_glint(on, place.call(cell), cell, is_dark)
		if seen[cell] == IRON:
			_draw_shine(on, place.call(cell), rules.ground.stage(cell))
	for cell: Vector2i in rules.sight.finds(rules.book, rules.finds):
		draw_glint(on, place.call(cell), cell)


func _draw_shine(on: CanvasItem, at: Vector2, stage: int) -> void:
	for spot: Vector2 in SHINE:
		var place := Vector2(PixelSize.BLOCK, PixelSize.BLOCK) / 2.0 + spot
		if place.y > MineDigger.SINKS[stage]:
			on.draw_rect(Rect2((at + place).round(), Vector2.ONE), SHINE[spot])
