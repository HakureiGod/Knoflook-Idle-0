class_name GameScreen
extends Control
## The base of every full screen: keeps texts and buttons at the shared pixel size, handles the phone's
## back button, and shows what came in while you were away.

const START_SCENE := "res://screens/start/start_screen.tscn"

## How many real screen pixels one art pixel covers.
var pixel := 1

var _away_window: AwayWindow


func _ready() -> void:
	get_tree().quit_on_go_back = is_first_screen()
	resized.connect(_measure)
	_measure()
	Session.came_back.connect(_show_away)
	_show_away()


## The start screen: there the back button closes the app.
func is_first_screen() -> bool:
	return false


## Called at the start and when the screen changes size. Override it to place things.
func _fit() -> void:
	pass


func go_back() -> void:
	get_tree().change_scene_to_file(START_SCENE)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and not is_first_screen():
		go_back()


func _show_away() -> void:
	var report := Session.take_report()
	if report.is_empty():
		return
	if is_instance_valid(_away_window):
		_away_window.queue_free()  # never a window on a window
	_away_window = AwayWindow.new(report, pixel)
	add_child(_away_window)


func _measure() -> void:
	pixel = PixelSize.on(Vector2i(size))
	theme = PixelTheme.at(pixel)
	_fit()
