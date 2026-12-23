class_name MushroomCellarWindow
extends GameWindow
## What happens in the cellar?


func _init(rules: MushroomCellarRules, pixel_size: int) -> void:
	super(rules.title, pixel_size, "Close")
	add_text("Mushrooms grow in %s." % NumberText.time(rules.grow_seconds()))
	add_text("Your Worker picks one every %s, also while you are away." % NumberText.time(rules.worker_seconds()))
	add_text("Tap a ripe one to pick it yourself.")
	add_item("mushroom", "%s picked" % NumberText.short(rules.picked))
