class_name LookScreen
extends GameScreen
## A page of the look test: a world in sharp art pixels that you drag with your finger, and a strip with
## the way back and the speed. Only for Milestone 0.

const CONTENT := "res://content/look_test.json"
const SPEED_EVERY := 0.5

var view := PixelView.new()

var _drag := FingerDrag.new()
var _since_speed := 0.0

@onready var _speed: Label = %Speed
@onready var _back: Button = %Back
@onready var _look: Button = %Look


func _ready() -> void:
	add_child(view)
	move_child(view, 0)
	_back.pressed.connect(go_back)
	_look.pressed.connect(_next_look)
	view.add_world(_make_world())
	_show_look()
	super()


static func content() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CONTENT))


## The world to show. Override it.
func _make_world() -> Node:
	return Node.new()


## Shows the world in this look. Override it.
func _set_look(_settings: Dictionary) -> void:
	pass


## The finger moved this many art pixels. Override it.
func _pull(_pixels: Vector2) -> void:
	pass


func _fit() -> void:
	view.fit(Vector2i(size), pixel)


func _next_look() -> void:
	Looks.next()
	_show_look()


func _show_look() -> void:
	var look := Looks.current()
	_look.text = look.name
	_set_look(look)


func _gui_input(event: InputEvent) -> void:
	_drag.read(event)


func _process(delta: float) -> void:
	var moved := _drag.take(delta)
	if moved != Vector2.ZERO:
		_pull(moved / pixel)
	_since_speed += delta
	if _since_speed >= SPEED_EVERY:
		_since_speed = 0.0
		_speed.text = "%d fps" % Engine.get_frames_per_second()
