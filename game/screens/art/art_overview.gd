class_name ArtOverview
extends GameScreen
## Shows every picture copied from the old game on one long page, to check nothing is missing.
## Tap a picture to see its name and who made it.

const MADE_BY_TEXT: Dictionary[String, String] = {
	"yours": "drawn by you",
	"changed": "recoloured or changed",
	"placeholder": "made by Claude, until you draw it",
}
const HINT := "Tap a picture for its name"

@onready var _scroll: ScrollContainer = %Scroll
@onready var _board: ArtBoard = %Board
@onready var _info: Label = %Info
@onready var _legend: RichTextLabel = %Legend
@onready var _back: Button = %Back


func _ready() -> void:
	_board.picture_tapped.connect(_show_picture)
	_back.pressed.connect(go_back)
	_legend.text = "[color=#%s]Green[/color] yours   [color=#%s]Blue[/color] recoloured   [color=#%s]Orange[/color] to draw" % [
		ArtBoard.LINE_COLORS.yours.to_html(false), ArtBoard.LINE_COLORS.changed.to_html(false),
		ArtBoard.LINE_COLORS.placeholder.to_html(false)]
	_info.text = HINT
	super()


## The name and maker of a tapped picture, as one line of text.
static func describe(picture_name: String, entry: Dictionary) -> String:
	return "%s: %s" % [picture_name, MADE_BY_TEXT[entry.from]]


func _fit() -> void:
	_legend.add_theme_font_size_override("normal_font_size", PixelTheme.TEXT_SIZE * pixel)
	_board.lay_out(floori(size.x), pixel)
	_scroll.scroll_deadzone = 4 * pixel


func _show_picture(picture_name: String, entry: Dictionary) -> void:
	_info.text = describe(picture_name, entry)
