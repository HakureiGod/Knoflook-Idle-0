extends SceneTree
## Runs every test_*.gd in game/tests and in each area's own tests folder, and reports failures.
##
## From the game folder:
##     godot --headless --path . -s res://tests/run_tests.gd
## To run them in parts at the same time, add the part and how many there are, such as: -- 1 3
## Exits with code 1 if any test fails, so GitHub stops the build.


func _initialize() -> void:
	await process_frame  # let the project finish loading
	var total := 0
	var failed := 0
	for path: String in _test_files():
		var file := path.get_file()
		var test: TestCase = load(path).new()
		for method: Dictionary in test.get_method_list():
			var method_name: String = method.name
			if not method_name.begins_with("test_"):
				continue
			test.current_test = "%s %s" % [file, method_name]
			var failures_before := test.failures.size()
			await test.call(method_name)
			total += 1
			if test.failures.size() > failures_before:
				failed += 1
		for failure: String in test.failures:
			printerr("FAIL ", failure)
	print("%d tests, %d failed" % [total, failed])
	quit(1 if failed > 0 else 0)


func _test_files() -> PackedStringArray:
	var folders: PackedStringArray = ["res://tests"]
	for area: String in DirAccess.get_directories_at("res://areas"):
		folders.append("res://areas/%s/tests" % area)
	var found: PackedStringArray = []
	for folder: String in folders:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file: String in DirAccess.get_files_at(folder):
			if file.begins_with("test_") and file.ends_with(".gd"):
				found.append(folder.path_join(file))
	found.sort()
	var part := OS.get_cmdline_user_args()
	if part.size() < 2:
		return found
	var mine: PackedStringArray = []
	for number: int in range(int(part[0]) - 1, found.size(), int(part[1])):
		mine.append(found[number])
	return mine
