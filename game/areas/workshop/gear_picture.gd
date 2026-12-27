class_name GearPicture
extends RefCounted
## What something you forge looks like.

## In the order of MinePickaxePicture.METALS.
const METALS: Array[String] = ["old", "copper", "bronze", "iron"]

static var _made: Dictionary[String, Texture2D] = {}


static func of(id: String) -> Texture2D:
	if not _made.has(id):
		_made[id] = _make(id)
	return _made[id]


static func _make(id: String) -> Texture2D:
	var data: Dictionary = AreaList.content("workshop").gear[id]
	if data.has("picture"):
		return Art.picture(data.picture)
	if data.has("icon"):
		return Art.picture(data.icon)
	if data.has("part"):
		return MinePickaxePicture.of_part(MinePickaxe.HANDLE, data.part, 0, data.wood)
	if data.kind == "drill":
		return DrillPicture.bit(data.metal) if data.piece == "bit" else Art.picture("%s_%s" % [data.piece, data.metal])
	if data.has("is_item"):
		return Art.picture(Content.item(id).picture)
	match data.piece:
		"pickaxe":
			return MinePickaxePicture.make("", "", "", METALS.find(data.metal))
		"axe", "your_axe":
			return AxePicture.make(data.metal)
		"helmet":
			var worn := Art.picture("armour_%s_helmet_stand" % data.metal).get_image()
			return Outline.around(ImageTexture.create_from_image(worn.get_region(worn.get_used_rect())), Color.BLACK)
	return Art.picture("chest_%s_item" % data.metal)
