class_name MineBench
extends RefCounted
## Makes your pickaxe better with what is in your bag.


static func sharpen(rules: MineRules) -> bool:
	if not rules.pickaxe.can_sharpen() or not rules.spend({Bag.GOLD: rules.pickaxe.sharpen_cost()}):
		return false
	rules.pickaxe.sharpen()
	return true


static func can_make(rules: MineRules, part: String) -> bool:
	return not rules.pickaxe.is_made(part) and rules.pickaxe.part(part).has("cost") and rules.bag.has(rules.pickaxe.part(part).cost)


## Makes a part from what is in your bag, and puts it on.
static func make_part(rules: MineRules, part: String) -> bool:
	if not can_make(rules, part) or not rules.spend(rules.pickaxe.part(part).cost):
		return false
	rules.pickaxe.make(part)
	return true
