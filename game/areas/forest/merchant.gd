class_name ForestMerchant
extends RefCounted
## The travelling merchant. He comes to your camp every morning of the game and leaves when it gets dark. He has three
## swaps and one special thing for gold, others each time.

signal traded

const ID := "merchant"
const SWAPS := 3
const FIND := "find"

## The swaps of today: {id: how often you can still do it}, in the order you see them.
var swaps := {}
## The special thing of today: {kind: "find", "worker_ticket" or an item, find: or "", count, price, sold}
var special := {}
## What he says today, a number.
var says := 0

var _content: Dictionary = AreaList.content("forest").merchant
var _rules: ForestRules
var _luck := RandomNumberGenerator.new()


func _init(rules: ForestRules) -> void:
	_rules = rules
	_luck.randomize()
	rules.day.turned.connect(func(is_night: bool) -> void:
		if not is_night:
			unpack())


static func place() -> Vector2:
	var at: Array = AreaList.content("forest").merchant.place
	return Vector2(at[0], at[1])


## Nobody walks here while he is there.
static func area() -> Rect2:
	var size: Array = AreaList.content("forest").merchant.size
	return Rect2(place() - Vector2(float(size[0]) / 2.0, float(size[1])), Vector2(size[0], size[1]))


static func swap(id: String) -> Dictionary:
	return AreaList.content("forest").merchant.swaps[id]


func greeting() -> String:
	return _content.says[says % _content.says.size()]


## How far he is from his place, 0 to 1, with 1 out of sight between the trees.
func away_share() -> float:
	var time := _rules.day.time
	if _rules.day.is_night():
		return clampf((time - _rules.day.length() * _rules.day.night_share()) / float(_content.leaves_in), 0.0, 1.0)
	return 1.0 - clampf(time / float(_content.arrives_in), 0.0, 1.0)


## You can trade with him.
func is_here() -> bool:
	return not _rules.day.is_night() and away_share() <= 0.0


func seconds_left() -> float:
	return 0.0 if _rules.day.is_night() else _rules.day.seconds_to_turn()


## New things for a new day.
func unpack() -> void:
	says = _luck.randi() % _content.says.size()
	swaps = {}
	var level := _rules.skills.level(ForestRules.SKILL)
	var ids: Array = _content.swaps.keys().filter(func(id: String) -> bool: return level >= int(swap(id).get("level", 0)))
	for number: int in SWAPS:
		var left := ids.filter(_is_other)
		# At least one that you can do right now, if there is one.
		var ready := left.filter(func(id: String) -> bool: return _rules.bag.has(swap(id).needs))
		var from: Array = ready if number == 0 and not ready.is_empty() else left
		if from.is_empty():
			break
		swaps[from[_luck.randi() % from.size()]] = int(_content.times)
	_choose_special()


## Every swap of a day asks and gives something else.
func _is_other(id: String) -> bool:
	for chosen: String in swaps:
		for item: String in swap(chosen).needs.keys() + swap(chosen).gives.keys():
			if swap(id).needs.has(item) or swap(id).gives.has(item):
				return false
	return true


func _choose_special() -> void:
	var things: Array = _content.specials.filter(func(thing: Dictionary) -> bool:
		if thing.kind == FIND:
			return _missing(0) != ""
		return thing.kind != Tickets.ITEM or (_rules.tickets != null and _rules.tickets.is_on()))
	var thing: Dictionary = things[_luck.rand_weighted(PackedFloat32Array(things.map(func(one: Dictionary) -> float: return one.chance)))]
	special = {"kind": thing.kind, "find": _missing(_luck.randi()) if thing.kind == FIND else "", "count": int(thing.get("count", 1)),
		"price": int(thing.price), "sold": false}


func _missing(number: int) -> String:
	return _rules.book.pick_missing(number, _rules.book.has_trophy(_content.deep_after))


## You found it yourself since this morning: then he has something else.
func look() -> void:
	if special.is_empty() or (not special.sold and special.find != "" and _rules.book.has(special.find)):
		_choose_special()


func can_swap(id: String) -> bool:
	return is_here() and int(swaps.get(id, 0)) > 0 and _rules.bag.has(swap(id).needs)


func do_swap(id: String) -> bool:
	if not can_swap(id) or not _rules.bag.take(swap(id).needs):
		return false
	swaps[id] -= 1
	for item: String in swap(id).gives:
		_rules.earn(item, int(swap(id).gives[item]))
	traded.emit()
	return true


func can_buy() -> bool:
	return is_here() and not special.is_empty() and not special.sold and _rules.bag.amount(Bag.GOLD) >= special.price \
		and (special.find == "" or not _rules.book.has(special.find))


## If there is a swap you can do or something you can pay.
func has_deal() -> bool:
	return can_buy() or swaps.keys().any(can_swap)


## Returns the set in your book this made full, or "".
func buy() -> String:
	if not can_buy() or not _rules.bag.take({Bag.GOLD: special.price}):
		return ""
	special.sold = true
	var full := ""
	if special.find != "":
		full = _rules.book.add(special.find)
	elif special.kind == Tickets.ITEM:
		_rules.tickets.gain()
	else:
		_rules.earn(special.kind, special.count)
	traded.emit()
	return full


func to_data() -> Dictionary:
	return {"swaps": swaps.duplicate(), "special": special.duplicate(), "says": says}


## Without anything saved, or with something this version doesn't know, he unpacks again.
func from_data(saved: Dictionary) -> void:
	var known: Dictionary = saved.get("swaps", {})
	if known.is_empty() or not known.keys().all(func(id: String) -> bool: return _content.swaps.has(id)) or saved.get("special", {}).is_empty():
		unpack()
		return
	swaps = {}
	for id: String in known:
		swaps[id] = int(known[id])
	special = {"kind": saved.special.kind, "find": saved.special.find, "count": int(saved.special.count), "price": int(saved.special.price),
		"sold": saved.special.sold}
	says = int(saved.get("says", 0))
