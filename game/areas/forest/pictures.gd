class_name ForestPictures
extends RefCounted
## The pictures of the Forest, in the colours of its place: trees with a light and a dark side, a tree that falls in
## steps, and you with your axe.

## How far a falling tree has tilted in each picture, in degrees.
const FALLS: Array[float] = [3.0, 9.0, 20.0, 35.0, 52.0, 70.0, 84.0]
const FALL_SIZE := Vector2i(124, 64)
const LYING_SIZE := Vector2i(80, 38)
## This part of the trunk comes again a few times in a fallen tree, so it is long enough to close a path.
const TRUNK_FROM := 40
const TRUNK_ROWS := 6
const TRUNK_TIMES := 4
const LEAVES: Dictionary[String, float] = {"oak_tree": 0.6, "oak_tree_young": 0.6, "bush": 1.0}
const LIT_MIDDLE := Vector2(0.4, 0.36)
const LIT_SIZE := 0.36
const PLAIN: Array[String] = ["oak_tree_stump", "oak_stump", "forest_rock", "forest_rock_cracked", "small_rock", "grass"]
## Where the hand is, from the middle of the feet.
const HAND := Vector2(11.0, -8.0)
const YOU_SIZE := Vector2i(58, 44)
const AXE_GRIP := Vector2(2.0, 15.0)
## The handle in the picture points this way, in degrees from straight up.
const AXE_LEANS := 45.0
## How the axe is held, in degrees from straight up to the side you look at.
const POSES: Dictionary[String, float] = {"rest": 38.0, "up_1": 14.0, "up_2": -4.0, "up_3": -18.0, "top": -24.0, "flash": -24.0,
	"big": -24.0, "down_1": 45.0, "down_2": 98.0}
## How far you bend down for a plant.
const PICK_LEANS := deg_to_rad(24.0)
const FLASH := Color.WHITE
## How far the top of a bending tree goes to the side, in art pixels.
const BENT: Array[int] = [3, 6, 9]
## The willows around are darker than the ones you can chop.
const WILLOWS_AROUND: Array[Dictionary] = [
	{"b9d455": "93c052", "86b043": "689a42", "557f3a": "42703c", "35583a": "2c4f3c"},
	{"b9d455": "7fb45c", "86b043": "578e4e", "557f3a": "386a48", "35583a": "274a44"}]
const FLASH_BIG := Color("ffd23f")

static var _trees: SpriteSheet
static var _scenery: SpriteSheet


## Everything that stands in this place. look: see "look" in content.json.
static func scenery(look: Dictionary) -> SpriteSheet:
	if _scenery:
		return _scenery
	var pictures: Dictionary = {}
	var greens: Array = look.leaves + look.marsh_leaves
	for number: int in greens.size():
		pictures[StringName("oak_tree_%d" % number)] = colored("oak_tree", greens[number])
		pictures[StringName("bush_%d" % number)] = Outline.around(colored("bush", greens[number]), Color.BLACK)
		pictures[StringName("willow_tree_%d" % number)] = with_wood(Art.picture("willow_tree"), WILLOWS_AROUND[number % 2])
		pictures[StringName("reed_%d" % number)] = Art.picture("reed_%d" % (number % 2 + 1))
		pictures[StringName("lily_%d" % number)] = Art.picture("lily_%d" % (number % 2 + 1))
	for id: String in PLAIN:
		pictures[StringName(id)] = Art.picture(id)
	_scenery = SpriteSheet.new(pictures)
	return _scenery


## The trees of every kind you can chop: whole, young, a stump, and falling to both sides. Made once, as it takes a while.
static func trees() -> SpriteSheet:
	if _trees:
		return _trees
	var kinds: Dictionary = AreaList.content("forest").trees
	var pictures: Dictionary = {}
	for kind: String in kinds:
		var own: String = kinds[kind].get("picture", "")
		var whole := Art.picture("%s_tree" % own) if own != "" else with_wood(colored("oak_tree", kinds[kind].leaves), kinds[kind].wood)
		var image := whole.get_image()
		var foot := Vector2(image.get_width() / 2.0, image.get_height() - 2.0)
		if kind == ForestRules.FALLEN:
			image = _longer(image)
			pictures[of(kind, "big")] = turned(image, image.get_size() / 2.0, PI / 2.0, LYING_SIZE, LYING_SIZE / 2.0)
			continue
		pictures[of(kind, "big")] = whole
		pictures[of(kind, "young")] = Art.picture("%s_young" % own) if own != "" else with_wood(colored("oak_tree_young", kinds[kind].leaves), kinds[kind].wood)
		pictures[of(kind, "stump")] = Art.picture("%s_stump" % own) if own != "" else with_wood(Art.picture("oak_tree_stump"), kinds[kind].wood)
		for number: int in BENT.size() if kinds[kind].has("beats") else 0:
			for side: int in [-1, 1]:
				pictures[of(kind, bent_name(number + 1, side))] = bent(image, BENT[number] * side)
		for number: int in FALLS.size():
			for side: int in [-1, 1]:
				pictures[of(kind, falling(number, side))] = turned(image, foot, deg_to_rad(FALLS[number] * side), FALL_SIZE,
					Vector2(FALL_SIZE.x / 2.0, FALL_SIZE.y - 2.0))
	_trees = SpriteSheet.new(pictures)
	return _trees


static func _longer(image: Image) -> Image:
	var more := TRUNK_ROWS * TRUNK_TIMES
	var long := Image.create_empty(image.get_width(), image.get_height() + more, false, Image.FORMAT_RGBA8)
	long.blit_rect(image, Rect2i(0, 0, image.get_width(), TRUNK_FROM), Vector2i.ZERO)
	for time: int in TRUNK_TIMES:
		long.blit_rect(image, Rect2i(0, TRUNK_FROM, image.get_width(), TRUNK_ROWS), Vector2i(0, TRUNK_FROM + time * TRUNK_ROWS))
	long.blit_rect(image, Rect2i(0, TRUNK_FROM, image.get_width(), image.get_height() - TRUNK_FROM), Vector2i(0, TRUNK_FROM + more))
	return long


static func of(kind: String, picture: String) -> StringName:
	return StringName("%s_%s" % [kind, picture])


## Other colours for the wood, {from: to} as hex.
static func with_wood(picture: Texture2D, wood: Dictionary) -> Texture2D:
	var colors: Dictionary[Color, Color] = {}
	for from: String in wood:
		colors[Color(from)] = Color(wood[from])
	return picture if colors.is_empty() else Recolor.made(picture, colors)


## far: 1 for a little, up to how many there are in BENT.
static func bent_name(far: int, side: int) -> String:
	return "bent_%d_%s" % [far, "right" if side > 0 else "left"]


## Every row goes further to the side the higher it is, so the foot stays where it is.
static func bent(image: Image, far: int) -> ImageTexture:
	var most := absi(far)
	var found := Image.create_empty(image.get_width() + most * 2, image.get_height(), false, Image.FORMAT_RGBA8)
	image.convert(Image.FORMAT_RGBA8)
	for y: int in image.get_height():
		var high := 1.0 - float(y) / image.get_height()
		found.blit_rect(image, Rect2i(0, y, image.get_width(), 1), Vector2i(most + roundi(far * pow(high, 1.4)), y))
	return ImageTexture.create_from_image(found)


static func falling(number: int, side: int) -> String:
	return "falls_%d_%s" % [number, "right" if side > 0 else "left"]


## You in every pose, to both sides.
static func you(gear: Gear, axe_picture: Texture2D) -> Dictionary:
	return _poses(WorkerPicture.you("left", gear), WorkerPicture.you("right", gear), axe_picture)


## A Worker, who has no axe in the hand before you give one.
static func worker(who: Worker) -> Dictionary:
	return _poses(WorkerPicture.make(who.color, who.face, "left", who.armour()), WorkerPicture.make(who.color, who.face, "right", who.armour()),
		AxePicture.make(who.metal_of("axe")) if who.wears.axe != "" else null)


## axe: can be null.
static func _poses(left: Texture2D, to_right: Texture2D, axe_picture: Texture2D) -> Dictionary:
	var pictures: Dictionary = {}
	var axe := axe_picture.get_image() if axe_picture else Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	axe.convert(Image.FORMAT_RGBA8)
	for pose: String in POSES:
		var held: Image = axe
		if pose in ["flash", "big"]:
			held = _filled(axe, FLASH if pose == "flash" else FLASH_BIG)
		var feet := Vector2(YOU_SIZE.x / 2.0, YOU_SIZE.y - 2.0)
		for right: bool in [false, true]:
			var body := (to_right if right else left).get_image()
			body.convert(Image.FORMAT_RGBA8)
			var all := Image.create_empty(YOU_SIZE.x, YOU_SIZE.y, false, Image.FORMAT_RGBA8)
			all.blit_rect(body, Rect2i(Vector2i.ZERO, body.get_size()), Vector2i(feet) - Vector2i(body.get_width() / 2, body.get_height()))
			# Drawn for the left, where the blade goes first, and mirrored for the right.
			var arm := turned(held, AXE_GRIP, -deg_to_rad(POSES[pose] + AXE_LEANS), YOU_SIZE, feet + Vector2(-HAND.x, HAND.y)).get_image()
			if right:
				arm.flip_x()
			all.blend_rect(arm, Rect2i(Vector2i.ZERO, arm.get_size()), Vector2i.ZERO)
			pictures[pose_name(pose, right)] = _with_edge(all)
	for right: bool in [false, true]:
		var body := (to_right if right else left).get_image()
		body.convert(Image.FORMAT_RGBA8)
		pictures[pose_name("pick", right)] = _with_edge(turned(body, Vector2(body.get_width() / 2.0, body.get_height()), PICK_LEANS if right else -PICK_LEANS,
			YOU_SIZE, Vector2(YOU_SIZE.x / 2.0, YOU_SIZE.y - 2.0)).get_image())
	return pictures


static func pose_name(pose: String, right: bool) -> StringName:
	return StringName("%s_%s" % [pose, "right" if right else "left"])


## Gives leaves four greens, from light to dark: the light side, the middle, the dark lines and the darkest.
static func colored(id: String, greens: Array) -> Texture2D:
	var image := Art.picture(id).get_image()
	image.convert(Image.FORMAT_RGBA8)
	var leaves := Vector2(image.get_width(), image.get_height() * LEAVES[id])
	for y: int in image.get_height():
		for x: int in image.get_width():
			var color := image.get_pixel(x, y)
			if color.a < 0.5 or color.v < 0.1 or color.g <= color.r:
				continue
			var shade := 1 if color.v > 0.33 else 2 if color.v > 0.2 else 3
			if shade == 1:
				var away := ((Vector2(x, y) / leaves - LIT_MIDDLE) * 1.25).length() + (x * 3 + y * 5) % 4 * 0.018
				shade = 0 if away < LIT_SIZE else 1
			image.set_pixel(x, y, Color(greens[shade]))
	return ImageTexture.create_from_image(image)


## The picture turned around a point, in whole pixels. to: where that point comes in the new picture.
static func turned(image: Image, around: Vector2, angle: float, size: Vector2i, to: Vector2) -> ImageTexture:
	var found := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var whole := Rect2i(Vector2i.ZERO, image.get_size())
	for y: int in size.y:
		for x: int in size.x:
			var from := Vector2i(((Vector2(x, y) + Vector2(0.5, 0.5) - to).rotated(-angle) + around).floor())
			if whole.has_point(from) and image.get_pixelv(from).a > 0.5:
				found.set_pixel(x, y, image.get_pixelv(from))
	return ImageTexture.create_from_image(found)


static func _filled(image: Image, color: Color) -> Image:
	var found: Image = image.duplicate()
	for y: int in image.get_height():
		for x: int in image.get_width():
			if image.get_pixel(x, y).a > 0.5 and image.get_pixel(x, y).v > 0.1:
				found.set_pixel(x, y, color)
	return found


## One black pixel around it. The picture stays as big as it was.
static func _with_edge(image: Image) -> ImageTexture:
	var edged := Outline.around(ImageTexture.create_from_image(image), Color.BLACK).get_image()
	return ImageTexture.create_from_image(edged.get_region(Rect2i(Vector2i(1, 0), image.get_size())))
