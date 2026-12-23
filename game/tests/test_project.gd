extends TestCase
## The project itself: version, screen settings, and every script and scene loads.

const FOLDERS: Array[String] = ["res://core", "res://areas", "res://screens"]


func test_version_has_the_agreed_form() -> void:
	var version: String = ProjectSettings.get_setting("application/config/version", "")
	var form := RegEx.create_from_string("^\\d+\\.\\d+\\.\\d+(-[a-z]+)?$")
	check(form.search(version) != null, "'%s' looks like 0.0.1-alpha" % version)
	check(StartScreen.version_text().begins_with("v" + version), "the start screen shows it")


func test_screen_is_upright() -> void:
	var width: int = ProjectSettings.get_setting("display/window/size/viewport_width")
	var height: int = ProjectSettings.get_setting("display/window/size/viewport_height")
	check(height > width, "taller than wide")
	check_equal(ProjectSettings.get_setting("display/window/handheld/orientation"),
		DisplayServer.SCREEN_PORTRAIT, "phones keep it upright")


## A typing mistake would otherwise only show up when the game reaches that script or scene.
func test_every_script_and_scene_loads() -> void:
	var paths: Array[String] = []
	for folder: String in FOLDERS:
		_collect(folder, paths)
	check(not paths.is_empty(), "found the scripts and scenes")
	for path: String in paths:
		var resource := load(path)
		if resource is GDScript:
			check((resource as GDScript).can_instantiate(), "%s compiles" % path)
		else:
			check(resource is PackedScene, "%s loads" % path)


func _collect(folder: String, into: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() in ["gd", "tscn"]:
			into.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		_collect(folder.path_join(sub), into)
