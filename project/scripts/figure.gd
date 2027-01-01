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


func _face(b: MapBuilder, r: float, skin: Color, brow: Color, angry: float) -> void:
	for s in [-1.0, 1.0]:
		b.egg("gloss", Vector3(0.3, 0.36, 0.12) * r, Color.WHITE, Vector3(s * 0.36, 0.08, -0.88) * r)
		b.egg("gloss", Vector3(0.15, 0.2, 0.1) * r, Color("#14110f"), Vector3(s * 0.34, 0.06, -0.93) * r)
		b.box("matte", Vector3(0.42, 0.09, 0.09) * r, brow, Vector3(s * 0.36, 0.38 - angry * 0.06, -0.9) * r, Basis(Vector3.BACK, s * angry * 0.5))
		b.egg("matte", Vector3(0.24, 0.4, 0.3) * r, skin, Vector3(s * 0.98, 0.0, 0.05) * r)
	b.egg("matte", Vector3(0.2, 0.2, 0.24) * r, skin.darkened(0.06), Vector3(0, -0.12, -0.98) * r)


static func kid(i: int) -> Figure:
	var f := Figure.new()
	var pj := Color(PJ[i % 8])
	var skin := Color(SKIN[i % 8])
	var hair := Color(HAIR[i % 8])
	f.hip = 0.46
	f._size = 0.62
	f.add_child(f.body)
	f._part(f.body, Vector3.ZERO, func(b: MapBuilder) -> void:
		b.egg("cloth", Vector3(0.36, 0.5, 0.27), pj, Vector3(0, 0.66, 0))
		b.egg("cloth", Vector3(0.38, 0.26, 0.29), pj, Vector3(0, 0.52, 0))
		b.limb("cloth", Vector3(0, 0.86, 0), Vector3(0, 0.9, 0), 0.07, pj.lightened(0.35))
		for k in 3: # buttons
			b.ball("gloss", 0.014, Color("#f5f0e2"), Vector3(0, 0.58 + k * 0.09, -0.128 - (0.01 if k == 1 else 0.0)))
		for k in 10: # stars or dots on the pajamas
			var a := k * 2.4
			b.ball("cloth", 0.022, pj.lightened(0.45), Vector3(cos(a) * 0.166, 0.52 + fposmod(k * 0.137, 0.3), sin(a) * 0.124)))
	f.head.position = Vector3(0, 1.08, 0)
	f.body.add_child(f.head)
	f._part(f.head, Vector3.ZERO, func(b: MapBuilder) -> void:
		b.egg("matte", Vector3(0.36, 0.36, 0.34), skin, Vector3.ZERO)
		f._face(b, 0.175, skin, hair, -0.35)
		b.box("matte", Vector3(0.07, 0.014, 0.01), Color("#8f3f3a"), Vector3(0, -0.09, -0.155))
		b.egg("matte", Vector3(0.385, 0.27, 0.37), hair, Vector3(0, 0.085, 0.03))
		if i % 4 == 0: # messy tuft
			for k in 5:
				b.egg("matte", Vector3(0.07, 0.15, 0.07), hair, Vector3((k - 2) * 0.055, 0.21, -0.02 + (k % 2) * 0.05), Basis(Vector3.FORWARD, (k - 2) * 0.3))
		elif i % 4 == 1: # pigtails
			for s in [-1.0, 1.0]:
				b.egg("matte", Vector3(0.12, 0.2, 0.12), hair, Vector3(s * 0.22, 0.0, 0.06), Basis(Vector3.FORWARD, -s * 0.5))
				b.ball("gloss", 0.028, pj.lightened(0.3), Vector3(s * 0.185, 0.07, 0.05))
		elif i % 4 == 2: # curls
			for k in 12:
				b.ball("matte", 0.065, hair, Vector3(cos(k * 2.4) * 0.14, 0.13 + (k % 3) * 0.03, sin(k * 2.4) * 0.13 + 0.02))
		else: # long hair
			b.egg("matte", Vector3(0.36, 0.42, 0.16), hair, Vector3(0, -0.05, 0.13))
	)
	for s in [-1.0, 1.0]:
		var arm: Node3D = f._part(f.body, Vector3(s * 0.17, 0.82, 0), func(b: MapBuilder) -> void:
			b.limb("cloth", Vector3.ZERO, Vector3(s * 0.05, -0.27, 0), 0.052, pj)
			b.ball("cloth", 0.056, pj.lightened(0.35), Vector3(s * 0.052, -0.28, 0))
			b.egg("matte", Vector3(0.085, 0.1, 0.085), skin, Vector3(s * 0.055, -0.345, 0)))
		f.arms.append(arm)
		var leg: Node3D = f._part(f, Vector3(s * 0.085, f.hip, 0), func(b: MapBuilder) -> void: b.limb("cloth", Vector3.ZERO, Vector3(0, -0.2, 0), 0.072, pj))
		f.legs.append(leg)
		f.knees.append(f._part(leg, Vector3(0, -0.2, 0), func(b: MapBuilder) -> void:
			b.limb("cloth", Vector3.ZERO, Vector3(0, -0.15, 0), 0.06, pj)
			b.egg("cloth", Vector3(0.12, 0.09, 0.2), Color("#f0ebdc"), Vector3(0, -0.215, -0.035))))
	f._finish(1.42)
	return f


static func father() -> Figure:
	var f := Figure.new()
	var robe := Color("#7a2f3a")
	var plaid := Color("#c9a24a")
	var skin := Color("#e8b48c")
	var hair := Color("#4a3324")
	f.hip = 0.84
	f.add_child(f.body)
	f._part(f.body, Vector3.ZERO, func(b: MapBuilder) -> void:
		b.egg("cloth", Vector3(0.62, 0.78, 0.46), robe, Vector3(0, 1.17, 0))
		b.egg("cloth", Vector3(0.66, 0.6, 0.56), robe, Vector3(0, 0.98, -0.02))
		b.cylinder("cloth", 0.36, 0.28, 0.52, robe, Vector3(0, 0.66, 0), Basis.IDENTITY, 24)
		b.cylinder("cloth", 0.37, 0.365, 0.05, plaid, Vector3(0, 0.42, 0), Basis.IDENTITY, 24)
		for y in [0.62, 0.8]:
			b.cylinder("cloth", 0.345 - (y - 0.6) * 0.16, 0.34 - (y - 0.6) * 0.16, 0.022, plaid, Vector3(0, y, 0), Basis.IDENTITY, 24)
		b.cylinder("cloth", 0.325, 0.325, 0.07, plaid, Vector3(0, 0.95, -0.02), Basis.from_scale(Vector3(1, 1, 0.88)), 24)
		for s in [-1.0, 1.0]:
			b.limb("cloth", Vector3(s * 0.05, 0.95, -0.28), Vector3(s * 0.1, 0.62, -0.33), 0.022, plaid)
			b.limb("cloth", Vector3(s * 0.13, 1.45, -0.12), Vector3(s * 0.02, 1.02, -0.27), 0.05, robe.lightened(0.14))
		b.egg("cloth", Vector3(0.2, 0.36, 0.1), Color("#efeadd"), Vector3(0, 1.32, -0.17))
		b.limb("matte", Vector3(0, 1.46, 0), Vector3(0, 1.56, 0), 0.075, skin))
	f.head.position = Vector3(0, 1.7, -0.02)
	f.body.add_child(f.head)
	f._part(f.head, Vector3.ZERO, func(b: MapBuilder) -> void:
		b.egg("matte", Vector3(0.32, 0.38, 0.32), skin, Vector3.ZERO)
		b.egg("matte", Vector3(0.28, 0.2, 0.26), skin.darkened(0.12), Vector3(0, -0.1, -0.03))
		f._face(b, 0.165, skin, hair, 1.0)
		for s in [-1.0, 1.0]: # moustache and the hair he has left
			b.limb("matte", Vector3(s * 0.02, -0.055, -0.165), Vector3(s * 0.09, -0.085, -0.14), 0.024, hair)
			b.egg("matte", Vector3(0.09, 0.2, 0.24), hair, Vector3(s * 0.145, 0.03, 0.05))
			b.egg("matte", Vector3(0.06, 0.16, 0.06), hair, Vector3(s * 0.17, 0.14, 0.05), Basis(Vector3.FORWARD, s * 0.7))
		b.egg("matte", Vector3(0.3, 0.24, 0.16), hair, Vector3(0, 0.0, 0.11))
		b.egg("matte", Vector3(0.03, 0.16, 0.03), hair, Vector3(0.02, 0.25, 0.0), Basis(Vector3.FORWARD, 0.4))
		b.egg("matte", Vector3(0.1, 0.045, 0.04), Color("#5a1d1d"), Vector3(0, -0.125, -0.148)))
	for s in [-1.0, 1.0]:
		var arm: Node3D = f._part(f.body, Vector3(s * 0.29, 1.4, 0), func(b: MapBuilder) -> void:
			b.limb("cloth", Vector3.ZERO, Vector3(s * 0.07, -0.42, 0), 0.085, robe)
			b.cylinder("cloth", 0.105, 0.1, 0.05, plaid, Vector3(s * 0.075, -0.46, 0))
			b.limb("matte", Vector3(s * 0.075, -0.45, 0), Vector3(s * 0.08, -0.56, 0), 0.045, skin)
			b.egg("matte", Vector3(0.12, 0.13, 0.12), skin, Vector3(s * 0.08, -0.62, 0))
			if s > 0:
				b.cylinder("gloss", 0.03, 0.03, 0.2, Color("#e0a02e"), Vector3(0.08, -0.7, -0.01))
				b.cylinder("gloss", 0.052, 0.035, 0.07, Color("#2b2d33"), Vector3(0.08, -0.82, -0.01))
				b.cylinder("glow", 0.046, 0.046, 0.01, Color("#fff3cf"), Vector3(0.08, -0.858, -0.01)))
		f.arms.append(arm)
		var leg: Node3D = f._part(f, Vector3(s * 0.13, f.hip, 0), func(b: MapBuilder) -> void: b.limb("matte", Vector3.ZERO, Vector3(0, -0.36, 0), 0.075, skin))
		f.legs.append(leg)
		f.knees.append(f._part(leg, Vector3(0, -0.38, 0), func(b: MapBuilder) -> void:
			b.limb("matte", Vector3.ZERO, Vector3(0, -0.34, 0), 0.055, skin)
			b.egg("cloth", Vector3(0.17, 0.13, 0.34), Color("#4a6fa5"), Vector3(0, -0.4, -0.07))
			b.egg("cloth", Vector3(0.14, 0.09, 0.12), Color("#efeadd"), Vector3(0, -0.36, 0.0))))
	f.torch = SpotLight3D.new()
	f.torch.light_color = Color("#fff0c8")
	f.torch.light_energy = 11.0
	f.torch.spot_range = 10.5
	f.torch.spot_angle = 23.5
	f.torch.spot_angle_attenuation = 0.55
	f.torch.shadow_enabled = true
	f.torch.top_level = true # placed by the night view, exactly where the rules say it is
	f.add_child(f.torch)
	var spill := OmniLight3D.new() # a little light falls back on him, so you can make him out
	spill.light_color = Color("#ffe2b0")
	spill.light_energy = 0.55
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
	f._finish(0.0)
	return f


func _finish(tag_height: float) -> void:
	tag.visible = tag_height > 0.0
	tag.position.y = tag_height
	tag.font = load("res://assets/fonts/bold.woff2")
	tag.font_size = 36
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
	stride += far * (2.6 if torch else 6.0)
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
		body.rotation.z = sin(stride) * 0.05 * swing
	else:
		arms[1].rotation.x += lerpf(0.0, 2.9, sin(throwing * PI)) + 0.25
	body.position.y = absf(sin(stride)) * 0.03 * swing - drop + sin(Time.get_ticks_msec() / 600.0) * 0.004
	body.rotation.x = -0.08 * swing - 0.12 * duck
	head.rotation.x = clampf(tilt, -0.6, 0.8)


## The sticky alien toy. Splatted ones are flattened against what they hit.
static var _toy: Node3D
static func alien() -> Node3D:
	if not _toy:
		_toy = Node3D.new()
		var b := MapBuilder.new()
		var g := Color("#3fc41e")
		b.egg("glow", Vector3(0.1, 0.05, 0.12), Color("#2c8f16"), Vector3(0, 0.02, 0.02))
		b.egg("glow", Vector3(0.15, 0.06, 0.13), Color("#37a81c"), Vector3(0, 0.024, -0.09))
		for s in [-1.0, 1.0]:
			b.egg("gloss", Vector3(0.05, 0.02, 0.065), Color("#0c140a"), Vector3(s * 0.036, 0.05, -0.1), Basis(Vector3.UP, s * 0.5))
			b.limb("glow", Vector3(s * 0.04, 0.015, -0.01), Vector3(s * 0.12, 0.012, -0.05), 0.013, Color("#2c8f16"))
			b.limb("glow", Vector3(s * 0.03, 0.015, 0.06), Vector3(s * 0.08, 0.012, 0.15), 0.014, Color("#2c8f16"))
			b.ball("glow", 0.02, g, Vector3(s * 0.125, 0.014, -0.055))
			b.ball("glow", 0.022, g, Vector3(s * 0.083, 0.014, 0.155))
			b.limb("glow", Vector3(s * 0.03, 0.025, -0.14), Vector3(s * 0.05, 0.03, -0.19), 0.006, Color("#2c8f16"))
			b.ball("glow", 0.013, Color("#ff7ad0"), Vector3(s * 0.05, 0.03, -0.195))
		b.finish(_toy)
	return _toy.duplicate()
