class_name GearPicture
extends RefCounted
## What something you forge looks like.


static var _made: Dictionary[String, Texture2D] = {}


static func of(id: String) -> Texture2D:
	if not _made.has(id):
		_made[id] = _make(id)
	return _made[id]


static func _make(id: String) -> Texture2D:
	var data: Dictionary = AreaList.content("workshop").gear[id]
	if data.has("picture"):
		return Art.picture(data.picture)
	var metals: Array = AreaList.content("mine").metals
	for number: int in metals.size():
		if metals[number].gear == id:
			return MinePickaxePicture.make("", "", "", number)
	return Art.picture("hammer")
