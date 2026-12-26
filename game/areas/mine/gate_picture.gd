class_name MineGatePicture
extends RefCounted
## The gate while the boss in it sleeps: a stone floor with closed eyes and two sockets. Also how it opens.

const BLOCK := PixelSize.BLOCK
const WIDTH := MineRules.COLUMNS * BLOCK
const SHADE := Color(0.8, 0.76, 0.86)
## The middle of each socket in the floor.
const SOCKETS: Dictionary[String, Vector2] = {
	MineGate.HANDLE: Vector2(30, 24), MineGate.LEVEL: Vector2(162, 24),
	MineDeepGate.GEAR: Vector2(30, 24), MineDeepGate.WORKERS: Vector2(162, 24),
	MineDeepGate.BEAMS: Vector2(30, 24), MineDeepGate.WOODCUTTING: Vector2(162, 24),
}
const SOCKET := 12.0
const HOLE := Color("14101c")
const RIM := Color("3a3648")
const RIM_FULL := Color("ffd23f")
const RIM_MISSING := Color("ff6b5e")
const FACE_TOP := 6.0
## In the picture of the face, the eyes end and the mouth begins here.
const MOUTH_FROM := 18.0
const EYES_MIDDLE := 8.0
const LID := Vector2(16, 2)
const LIGHTS: Array[Color] = [Color("7a5cff"), Color("5ff2c8"), Color("f4fff0")]
const FONT := preload("res://assets/fonts/clear_font.woff2")
const FONT_SIZE := 9


## at: the top left of the floor. bright: 0 to 1.
static func draw_floor(on: CanvasItem, at: Vector2, bright: float) -> void:
	on.draw_texture(Art.picture("boss_block"), at, _shaded(bright))


## open: how far its eyes are open, 0 to 1. The eyes open from their middle, in whole pixels.
static func draw_face(on: CanvasItem, at: Vector2, open: float) -> void:
	var face := Art.picture("boss_face")
	var place := at + Vector2(roundf((WIDTH - face.get_width()) / 2.0), FACE_TOP)
	var mouth := Rect2(0.0, MOUTH_FROM, face.get_width(), face.get_height() - MOUTH_FROM)
	on.draw_texture_rect_region(face, Rect2(place + mouth.position, mouth.size), mouth)
	var height := roundf(MOUTH_FROM * open)
	if height >= 2.0:
		on.draw_texture_rect_region(face, Rect2(place + Vector2(0.0, roundf(EYES_MIDDLE * (1.0 - open))), Vector2(face.get_width(), height)),
			Rect2(0.0, 0.0, face.get_width(), MOUTH_FROM))
		return
	for eye: Vector2 in MineBossPicture.EYES.boss_face:
		var lid := place + eye + Vector2(-LID.x / 2.0, 2.0)
		on.draw_rect(Rect2(lid, LID), Color.BLACK)
		for end: float in [-2.0, LID.x]:
			on.draw_rect(Rect2(lid + Vector2(end, -2.0), Vector2(2, 2)), Color.BLACK)


## need: one of the needs of a gate. turn: which picture of the handle.
static func draw_socket(on: CanvasItem, at: Vector2, need: String, is_filled: bool, is_missing: bool, bright := 1.0, turn := 0) -> void:
	var middle := at + SOCKETS[need]
	var rim := RIM_MISSING if is_missing else RIM_FULL if is_filled else RIM
	on.draw_circle(middle, SOCKET, _dark(rim, bright))
	on.draw_circle(middle, SOCKET - 2.0, HOLE)
	draw_need(on, middle, need, _dark(Color.WHITE, bright) if is_filled else Color(0.3, 0.28, 0.36), turn)


static func draw_need(on: CanvasItem, middle: Vector2, need: String, color := Color.WHITE, turn := 0) -> void:
	if need == MineGate.HANDLE:
		var picture := handle(turn)
		on.draw_texture(picture, (middle - picture.get_size() / 2.0).round(), color)
		return
	if need != MineGate.LEVEL:
		var thing := deep_need(need)
		on.draw_texture(thing, (middle - thing.get_size() / 2.0).round(), color)
		return
	var text := str(MineGate.needed_level())
	var width := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	on.draw_string(FONT, (middle + Vector2(-width / 2.0, 3.0)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE, color * RIM_FULL)


## What the second gate asks for, as a picture.
static func deep_need(need: String) -> Texture2D:
	if need == MineDeepGate.GEAR:
		return GearPicture.of(AreaList.content("mine").deep_gate.gear)
	return Art.picture({MineDeepGate.WORKERS: "worker_icon", MineDeepGate.BEAMS: "oak_beams", MineDeepGate.WOODCUTTING: "prof_woodcutting"}[need])


static func handle(turn := 0) -> Texture2D:
	return Art.picture("gate_handle_%d" % (turn % 3 + 1))


## Light from below through the crack in the middle. share: 0 for closed to 1 for open.
static func draw_open(on: CanvasItem, at: Vector2, share: float, time: float) -> void:
	var gap := roundf(share * share * 26.0)
	var middle := at.x + WIDTH / 2.0
	on.draw_rect(Rect2(at, Vector2(WIDTH, 2 * BLOCK)), Color.BLACK)
	if gap >= 1.0:
		for number: int in LIGHTS.size():
			var wide := gap * (1.0 - number * 0.3)
			on.draw_rect(Rect2(middle - wide, at.y, wide * 2.0, 2 * BLOCK), LIGHTS[number])
		for number: int in 5:  # rays that go up
			var lean := (number - 2) * 26.0 + 5.0 * sin(time * 3.0 + number)
			var high := (70.0 + 14.0 * sin(time * 5.0 + number * 2.0)) * share
			var foot := Vector2(middle + (number - 2) * gap * 0.4, at.y)
			on.draw_line(foot.round(), (foot + Vector2(lean, -high)).round(), Color(LIGHTS[1 + number % 2], 0.55), roundf(1.0 + 3.0 * share))
	var picture := Art.picture("boss_block")
	# They slide into the walls.
	var half := Vector2(WIDTH / 2.0 - gap, picture.get_height())
	on.draw_texture_rect_region(picture, Rect2(at, half), Rect2(Vector2(gap, 0.0), half), SHADE)
	var right := WIDTH / 2.0
	on.draw_texture_rect_region(picture, Rect2(at + Vector2(right + gap, 0.0), half), Rect2(Vector2(right, 0.0), half), SHADE)


static func _dark(color: Color, bright: float) -> Color:
	return Color(color.r * bright, color.g * bright, color.b * bright)


static func _shaded(bright: float) -> Color:
	return _dark(SHADE, bright)
