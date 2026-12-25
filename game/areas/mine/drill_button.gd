class_name DrillButton
extends TabButton
## Over your pickaxe in the mine: your Drill and its coal. Tap it for its window.

const EDGE := 4  # art pixels to the side of the screen
const CALLS_EVERY := 1.0  # seconds
const CALL := Color(1.0, 0.55, 0.45)

## In a fight, a side cave and other special moments it is away.
var are_off := false

var _rules: MineRules
var _drill: MineDrill
var _over: Control
var _gauge: DrillGauge
var _pixel := 1
var _time := 0.0


## over: the buttons it stands on.
func _init(rules: MineRules, over: Control) -> void:
	super("", "")
	_rules = rules
	_drill = rules.drill
	_over = over
	visible = false
	size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	_gauge = DrillGauge.new(_drill)
	add_child(_gauge)
	rules.gear.changed.connect(_take_picture)
	_take_picture()


func _take_picture() -> void:
	set_picture(DrillPicture.frames(_rules.gear.metal_of("bit"))[0])
	if _pixel > 1:
		fit(_pixel)


func fit(pixel: int) -> void:
	super(pixel)
	_pixel = pixel
	_gauge.fit(pixel, 18.0)
	custom_minimum_size = Vector2(28, 44) * pixel
	_gauge.position = Vector2(5, 33) * pixel


func _process(delta: float) -> void:
	_time = fmod(_time + delta, CALLS_EVERY)
	visible = not are_off and _drill.is_yours()
	show_dot(not _drill.is_here())
	modulate = Color.WHITE.lerp(CALL, 0.5 - 0.5 * cos(_time / CALLS_EVERY * TAU)) if _drill.is_low() or not _drill.is_here() else Color.WHITE
	size = custom_minimum_size
	position = Vector2(get_parent_control().size.x - size.x - EDGE * _pixel, _over.position.y - size.y - 2 * _pixel).round()
