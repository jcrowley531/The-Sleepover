class_name Scare
extends CanvasLayer
## When Dad gets you: his face, all at once. Lives in its own little dark world so nothing can block it.

signal done

const LENGTH := 1.55
var playing := false
var _t := 0.0
var _view := SubViewport.new()
var _face := Node3D.new()
var _jaw := MeshInstance3D.new()
var _arms: Array[Node3D] = []
var _sound := AudioStreamPlayer.new()
var _black := ColorRect.new()


func _ready() -> void:
	layer = 5
	visible = false
	process_mode = PROCESS_MODE_ALWAYS
	var box := SubViewportContainer.new()
	box.set_anchors_preset(Control.PRESET_FULL_RECT)
	box.stretch = true
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var film := ShaderMaterial.new()
	film.shader = load("res://shaders/film.gdshader")
	film.set_shader_parameter("fear", 0.9)
	add_child(box)
	box.add_child(_view)
	_view.own_world_3d = true
	_view.msaa_3d = Viewport.MSAA_2X
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE # drawn once now, so it is ready when needed
	var over := ColorRect.new()
	over.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.material = film
	add_child(over)
	_black.color = Color.BLACK
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_black)
	_sound.stream = load("res://assets/sounds/scare.wav")
	add_child(_sound)
	var cam := Camera3D.new()
	cam.fov = 62
	cam.near = 0.02
	_view.add_child(cam)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#33415a")
	env.ambient_light_energy = 0.12
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.9
	var we := WorldEnvironment.new()
	we.environment = env
	_view.add_child(we)
	for q in [[Vector3(0.14, -0.36, 0.05), "#ffe0b0", 1.7], [Vector3(-0.5, 0.35, -0.75), "#8fb2ff", 1.3]]: # the flashlight from below, and cold light behind
		var l := SpotLight3D.new()
		l.light_color = Color(q[1])
		l.light_energy = q[2]
		l.spot_range = 3.0
		l.spot_angle = 50.0
		l.shadow_enabled = true
		l.shadow_bias = 0.01
		_view.add_child(l)
		l.look_at_from_position(q[0], Vector3(0, 0, -0.5))
	_view.add_child(_face)
	_jaw.mesh = load("res://assets/models/dad_scream.res")
	_jaw.rotation.y = PI # he looks down -Z in the game; here he looks at you
	_face.add_child(_jaw)
	for part in [["dad_body", Vector3(0, -1.72, -0.24)]]:
		var m := MeshInstance3D.new()
		m.mesh = load("res://assets/models/%s.res" % part[0])
		m.position = part[1]
		m.rotation.y = PI
		_face.add_child(m)
	for s in [-1.0, 1.0]: # reaching for you
		var a := MeshInstance3D.new()
		a.mesh = load("res://assets/models/%s.res" % ("dad_arm_l" if s > 0 else "dad_arm_r"))
		a.position = Vector3(s * 0.235, -0.26, -0.13)
		a.rotation = Vector3(0, PI, 0)
		_face.add_child(a)
		_arms.append(a)
	_pose(0.5)


func play() -> void:
	if playing:
		return
	playing = true
	if not Settings.data.scares: # switched off: a plain fade to black instead
		visible = true
		_black.visible = true
		await get_tree().create_timer(0.7).timeout
		_finish()
		return
	_t = 0.0
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_sound.play()
	visible = true


func _finish() -> void:
	visible = false
	playing = false
	_view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	done.emit()


func _process(dt: float) -> void:
	if not playing or not Settings.data.scares:
		return
	_t += dt
	_black.visible = _t < 0.14 or _t > 1.12
	_pose(_t)
	if _t > LENGTH:
		_finish()


func _pose(t: float) -> void:
	var near := 1.0 - pow(1.0 - clampf((t - 0.14) / 0.28, 0.0, 1.0), 3.0)
	var k := Vector3(sin(t * 83.0), sin(t * 97.0 + 1.0), 0) * 0.005 * near
	_face.position = Vector3(0, lerpf(-0.14, 0.045, near), lerpf(-1.5, -0.53, near) + (t - 0.4) * 0.09) + k
	_face.rotation = Vector3(0, 0, lerpf(0.5, 0.16, near) + sin(t * 61.0) * 0.02)
	_jaw.set_blend_shape_value(0, clampf((t - 0.2) / 0.18, 0.0, 1.0))
	for i in 2:
		_arms[i].rotation = Vector3(-1.35 * near, PI, (0.25 if i else -0.25))
