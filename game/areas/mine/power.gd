class_name MinePower
extends RefCounted
## What a power move does: hits every block in its way, and ore gives more. A dash at a crack breaks the whole row, and
## opens the side cave. Returns {hits, count: how many blocks broke or fell, bonus, stop: where a dash ends}, or {}
## without a charge or dirt.


static func strike(rules: MineRules, way: Vector2i, cell: Vector2i) -> Dictionary:
	var charges := rules.charges
	var caves := rules.caves
	var blocks := charges.blocks(way, cell)
	var opens: bool = caves.is_aimed(way) and cell.y == caves.crack().row
	if (blocks.is_empty() and not opens) or not charges.use():
		return {}
	var hits: Array[Dictionary] = []
	var dug: Array[int] = []
	var count := 0
	for block: Vector2i in blocks:
		var damage := maxi(rules.power() * charges.strength(), rules.ground.hits_left(block) if opens else 0)
		hits.append(rules.hit(block, damage, int(AreaList.content("mine").power.ore)))
		if hits[-1].broke:
			count += 1
			dug.append(block.x)
	var stop := rules.move_through(way, cell.y)
	# What comes down because of this counts too, one for each column.
	for column: int in dug:
		count += 1 if way.y == 0 and rules.hanging(column) != MineGround.NONE else 0
	rules.let_loose(dug)
	var bonus := charges.bonus(count)
	rules.give(bonus)
	if way == MineCharges.UP:
		rules.give(rules.events.blow(true))
	if opens:
		var trapped: Array[Worker] = []
		if rules.helper.is_near_trapped():
			trapped = rules.helper.trapped()
		caves.open(rules.ground.toughness(cell.y), rules.finds.pick(rules.book), rules.gate.is_near_handle(), trapped, rules.forge.next_special())
	rules.helper.talents.cheer()
	rules.check_cleared()
	return {"hits": hits, "count": count, "bonus": bonus, "stop": stop}
