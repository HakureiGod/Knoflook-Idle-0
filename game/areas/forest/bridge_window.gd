class_name BridgeWindow
extends GameWindow
## What the broken bridge needs.

const SOFT_COLOR := Color(0.584, 0.624, 0.741)


func _init(rules: ForestRules, pixel_size: int) -> void:
	super("Old bridge", pixel_size, "Close")
	var bridge := rules.bridge
	add_text("Most of the planks are gone. On the other side you see water, and trees that hang down.")
	var cost := HFlowContainer.new()
	cost.alignment = FlowContainer.ALIGNMENT_CENTER
	lines.add_child(cost)
	StationWindow.show_needs(cost, bridge.cost(), rules.bag, pixel)
	if not bridge.has_level():
		add_text("First Woodcutting %d. You have %d." % [bridge.level(), rules.skills.level(ForestRules.SKILL)]).add_theme_color_override("font_color", SOFT_COLOR)
	var button := Button.new()
	button.text = "Repair it"
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(func() -> void:
		if bridge.repair():
			Sounds.play("make")
			Input.vibrate_handheld(60)
			close())
	StationWindow.switch(button, bridge.can_repair())
	lines.add_child(button)
