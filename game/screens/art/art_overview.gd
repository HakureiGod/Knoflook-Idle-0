class_name ArtOverview
extends Control
## Shows every picture copied from the old game on one long page, to check nothing is missing.
## Tap a picture to see its name and who made it.

const START_SCENE := "res://screens/start/start_screen.tscn"
## The page is at least this many art pixels wide (the boss block alone is 192).
const ART_WIDTH := 204
const MADE_BY_TEXT: Dictionary[String, String] = {
	"yours": "drawn by you",
	"changed": "recoloured or changed",
	"unsure": "not sure who drew it",
}
const HINT := "Tap a picture for its name"

var _pixel := 1

@onready var _scroll: ScrollContainer = %Scroll
@onready var _board: ArtBoard = %Board
@onready var _info: Label = %Info
@onready var _legend: RichTextLabel = %Legend
@onready var _back: Button = %Back


func _ready() -> void:
	# Real screen pixels on this page, so every art pixel is exactly as big as the next.
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_DISABLED
	get_tree().quit_on_go_back = false
	_board.picture_tapped.connect(_show_picture)
	_back.pressed.connect(_go_back)
	_legend.text = "[color=#%s]Green[/color] yours   [color=#%s]Blue[/color] recoloured   [color=#%s]Yellow[/color] not sure" % [
		ArtBoard.LINE_COLORS.yours.to_html(false), ArtBoard.LINE_COLORS.changed.to_html(false),
		ArtBoard.LINE_COLORS.unsure.to_html(false)]
	_info.text = HINT
	resized.connect(_fit)
	_fit()


func _exit_tree() -> void:
	get_window().content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	get_tree().quit_on_go_back = true


## The name and maker of a tapped picture, as one line of text.
static func describe(picture_name: String, entry: Dictionary) -> String:
	return "%s: %s" % [picture_name, MADE_BY_TEXT[entry.from]]


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _go_back() -> void:
	get_tree().change_scene_to_file(START_SCENE)


func _fit() -> void:
	_pixel = maxi(1, floori(size.x / ART_WIDTH))
	for text: Control in [_info, _back]:
		text.add_theme_font_size_override("font_size", 9 * _pixel)
	_legend.add_theme_font_size_override("normal_font_size", 9 * _pixel)
	_board.lay_out(floori(size.x), _pixel)
	_scroll.scroll_deadzone = 4 * _pixel


func _show_picture(picture_name: String, entry: Dictionary) -> void:
	_info.text = describe(picture_name, entry)
