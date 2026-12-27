class_name ForestAxe
extends RefCounted
## Your axe. Gold makes it sharper, up to what its metal allows.

signal changed

var sharpened := 0

var _content: Dictionary = AreaList.content("forest").axe


func power() -> float:
	return _power_at(sharpened)


## How much harder the next time makes it, in percent of an axe that isn't sharp.
func next_percent() -> int:
	return roundi((_power_at(sharpened + 1) - power()) * 100.0)


func percent() -> int:
	return roundi(power() * 100.0)


func can_sharpen() -> bool:
	return sharpened < int(_content.highest)


func cost() -> int:
	return roundi(float(_content.cost) * pow(float(_content.growth), sharpened))


## Pays from your bag. False when there is not enough gold.
func sharpen(bag: Bag) -> bool:
	if not can_sharpen() or not bag.take({Bag.GOLD: cost()}):
		return false
	sharpened += 1
	changed.emit()
	return true


func _power_at(times: int) -> float:
	return 1.0 + times * float(_content.sharper)
