class_name MineBossPicture
extends RefCounted
## How the boss looks: a stone floor with a face. It sinks before a slam, and its fist comes up through the cracks.
## Also your shield, your hearts and its health bar.

const BLOCK := PixelSize.BLOCK
const State := MineBoss.State
const SHADE := Color(0.8, 0.76, 0.86)
const STRUCK := Color(1.35, 1.3, 1.3)
const SINKS := 9.0  # art pixels before a slam
const JUMPS := 9.0
const FIST_UP := 0.06  # seconds
const FIST_STAYS := 0.22
const FIST_DOWN := 0.22
const PEEKS := 5.0  # art pixels of the fist you see just before it comes
const HURT_FOR := 0.8
const DANGER := Color("ff5a3c")
const NOW := Color.WHITE
const BAR_TOP := 22.0
const HEART: Array[String] = [
	"..###...###..", ".#ooo#.#ooo#.", "#owwoo#ooooo#", "#owooooooooo#", "#ooooooooooo#", ".#ooooooooo#.",
	"..#ooooooo#..", "...#ooooo#...", "....#ooo#....", ".....#o#.....", "......#......"]
const HEART_COLORS: Array[Color] = [Color("e8434f"), Color("4a3a44")]

var _rules: MineRules
var _boss: MineBoss
var _time := 0.0
var _awake_for := 0.0
var _struck_for := 1.0
var _landed_for := 9.0
var _landed: Dictionary = {}
var _lift_for := 9.0
var _lift := 0.0
var _hurt_for := HURT_FOR
var _is_out := false
var _hearts: Array[ImageTexture] = []


func _init(rules: MineRules) -> void:
	_rules = rules
	_boss = rules.boss
	for color: Color in HEART_COLORS:
		var image := Image.create_empty(HEART[0].length(), HEART.size(), false, Image.FORMAT_RGBA8)
		for y: int in HEART.size():
			for x: int in HEART[0].length():
				var dot := HEART[y][x]
				if dot != ".":
					image.set_pixel(x, y, Color.BLACK if dot == "#" else color.lightened(0.6) if dot == "w" and color == HEART_COLORS[0] else color)
		_hearts.append(ImageTexture.create_from_image(image))


func wake() -> void:
	_awake_for = 0.0
	_is_out = false
	_landed_for = 9.0
	_lift_for = 9.0
	_hurt_for = HURT_FOR


func warn() -> void:
	_landed_for = 9.0


func land(attack: Dictionary) -> void:
	_landed = attack
	_landed_for = 0.0
	if attack.outcome == MineBoss.HURT:
		_hurt_for = 0.0
		_jump(34.0)
	elif attack.kind == MineBoss.SLAM:
		_jump(14.0)


func strike() -> void:
	_struck_for = 0.0


## You fly up out of sight.
func knock_out() -> void:
	_is_out = true
	_lift_for = 0.0


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_awake_for += delta
	_struck_for += delta
	_landed_for += delta
	_lift_for += delta
	_hurt_for += delta


func lift() -> int:
	if _is_out:
		return roundi(_lift_for * 420.0)
	var share := _lift_for / 0.42
	return roundi(_lift * 4.0 * share * (1.0 - share)) if share < 1.0 else 0


## After a hit you blink for a moment.
func is_blinking() -> bool:
	return _hurt_for < HURT_FOR and fmod(_hurt_for, 0.14) > 0.07


func draw(on: CanvasItem, corner: Vector2i) -> void:
	var top := Vector2(0, _rules.ground.floor_row() * BLOCK) - Vector2(corner)
	var at := (top + _moved()).round()
	on.draw_rect(Rect2(top, Vector2(MineRules.COLUMNS * BLOCK, 2 * BLOCK)), Color.BLACK)
	var look := STRUCK if _struck_for < 0.05 else SHADE
	on.draw_texture(Art.picture("boss_block"), at, look)
	_draw_cracks(on, at)
	_draw_face(on, at)
	if _boss.attack != "":
		_draw_warning(on, at)
	_draw_fist(on, top)
	if _boss.is_stunned():
		_draw_stars(on, at)


## The shield before you. In the moment that makes a parry it is bright.
func draw_shield(on: CanvasItem, middle: Vector2) -> void:
	var is_parry: bool = _landed_for < 0.35 and _landed.get("outcome", "") == MineBoss.PARRIED
	if is_parry:
		for number: int in 10:
			var way := Vector2.from_angle(number * TAU / 10.0)
			on.draw_line((middle + way * (12.0 + _landed_for * 60.0)).round(), (middle + way * (20.0 + _landed_for * 70.0)).round(),
				MineBossShow.PARRY_COLOR, 2.0)
	if not _boss.is_shielded() and not is_parry:
		return
	var picture := Art.picture("shield_plain")
	var size := picture.get_size()
	var at := (middle + Vector2(-size.x / 2.0, -4.0)).round()
	if is_parry:
		on.draw_rect(Rect2(at - Vector2(2, 2), size + Vector2(4, 4)), MineBossShow.PARRY_COLOR)
	on.draw_texture(picture, at)


## Its health at the top, and your hearts under it.
func draw_numbers(on: CanvasItem, width: int) -> void:
	var empty := Art.picture("boss_bar_empty")
	var at := Vector2(roundf((width - empty.get_width()) / 2.0), BAR_TOP)
	on.draw_texture(empty, at)
	var fill := Art.picture("boss_bar_fill")
	var part := Vector2(ceilf(fill.get_width() * float(_boss.health) / _boss.most_health()), fill.get_height())
	on.draw_texture_rect_region(fill, Rect2(at + Vector2(3, 3), part), Rect2(Vector2.ZERO, part))
	var most := _boss.most_hearts()
	for number: int in most:
		var has := number < _boss.hearts
		var is_new_loss := not has and _hurt_for < HURT_FOR and fmod(_hurt_for, 0.14) > 0.07
		on.draw_texture(_hearts[0 if has or is_new_loss else 1], Vector2(roundf(width / 2.0 - most * 7.5) + number * 15 + 1, BAR_TOP + 17))


func _jump(pixels: float) -> void:
	_lift = pixels
	_lift_for = 0.0


## How far it is from its place.
func _moved() -> Vector2:
	var moved := Vector2.ZERO
	if _boss.state == State.WAKING:
		moved.x = randi_range(-1, 1)
	if _boss.state == State.WON:
		moved = Vector2(randi_range(-2, 2), randi_range(0, 3))
	if _boss.attack == MineBoss.SLAM:
		moved.y = SINKS * _boss.warning_share()
	elif _landed_for < 0.25 and _landed.get("kind", "") == MineBoss.SLAM:
		moved.y = -JUMPS * (1.0 - _landed_for / 0.25)
	if _struck_for < 0.08:
		moved.y += 1.0
	if _boss.is_stunned():
		moved.x += roundf(sin(_time * 5.0) * 2.0)
	return moved


## The less health, the more cracks.
func _draw_cracks(on: CanvasItem, at: Vector2) -> void:
	var gone := 1.0 - float(_boss.health) / _boss.most_health()
	for column: int in MineRules.COLUMNS:
		var stage := clampi(floori(gone * 5.0 - absf(column - 2.5) * 0.45), 0, 3)
		if stage > 0:
			on.draw_texture(MineCracks.picture(stage, column % 3 + 1), at + Vector2(column * BLOCK, 0.0))


func _draw_face(on: CanvasItem, at: Vector2) -> void:
	var shown := clampf((_awake_for - 0.5) / 0.6, 0.0, 1.0) if _boss.state == State.WAKING else 1.0
	var id := "boss_face"
	if _boss.is_stunned() or _boss.state in [State.LOST, State.WON]:
		id = "boss_face_approach"
	elif _boss.attack == MineBoss.SLAM or (_landed_for < 0.3 and _landed.get("kind", "") == MineBoss.SLAM):
		id = "boss_face_attack"
	var face := Art.picture(id)
	var place := at + Vector2(roundf((MineRules.COLUMNS * BLOCK - face.get_width()) / 2.0), 6.0)
	# It opens from its middle, in whole pixels.
	var height := roundf(face.get_height() * shown)
	var from := roundf((face.get_height() - height) / 2.0)
	if height > 0.0:
		on.draw_texture_rect_region(face, Rect2(place + Vector2(0.0, from), Vector2(face.get_width(), height)),
			Rect2(0.0, from, face.get_width(), height))
	if _boss.attack == MineBoss.PUNCH:
		for x: float in [15.0, 57.0]:  # its eyes light up
			on.draw_rect(Rect2(place + Vector2(x, 7.0), Vector2(3, 3)), NOW if _boss.is_parry_time() else DANGER)


## The edge where it comes lights up, faster and faster, and is white in the moment to parry.
func _draw_warning(on: CanvasItem, at: Vector2) -> void:
	var share := _boss.warning_share()
	var is_now := _boss.is_parry_time()
	if not is_now and fmod(share * share * 7.0, 1.0) > 0.6:
		return
	for column: int in _boss.columns:
		var left := at + Vector2(column * BLOCK, 0.0)
		on.draw_rect(Rect2(left + Vector2(0, -1), Vector2(BLOCK, 4 if is_now else 3)), NOW if is_now else DANGER)
		if _boss.attack == MineBoss.PUNCH:
			on.draw_texture(MineCracks.picture(clampi(1 + floori(share * 3.0), 1, 3), column % 3 + 1), left)
			for number: int in 4:
				var up := roundf(randf_range(0.0, 10.0 * share))
				on.draw_rect(Rect2(left + Vector2(randi_range(3, 27), -3.0 - up), Vector2(2, 2)), Color("9aa3b5"))


func _draw_fist(on: CanvasItem, top: Vector2) -> void:
	var up := 0.0
	var column := 0
	if _boss.attack == MineBoss.PUNCH:
		column = _boss.columns[0]
		up = PEEKS if _boss.is_parry_time() else 0.0
	elif _landed.get("kind", "") == MineBoss.PUNCH and _landed_for < FIST_UP + FIST_STAYS + FIST_DOWN:
		column = _landed.columns[0]
		var most := 12.0 if _landed.outcome in [MineBoss.PARRIED, MineBoss.BLOCKED] else float(BLOCK)
		up = most * minf(1.0, _landed_for / FIST_UP) * clampf((FIST_UP + FIST_STAYS + FIST_DOWN - _landed_for) / FIST_DOWN, 0.0, 1.0)
	if up >= 1.0:
		var size := Vector2(BLOCK, roundf(up))
		on.draw_texture_rect_region(Art.picture("boss_punch"), Rect2(top + Vector2(column * BLOCK, -size.y), size), Rect2(Vector2.ZERO, size), SHADE)


func _draw_stars(on: CanvasItem, at: Vector2) -> void:
	for number: int in 6:
		var angle := _time * 5.0 + number * TAU / 6.0
		var picture := Art.picture("sparkle_%d" % (int(_time * 9.0 + number) % 3 + 1))
		var place := at + Vector2(MineRules.COLUMNS * BLOCK / 2.0 + cos(angle) * 46.0, 12.0 + sin(angle) * 9.0)
		on.draw_texture(picture, (place - picture.get_size() / 2.0).round())
