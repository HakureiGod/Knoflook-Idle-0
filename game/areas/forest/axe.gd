class_name ForestAxe
extends RefCounted
## Your axe. Gold makes it sharper, up to a highest. A new one of a better metal hits much harder, but you sharpen it again
## from the start.

signal changed

var sharpened := 0
## Decides of which metal it is.
var gear: Gear:
	set(value):
		gear = value
		gear.changed.connect(check)

var _content: Dictionary = AreaList.content("forest").axe
## The number of the metal you sharpened: 0 is what you started with.
var _metal := 0


## A better axe starts without sharpness.
func check() -> void:
	var best := 0
	for number: int in _content.metals.size():
		if gear.has(_content.metals[number].gear):
			best = number
	if best != _metal:
		_metal = best
		sharpened = 0
		changed.emit()


## {name, times: how much harder it hits than the old one, sharper: what each time adds, cost}, and metal
func metal_data() -> Dictionary:
	return _content.metals[_metal]


## The name of the next one, or "".
func next_name() -> String:
	return _content.metals[_metal + 1].name if _metal + 1 < _content.metals.size() else ""


func picture() -> Texture2D:
	return AxePicture.make(metal_data().get("metal", ""))


func power() -> float:
	return _power_at(sharpened)


## How much harder the next time makes it, in percent of an old axe that isn't sharp.
func next_percent() -> int:
	return roundi((_power_at(sharpened + 1) - power()) * 100.0)


func percent() -> int:
	return roundi(power() * 100.0)


func can_sharpen() -> bool:
	return sharpened < int(_content.highest)


func cost() -> int:
	return roundi(float(metal_data().cost) * pow(float(_content.growth), sharpened))


## Pays from your bag. False when there is not enough gold.
func sharpen(bag: Bag) -> bool:
	if not can_sharpen() or not bag.take({Bag.GOLD: cost()}):
		return false
	sharpened += 1
	changed.emit()
	return true


## Extra logs from a tree you chop.
func extra_logs() -> int:
	return int(_content.extra_logs_with_sled) if gear and gear.has("sled") else 0


func _power_at(times: int) -> float:
	return float(metal_data().times) + times * float(metal_data().sharper)
