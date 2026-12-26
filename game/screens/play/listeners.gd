class_name Listeners
extends RefCounted
## Everything in an area's rules that a view listens to. When the view goes away it has to stop listening: its parts
## are not nodes, so without this they would live on, and make every sound once more after each visit.

## [{signal, callable}]
var _own: Array[Dictionary] = []


## Finds what the view starts to listen to while this makes its parts.
func watch(rules: AreaRules, make: Callable) -> void:
	var before := _all(_reached_from(rules))
	make.call()
	_own = _all(_reached_from(rules)).filter(func(one: Dictionary) -> bool: return one not in before)


## The view goes away. Its own parts let go of each other, too.
func stop(view: AreaView) -> void:
	_let_go(_own)
	_own = []
	var parts := _reached_from(view)
	for object: Object in _reached_from(view.rules):
		parts.erase(object)
	parts.erase(view)
	_let_go(_all(parts))


func _let_go(list: Array[Dictionary]) -> void:
	for one: Dictionary in list:
		if one.signal.is_connected(one.callable):
			one.signal.disconnect(one.callable)


func _all(objects: Dictionary[Object, bool]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	for object: Object in objects:
		for about: Dictionary in object.get_signal_list():
			for connection: Dictionary in object.get_signal_connection_list(about.name):
				found.append({"signal": connection.signal, "callable": connection.callable})
	return found


## This object, and every one it keeps in its variables, and so on. Not the nodes, because Godot cleans those up.
func _reached_from(start: Object) -> Dictionary[Object, bool]:
	var found: Dictionary[Object, bool] = {start: true}
	var left: Array[Object] = [start]
	while not left.is_empty():
		var object: Object = left.pop_back()
		for about: Dictionary in object.get_property_list():
			if not about.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
				continue
			var value: Variant = object.get(about.name)
			if is_instance_valid(value) and value is RefCounted and not value is Resource and value != self and not found.has(value):
				found[value] = true
				left.append(value)
	return found
