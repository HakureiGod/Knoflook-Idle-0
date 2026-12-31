class_name ForestVisits
extends RefCounted
## Everything on the ground you can walk to and look at: buildings, the campfire, ruins, the shrine, the merchant,
## the broken bridge and the chest of the golden deer.

const ROOM := 5.0  # so your finger doesn't have to be exact, in art pixels
const CHEST_AWAY := 1.0  # metres
const BRIDGE_BOX := Rect2(-34.0, -34.0, 68.0, 56.0)

var _rules: ForestRules
var _world: ForestWorld


func _init(rules: ForestRules, world: ForestWorld) -> void:
	_rules = rules
	_world = world


## What is under your finger, or "".
func at_finger(finger: Vector2) -> String:
	for id: String in [ForestPlaces.CHEST, ForestMerchant.ID, ForestBridge.ID] + ForestPlaces.ids() + [ForestFire.ID] + Base.ids():
		if id == ForestPlaces.CHEST and _rules.golden.chest.is_empty():
			continue
		if id == ForestMerchant.ID and not _rules.merchant.is_here():
			continue
		if id == ForestBridge.ID and (_rules.bridge.is_whole or _rules.bridge.is_building()):
			continue
		var box := _box(id)
		if Rect2(box.position + _world.on_screen(place(id)), box.size).grow(ROOM).has_point(finger):
			return id
	return ""


func _box(id: String) -> Rect2:
	if id == ForestBridge.ID:
		return BRIDGE_BOX
	if id == ForestMerchant.ID:
		return ForestMerchantShow.box()
	if id == ForestFire.ID:
		return ForestFire.box()
	if id in Base.ids():
		return _world.camp.box(id)
	var size := Art.picture(_world.places.picture(id)).get_size()
	return Rect2(-size.x / 2.0, -size.y, size.x, size.y)


func place(id: String) -> Vector2:
	if id == ForestBridge.ID:
		return ForestBridge.place()
	if id == ForestMerchant.ID:
		return ForestMerchant.place()
	if id == ForestFire.ID:
		return ForestFire.place()
	return ForestCamp.place(id) if id in Base.ids() else _world.places.foot(id)


## Where you stand to look at it.
func door(id: String) -> Vector2:
	if id == ForestBridge.ID:
		return Vector2(ForestBridge.area().position.x - 0.8, place(id).y)
	if id == ForestMerchant.ID:
		return place(id) + Vector2(ForestMerchantShow.PERSON_AT, 1.0)
	if id == ForestFire.ID:
		return ForestFire.door()
	return ForestCamp.door(id) if id in Base.ids() else place(id) + Vector2(0.0, CHEST_AWAY)


## The window for it, or null when there is nothing to choose.
func window(id: String, pixel: int) -> GameWindow:
	if id == ForestBridge.ID:
		return BridgeWindow.new(_rules, pixel)
	if id == ForestFire.ID:
		return CookWindow.new(_rules, pixel)
	if id == ForestMerchant.ID:
		return MerchantWindow.new(_rules, pixel) if _rules.merchant.is_here() else null
	if id == ForestPlaces.SHRINE:
		return ShrineWindow.new(_rules, pixel)
	if id == ForestPlaces.CHEST:
		return null if _rules.golden.chest.is_empty() else DeerChestWindow.new(_rules, pixel)
	if id in Base.ids() and not _rules.base.is_building(id):
		return BaseWindow.new(_rules, id, pixel)
	return null
