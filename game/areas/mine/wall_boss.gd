class_name MineWallBoss
extends MineBoss
## The boss of the gate at 250 m: a face in the back wall with two loose hands. You hit the hand that is near you. A
## beaten hand falls apart, and then the face comes close for a moment and takes double damage. At half of its health it
## blows out the lights, and from then on both fists can come at once.

## A hand fell apart, by your hits or by a parry.
signal dropped(hand: int)
## You hit a mirror copy: which of the three places.
signal shattered(place: int)
## Your hit found nothing to hit.
signal missed

enum Hand { HOME, ABOVE, FLOOR, SLIDING, HIDDEN, BROKEN }

const FIST := "fist"
const TWO_FISTS := "two fists"
const SWEEP := "sweep"
const BEAM := "beam"
const SPIKES := "spikes"
const MIRROR := "mirror"
const SHARDS := "shards"
const NONE := -1
const HOMES: Array[int] = [1, 4]
## Each of the three hands in the mirror trick has this many columns.
const PLACE := 2

## Left and right: {mode: Hand, column, health, stays: seconds on the floor}.
var hands: Array[Dictionary] = []
## The hand that attacks, or NONE.
var acting := NONE
## Where the real hand is in the mirror trick, from the left: 0 to 2, or NONE.
var real_place := NONE
## Which way a sweep goes: 1 is to the right.
var way := 1

## The lights are out.
var is_dark := false

## Which side of you the other of the two fists comes: 1 is to the right.
var _beside := 1
## Hits that still stop a sweep.
var _stops_after := 0


func _init(rules: MineRules) -> void:
	super(rules)
	_content = AreaList.content("mine").wall_boss
	_mend()
	recovered.connect(_build_up)


func start(unlocks_for := 0.0) -> void:
	is_dark = false
	_mend()
	super(unlocks_for)


func hand_health() -> int:
	return int(_content.hand_health)


## The hand your hit would reach now, or NONE. The nearest one goes first, and the one that attacks before the other.
func target() -> int:
	var best := NONE
	for number: int in hands.size():
		var hand := hands[number]
		var far := absi(hand.column - _rules.digger.x)
		if hand.mode not in [Hand.HOME, Hand.FLOOR, Hand.SLIDING] or far > int(_content.reach):
			continue
		if best == NONE or far < absi(hands[best].column - _rules.digger.x) or (far == absi(hands[best].column - _rules.digger.x) and number == acting):
			best = number
	return best


## Of the three places in the mirror trick, the one you stand at.
func place() -> int:
	return _rules.digger.x / PLACE


func strike() -> bool:
	return _reaches() and super()


func _reaches() -> bool:
	return is_stunned() or attack == MIRROR or target() != NONE


func run(delta: float) -> void:
	for hand: Dictionary in hands:
		if hand.mode == Hand.FLOOR and attack != SPIKES:
			hand.stays -= delta
			if hand.stays <= 0.0:
				_send_home(hands.find(hand))
	super(delta)


func _mend() -> void:
	hands.clear()
	for column: int in HOMES:
		hands.append({"mode": Hand.HOME, "column": column, "health": hand_health(), "stays": 0.0})
	acting = NONE
	real_place = NONE


## The face goes back, and what fell apart is a hand again.
func _build_up() -> void:
	for number: int in hands.size():
		if hands[number].mode == Hand.BROKEN:
			hands[number] = {"mode": Hand.HOME, "column": HOMES[number], "health": hand_health(), "stays": 0.0}


func _send_home(number: int) -> void:
	if number != NONE and hands[number].mode != Hand.BROKEN:
		hands[number].mode = Hand.HOME
		hands[number].column = HOMES[number]


func _picks() -> Dictionary:
	var picks: Dictionary = (_content.picks_dark if is_dark else _content.picks).duplicate()
	if last_attack == MIRROR or float(health) / most_health() > float(_content.mirror_from):
		picks.erase(MIRROR)
	return picks


func _plan(warning: float, every: float) -> void:
	var you := _rules.digger.x
	acting = NONE if attack == BEAM else _luck.randi_range(0, 1)
	match attack:
		FIST:
			acting = 0 if you < MineRules.COLUMNS / 2 else 1
			hands[acting].mode = Hand.ABOVE
			hands[acting].column = you
			_add_hit([you], warning)
		TWO_FISTS:
			_beside = 1 if _luck.randf() < 0.5 else -1
			for hand: Dictionary in hands:
				hand.mode = Hand.ABOVE
			_add_hit(_two_places(you), warning)
			_hold_over(hits[0].columns)
		SWEEP:
			way = 1 if acting == 0 else -1
			_stops_after = int(_content.attacks.sweep.stops_after)
			hands[acting].mode = Hand.SLIDING
			var order := range(MineRules.COLUMNS)
			if way < 0:
				order.reverse()
			hands[acting].column = order[0]
			for number: int in order.size():
				_add_hit([order[number]], warning + number * every)
		BEAM:
			_add_hit(_beam_at(you), warning)
		SPIKES:
			hands[acting].mode = Hand.FLOOR
			_add_hit(_spike_places(you), warning)
		MIRROR:
			real_place = _luck.randi_range(0, 2)
			hands[acting].mode = Hand.ABOVE
			hands[acting].column = real_place * PLACE
			hands[1 - acting].mode = Hand.HIDDEN
			_add_hit([real_place * PLACE, real_place * PLACE + 1], warning)


## One is where you stand, the other where a dash to that side ends. The dash to the other side is always free.
func _two_places(you: int) -> Array[int]:
	var by := int(_content.dash_columns)
	if clampi(you - by * _beside, 0, MineRules.COLUMNS - 1) == you:
		_beside *= -1
	var other := clampi(you + by * _beside, 0, MineRules.COLUMNS - 1)
	if other == you:  # in a corner there is only one way out
		other = you - _beside
	var places: Array[int] = [you, other]
	places.sort()
	return places


## The left hand takes the left place.
func _hold_over(places: Array) -> void:
	for number: int in hands.size():
		hands[number].column = places[number]


## The beam is two places wide: yours, and the one beside it nearest to the middle.
func _beam_at(you: int) -> Array[int]:
	var side := 1 if you < MineRules.COLUMNS / 2 else -1
	var places: Array[int] = [you, you + side]
	return places


## Everywhere, except two places. One of them you can always reach with one flick.
func _spike_places(you: int) -> Array[int]:
	var by := int(_content.dash_columns)
	var reached: Array[int] = []
	for to: int in [clampi(you - by, 0, MineRules.COLUMNS - 1), clampi(you + by, 0, MineRules.COLUMNS - 1)]:
		if to != you:
			reached.append(to)
	var free: Array[int] = [reached[_luck.randi_range(0, reached.size() - 1)]]
	var places: Array[int] = []
	places.assign(range(MineRules.COLUMNS).filter(func(column: int) -> bool: return column != you and column not in free))
	free.append(places[_luck.randi_range(0, places.size() - 1)])
	places.assign(range(MineRules.COLUMNS).filter(func(column: int) -> bool: return column not in free))
	return places


## A fist and a beam follow you, until just before they come.
func _go_on_with_attack(delta: float) -> void:
	if attack in [FIST, TWO_FISTS, BEAM] and hits[0].in - delta > float(_content.attacks[attack].locks):
		var you := _rules.digger.x
		match attack:
			FIST:
				hits[0].columns = [you]
				hands[acting].column = you
			TWO_FISTS:
				hits[0].columns = _two_places(you)
				_hold_over(hits[0].columns)
			BEAM:
				hits[0].columns = _beam_at(you)
	super(delta)
	if attack == "" and not is_stunned():
		real_place = NONE
		for number: int in hands.size():
			if hands[number].mode in [Hand.SLIDING, Hand.ABOVE, Hand.HIDDEN]:
				_send_home(number)


func _land(hit: Dictionary) -> String:
	var kind := attack
	var who := acting
	if kind in [FIST, MIRROR]:
		hands[who].mode = Hand.FLOOR
		hands[who].stays = float(_content.attacks[kind].stays)
	elif kind == TWO_FISTS:
		for number: int in hands.size():
			hands[number].mode = Hand.FLOOR
			hands[number].stays = float(_content.attacks[kind].stays)
			if hands[number].column == _rules.digger.x:
				acting = number  # a parry is for this one
	elif kind == SPIKES:
		hands[who].stays = float(_content.attacks[kind].stays)
	elif kind == SWEEP:
		hands[who].column = hit.columns[0]
	var outcome := super(hit)
	if kind == SWEEP and outcome == BLOCKED:
		_stop_attack()
	return outcome


## Against a hand: it falls apart at once. The beam goes back into its own eyes.
func _on_parried(kind: String) -> void:
	if kind == BEAM or kind == SHARDS:
		_forget_attack()
		_wait = _rest()
		if kind == BEAM:
			_take(_rules.pickaxe.boss_power() * int(_content.attacks.beam.back), true, {"is_face": true})
	else:
		_drop(acting)


func _stop_attack() -> void:
	_forget_attack()
	_wait = _rest()
	_send_home(acting)


## This hand falls apart, and the face comes close.
func _drop(number: int) -> void:
	_forget_attack()
	real_place = NONE
	_send_home(1 - number)
	hands[number].mode = Hand.BROKEN
	hands[number].health = 0
	acting = NONE
	_stunned = float(_content.stun_seconds)
	dropped.emit(number)


func _hurt_it(damage: int, is_strong: bool) -> void:
	if is_stunned():
		_take(damage * int(_content.stun_damage), is_strong, {"is_face": true})
		return
	if attack == MIRROR:
		_hit_mirror(damage, is_strong)
		return
	var number := target()
	if number == NONE:
		missed.emit()
		return
	hands[number].health = maxi(0, hands[number].health - damage)
	_take(damage, is_strong, {"hand": number})
	if state != State.FIGHTING:
		return
	if hands[number].health == 0:
		_drop(number)
	elif attack == SWEEP and number == acting:
		_stops_after = 0 if is_strong else _stops_after - 1
		if _stops_after <= 0:
			_stop_attack()


## The real one falls apart at once. A copy breaks, and its shards come at you.
func _hit_mirror(damage: int, is_strong: bool) -> void:
	if place() == real_place:
		var number := acting
		_take(damage * int(_content.stun_damage), is_strong, {"hand": number})
		if state == State.FIGHTING:
			_drop(number)
		return
	shattered.emit(place())
	_stop_attack()
	_send_home(1 - acting)
	real_place = NONE
	attack = SHARDS
	_add_hit([_rules.digger.x], float(_content.attacks.shards.warning))
	warned.emit(attack)


## what: which hand, or the face.
func _take(damage: int, is_strong: bool, what: Dictionary) -> void:
	var stops_at := 0 if is_dark else roundi(most_health() * float(_content.breaks_loose_at))
	health = maxi(stops_at, health - damage)
	struck.emit({"damage": damage, "is_strong": is_strong, "hand": what.get("hand", NONE), "is_face": what.get("is_face", false)})
	if health > stops_at:
		return
	_forget_attack()
	_stunned = 0.0
	if is_dark:
		state = State.WON
		_rules.deep_gate.win(seconds)
		ended.emit(true)
		return
	_mend()
	is_dark = true
	state = State.BREAKING_LOOSE
	_wait = float(_content.breaks_for)
	hearts = mini(most_hearts(), hearts + int(_content.hearts_back))
	broke_loose.emit()


func _on_second_half() -> void:
	pass


## For the test menu: awake, with the lights out.
func skip_to_second_half() -> void:
	health = roundi(most_health() * float(_content.breaks_loose_at))
	is_dark = true


func _go_on_after(is_won: bool) -> void:
	_rules.deep_gate.go_on(is_won)
