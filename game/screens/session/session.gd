extends Node
## Runs the game on every screen: lets time pass, saves, and catches up when you come back.
## Loaded by Godot itself (an autoload), so every screen can use Session.game.

## You were away long enough to show what came in. Screens ask for it with take_report().
signal came_back

var game: Game

var _file := SaveFile.new()
var _report: Dictionary = {}
var _since_save := 0.0


func _ready() -> void:
	_start(_file.read())


func _process(delta: float) -> void:
	var report := game.play_until(Time.get_unix_time_from_system())
	if not report.is_empty():
		save()
		if report.seconds >= Content.file("time").report_from_seconds and not report.areas.is_empty():
			_report = report
			came_back.emit()
	_since_save += delta
	if _since_save >= Content.file("time").save_every_seconds:
		save()


func _notification(what: int) -> void:
	if game and what in [NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT,
			NOTIFICATION_WM_GO_BACK_REQUEST, NOTIFICATION_WM_CLOSE_REQUEST]:
		save()


func save() -> void:
	_since_save = 0.0
	if not _file.write(game.to_data()):
		push_warning("The game could not be saved")


## What came in while you were away, once. {} if there is nothing to show.
func take_report() -> Dictionary:
	var report := _report
	_report = {}
	return report


## For the test page: as if the game was closed for this long.
func skip(seconds: float) -> void:
	game.seen -= seconds


func start_over() -> void:
	_file.erase()
	_start({})
	save()


func _start(data: Dictionary) -> void:
	game = Game.new()
	game.add_area(TestWorker.new())
	for id: String in AreaList.ids():
		game.add_area(AreaList.make_rules(id))
	if data.is_empty():
		game.seen = Time.get_unix_time_from_system()
		game.unlocks.check()
	else:
		game.from_data(data)
