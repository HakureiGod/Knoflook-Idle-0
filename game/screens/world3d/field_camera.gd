class_name FieldCamera
extends Camera3D
## Looks down at a point on the ground from an angle, with perspective and without turning. Pictures at
## that point are shown at exactly their own size: one art pixel is one game pixel. From Knoflook Nights.

const TILT := deg_to_rad(50.0)
const DISTANCE := 25.0
const PIXELS_PER_METRE := 16.0

var _pixels := Vector2i(216, 480)


func _init() -> void:
	near = 1.0
	far = 200.0
	keep_aspect = Camera3D.KEEP_HEIGHT
	rotation = Vector3(-TILT, 0.0, 0.0)
	fit(_pixels)


## Moves the view so this point on the ground is in the middle.
func look_at_point(point: Vector3) -> void:
	position = point + Vector3(0.0, sin(TILT), cos(TILT)) * DISTANCE


## How many metres of ground one art pixel covers, sideways and from front to back.
static func metres_per_pixel() -> Vector2:
	return Vector2(1.0, 1.0 / sin(TILT)) / PIXELS_PER_METRE


## pixels: the size of the world's picture in game pixels.
func fit(pixels: Vector2i) -> void:
	_pixels = pixels
	fov = rad_to_deg(2.0 * _half_angle())


func _half_angle() -> float:
	return atan(_pixels.y / 2.0 / PIXELS_PER_METRE / DISTANCE)
