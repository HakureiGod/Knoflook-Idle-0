class_name WorkerPicture
extends RefCounted
## Puts a Worker together: the body in their colour with their own face on it.

const FACE_COUNT := 48
const COLORS: Array[String] = ["blue", "light_blue", "green", "light_green", "red", "pink", "orange", "yellow"]
## Where the face goes on the body, in art pixels.
const FACE_AT: Dictionary[String, Vector2i] = {
	"stand": Vector2i(7, 6), "left": Vector2i(4, 6), "right": Vector2i(7, 6),
}


## look: "stand", "left" or "right". face: 1 to FACE_COUNT.
static func make(color: String, face: int, look: String) -> ImageTexture:
	# Standing and walking left use the same body.
	var body := "worker_%s_%s" % [color, "right" if look == "right" else "stand"]
	var image := Art.picture(body).get_image()
	image.convert(Image.FORMAT_RGBA8)
	var face_image := Art.picture("worker_face_%d" % face).get_image()
	face_image.convert(Image.FORMAT_RGBA8)
	image.blend_rect(face_image, Rect2i(Vector2i.ZERO, face_image.get_size()), FACE_AT[look])
	return ImageTexture.create_from_image(image)
