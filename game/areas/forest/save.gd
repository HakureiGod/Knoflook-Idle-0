class_name ForestSave
extends RefCounted
## What of the Forest goes into your save, and back.


## {trees: {id: [stage, health, grows_in]} of the ones that are not whole, sharpened, you, day: seconds since the morning,
## plants, ruins, shrine, golden: the golden deer, merchant, bridge}
static func to_data(rules: ForestRules) -> Dictionary:
	var changed := {}
	for tree: Dictionary in rules.trees:
		if tree.stage == ForestRules.Stage.GONE:
			changed[tree.id] = [tree.stage, 0.0, 0.0]
		elif tree.stage != ForestRules.Stage.BIG or tree.health < tree.most:
			changed[tree.id] = [tree.stage, tree.health, tree.grows_in]
	return {"trees": changed, "sharpened": rules.axe.sharpened, "you": [rules.you_at.x, rules.you_at.y],
		"day": rules.day.time, "plants": rules.plants.to_data(),
		"ruins": rules.ruins.to_data(), "shrine": rules.shrine.to_data(), "golden": rules.golden.to_data(),
		"merchant": rules.merchant.to_data(), "bridge": rules.bridge.to_data()}


static func from_data(rules: ForestRules, data: Dictionary) -> void:
	rules.axe.check()
	rules.axe.sharpened = int(data.get("sharpened", 0))
	rules.bridge.from_data(data.get("bridge", {}))
	var you: Array = data.get("you", [])
	if you.size() == 2:
		rules.you_at = Vector2(you[0], you[1])
	# In 0.3.0 this was a list, for the one clearing there was. Its trees are all whole now.
	var saved: Dictionary = data.trees if data.get("trees") is Dictionary else {}
	for tree: Dictionary in rules.trees:
		if saved.has(tree.id):
			tree.stage = int(saved[tree.id][0]) as ForestRules.Stage
			tree.health = float(saved[tree.id][1])
			tree.grows_in = INF if tree.stage == ForestRules.Stage.GONE else float(saved[tree.id][2])
	rules.day.time = clampf(float(data.get("day", 0.0)), 0.0, rules.day.length() - 1.0)
	rules.plants.from_data(data.get("plants"))
	rules.ruins.from_data(data.get("ruins", {}))
	rules.shrine.from_data(data.get("shrine", {}))
	rules.golden.from_data(data.get("golden", {}))
	rules.merchant.from_data(data.get("merchant", {}))
