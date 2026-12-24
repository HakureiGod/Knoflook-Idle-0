class_name MineBoss
extends RefCounted
## The boss of a gate: the stone floor itself. You stand on it and hit it, and block, parry or dodge what it does.
## Only the screen lets its time pass, so the fight waits when you look somewhere else.

signal warned(kind: String)
## {kind, columns, outcome: PARRIED, BLOCKED, HURT or MISSED, hearts: how many it cost}
signal landed(attack: Dictionary)
## {damage, is_strong}
signal struck(hit: Dictionary)
signal recovered
signal ended(is_won: bool)

enum State { AWAY, WAKING, FIGHTING, LOST, WON }

const PUNCH := "punch"
const SLAM := "slam"
const PARRIED := "parried"
const BLOCKED := "blocked"
const HURT := "hurt"
const MISSED := "missed"
const DOWN := -1.0

var state := State.AWAY
var health := 0
var hearts := 0
## The attack that is coming, or "".
var attack := ""
var columns: Array[int] = []

var _content: Dictionary = AreaList.content("mine").boss
var _rules: MineRules
var _luck := RandomNumberGenerator.new()
## Seconds until the next thing: it wakes up, it starts an attack, or that attack lands.
var _wait := 0.0
var _stunned := 0.0
## How long your shield is up, or DOWN.
var _shield_for := DOWN
var _shield_down_for := 0.0
var _hit_in := 0.0
var _wants_hit := false
var _dash_in := 0.0
var _last := ""
var _same := 0
## Hearts each attack took from you.
var _taken: Dictionary[String, int] = {}


func _init(rules: MineRules) -> void:
	_rules = rules


## While it is here, the shaft waits.
func is_here() -> bool:
	return state != State.AWAY


func most_health() -> int:
	return int(_content.health)


func most_hearts() -> int:
	return int(_content.hearts)


func is_stunned() -> bool:
	return _stunned > 0.0


func is_shielded() -> bool:
	return _shield_for != DOWN


## How far the attack is: 0 at its first warning, 1 when it lands.
func warning_share() -> float:
	return 0.0 if attack == "" else clampf(1.0 - _wait / _warning(), 0.0, 1.0)


## If raising your shield now would be a parry.
func is_parry_time() -> bool:
	return attack != "" and _wait <= float(_content.parry_seconds)


func start() -> void:
	state = State.WAKING
	health = most_health()
	hearts = most_hearts()
	attack = ""
	_wait = float(_content.wakes_for)
	_stunned = 0.0
	_shield_for = DOWN
	_hit_in = 0.0
	_wants_hit = false
	_taken.clear()


## For the test menu: an empty room at the depth of the first gate.
func start_test() -> void:
	_rules.skip_rooms(maxi(0, _rules.ground.room_of(int(_content.row)) - _rules.ground.room))
	for cell: Vector2i in _rules.ground.dirt_left():
		_rules.ground.take_hits(cell, _rules.ground.hits_left(cell))
	_rules.digger = Vector2i(MineRules.START.x, _rules.ground.floor_row() - 1)
	start()


## The fight is over, and the floor breaks like any other.
func leave() -> void:
	state = State.AWAY
	_rules.check_cleared()


## Your next hit. It comes as soon as you can.
func ask_hit() -> void:
	_wants_hit = true


## Holding it up blocks. Raising it just before an attack lands is a parry, but not when you only just had it up.
func raise_shield() -> void:
	if not is_shielded():
		_shield_for = 0.0 if _shield_down_for >= float(_content.shield_rests) else float(_content.parry_seconds) + 0.01


func lower_shield() -> void:
	if is_shielded():
		_shield_for = DOWN
		_shield_down_for = 0.0


## Two places to a side, for free. False when you can't.
func dash(side: int) -> bool:
	var to := clampi(_rules.digger.x + side * int(_content.dash_columns), 0, MineRules.COLUMNS - 1)
	if state != State.FIGHTING or _dash_in > 0.0 or to == _rules.digger.x:
		return false
	lower_shield()
	_dash_in = float(_content.dash_rests)
	_rules.digger.x = to
	return true


## A heavy hit with one of your charges. False without one.
func strike() -> bool:
	if state != State.FIGHTING or not _rules.charges.use():
		return false
	lower_shield()
	_hurt_it(_rules.power() * _rules.charges.strength(), true)
	return true


func run(seconds: float) -> void:
	if state != State.WAKING and state != State.FIGHTING:
		return
	_shield_down_for += seconds
	_shield_for += seconds if is_shielded() else 0.0
	_dash_in -= seconds
	_hit_in -= seconds
	if state == State.FIGHTING and _wants_hit and _hit_in <= 0.0 and not is_shielded():
		_wants_hit = false
		_hit_in = _rules.tap_seconds()
		_rules.charges.fill(_rules.book.more(Book.POWER, 1))
		_hurt_it(_rules.power(), false)
		if state != State.FIGHTING:
			return
	if is_stunned():
		_stunned = maxf(0.0, _stunned - seconds)
		if not is_stunned():
			_wait = _rest()
			recovered.emit()
		return
	_wait -= seconds
	if _wait > Clock.SAME_MOMENT:
		return
	if state == State.WAKING:
		state = State.FIGHTING
		_wait = _rest()
	elif attack == "":
		_warn()
	else:
		_land()


## Which attack took most of your hearts.
func worst() -> String:
	var most := ""
	for kind: String in _taken:
		if most == "" or _taken[kind] > _taken[most]:
			most = kind
	return most


func _warn() -> void:
	attack = PUNCH if _luck.randf() < float(_content.punch_chance) else SLAM
	if attack == _last and _same >= int(_content.most_same):
		attack = SLAM if attack == PUNCH else PUNCH
	_same = _same + 1 if attack == _last else 1
	_last = attack
	columns.assign([_rules.digger.x] if attack == PUNCH else range(MineRules.COLUMNS))
	_wait = _warning()
	warned.emit(attack)


func _land() -> void:
	var kind := attack
	attack = ""
	_wait = _rest()
	var outcome := MISSED
	var cost := 0
	if _rules.digger.x in columns:
		outcome = HURT
		if is_shielded():
			outcome = PARRIED if _shield_for <= float(_content.parry_seconds) else BLOCKED
		cost = int(_content.attacks[kind].get(outcome, 0))
	if outcome == PARRIED:
		_stunned = float(_content.stun_seconds)
	hearts = maxi(0, hearts - cost)
	_taken[kind] = _taken.get(kind, 0) + cost
	landed.emit({"kind": kind, "columns": columns, "outcome": outcome, "hearts": cost})
	if hearts == 0:
		state = State.LOST
		ended.emit(false)


func _hurt_it(damage: int, is_strong: bool) -> void:
	var done := damage * (int(_content.stun_damage) if is_stunned() else 1)
	health = maxi(0, health - done)
	struck.emit({"damage": done, "is_strong": is_strong})
	if health == 0:
		attack = ""
		state = State.WON
		ended.emit(true)


## The less health it has, the faster it gets.
func _haste() -> float:
	return lerpf(float(_content.fastest), 1.0, float(health) / most_health())


func _warning() -> float:
	return float(_content.attacks[attack].warning) * _haste()


func _rest() -> float:
	return float(_content.rests) * _haste()
