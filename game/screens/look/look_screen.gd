class_name LookScreen
extends GameScreen
## A page of the look test: a world that you drag with your finger, and a strip with the way back and the
## speed. Only for Milestone 0.

const CONTENT := "res://content/look_test.json"
const SPEED_EVERY := 0.5

var _pane: PixelPane
var _since_speed := 0.0

@onready var _speed: Label = %Speed
@onready var _back: Button = %Back


func _ready() -> void:
	_pane = _make_pane()
	_pane.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_pane)
	move_child(_pane, 0)
	_back.pressed.connect(go_back)
	super()


static func content() -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(CONTENT))


## The world to show. Override it.
func _make_pane() -> PixelPane:
	return PixelPane.new()


func _fit() -> void:
	_pane.fit(pixel)


func _process(delta: float) -> void:
	_since_speed += delta
	if _since_speed >= SPEED_EVERY:
		_since_speed = 0.0
		_speed.text = "%d fps" % Engine.get_frames_per_second()
