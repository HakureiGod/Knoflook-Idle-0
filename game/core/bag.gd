class_name Bag
extends RefCounted
## Everything you own: items and gold. Without a limit.

signal changed(item: String)

const GOLD := "gold"
## Far more than anyone gets, but small enough to be saved exactly.
const MOST := 9_000_000_000_000_000

## A full set in it can give you more gold for what you sell.
var book: Book

var _amounts: Dictionary[String, int] = {}
## Items you locked or unlocked yourself. The others follow "locked" in their content.
var _locks: Dictionary[String, bool] = {}
## Items that were in the bag when you last looked.
var _seen: Array[String] = []


func amount(item: String) -> int:
	return _amounts.get(item, 0)


func add(item: String, count: int) -> void:
	assert(count >= 0, "Use take() to take something away")
	if count > 0:
		_amounts[item] = mini(amount(item) + count, MOST)
		changed.emit(item)


func has(items: Dictionary) -> bool:
	for item: String in items:
		if amount(item) < int(items[item]):
			return false
	return true


## Takes all of these items, or nothing at all when one is short.
func take(items: Dictionary) -> bool:
	if not has(items):
		return false
	for item: String in items:
		_amounts[item] = amount(item) - int(items[item])
		changed.emit(item)
	return true


## What you have now, without gold, in the order of the content files.
func items() -> Array[String]:
	var found: Array[String] = []
	for item: String in Content.file("items"):
		if item != GOLD and amount(item) > 0:
			found.append(item)
	return found


static func price(item: String) -> int:
	return int(Content.item(item).get("sells_for", 0))


## Sells this many of one item, or what there is, and returns the gold you got. Locked items stay.
func sell(item: String, count: int) -> int:
	var selling := mini(count, amount(item))
	var gold := selling * price(item)
	if gold <= 0 or is_locked(item):
		return 0
	take({item: selling})
	if book:
		gold = book.more(Book.GOLD, gold)
	add(GOLD, gold)
	return gold


func sell_all(item: String) -> int:
	return sell(item, amount(item))


func sell_everything() -> int:
	var gold := 0
	for item: String in items():
		gold += sell_all(item)
	return gold


## The gold for everything that isn't locked.
func worth() -> int:
	var gold := 0
	for item: String in items():
		if not is_locked(item):
			gold += amount(item) * price(item)
	return gold if book == null else gold + gold * book.percent(Book.GOLD) / 100


func is_locked(item: String) -> bool:
	return _locks.get(item, Content.item(item).get("locked", false))


func set_locked(item: String, locked: bool) -> void:
	_locks[item] = locked


## If you ever had an item. The bag button hides until then.
func was_used() -> bool:
	return not _seen.is_empty() or not items().is_empty()


## If there is a kind of item in it that you haven't looked at.
func has_new() -> bool:
	return items().any(func(item: String) -> bool: return item not in _seen)


func mark_seen() -> void:
	for item: String in items():
		if item not in _seen:
			_seen.append(item)


func to_data() -> Dictionary:
	return _amounts.duplicate()


## Also keeps items this version doesn't know.
func from_data(data: Dictionary) -> void:
	_amounts.clear()
	for item: String in data:
		_amounts[item] = clampi(int(data[item]), 0, MOST)


func marks_to_data() -> Dictionary:
	return {"locks": _locks.duplicate(), "seen": _seen.duplicate()}


func marks_from_data(data: Dictionary) -> void:
	_locks.assign(data.get("locks", {}))
	_seen.assign(data.get("seen", []))
