class_name Figure
extends Node3D
## A walking person made of rounded parts: the kids in their pajamas, and Dad in his robe.

const PJ := ["#d8504a", "#3f7fc4", "#e0a02e", "#4fa36a", "#9a5fc0", "#e07fae", "#3fa8a8", "#8a8f3c"]
const SKIN := ["#f0c4a0", "#c68a5e", "#8a5a3a", "#e2ab80", "#5f3d28", "#f3cfb0", "#a9744c", "#d9a27a"]
const HAIR := ["#2a1c12", "#8a4a22", "#15110f", "#d9a94a", "#3a2418", "#b5502a", "#4a3020", "#1d1a22"]

var body := Node3D.new()
var head := Node3D.new()
var arms: Array[Node3D] = []
var legs: Array[Node3D] = []
var knees: Array[Node3D] = []
var hip := 0.5
var stride := 0.0
var swing := 0.0
var torch: SpotLight3D             # Dad's flashlight
var beam: Node3D                   # a painted beam, for when real dusty air is switched off
var twitch := 0.0
var tag := Label3D.new()
var steps := AudioStreamPlayer3D.new()
var throwing := 0.0
var _size := 1.0


func _part(parent: Node3D, at: Vector3, draw: Callable) -> Node3D:
	var n := Node3D.new()
	n.position = at
	parent.add_child(n)
	var b := MapBuilder.new()
	draw.call(b)
	b.finish(n)
	return n


static var _tints := {}
## A sculpted body part as a joint. tint: {material name: colour}
func _mesh(parent: Node3D, part: String, at: Vector3, tint := {}) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = load("res://assets/models/%s.res" % part)
	m.position = at
	for i in m.mesh.get_surface_count():
		var mat: StandardMaterial3D = m.mesh.surface_get_material(i)
		var kind := mat.resource_path.get_file().get_basename()
		if tint.has(kind):
			var key: String = kind + (tint[kind] as Color).to_html()
			if not _tints.has(key):
				_tints[key] = mat.duplicate()
				_tints[key].albedo_color = tint[kind]
			m.set_surface_override_material(i, _tints[key])
	parent.add_child(m)
	return m


static func kid(i: int) -> Figure:
	var f := Figure.new()
	var t := {pajama = Color(PJ[i % 8]).lerp(Color("#55504a"), 0.45), skin = Color(SKIN[i % 8]), hair = Color(HAIR[i % 8])}
	f.hip = 0.46
	f._size = 0.62
	f.add_child(f.body)
	f._mesh(f.body, "kid_body", Vector3.ZERO, t)
	f.head.position = Vector3(0, 1.035, 0)
	f.body.add_child(f.head)
	f._mesh(f.head, "kid_head", Vector3.ZERO, t)
	f._mesh(f.head, "kid_hair%d" % (i % 4), Vector3.ZERO, t)
	for s in [-1.0, 1.0]:
		f.arms.append(f._mesh(f.body, "kid_arm_r" if s > 0 else "kid_arm_l", Vector3(s * 0.13, 0.82, 0), t))
		f.legs.append(f._mesh(f, "kid_thigh", Vector3(s * 0.07, f.hip, 0), t))
		f.knees.append(f._mesh(f.legs[-1], "kid_shin", Vector3(0, -0.2, 0), t))
	f._finish(1.42)
	return f


static func father() -> Figure:
	var f := Figure.new()
	f.hip = 0.84
	f.add_child(f.body)
	f._mesh(f.body, "dad_body", Vector3.ZERO)
	f.head.position = Vector3(0, 1.72, -0.24)
	f.body.add_child(f.head)
	f._mesh(f.head, "dad_head", Vector3.ZERO).scale = Vector3.ONE * 1.1
	for s in [-1.0, 1.0]:
		var arm := f._mesh(f.body, "dad_arm_r" if s > 0 else "dad_arm_l", Vector3(s * 0.235, 1.46, -0.11))
		if s > 0:
			f._part(arm, Vector3(0.03, 0, -0.015), func(b: MapBuilder) -> void:
				b.cylinder("metal", 0.021, 0.021, 0.2, Color("#33353a"), Vector3(0, -0.75, 0), Basis.IDENTITY, 20)
				b.cylinder("metal", 0.036, 0.022, 0.07, Color("#26272b"), Vector3(0, -0.875, 0), Basis.IDENTITY, 20)
				b.cylinder("glow", 0.031, 0.031, 0.006, Color("#fff3cf"), Vector3(0, -0.911, 0), Basis.IDENTITY, 20))
		f.arms.append(arm)
		f.legs.append(f._mesh(f, "dad_thigh", Vector3(s * 0.12, f.hip, 0)))
		f.knees.append(f._mesh(f.legs[-1], "dad_shin", Vector3(0, -0.38, 0)))
	f.torch = SpotLight3D.new()
	f.torch.light_color = Color("#ffe9c0")
	f.torch.light_energy = 17.0
	f.torch.light_volumetric_fog_energy = 2.6
	f.torch.light_size = 0.02
	f.torch.spot_range = 10.5
	f.torch.spot_angle = 23.5
	f.torch.spot_angle_attenuation = 0.55
	f.torch.shadow_enabled = true
	f.torch.top_level = true # placed by the night view, exactly where the rules say it is
	f.add_child(f.torch)
	var spill := OmniLight3D.new() # a little light falls back on him, so you can make him out
	spill.light_color = Color("#ffe2b0")
	spill.light_energy = 0.8
	spill.omni_range = 2.2
	spill.position = Vector3(0, 0.1, -0.25)
	f.torch.add_child(spill)
	var beam := MeshInstance3D.new() # dust in the light
	var cone := CylinderMesh.new()
	cone.top_radius = 1.5
	cone.bottom_radius = 0.05
	cone.height = 3.6
	cone.cap_top = false
	cone.cap_bottom = false
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glow.cull_mode = BaseMaterial3D.CULL_DISABLED
	glow.proximity_fade_enabled = true
	glow.proximity_fade_distance = 0.6
	var fade := GradientTexture2D.new()
	var ramp := Gradient.new()
	ramp.colors = [Color(0, 0, 0), Color(0.2, 0.18, 0.12)]
	fade.gradient = ramp
	fade.fill_to = Vector2(0, 0.5)
	glow.albedo_texture = fade
	cone.material = glow
	beam.mesh = cone
	beam.rotation.x = -PI / 2
	beam.position.z = -1.8
	beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	f.torch.add_child(beam)
	f.beam = beam
	f._finish(0.0)
	return f


func _finish(tag_height: float) -> void:
	tag.visible = tag_height > 0.0
	tag.position.y = tag_height
	tag.font = load("res://assets/fonts/bold.woff2")
	tag.modulate = Color(0.85, 0.82, 0.75, 0.7)
	tag.font_size = 28
	tag.outline_size = 12
	tag.pixel_size = 0.0032
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	tag.no_depth_test = true
	add_child(tag)
	steps.max_distance = 14.0
	steps.unit_size = 3.0
	add_child(steps)


## Moves the figure and animates its walk from how far it went.
func pose(at: Vector3, yaw: float, dt: float, duck := 0.0, tilt := 0.0) -> void:
	var d := Vector2(at.x - position.x, at.z - position.z)
	var far := d.length() if d.length() < 1.0 else 0.0
	position = at
	rotation.y = yaw
	swing += ((1.0 if far > 0.25 * dt else 0.0) - swing) * minf(1.0, dt * 10.0)
	var was := floori(stride / PI)
	stride += far * (3.1 if torch else 6.0)
	if floori(stride / PI) != was and visible and duck < 0.5 and steps.stream:
		steps.pitch_scale = randf_range(0.9, 1.1)
		steps.play()
	var drop := 0.42 * duck
	throwing = maxf(0.0, throwing - dt * 3.5)
	for k in 2:
		var a := stride + k * PI
		legs[k].position.y = hip - drop
		legs[k].rotation.x = lerpf(sin(a) * 0.6 * swing, 1.5 + sin(a) * 0.2 * swing, duck)
		knees[k].rotation.x = lerpf(-maxf(0.0, cos(a)) * 0.9 * swing, -2.75, duck)
		arms[k].rotation.x = -sin(a) * 0.55 * swing
		arms[k].rotation.z = (0.18 if k else -0.18) + sin(Time.get_ticks_msec() / 800.0 + k) * 0.02
	if torch: # Dad holds his flashlight out, and stomps
		arms[1].rotation = Vector3(1.25 + sin(stride) * 0.06, -0.05, 0.05)
		arms[0].rotation.x += 0.15
		arms[0].rotation.z = -0.1
		for k in 2: # short, heavy steps that stay under the robe
			var a := stride + k * PI
			legs[k].rotation.x = sin(a) * 0.34 * swing
			knees[k].rotation.x = -maxf(0.0, cos(a)) * 0.42 * swing
		body.rotation.z = sin(stride) * 0.035 * swing
		if randf() < dt * 0.35: # his neck jerks to one side now and then
			twitch = randf_range(-0.32, 0.32)
		twitch = move_toward(twitch, 0.0, dt * 0.4)
		head.rotation.z = lerpf(head.rotation.z, twitch, minf(1.0, dt * 22.0))
	else:
		arms[1].rotation.x += lerpf(0.0, 2.9, sin(throwing * PI)) + 0.25
	body.position.y = absf(sin(stride)) * 0.03 * swing - drop + sin(Time.get_ticks_msec() / 600.0) * 0.004
	body.rotation.x = 0.0 if torch else -0.08 * swing - 0.12 * duck
	head.rotation.x = clampf(tilt, -0.6, 0.8) + (0.1 if torch else 0.0)


## The sticky alien toy. Splatted ones are flattened against what they hit.
static func alien() -> Node3D:
	var n := Node3D.new()
	var m := MeshInstance3D.new()
	m.mesh = load("res://assets/models/alien.res")
	n.add_child(m)
	return n
