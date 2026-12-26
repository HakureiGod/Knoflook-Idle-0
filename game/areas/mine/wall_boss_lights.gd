class_name MineWallBossLights
extends RefCounted
## The light in the second half of the fight in the wall: the boss sucks in air, blows out your lantern and the seal,
## and in the black its eyes light up. Then your own light comes back, but smaller. Also how it falls to pieces.

const State := MineBoss.State
const REACH := 58.0  # art pixels, your light in the dark
## Since half of its health was gone, in seconds.
const BLOWS := 1.4
const EYES := 2.4
const LANTERN := 3.3
const FLICKERS := 0.5
## Since you won.
const BURSTS := 0.7
const FALLS := 1.3
const FALLS_EVERY := 0.13
const LIGHT_BACK := 1.6
const CHEST := 3.1
const GRAVITY := 620.0
## How bright stone is that no light falls on.
const DARKEST := 0.07
const RINGS: Array[Vector2] = [Vector2(0.3, 1.0), Vector2(0.5, 0.75), Vector2(0.72, 0.5), Vector2(1.0, 0.28)]
const AIR := Color("dbe7f5")
const GEM := Color("b4f6ff")

## 0 for the normal light, 1 when there is only yours.
var gloom := 0.0
## Seconds since half of its health was gone, and since you won.
var loose_for := 99.0
var won_for := 0.0

var _boss: MineWallBoss
var _digger: MineDigger
var _before := 0.0


func _init(boss: MineWallBoss, digger: MineDigger) -> void:
	_boss = boss
	_digger = digger


func pass_time(delta: float) -> void:
	_before = won_for if _boss.state == State.WON else loose_for
	loose_for += delta
	won_for = won_for + delta if _boss.state == State.WON else 0.0
	if _boss.is_here() and _boss.is_dark and loose_for >= BLOWS and won_for < LIGHT_BACK:
		gloom = 1.0
	else:
		gloom = move_toward(gloom, 0.0, delta * 1.2)


## This moment of the two shows just came.
func is_now(moment: float) -> bool:
	return _before < moment and (won_for if _boss.state == State.WON else loose_for) >= moment


func is_blowing() -> bool:
	return _boss.state == State.BREAKING_LOOSE


## Nothing at all to see.
func is_black() -> bool:
	return loose_for >= BLOWS and loose_for < EYES


## If your lantern burns. It flickers when it comes back.
func is_lit() -> bool:
	if loose_for < BLOWS or loose_for >= LANTERN + FLICKERS:
		return true
	return loose_for >= LANTERN and fmod(loose_for, 0.16) < 0.07


## How bright something is here, in art pixels of the mine, in the same flat rings as on the wall.
func bright(at: Vector2) -> float:
	if gloom <= 0.0:
		return 1.0
	var light := DARKEST
	if is_lit():
		var far := at.distance_to(_digger.middle()) / REACH
		for ring: Vector2 in RINGS:
			if far < ring.x:
				light = ring.y
				break
	return lerpf(1.0, 0.0 if is_black() else light, gloom)


func tint(at: Vector2) -> Color:
	var light := bright(at)
	return Color(light, light, light)


## How far this stone of the face has fallen, in art pixels. number: which one, from the first to fall.
func fallen(number: int) -> float:
	var falls_for := maxf(0.0, won_for - FALLS - number * FALLS_EVERY)
	return 0.5 * GRAVITY * falls_for * falls_for


## Air that goes into its mouth, and out of it again.
func draw_air(on: CanvasItem, mouth: Vector2) -> void:
	if not is_blowing() or loose_for >= BLOWS + 0.5:
		return
	var is_out := loose_for >= BLOWS
	for number: int in 22:
		var share := fmod(loose_for * (1.6 if not is_out else 2.0) + number * 0.37, 1.0)
		var way := Vector2.from_angle(number * 2.4)
		way.y = absf(way.y) if is_out else way.y
		var far := 110.0 * (share if is_out else 1.0 - share)
		var at := (mouth + way * (far + 8.0)).round()
		on.draw_line(at, (at + way * (5.0 + 9.0 * far / 110.0)).round(), Color(AIR, 0.75), 1.0)


## Light breaks out through the cracks of its face.
func draw_bursts(on: CanvasItem, middle: Vector2) -> void:
	if _boss.state != State.WON or won_for >= FALLS + 0.3:
		return
	var grown := clampf(won_for / FALLS, 0.0, 1.0)
	for number: int in 9:
		var at := middle
		var angle := number * TAU / 9.0 + 0.3
		for step: int in ceili(grown * 5.0):
			var to := at + Vector2.from_angle(angle + sin(number * 3.1 + step * 2.3) * 0.7) * 11.0
			on.draw_line(at.round(), to.round(), GEM if step % 2 == 0 else Color.WHITE, 3.0 if step < 2 else 2.0)
			at = to
