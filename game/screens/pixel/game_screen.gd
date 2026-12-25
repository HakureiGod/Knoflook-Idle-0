class_name GameScreen
extends Control
## The base of every full screen: keeps texts and buttons at the shared pixel size, and handles the phone's
## back button.

const START_SCENE := "res://screens/start/start_screen.tscn"

## How many real screen pixels one art pixel covers.
var pixel := 1


func _ready() -> void:
	get_tree().quit_on_go_back = is_first_screen()
	resized.connect(_measure)
	_measure()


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


func _measure() -> void:
	pixel = PixelSize.on(Vector2i(size))
	theme = PixelTheme.at(pixel)
	_fit()
