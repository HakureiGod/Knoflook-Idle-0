class_name MineBossSigns
extends RefCounted
## What you need to see in the fight with the boss: where its attacks come, the rocks and their shadows, your
## shield, your hearts and its health bar.

const BLOCK := PixelSize.BLOCK
const DANGER := Color("ff5a3c")
const NOW := Color.WHITE
const BAR_TOP := 22.0
const PARRY_FOR := 0.35
## A place lights up this long before something comes, so in a wave you see it run to you.
const LIGHTS_UP := 1.0
const HEART_ROOM := 15
const HELMET_ROOM := 21
const ROCK := 18.0  # art pixels
const ROCK_FALLS := 0.28  # seconds
const SHADOW := Color(0.0, 0.0, 0.0, 0.55)
const FLIES_FOR := 0.55
const HEART: Array[String] = [
	"..###...###..", ".#ooo#.#ooo#.", "#owwoo#ooooo#", "#owooooooooo#", "#ooooooooooo#", ".#ooooooooo#.",
	"..#ooooooo#..", "...#ooooo#...", "....#ooo#....", ".....#o#.....", "......#......"]
const HEART_COLORS: Array[Color] = [Color("e8434f"), Color("4a3a44")]

var _rules: MineRules
var _boss: MineBoss
var _time := 0.0
var _parried_for := PARRY_FOR
## Since a crystal left your Mirror shield.
var _flies_for := FLIES_FOR
var _hearts: Array[ImageTexture] = []


func _init(rules: MineRules, boss: MineBoss) -> void:
	_rules = rules
	_boss = boss
	for color: Color in HEART_COLORS:
		var image := Image.create_empty(HEART[0].length(), HEART.size(), false, Image.FORMAT_RGBA8)
		for y: int in HEART.size():
			for x: int in HEART[0].length():
				var dot := HEART[y][x]
				if dot != ".":
					image.set_pixel(x, y, Color.BLACK if dot == "#" else color.lightened(0.6) if dot == "w" and color == HEART_COLORS[0] else color)
		_hearts.append(ImageTexture.create_from_image(image))


## gives: a crystal comes out of your Mirror shield.
func parry(gives: bool) -> void:
	_parried_for = 0.0
	if gives:
		_flies_for = 0.0


func pass_time(delta: float) -> void:
	_time = fmod(_time + delta, 60.0)
	_parried_for += delta
	_flies_for += delta


## The floor lights up where something comes, faster and faster, and is white in the moment to parry.
func draw_warnings(on: CanvasItem, corner: Vector2i) -> void:
	var floor_top := Vector2(0, _rules.ground.floor_row() * BLOCK) - Vector2(corner)
	for hit: Dictionary in _boss.hits:
		for column: int in hit.columns:
			var left := floor_top + Vector2(column * BLOCK, 0.0)
			var share := clampf(1.0 - hit.in / minf(hit.whole, LIGHTS_UP if _boss.attack == MineBoss.WAVE else INF), 0.0, 1.0)
			if _boss.attack == MineBoss.ROCKS:
				_draw_rock(on, left, hit)
			if share <= 0.0:
				continue
			var is_now := _boss.is_parry_time(column)
			if is_now or fmod(share * share * 7.0, 1.0) <= 0.6:
				on.draw_rect(Rect2(left + Vector2(0, -1), Vector2(BLOCK, 4 if is_now else 3)), NOW if is_now else DANGER)
			if _boss.attack in [MineBoss.PUNCH, MineBoss.WAVE]:
				_draw_crumbs(on, left, share, column)


## The shield before you. In the moment of a parry it shines.
func draw_shield(on: CanvasItem, middle: Vector2) -> void:
	if _flies_for < FLIES_FOR:
		var share := _flies_for / FLIES_FOR
		var row := Vector2(on.get_viewport_rect().size.x / 2.0, on.get_viewport_rect().size.y - 12.0)
		var crystal := MineCrystals.full_picture()
		var place := middle.lerp(row, share * share) - Vector2(0.0, sin(share * PI) * 26.0)
		on.draw_texture(crystal, (place - crystal.get_size() / 2.0).round())
	var is_parry := _parried_for < PARRY_FOR
	if is_parry:
		for number: int in 10:
			var way := Vector2.from_angle(number * TAU / 10.0)
			on.draw_line((middle + way * (12.0 + _parried_for * 60.0)).round(), (middle + way * (20.0 + _parried_for * 70.0)).round(),
				MineBossShow.PARRY_COLOR, 2.0)
	if not _boss.is_shielded() and not is_parry:
		return
	var is_mirror := _rules.deep_gate.gives_shield()
	var picture := Art.picture("shield_mirror" if is_mirror else "shield_plain")
	var size := picture.get_size()
	var at := (middle + Vector2(-size.x / 2.0, -10.0 if _boss.is_above else -4.0)).round()
	if is_parry and is_mirror:
		on.draw_circle((at + size / 2.0).round(), 13.0, Color.WHITE)
	elif is_parry:
		on.draw_rect(Rect2(at - Vector2(2, 2), size + Vector2(4, 4)), MineBossShow.PARRY_COLOR)
	on.draw_texture(picture, at)


## Its health at the top, and your hearts under it, with the hits your helmet still stops.
func draw_numbers(on: CanvasItem, width: int, is_hurt: bool) -> void:
	var empty := Art.picture("boss_bar_empty")
	var at := Vector2(roundf((width - empty.get_width()) / 2.0), BAR_TOP)
	on.draw_texture(empty, at)
	var fill := Art.picture("boss_bar_fill")
	var part := Vector2(ceilf(fill.get_width() * float(_boss.health) / _boss.most_health()), fill.get_height())
	on.draw_texture_rect_region(fill, Rect2(at + Vector2(3, 3), part), Rect2(Vector2.ZERO, part))
	var most := _boss.most_hearts()
	var left := roundf((width - most * HEART_ROOM - _boss.saves * HELMET_ROOM) / 2.0) + 1.0
	for number: int in most:
		var has := number < _boss.hearts
		var is_new_loss := not has and is_hurt and fmod(_time, 0.14) > 0.07
		on.draw_texture(_hearts[0 if has or is_new_loss else 1], Vector2(left + number * HEART_ROOM, BAR_TOP + 17))
	for number: int in _boss.saves:
		on.draw_texture(GearPicture.of("%s_helmet" % _rules.gear.wears().helmet), Vector2(left + most * HEART_ROOM + number * HELMET_ROOM, BAR_TOP + 15))


## Cracks where a fist comes, and crumbs that jump up or fall down.
func _draw_crumbs(on: CanvasItem, left: Vector2, share: float, column: int) -> void:
	var edge := left - Vector2(0, 2 * BLOCK if _boss.is_above else 0)
	on.draw_texture(MineCracks.picture(clampi(1 + floori(share * 3.0), 1, 3), column % 3 + 1), edge - Vector2(0, BLOCK if _boss.is_above else 0))
	for number: int in 4:
		var far := roundf(randf_range(0.0, 10.0 * share))
		var at := edge + Vector2(randi_range(3, 27), 1.0 + far if _boss.is_above else -3.0 - far)
		on.draw_rect(Rect2(at, Vector2(2, 2)), Color("9aa3b5"))


## It works itself loose under the boss, then falls. Its shadow grows. With ore in it, you see the ore.
func _draw_rock(on: CanvasItem, left: Vector2, hit: Dictionary) -> void:
	var share: float = clampf(1.0 - hit.in / hit.whole, 0.0, 1.0)
	var wide := roundf(lerpf(6.0, 26.0, share))
	on.draw_rect(Rect2(left + Vector2((BLOCK - wide) / 2.0, 1.0), Vector2(wide, 4.0)), SHADOW)
	var fallen := clampf(1.0 - hit.in / ROCK_FALLS, 0.0, 1.0)
	var top := -2.0 * BLOCK - ROCK + minf(1.0, share * 1.6) * (ROCK - 4.0)
	var at := left + Vector2((BLOCK - ROCK) / 2.0, roundf(lerpf(top, -ROCK, fallen * fallen)))
	if fallen == 0.0:
		at.x += randi_range(-1, 1)
	on.draw_rect(Rect2(at - Vector2(1, 0), Vector2(ROCK + 2.0, ROCK)), Color.BLACK)
	on.draw_rect(Rect2(at - Vector2(0, 1), Vector2(ROCK, ROCK + 2.0)), Color.BLACK)
	on.draw_texture_rect_region(Art.picture("boss_block"), Rect2(at, Vector2(ROCK, ROCK)), Rect2(6, 24, ROCK, ROCK), MineBossPicture.SHADE)
	if hit.ore != "":
		var ore := Art.picture(Content.item(hit.ore).picture)
		on.draw_texture(ore, (at + (Vector2(ROCK, ROCK) - ore.get_size()) / 2.0).round())
