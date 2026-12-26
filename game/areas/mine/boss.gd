class_name MineBoss
extends RefCounted
## The boss of a gate: the stone floor itself. You stand on it and hit it, and block, parry or dodge what it does.
## Only the screen lets its time pass, so the fight waits when you look somewhere else.

signal woke
signal warned(kind: String)
## A part of an attack: {kind, columns, outcome: PARRIED, BLOCKED, SAVED by your helmet, HURT or MISSED, hearts: how many it cost, ore: what
## you got from a rock, or "", crystal: your Mirror shield gave one back}
signal landed(attack: Dictionary)
## {damage, is_strong}
signal struck(hit: Dictionary)
signal recovered
## Half of its health is gone: from now on it hangs above you.
signal broke_loose
signal ended(is_won: bool)

enum State { AWAY, WAKING, FIGHTING, BREAKING_LOOSE, LOST, WON }

const PUNCH := "punch"
const SLAM := "slam"
const WAVE := "wave"
const ROCKS := "rocks"
const PARRIED := "parried"
const BLOCKED := "blocked"
const HURT := "hurt"
const MISSED := "missed"
const SAVED := "saved"
const DOWN := -1.0

var state := State.AWAY
var health := 0
var hearts := 0
## How many hits your helmet still stops.
var saves := 0
## The attack that is coming, or "".
var attack := ""
## What it still has to do, in order: {columns, in: seconds, whole: how long it was announced, ore}.
var hits: Array[Dictionary] = []
var is_above := false
## The gate still takes what you brought.
var is_asleep := false
## How long this fight takes so far.
var seconds := 0.0

var _content: Dictionary = AreaList.content("mine").boss
var _rules: MineRules
var _luck := RandomNumberGenerator.new()
## Seconds until it wakes up, or starts its next attack.
var _wait := 0.0
var _stunned := 0.0
## How long your shield is up, or DOWN.
var _shield_for := DOWN
var _shield_down_for := 0.0
var _hit_in := 0.0
var _wants_hit := false
var _dash_in := 0.0
var last_attack := ""
var _same := 0
## Hearts each attack took from you.
var _taken: Dictionary[String, int] = {}


func _init(rules: MineRules) -> void:
	_rules = rules


## While it is here, the shaft waits.
func is_here() -> bool:
	return state != State.AWAY


## Its numbers.
func content() -> Dictionary:
	return _content


func most_health() -> int:
	return int(_content.health)


func most_hearts() -> int:
	return int(_content.hearts) + (_rules.gear.best("hearts") if _rules.gear else 0)


func is_stunned() -> bool:
	return _stunned > 0.0


func is_shielded() -> bool:
	return _shield_for != DOWN


## Seconds until something hits this column, or INF.
func time_to(column: int) -> float:
	for hit: Dictionary in hits:
		if column in hit.columns:
			return hit.in
	return INF


## How far that is: 0 at its first warning, 1 when it lands.
func warning_share(column: int) -> float:
	for hit: Dictionary in hits:
		if column in hit.columns:
			return clampf(1.0 - hit.in / hit.whole, 0.0, 1.0)
	return 0.0


## If raising your shield now would be a parry in this column.
func is_parry_time(column: int) -> bool:
	return time_to(column) <= float(_content.parry_seconds)


func is_over() -> bool:
	return state == State.LOST or state == State.WON


## unlocks_for: seconds the gate needs first, before it wakes up.
func start(unlocks_for := 0.0) -> void:
	if _rules.events.kind != "":
		_rules.events.stop()
	_rules.digger.y = _rules.ground.floor_row() - 1
	state = State.WAKING
	health = most_health()
	hearts = most_hearts()
	saves = _rules.gear.best("saves") if _rules.gear else 0
	is_above = false
	_forget_attack()
	_wait = float(_content.wakes_for) + unlocks_for
	is_asleep = unlocks_for > 0.0
	_stunned = 0.0
	_shield_for = DOWN
	_hit_in = 0.0
	_wants_hit = false
	_taken.clear()
	seconds = 0.0
	if not is_asleep:
		woke.emit()


## For the test menu: with half of its health gone, above you.
func skip_to_second_half() -> void:
	health = roundi(most_health() * float(_content.breaks_loose_at))
	is_above = true


## The fight is over. See MineGate for what comes after it.
func leave() -> void:
	var is_won := state == State.WON
	state = State.AWAY
	_go_on_after(is_won)


func _go_on_after(is_won: bool) -> void:
	_rules.gate.go_on(is_won)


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
	_hurt_it(_rules.pickaxe.boss_power() * _rules.charges.strength(), true)
	return true


func run(delta: float) -> void:
	if state == State.AWAY or is_over():
		return
	seconds += delta if state != State.WAKING else 0.0
	_shield_down_for += delta
	_shield_for += delta if is_shielded() else 0.0
	_dash_in -= delta
	_hit_in -= delta
	if state == State.FIGHTING and _wants_hit and _hit_in <= 0.0 and not is_shielded():
		_wants_hit = false
		_hit_in = _rules.tap_seconds()
		if _reaches():
			_rules.charges.fill(_rules.book.more(Book.POWER, 1))
		_hurt_it(_rules.pickaxe.boss_power(), false)
		if state != State.FIGHTING:
			return
	if is_stunned():
		_stunned = maxf(0.0, _stunned - delta)
		if not is_stunned():
			_wait = _rest()
			recovered.emit()
		return
	if attack != "":
		_go_on_with_attack(delta)
		return
	_wait -= delta
	if is_asleep and _wait <= float(_content.wakes_for):
		is_asleep = false
		woke.emit()
	if _wait > Clock.SAME_MOMENT:
		return
	if state == State.FIGHTING:
		_warn()
	else:
		if state == State.BREAKING_LOOSE:
			_on_second_half()
		state = State.FIGHTING
		_wait = _rest()


func _on_second_half() -> void:
	is_above = true


## Which attack took most of your hearts.
func worst() -> String:
	var most := ""
	for kind: String in _taken:
		if most == "" or _taken[kind] > _taken[most]:
			most = kind
	return most


func _warn() -> void:
	attack = _pick()
	_same = _same + 1 if attack == last_attack else 1
	last_attack = attack
	var warning := float(_content.attacks[attack].warning) * _haste()
	var every := float(_content.attacks[attack].get("every", 0.0)) * _haste()
	hits.clear()
	_plan(warning, every)
	warned.emit(attack)


## Where the attack comes, and when.
func _plan(warning: float, every: float) -> void:
	match attack:
		PUNCH:
			_add_hit([_rules.digger.x], warning)
		SLAM:
			_add_hit(range(MineRules.COLUMNS), warning)
		WAVE:
			var order := range(MineRules.COLUMNS)
			if _luck.randf() < 0.5:
				order.reverse()
			for number: int in order.size():
				_add_hit([order[number]], warning + number * every)
		ROCKS:
			var others := range(MineRules.COLUMNS).filter(func(column: int) -> bool: return column != _rules.digger.x)
			var places: Array[int] = [_rules.digger.x]
			while places.size() < int(_content.attacks.rocks.count):
				places.append(others.pop_at(_luck.randi_range(0, others.size() - 1)))
			for number: int in places.size():
				var ore := MineOres.pick(_luck) if _luck.randf() < float(_content.attacks.rocks.ore_chance) else ""
				_add_hit([places[number]], warning + number * every, ore)


## Not the same one more than a few times in a row.
func _pick() -> String:
	var picks := _picks()
	var kinds := picks.keys().filter(func(kind: String) -> bool: return kind != last_attack or _same < int(_content.most_same))
	return kinds[_luck.rand_weighted(PackedFloat32Array(kinds.map(func(kind: String) -> float: return picks[kind])))]


## If your hit would hit something.
func _reaches() -> bool:
	return true


## How often each attack comes, compared to the others.
func _picks() -> Dictionary:
	return _content.picks_above if is_above else _content.picks


func _add_hit(places: Array, after: float, ore := "") -> void:
	hits.append({"columns": places, "in": after, "whole": after, "ore": ore})


func _forget_attack() -> void:
	attack = ""
	hits.clear()


func _go_on_with_attack(delta: float) -> void:
	for hit: Dictionary in hits:
		hit.in -= delta
	while state == State.FIGHTING and not hits.is_empty() and hits[0].in <= Clock.SAME_MOMENT:
		_land(hits.pop_front())
	if hits.is_empty() and attack != "":
		_forget_attack()
		_wait = _rest()


## Returns how it ended for you.
func _land(hit: Dictionary) -> String:
	var kind := attack
	var outcome := MISSED
	var cost := 0
	if _rules.digger.x in hit.columns:
		outcome = HURT
		if is_shielded():
			outcome = PARRIED if _shield_for <= float(_content.parry_seconds) + Clock.SAME_MOMENT else BLOCKED
		if outcome == HURT and saves > 0:
			saves -= 1
			outcome = SAVED
		cost = int(_content.attacks[kind].get(outcome, 0))
	if outcome == PARRIED:
		_on_parried(kind)
	hearts = maxi(0, hearts - cost)
	_taken[kind] = _taken.get(kind, 0) + cost
	var ore: String = hit.ore if outcome != HURT else ""
	if ore != "":
		_rules.earn(ore, _rules.book.more(Book.ORE, 1))
	landed.emit({"kind": kind, "columns": hit.columns, "outcome": outcome, "hearts": cost, "ore": ore,
		"crystal": outcome == PARRIED and _rules.deep_gate.gives_shield() and _rules.charges.give_one()})
	if hearts == 0:
		_forget_attack()
		state = State.LOST
		ended.emit(false)
	return outcome


func _on_parried(_kind: String) -> void:
	_stunned = float(_content.stun_seconds)
	_forget_attack()


func _hurt_it(damage: int, is_strong: bool) -> void:
	var done := damage * (int(_content.stun_damage) if is_stunned() else 1)
	var turns_at := roundi(most_health() * float(_content.breaks_loose_at))
	health = maxi(0 if is_above else turns_at, health - done)
	struck.emit({"damage": done, "is_strong": is_strong})
	if not is_above and health == turns_at:
		_forget_attack()
		_stunned = 0.0
		state = State.BREAKING_LOOSE
		_wait = float(_content.breaks_for)
		hearts = mini(most_hearts(), hearts + int(_content.hearts_back))
		broke_loose.emit()
	if health == 0:
		_forget_attack()
		state = State.WON
		_rules.gate.win(seconds)
		ended.emit(true)


## The less health it has, the faster it gets.
func _haste() -> float:
	return lerpf(float(_content.fastest), 1.0, float(health) / most_health())


func _rest() -> float:
	return float(_content.rests) * _haste()
