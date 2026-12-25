class_name Gear
extends RefCounted
## Everything special you own only once: what you forged, and the old anvil. Yours for good, and never sold.

signal changed

var _owned: Array[String] = []


func has(id: String) -> bool:
	return id in _owned


func add(id: String) -> void:
	if not has(id):
		_owned.append(id)
		changed.emit()


func to_data() -> Array:
	return _owned.duplicate()


func from_data(data: Array) -> void:
	_owned.assign(data)
	changed.emit()
