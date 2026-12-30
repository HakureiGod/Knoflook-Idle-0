class_name ForestSigns
extends RefCounted
## What is drawn over the Forest to tell you something: health of trees, names of buildings, your row of good hits, and
## how far the day is.

const GOOD := Color("ffd23f")
const BIG := Color("ff9d3f")
const BAR := Vector2(24, 3)
const DAY := Color("f2c94c")
const NIGHT := Color("4a5fa8")
const DAY_BAR := Vector2(46, 3)
const DAY_AT := Vector2(12, 11)  # from the top left
const FALLEN_HIGH := 44.0
const HIGH := 62.0

var _rules: ForestRules
var _world: ForestWorld
var _effects: ForestEffects


func _init(rules: ForestRules, world: ForestWorld, effects: ForestEffects) -> void:
	_rules = rules
	_world = world
	_effects = effects


## hit_for: seconds since each tree was hit. bar_for: how long its bar stays.
func draw_trees(on: CanvasItem, hit_for: Array[float], bar_for: float) -> void:
	for number: int in _rules.trees.size():
		if not _rules.is_standing(number):
			continue
		var foot := _world.on_screen(_rules.trees[number].foot)
		if _rules.is_fallen(number) and not _rules.can_chop(number):
			_effects.draw_text(on, foot - Vector2(0.0, 40.0), "Level %d" % _rules.trees[number].level, Color.WHITE)
		if hit_for[number] < bar_for:
			_draw_bar(on, foot - Vector2(0.0, FALLEN_HIGH if _rules.is_fallen(number) else HIGH), _rules.health_share(number))


## Over a sign, a building in the making, one you can make bigger, and the fire when you can cook.
func draw_camp(on: CanvasItem) -> void:
	for id: String in Base.ids():
		var at := _world.on_screen(ForestCamp.place(id)) - Vector2(0.0, _world.camp.high(id) + 4.0)
		if _rules.base.is_building(id):
			_draw_bar(on, at, _rules.base.built_share(id))
		elif _rules.base.level(id) == 0:
			_effects.draw_text(on, at, Base.data(id).name, GOOD if _rules.base.can_build(id) else Color.WHITE)
		elif id == Base.BARRACKS and _rules.tickets.count > 0:
			var count: int = _rules.tickets.count
			_effects.draw_text(on, at, "%d ticket%s" % [count, "" if count == 1 else "s"], GOOD)
		elif _rules.base.can_build(id) or (id == Base.BARRACKS and _rules.can_ask()):
			_draw_dot(on, at)
	if _rules.meals.now == "" and Meals.ids().any(_rules.meals.can_cook):
		_draw_dot(on, _world.on_screen(ForestFire.place()) - Vector2(0.0, ForestFire.high() + 4.0))


func _draw_bar(on: CanvasItem, middle: Vector2, share: float) -> void:
	var bar := Rect2((middle - Vector2(BAR.x / 2.0, 0.0)).round(), BAR)
	on.draw_rect(bar.grow(1.0), Color.BLACK)
	on.draw_rect(Rect2(bar.position, Vector2(ceilf(BAR.x * share), BAR.y)), GOOD)


func _draw_dot(on: CanvasItem, at: Vector2) -> void:
	on.draw_rect(Rect2(at.round() - Vector2(3, 3), Vector2(6, 6)), Color.BLACK)
	on.draw_rect(Rect2(at.round() - Vector2(2, 2), Vector2(4, 4)), Color("e43b44"))


## One dot over your head for every good hit in a row.
func draw_row(on: CanvasItem, you: ForestYou) -> void:
	var most := int(AreaList.content("forest").swing.row)
	if not you.is_chopping or you.swing.row == 0:
		return
	var at := (_world.on_screen(you.at) - Vector2(most * 2.5, 34.0)).round()
	for number: int in most:
		on.draw_rect(Rect2(at + Vector2(number * 5.0 - 1.0, -1.0), Vector2(5, 5)), Color.BLACK)
		on.draw_rect(Rect2(at + Vector2(number * 5.0, 0.0), Vector2(3, 3)),
			(BIG if number == most - 1 else GOOD) if number < you.swing.row else Color("3a4658"))


## A yellow part for the day and a blue one for the night. The sun or the moon goes along it.
func draw_day(on: CanvasItem) -> void:
	var bar := Rect2(DAY_AT, DAY_BAR)
	on.draw_rect(bar.grow(1.0), Color.BLACK)
	var day := roundf(DAY_BAR.x * _rules.day.night_share())
	on.draw_rect(Rect2(DAY_AT, Vector2(day, DAY_BAR.y)), DAY)
	on.draw_rect(Rect2(DAY_AT + Vector2(day, 0.0), Vector2(DAY_BAR.x - day, DAY_BAR.y)), NIGHT)
	var at := (DAY_AT + Vector2(DAY_BAR.x * _rules.day.share(), 1.0)).round()
	var is_night := _rules.day.is_night()
	_draw_ball(on, at, 5, Color.BLACK)
	_draw_ball(on, at, 4, Color("dfe6ff") if is_night else Color("ffe35c"))
	if is_night:
		_draw_ball(on, at + Vector2(2, -1), 2, NIGHT)
	else:
		_draw_ball(on, at + Vector2(-1, -1), 1, Color.WHITE)


func _draw_ball(on: CanvasItem, middle: Vector2, wide: int, color: Color) -> void:
	for y: int in range(-wide, wide + 1):
		var half := floorf(sqrt((wide + 0.4) * (wide + 0.4) - y * y))
		on.draw_rect(Rect2(middle + Vector2(-half, y), Vector2(half * 2.0 + 1.0, 1.0)), color)
