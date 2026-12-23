class_name AwayWindow
extends GameWindow
## The window when you come back: how long you were away, and what came in for each area.


func _init(report: Dictionary, pixel_size: int) -> void:
	super("Welcome back", pixel_size, "Go on")
	add_text("Away for %s" % NumberText.time(report.seconds))
	if report.seconds > report.counted + 60.0:
		add_text("Workers stop after %s" % NumberText.time(report.counted))
	for area: Dictionary in report.areas:
		add_head(area.title)
		for item: String in area.items:
			var count: int = area.items[item]
			add_item(item, ("+" if count >= 0 else "") + NumberText.short(count))
