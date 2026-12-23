class_name StartScreen
extends GameScreen
## The start screen. For now it only proves that the game runs, and which version it is.

## What the buttons open, in order.
const PAGES: Dictionary[String, String] = {
	"Play": "res://screens/play/play_screen.tscn",
	"The core": "res://screens/core_test/core_test.tscn",
	"The mine": "res://screens/look/mine_look.tscn",
	"The forest": "res://screens/look/forest_look.tscn",
	"Your art": "res://screens/art/art_overview.tscn",
}

@onready var _version: Label = %Version
@onready var _details: Label = %Details
@onready var _pages: VBoxContainer = %Pages


func _ready() -> void:
	_version.text = version_text()
	for page: String in PAGES:
		var button := Button.new()
		button.text = page
		button.pressed.connect(func() -> void: get_tree().change_scene_to_file(PAGES[page]))
		_pages.add_child(button)
	super()


func is_first_screen() -> bool:
	return true


## The version every build shows, so you always know which one you are playing.
## GitHub fills in the build number; it stays 0 when you run the game from the editor.
static func version_text() -> String:
	var version: String = "v%s" % ProjectSettings.get_setting("application/config/version", "?")
	var build: int = ProjectSettings.get_setting("application/config/build", 0)
	return version if build == 0 else "%s · build %d" % [version, build]


func _fit() -> void:
	var window_size := DisplayServer.window_get_size()
	_details.text = "Godot %s\nScreen %d x %d" % [
		Engine.get_version_info().string, window_size.x, window_size.y]
