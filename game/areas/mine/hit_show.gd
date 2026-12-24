class_name MineHitShow
extends RefCounted
## Everything you see, hear and feel of one hit of yours. While you dig by yourself all of it is calm: softer
## sounds, and no shaking.

signal shaken(pixels: float, seconds: float)
signal found(hit: Dictionary)

const SHAKE := 0.12
const SHAKE_BREAK := 1.5  # art pixels
const HAMMER_SHAKE := 1.5
const VIBRATE := 12  # milliseconds

var _rules: MineRules
var _bits: MineBits
var _loot: MineLoot
var _effects: MineEffects


func _init(rules: MineRules, bits: MineBits, loot: MineLoot, effects: MineEffects) -> void:
	_rules = rules
	_bits = bits
	_loot = loot
	_effects = effects


## picture: what the block looked like before this hit.
func show(block: Vector2i, picture: Texture2D, stand: Vector2i, result: Dictionary) -> void:
	_bits.hit(block, picture, (stand - block).sign(), result)
	play("break" if result.broke else "hit")
	if not result.ore.is_empty():
		play("hit_" + _rules.ore_sound(result.ore))
		if result.broke:
			_loot.pop(result.ore, block, result.ore_count)
	_loot.pop_gold(result)
	_show_find(result)
	_show_extra(block, result)
	if result.broke:
		shaken.emit(SHAKE_BREAK, SHAKE)
		buzz(VIBRATE)


func play(sound: String, loud := 1.0) -> void:
	Sounds.play(sound, loud * (MineArmShow.LOUD if _rules.arm.is_on else 1.0))


func buzz(milliseconds: int) -> void:
	if not _rules.arm.is_on:
		Input.vibrate_handheld(milliseconds)


## When something for your book was in this block.
func _show_find(hit: Dictionary) -> void:
	if hit.broke and hit.find != "":
		found.emit(hit)


## What the parts of your pickaxe did with this hit.
func _show_extra(block: Vector2i, result: Dictionary) -> void:
	_effects.show_hits(block, result.extra)
	var head: String = _rules.pickaxe.worn(MinePickaxe.HEAD)
	if head != "":
		play("head_" + head)
	if head == "hammer":
		_bits.ring(block)
		shaken.emit(HAMMER_SHAKE, SHAKE)
	if _rules.pickaxe.shows_veins() and not result.ore.is_empty() and not result.broke:
		play("vein")
	var has_lightning := false
	for hit: Dictionary in result.extra:
		has_lightning = has_lightning or hit.from == MinePickaxe.LIGHTNING
		if hit.broke:
			play("break", 0.5)
			_loot.pop_gold(hit)
			_show_find(hit)
			if not hit.ore.is_empty():
				_loot.pop(hit.ore, hit.cell, hit.ore_count)
	if has_lightning:
		play("lightning")
