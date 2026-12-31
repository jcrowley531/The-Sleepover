extends SceneTree
# Writes the key bindings into project.godot. Already run once.
func _init() -> void:
	var keys := {forward = [KEY_W, KEY_UP], back = [KEY_S, KEY_DOWN], left = [KEY_A, KEY_LEFT], right = [KEY_D, KEY_RIGHT], throw = [], hide = [KEY_E, KEY_SPACE], view = [KEY_V], menu = [KEY_ESCAPE]}
	for a in keys:
		var ev := []
		for k in keys[a]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			ev.append(e)
		if a == "throw":
			var m := InputEventMouseButton.new()
			m.button_index = MOUSE_BUTTON_LEFT
			ev.append(m)
		ProjectSettings.set_setting("input/" + a, {deadzone = 0.2, events = ev})
	ProjectSettings.save()
	quit()
