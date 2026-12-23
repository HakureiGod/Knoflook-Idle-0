class_name Bag
extends RefCounted
## Everything you own: items and gold. Without a limit.

signal changed(item: String)

const GOLD := "gold"
## Far more than anyone gets, but small enough to be saved exactly.
const MOST := 9_000_000_000_000_000

var _amounts: Dictionary[String, int] = {}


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


## Sells everything of one item and returns the gold you got for it.
func sell_all(item: String) -> int:
	var gold := amount(item) * int(Content.item(item).get("sells_for", 0))
	if gold > 0:
		take({item: amount(item)})
		add(GOLD, gold)
	return gold


func to_data() -> Dictionary:
	return _amounts.duplicate()


## Also keeps items this version doesn't know.
func from_data(data: Dictionary) -> void:
	_amounts.clear()
	for item: String in data:
		_amounts[item] = clampi(int(data[item]), 0, MOST)
