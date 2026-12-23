class_name StartScreen
extends Control
## The start screen. For now it only proves that the game runs, and which version it is.

const ART_SCENE := "res://screens/art/art_overview.tscn"

@onready var _version: Label = %Version
@onready var _details: Label = %Details
@onready var _art_button: Button = %ArtButton


func _ready() -> void:
	_version.text = version_text()
	_art_button.pressed.connect(func() -> void: get_tree().change_scene_to_file(ART_SCENE))
	_show_details()
	get_viewport().size_changed.connect(_show_details)


## The version every build shows, so you always know which one you are playing.
## GitHub fills in the build number; it stays 0 when you run the game from the editor.
static func version_text() -> String:
	var version: String = "v%s" % ProjectSettings.get_setting("application/config/version", "?")
	var build: int = ProjectSettings.get_setting("application/config/build", 0)
	return version if build == 0 else "%s · build %d" % [version, build]


func _show_details() -> void:
	var window_size := DisplayServer.window_get_size()
	_details.text = "Godot %s\nScreen %d x %d" % [
		Engine.get_version_info().string, window_size.x, window_size.y]
