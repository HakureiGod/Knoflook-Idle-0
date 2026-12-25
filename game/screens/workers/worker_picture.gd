class_name WorkerPicture
extends RefCounted
## Puts a Worker together: the body in their colour with their own face on it.

const FACE_COUNT := 48
const COLORS: Array[String] = ["blue", "light_blue", "green", "light_green", "red", "pink", "orange", "yellow"]
## Where the face goes on the body, in art pixels.
const FACE_AT: Dictionary[String, Vector2i] = {
	"stand": Vector2i(7, 6), "left": Vector2i(4, 6), "right": Vector2i(7, 6),
}


## Armour sticks out this far on both sides of the body.
const ARMOUR_OUT := 2


## You, with the armour you forged. gear: can be null.
static func you(look: String, gear: Gear) -> ImageTexture:
	return make("blue", 2, look, gear.wears() if gear else {})


## look: "stand", "left" or "right". face: 1 to FACE_COUNT. armour: {piece: metal}, with "helmet" and "chest".
static func make(color: String, face: int, look: String, armour := {}) -> ImageTexture:
	# Standing and walking left use the same body.
	var body := "worker_%s_%s" % [color, "right" if look == "right" else "stand"]
	var image := Art.picture(body).get_image()
	image.convert(Image.FORMAT_RGBA8)
	var face_image := Art.picture("worker_face_%d" % face).get_image()
	face_image.convert(Image.FORMAT_RGBA8)
	image.blend_rect(face_image, Rect2i(Vector2i.ZERO, face_image.get_size()), FACE_AT[look])
	if armour.is_empty():
		return ImageTexture.create_from_image(image)
	var dressed := Image.create_empty(image.get_width() + 2 * ARMOUR_OUT, image.get_height(), false, Image.FORMAT_RGBA8)
	dressed.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i(ARMOUR_OUT, 0))
	for piece: String in armour:
		var metal := Art.picture("armour_%s_%s_%s" % [armour[piece], piece, look]).get_image()
		metal.convert(Image.FORMAT_RGBA8)
		dressed.blend_rect(metal, Rect2i(Vector2i.ZERO, metal.get_size()), Vector2i.ZERO)
	return ImageTexture.create_from_image(dressed)
