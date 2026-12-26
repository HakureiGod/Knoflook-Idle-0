class_name MineWallBossSigns
extends MineBossSigns
## Where the attacks of the boss in the wall come: the floor lights up, sparkles, or shows the line of its eyes.

const FACE := MineWallBossPicture.EYES_AT
const GEM := Color("b4f6ff")

var _golem: MineWallBoss


func _init(rules: MineRules, boss: MineBoss) -> void:
	super(rules, boss)
	_golem = boss


## In the mirror trick nothing lights up: only the shadow tells.
func draw_warnings(on: CanvasItem, corner: Vector2i) -> void:
	if _boss.attack == MineWallBoss.MIRROR:
		return
	var floor_top := Vector2(0, _rules.ground.floor_row() * BLOCK) - Vector2(corner)
	for hit: Dictionary in _boss.hits:
		var lights := 0.5 if _boss.attack == MineWallBoss.SWEEP else INF
		var share := clampf(1.0 - hit.in / minf(hit.whole, lights), 0.0, 1.0)
		if _boss.attack == MineWallBoss.BEAM:
			_draw_line(on, floor_top, hit, share)
		elif _boss.attack == MineWallBoss.SHARDS:
			_draw_shards(on, floor_top, hit, share)
		for column: int in hit.columns:
			var left := floor_top + Vector2(column * BLOCK, 0.0)
			var is_now := _boss.is_parry_time(column)
			if share > 0.0 and (is_now or fmod(share * share * 7.0, 1.0) <= 0.6):
				on.draw_rect(Rect2(left + Vector2(0, -1), Vector2(BLOCK, 4 if is_now else 3)), NOW if is_now else DANGER)
			if _boss.attack == MineWallBoss.SPIKES:
				_draw_sparkles(on, left, share, column)


## From both eyes to where the beam comes. It stands still when it doesn't follow you anymore.
func _draw_line(on: CanvasItem, floor_top: Vector2, hit: Dictionary, share: float) -> void:
	var to := floor_top + Vector2((hit.columns[0] + hit.columns[-1] + 1) * BLOCK / 2.0, 0.0)
	var is_still: bool = hit.in <= float(_boss.content().attacks.beam.locks)
	for eye: Vector2 in FACE:
		var from := floor_top + Vector2(MineRules.COLUMNS * BLOCK / 2.0, 0.0) + eye
		for number: int in range(1, 12):
			if is_still or fmod(number + _time * 9.0, 3.0) < 1.6:
				var at := from.lerp(to, number / 12.0).round()
				on.draw_rect(Rect2(at - Vector2.ONE, Vector2(3, 3) if is_still else Vector2(2, 2)), GEM if share < 0.9 else NOW)


func _draw_sparkles(on: CanvasItem, left: Vector2, share: float, column: int) -> void:
	for number: int in 3:
		var beat := fmod(_time * 2.2 + number * 0.37 + column * 0.21, 1.0)
		if beat < 0.5:
			var picture := Art.picture("sparkle_%d" % (number % 3 + 1))
			on.draw_texture(picture, (left + Vector2(5.0 + number * 9.0, -5.0 - roundf(beat * 14.0 * (0.5 + share)))).round(), GEM)


## They hang in the air for a moment, and then come down.
func _draw_shards(on: CanvasItem, floor_top: Vector2, hit: Dictionary, share: float) -> void:
	var picture := Art.picture("golem_shard")
	var fallen := pow(clampf((share - 0.45) / 0.55, 0.0, 1.0), 2.0)
	for number: int in 5:
		var away := Vector2((number - 2) * 17.0, -66.0 - absf(number - 2.0) * -6.0)
		var to := floor_top + Vector2((hit.columns[0] + 0.5) * BLOCK + (number - 2) * 5.0, -8.0)
		on.draw_texture(picture, (to + away * (1.0 - fallen) - picture.get_size() / 2.0).round())
