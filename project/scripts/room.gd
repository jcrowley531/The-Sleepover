class_name Room
extends Node3D
## The living room: walls, furniture, hiding spots, and where people can walk.
## x runs left to right, z runs from the TV wall (-) to the window wall (+). Distances are in metres.

const X := 7.0
const Z := 5.5
const H := 3.0
const UP := 3.2                    # floor height of the upstairs hall
const HOLE := [5.55, 7.0, -5.5, 0.6] # opening in the ceiling over the stairs: x0, x1, z0, z1
const STAIR_FOOT := Vector2(6.28, 1.35)
const STAIR_LOW := 0.9             # z where the stairs begin and end
const STAIR_HIGH := -5.2
const RADIUS := 0.24
const STEP := 0.4

## Places Dad may walk to on a visit, to shine his flashlight around.
const POSTS: Array[Vector2] = [Vector2(1.55, 2.2), Vector2(-0.6, -2.7), Vector2(-3.6, -3.2), Vector2(-2.9, 2.2), Vector2(-5.4, 1.2), Vector2(-5.5, -4.1),
	Vector2(-1.75, 4.5), Vector2(3.3, 4.4), Vector2(2.75, -2.3), Vector2(-6.5, 2.5), Vector2(-3.3, 4.95), Vector2(5.2, 3.7), Vector2(4.5, 2.6), Vector2(4.7, -3.9), Vector2(-2.9, -0.4), Vector2(1.8, 0.6), Vector2(4.6, -0.4),
	Vector2(-6.5, 3.8), Vector2(6.4, 4.0), Vector2(-4.4, -2.0), Vector2(3.9, 0.6)]
## Places only kids fit into: the blanket fort and the cupboard under the stairs.
const NOOKS: Array[Rect2] = [Rect2(-5.9, 2.6, 2.3, 2.3), Rect2(5.5, -4.5, 1.5, 1.25)]
## Sleeping bags, and where everyone starts.
const BEDS: Array[Vector2] = [Vector2(1.5, -1.2), Vector2(2.7, -1.2), Vector2(-2.6, -2.9), Vector2(1.5, 0.2), Vector2(2.7, 0.2), Vector2(-3.0, 1.6), Vector2(-2.9, -0.2), Vector2(0.3, 4.3)]
const BAG_COLOR := ["#d8504a", "#3f7fc4", "#e0a02e", "#4fa36a", "#9a5fc0", "#e07fae", "#3fa8a8", "#8a8f3c"]

var solids: Array[AABB] = []
var nav := AStar2D.new()
var adult_nav := AStar2D.new()     # the same, without the nooks
var tv_light := OmniLight3D.new()
var lamp := Node3D.new()           # the ceiling light, which shakes when Dad stomps
var moon := DirectionalLight3D.new()
var env := Environment.new()
var b := MapBuilder.new()
var exposure := {}                 # walking point -> share of Dad's places it can be seen from
var views: Array[PackedInt32Array] = [] # for each of Dad's places, the walking points he can see
var power := 1.0                   # 1 = lights on, 0 = off
var _outside := MapBuilder.new()   # moon and stars, which stay lit
var _lamps: Array = []             # [light, its full brightness]
var _glow: StandardMaterial3D
var _sky: StandardMaterial3D
var _storm := SpotLight3D.new()
var _thunder := AudioStreamPlayer.new()
var _body := StaticBody3D.new()


func _ready() -> void:
	add_child(_body)
	b.fade = 1.0
	_shell()
	_stairs()
	_furniture()
	_hideouts()
	_corner()
	_bags()
	_lights()
	_glow = load("res://assets/materials/glow.tres").duplicate()
	b.finish(self)
	for m in find_children("*", "MeshInstance3D", true, false): # everything electric shares one glow, so it can be switched off
		if m.material_override == load("res://assets/materials/glow.tres"):
			m.material_override = _glow
		for k in m.mesh.get_surface_count():
			if m.mesh.surface_get_material(k) == load("res://assets/materials/glow.tres"):
				m.set_surface_override_material(k, _glow)
	_sky = _glow.duplicate()
	var pane := Node3D.new()
	add_child(pane)
	_outside.finish(pane, false)
	for m in pane.get_children():
		m.material_override = _sky
	_storm.light_color = Color("#c9dcff") # lightning comes in through both windows
	_storm.position = Vector3(0.9, 3.4, 9.5)
	_storm.rotation_degrees = Vector3(-16, 0, 0)
	_storm.spot_range = 22.0
	_storm.spot_angle = 34.0
	_storm.spot_attenuation = 0.4
	_storm.shadow_enabled = true
	_storm.light_volumetric_fog_energy = 2.0
	add_child(_storm)
	add_child(_thunder)
	set_power(1.0)
	_routes()


# ---- moving around ----

func _solid(x0: float, x1: float, z0: float, z1: float, y0: float, y1: float) -> void:
	var box := AABB(Vector3(x0, y0, z0), Vector3(x1 - x0, y1 - y0, z1 - z0))
	solids.append(box)
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = box.size
	c.shape = s
	c.position = box.get_center()
	_body.add_child(c)


## Blocks light and toys, but a kid can push through: blankets and cushions at an angle.
func _screen(size: Vector3, at: Transform3D) -> void:
	var c := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	c.shape = s
	c.transform = at
	_body.add_child(c)


func stuck(p: Vector2, r := RADIUS) -> bool:
	if absf(p.x) > X - r or absf(p.y) > Z - r:
		return true
	for s in solids:
		if s.position.y < 1.2 and s.end.y > 0.2 and p.x > s.position.x - r and p.x < s.end.x + r and p.y > s.position.z - r and p.y < s.end.z + r:
			return true
	return false


func walk(p: Vector2, d: Vector2) -> Vector2:
	if not stuck(Vector2(p.x + d.x, p.y)):
		p.x += d.x
	if not stuck(Vector2(p.x, p.y + d.y)):
		p.y += d.y
	return p


func _in_nook(p: Vector2) -> bool:
	return NOOKS.any(func(n): return n.grow(0.2).has_point(p))


func _clear(a: Vector2, c: Vector2, adult := false) -> bool:
	var n := ceili(a.distance_to(c) / 0.15)
	for i in range(0, n + 1):
		var p := a.lerp(c, float(i) / maxi(1, n))
		if stuck(p, RADIUS + 0.02) or adult and _in_nook(p):
			return false
	return true


func _routes() -> void:
	var at := {}
	var extra := [STAIR_FOOT]
	extra.append_array(POSTS)
	var x := -X + STEP
	while x < X:
		var z := -Z + STEP
		while z < Z:
			if not stuck(Vector2(x, z), RADIUS + 0.02):
				extra.append(Vector2(x, z))
			z += STEP
		x += STEP
	for i in extra.size():
		nav.add_point(i, extra[i])
		at.get_or_add(Vector2i((extra[i] / 0.6).floor()), []).append(i)
	for i in extra.size():
		var c := Vector2i((extra[i] / 0.6).floor())
		for dx in [-1, 0, 1]:
			for dz in [-1, 0, 1]:
				for j: int in at.get(c + Vector2i(dx, dz), []):
					if j > i and extra[i].distance_to(extra[j]) < 0.6 and _clear(extra[i], extra[j]):
						nav.connect_points(i, j)
	for i in extra.size():
		if not _in_nook(extra[i]):
			adult_nav.add_point(i, extra[i])
	for i in adult_nav.get_point_ids():
		for j in nav.get_point_connections(i):
			if adult_nav.has_point(j) and _clear(extra[i], extra[j], true):
				adult_nav.connect_points(i, j)


func route(from: Vector2, to: Vector2, adult := false) -> PackedVector2Array:
	var n := adult_nav if adult else nav
	var p := n.get_point_path(n.get_closest_point(from), n.get_closest_point(to))
	if p.is_empty():
		return p
	if not stuck(to) and not (adult and _in_nook(to)):
		p.append(to)
	var k := 0 # cut the corner to the furthest point in a straight, open line
	while k + 1 < p.size() and k < 14 and _clear(from, p[k + 1], adult):
		k += 1
	return p.slice(k)


## The walking points Dad's flashlight could reach from here if he turned the right way, even if you crouch.
func view_from(q: Vector2) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in nav.get_point_ids():
		var p := nav.get_point_position(i)
		var far := q.distance_to(p)
		if far > 7.2:
			continue
		var d := (p - q) / maxf(far, 0.01)
		if far < 1.0 or sees(Vector3(q.x + d.x * 0.5 - d.y * 0.22, 1.15, q.y + d.y * 0.5 + d.x * 0.22), Vector3(p.x, 0.62, p.y)):
			out.append(i)
	return out


## Works out what can be seen from each of Dad's places. Needs the walls to be in place, so it runs on first use.
func prepare() -> void:
	if not views.is_empty():
		return
	for i in nav.get_point_ids():
		exposure[i] = 0.0
	for q in POSTS:
		views.append(view_from(q))
		for i in views[-1]:
			exposure[i] += 1.0 / POSTS.size()


func cover_at(p: Vector2) -> float:
	prepare()
	return 1.0 - exposure[nav.get_closest_point(p)]


func open_spot() -> Vector2:
	return nav.get_point_position(nav.get_point_ids()[randi() % nav.get_point_count()])


func over_stairs(x: float, z: float) -> bool:
	return x > HOLE[0] and z < HOLE[3]


## True when nothing solid is between two points.
func sees(from: Vector3, to: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to)).is_empty()


## Where a flying toy meets a wall or furniture: {position, normal}, or empty.
func hit(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to))


## Dad's height on the stairs.
static func stair_y(z: float) -> float:
	return clampf((STAIR_LOW - z) / (STAIR_LOW - STAIR_HIGH), 0.0, 1.0) * UP


# ---- building it ----

const TRIM := Color("#cfc5b0")
const WALL := Color("#8b9484")
const OAK := Color("#8a5c38")

func _sculpt(name: String, at: Vector3, yaw := 0.0, size := Vector3.ONE, color := Color.WHITE) -> void:
	var m := MeshInstance3D.new()
	m.mesh = load("res://assets/models/%s.res" % name)
	m.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis.from_scale(size), at)
	if color != Color.WHITE:
		var mat: StandardMaterial3D = m.mesh.surface_get_material(0).duplicate()
		mat.albedo_color = b._tint(color)
		m.material_override = mat
	add_child(m)


func _model(name: String, x: float, z: float, yaw: float) -> void:
	var m := MeshInstance3D.new()
	m.mesh = load("res://assets/props/%s.res" % name)
	m.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(x, 0, z))
	add_child(m)


func _shell() -> void:
	b.cube("floor", -X, X, -Z, Z, -0.1, 0.0, Color("#a9764a"))
	# ceiling, with the opening for the stairs
	b.cube("plaster", -X, HOLE[0], -Z, Z, H, UP, Color("#b9b4a6"))
	b.cube("plaster", HOLE[0], X, HOLE[3], Z, H, UP, Color("#b9b4a6"))
	b.cube("matte", HOLE[0] - 0.06, HOLE[0], -Z, HOLE[3] + 0.06, H - 0.12, UP + 0.02, TRIM)
	b.cube("matte", HOLE[0], X, HOLE[3], HOLE[3] + 0.06, H - 0.12, UP + 0.02, TRIM)
	# the upstairs hall you can glimpse through the opening
	b.cube("floor", 4.2, X + 1.5, -9.0, -Z + 0.3, UP - 0.1, UP, Color("#8f6547"))
	b.cube("plaster", X, X + 0.2, -9.0, HOLE[3] + 0.4, H, 6.0, Color("#b9a68a"))
	b.cube("plaster", HOLE[0] - 0.2, HOLE[0], -Z, HOLE[3] + 0.4, UP, 6.0, Color("#b9a68a"))
	b.cube("plaster", 4.0, X + 1.5, -9.2, -9.0, UP, 6.0, Color("#b9a68a"))
	b.cube("plaster", HOLE[0] - 0.2, X + 0.2, HOLE[3], HOLE[3] + 0.4, UP, 6.0, Color("#b9a68a"))
	b.cube("plaster", 4.0, X + 1.5, -9.2, HOLE[3] + 0.4, 5.9, 6.0, Color("#b9a68a"))
	b.cube("wood", 5.0, 5.9, -9.0, -8.94, UP, UP + 2.1, Color("#6a4727"))
	# walls. The window wall has two openings
	for s in [-1.0, 1.0]:
		b.cube("wallpaper", minf(s * X, s * (X + 0.2)), maxf(s * X, s * (X + 0.2)), -Z, Z, 0.0, H, WALL)
		b.cube("siding", minf(s * (X - 0.03), s * X), maxf(s * (X - 0.03), s * X), -Z, Z, 0.0, 0.9, TRIM)
		b.cube("matte", minf(s * (X - 0.06), s * X), maxf(s * (X - 0.06), s * X), -Z, Z, 0.9, 0.97, TRIM)
	b.cube("wallpaper", -X, X, -Z - 0.2, -Z, 0.0, H, WALL)
	b.cube("siding", -X, HOLE[0], -Z, -Z + 0.03, 0.0, 0.9, TRIM)
	b.cube("matte", -X, HOLE[0], -Z, -Z + 0.06, 0.9, 0.97, TRIM)
	var from := -X
	for c in [-0.6, 2.4]:
		b.cube("wallpaper", from, c - 0.9, Z, Z + 0.2, 0.0, H, WALL)
		b.cube("wallpaper", c - 0.9, c + 0.9, Z, Z + 0.2, 0.0, 0.8, WALL)
		b.cube("wallpaper", c - 0.9, c + 0.9, Z, Z + 0.2, 2.35, H, WALL)
		b.cube("glass", c - 0.9, c + 0.9, Z + 0.12, Z + 0.14, 0.8, 2.35, Color("#1c2c50"))
		_outside.cube("glow", c - 0.86, c + 0.86, Z + 0.1, Z + 0.115, 0.84, 2.31, Color("#141f3d"))
		for q in [c - 0.9, c, c + 0.9]:
			b.cube("matte", q - 0.035, q + 0.035, Z + 0.02, Z + 0.1, 0.8, 2.35, TRIM)
		for y in [0.8, 1.6, 2.35]:
			b.cube("matte", c - 0.95, c + 0.95, Z + 0.02, Z + 0.1, y - 0.035, y + 0.035, TRIM)
		b.cube("matte", c - 1.0, c + 1.0, Z - 0.1, Z + 0.05, 0.74, 0.8, TRIM)
		from = c + 0.9
	b.cube("wallpaper", from, X, Z, Z + 0.2, 0.0, H, WALL)
	_outside.egg("glow", Vector3(0.34, 0.34, 0.01), Color("#f4f0d8"), Vector3(2.75, 1.98, Z + 0.09)) # the moon
	for k in 9:
		_outside.cube("glow", -1.4 + k * 0.19, -1.385 + k * 0.19, Z + 0.09, Z + 0.1, 1.2 + fposmod(k * 0.37, 1.0), 1.215 + fposmod(k * 0.37, 1.0), Color("#dfe6ff"))
	b.cube("siding", -X, X, Z - 0.03, Z, 0.0, 0.74, TRIM)
	# pictures
	for p in [[-6.98, 2.9, "#e9c98a", "#3f6f7f"], [-6.98, -2.6, "#a9c7d6", "#4f7a4a"]]:
		b.cube("wood", p[0], p[0] + 0.04, p[1] - 0.55, p[1] + 0.55, 1.35, 2.1, Color("#3a2a1c"))
		b.cube("matte", p[0] + 0.03, p[0] + 0.05, p[1] - 0.48, p[1] + 0.48, 1.42, 2.03, Color(p[2]))
		b.cube("matte", p[0] + 0.03, p[0] + 0.055, p[1] - 0.48, p[1] + 0.48, 1.42, 1.65, Color(p[3]))


func _stairs() -> void:
	var n := 14
	for i in n:
		var z1 := STAIR_LOW - i * (STAIR_LOW - STAIR_HIGH) / n
		var z0 := z1 - (STAIR_LOW - STAIR_HIGH) / n
		var y := (i + 1) * UP / n
		b.cube("wood", 5.62, X, z0 - 0.03, z1, y - 0.05, y, Color("#9a6a40"))
		b.cube("wood", 5.62, X, z0, z1, 1.96 if z1 > -4.4 and z0 < -3.3 else 0.0, y - 0.05, TRIM)
		b.cube("cloth", 5.95, 6.65, z0 - 0.035, z1, y - 0.045, y + 0.012, Color("#7a2f36"))
		b.cube("wood", 5.6, 5.65, (z0 + z1) / 2 - 0.02, (z0 + z1) / 2 + 0.02, y, y + 0.8, TRIM)
	var rise := atan2(UP, STAIR_LOW - STAIR_HIGH)
	b.box("wood", Vector3(0.08, 0.07, 6.9), OAK, Vector3(5.62, UP / 2 + 0.95, (STAIR_LOW + STAIR_HIGH) / 2), Basis(Vector3.RIGHT, rise))
	b.cube("wood", 5.54, 5.7, STAIR_LOW - 0.1, STAIR_LOW + 0.06, 0.0, 1.15, OAK)
	b.egg("wood", Vector3(0.2, 0.2, 0.2), OAK, Vector3(5.62, 1.22, STAIR_LOW - 0.02))
	b.cube("wallpaper", 5.58, 5.62, STAIR_HIGH - 0.3, -4.5, 0.0, H, WALL)
	b.cube("wallpaper", 5.58, 5.62, -3.25, -1.5, 0.0, 1.4, WALL)
	b.cube("wallpaper", 5.58, 5.62, -4.5, -3.25, 1.9, H, WALL)
	# the cupboard under the stairs: open, dark and just big enough for a kid or two
	for z in [-4.52, -3.27]:
		b.cube("wood", 5.5, 5.66, z - 0.05, z + 0.05, 0.0, 1.95, TRIM)
		b.cube("wood", 5.66, X, z - 0.03, z + 0.03, 0.0, 1.95, Color("#5a4a3a"))
	b.cube("wood", 5.5, 5.66, -4.57, -3.22, 1.88, 1.98, TRIM)
	b.box("wood", Vector3(0.05, 1.8, 1.1), Color("#cfc6b2"), Vector3(5.28, 0.93, -2.78), Basis(Vector3.UP, 0.5))
	b.ball("metal", 0.035, Color("#d9b64a"), Vector3(5.0, 0.95, -2.35))
	b.cylinder("wood", 0.02, 0.02, 1.3, OAK, Vector3(6.8, 0.65, -4.3), Basis(Vector3.RIGHT, 0.12)) # a broom
	_solid(5.56, X, -Z, -4.5, 0.0, H)
	_solid(5.56, X, -3.28, STAIR_LOW, 0.0, 1.25)
	_solid(5.56, X, -3.28, -1.6, 1.25, H)
	_solid(5.56, X, -4.5, -3.28, 1.95, H)


func _furniture() -> void:
	b.cube("carpet", -3.4, 2.2, -3.6, 0.4, 0.0, 0.014, Color("#5a2a2c"))
	b.cube("carpet", -3.15, 1.95, -3.35, 0.15, 0.0, 0.018, Color("#c9b48a"))
	b.cube("carpet", -3.0, 1.8, -3.2, 0.0, 0.0, 0.022, Color("#5a2a2c"))
	_sculpt("sofa", Vector3(-0.6, 0, 0.75))
	_solid(-2.1, 0.9, 0.15, 1.35, 0.0, 0.88)
	_model("tv", -0.6, -5.05, -90)
	_solid(-2.1, 0.9, -5.45, -4.65, 0.0, 1.1)
	# coffee table: open underneath, so it only stops walking
	for x in [-1.25, 0.05]:
		for z in [-1.8, -1.1]:
			b.cube("wood", x - 0.04, x + 0.04, z - 0.04, z + 0.04, 0.0, 0.46, OAK)
	b.cube("wood", -1.4, 0.2, -1.95, -0.95, 0.46, 0.53, Color("#9a6a40"))
	b.cube("matte", -1.15, -0.6, -1.65, -1.3, 0.53, 0.6, Color("#d8b98a")) # pizza box
	b.cube("matte", -1.12, -0.63, -1.62, -1.33, 0.6, 0.606, Color("#c0392b"))
	b.cylinder("gloss", 0.14, 0.2, 0.13, Color("#d8504a"), Vector3(-0.2, 0.6, -1.3)) # popcorn
	for k in 16:
		b.ball("matte", 0.035, Color("#f7ebc0"), Vector3(-0.2 + cos(k * 2.4) * 0.012 * k, 0.68 + fposmod(k * 0.31, 0.05), -1.3 + sin(k * 2.4) * 0.012 * k))
	for q in [[0.02, -1.7, "#3f7fc4"], [-0.4, -1.75, "#4fa36a"]]:
		b.cylinder("gloss", 0.035, 0.035, 0.13, Color(q[2]), Vector3(q[0], 0.595, q[1]))
	_solid(-1.4, 0.2, -1.95, -0.95, 0.4, 0.53)
	_sculpt("armchair", Vector3(-4.6, 0, -1.0), -90)
	_solid(-5.15, -4.05, -1.6, -0.45, 0.0, 0.95)
	# bookcase and floor lamp
	_model("books", -6.62, -2.6, 0)
	_solid(-6.98, -6.26, -3.6, -1.6, 0.0, 1.9)
	b.cylinder("metal", 0.17, 0.17, 0.04, Color("#4a4038"), Vector3(-3.1, 0.02, -4.9))
	b.cylinder("metal", 0.02, 0.02, 1.55, Color("#4a4038"), Vector3(-3.1, 0.8, -4.9))
	b.cylinder("glow", 0.27, 0.16, 0.3, Color("#d9a05a"), Vector3(-3.1, 1.65, -4.9))
	_solid(-3.25, -2.95, -5.05, -4.75, 0.0, 1.6)
	# things left on the floor
	for q in [[2.45, -2.45, 40], [0.5, 2.5, -20], [-3.6, 0.9, 75]]:
		_sculpt("pillow", Vector3(q[0], 0.0, q[1]), q[2])
	for k in 12:
		b.box("gloss", Vector3(0.07, 0.05, 0.07), Color(BAG_COLOR[k % 8]), Vector3(-5.2 + fposmod(k * 0.43, 0.9), 0.025, 1.4 + fposmod(k * 0.71, 0.8)), Basis(Vector3.UP, k))


func _hideouts() -> void:
	# blanket fort: a sheet over two chairs, with fairy lights
	var sheet := Color("#c9a7d8")
	b.place = Transform3D(Basis(Vector3.UP, deg_to_rad(-38)), Vector3(-4.75, 0, 3.75))
	_sculpt("tent", Vector3(-4.75, 0, 3.75), -38)
	for s in [-1.0, 1.0]:
		_screen(Vector3(1.5, 0.05, 2.2), b.place * Transform3D(Basis(Vector3.FORWARD, s * 0.95), Vector3(s * 0.55, 0.72, 0.1)))
	_screen(Vector3(1.5, 0.8, 0.06), b.place * Transform3D(Basis.IDENTITY, Vector3(0, 0.4, 1.18)))
	b.gable("cloth", 1.0, 1.3, Color("#8a7f6c"), Vector3(0, 0.0, 1.12), 0.0)
	b.limb("wood", Vector3(0, 1.36, -1.05), Vector3(0, 1.36, 1.2), 0.025, OAK)
	_sculpt("pillow", b.place * Vector3(0.3, 0, 0.7), -20)
	_sculpt("pillow", b.place * Vector3(-0.35, 0, 0.5), 30)
	for k in 11:
		b.ball("glow", 0.028, Color(["#d9a050", "#c9803a"][k % 2]), Vector3(-1.0 + k * 0.2, 1.33 - absf(k - 5) * 0.262, -1.06))
	b.place = Transform3D.IDENTITY
	# toy chest with the lid propped open
	b.cube("wood", -6.95, -6.1, 0.3, 1.5, 0.0, 0.62, Color("#3f7fc4"))
	b.cube("matte", -6.88, -6.17, 0.37, 1.43, 0.6, 0.63, Color("#16202e"))
	b.box("wood", Vector3(0.05, 0.9, 1.24), Color("#d8504a"), Vector3(-6.78, 0.98, 0.9), Basis(Vector3.FORWARD, -0.32))
	for k in 5:
		b.ball("gloss", 0.09, Color(BAG_COLOR[k + 1]), Vector3(-6.6 + fposmod(k * 0.29, 0.4), 0.62, 0.5 + k * 0.2))
	for z in [0.32, 1.48]:
		b.cube("wood", -6.97, -6.08, z - 0.05, z + 0.05, 0.0, 0.66, Color("#e0a02e"))
	_solid(-X, -6.06, 0.27, 1.53, 0.0, 0.64)
	# grandfather clock
	b.cube("wood", -6.05, -5.45, -5.45, -5.0, 0.0, 0.5, Color("#5a3520"))
	b.cube("wood", -5.98, -5.52, -5.45, -5.06, 0.5, 1.6, Color("#6a4227"))
	b.cube("glass", -5.9, -5.6, -5.07, -5.045, 0.6, 1.5, Color("#1a1410"))
	b.cube("wood", -6.05, -5.45, -5.45, -5.0, 1.6, 2.15, Color("#5a3520"))
	b.cylinder("matte", 0.2, 0.2, 0.03, Color("#f0e8d0"), Vector3(-5.75, 1.88, -4.99), Basis(Vector3.RIGHT, PI / 2), 28)
	b.box("matte", Vector3(0.015, 0.16, 0.01), Color.BLACK, Vector3(-5.75, 1.95, -4.965))
	b.box("matte", Vector3(0.1, 0.015, 0.01), Color.BLACK, Vector3(-5.71, 1.88, -4.965))
	b.cylinder("metal", 0.07, 0.07, 0.015, Color("#d9b64a"), Vector3(-5.75, 0.85, -5.03), Basis(Vector3.RIGHT, PI / 2), 20)
	b.gable("wood", 0.32, 0.18, Color("#5a3520"), Vector3(-5.75, 2.15, -5.05), 0.0)
	_solid(-6.05, -5.45, -5.45, -5.0, 0.0, 2.3)
	# curtains: long folds beside each window, bunched where someone fits
	for c in [[-0.6, [-1.75, 0.55]], [2.4, [1.3, 3.55]]]:
		b.limb("metal", Vector3(c[0] - 1.6, 2.55, 5.3), Vector3(c[0] + 1.6, 2.55, 5.3), 0.02, Color("#b08a4a"))
		for q in c[1]:
			_sculpt("drape", Vector3(q, 0.0, 5.27), 0, Vector3(0.95, 1.01, 1))
	# a wall of couch cushions
	for k in 3:
		for y in 2:
			_sculpt("cushion", Vector3(-2.2 + k * 0.72 + y * 0.1, 0.0 + y * 0.41, 3.15), (k - 1) * 4 + y * 6)
	_solid(-2.55, -0.35, 2.95, 3.35, 0.0, 0.86)
	# toy castle
	var stone := Color("#9a94b8")
	b.cube("matte", 1.15, 2.05, -3.55, -2.85, 0.0, 0.72, stone)
	for q in [[1.15, -3.55], [2.05, -3.55], [1.15, -2.85], [2.05, -2.85]]:
		b.cylinder("matte", 0.15, 0.15, 0.98, stone.lightened(0.12), Vector3(q[0], 0.49, q[1]))
		b.cylinder("matte", 0.2, 0.0, 0.26, Color("#d8504a"), Vector3(q[0], 1.11, q[1]))
	for k in 5:
		b.cube("matte", 1.24 + k * 0.165, 1.33 + k * 0.165, -2.87, -2.81, 0.72, 0.82, stone)
		b.cube("matte", 1.24 + k * 0.165, 1.33 + k * 0.165, -3.59, -3.53, 0.72, 0.82, stone)
	b.cube("matte", 1.45, 1.75, -2.86, -2.82, 0.0, 0.4, Color("#5a3520"))
	_solid(1.02, 2.18, -3.68, -2.72, 0.0, 0.84)
	# sheets on a drying rack
	for x in [0.95, 2.65]:
		b.limb("wood", Vector3(x, 0.0, 3.6), Vector3(x, 1.25, 3.9), 0.018, OAK)
		b.limb("wood", Vector3(x, 0.0, 4.2), Vector3(x, 1.25, 3.9), 0.018, OAK)
	b.limb("wood", Vector3(0.95, 1.25, 3.9), Vector3(2.65, 1.25, 3.9), 0.02, OAK)
	for k in 3:
		b.cube("cloth", 0.99 + k * 0.55, 1.5 + k * 0.55, 3.86, 3.94, 0.1, 1.27, Color(["#e9e4d6", "#9ab4d8", "#e0b0b8"][k]))
	_solid(0.92, 2.68, 3.78, 4.02, 0.0, 1.27)
	# play kitchen
	b.cube("wood", -4.75, -3.75, -4.35, -3.9, 0.0, 0.62, Color("#4fa36a"))
	b.cube("wood", -4.8, -3.7, -4.4, -3.86, 0.62, 0.67, Color("#efe7d6"))
	b.cube("wood", -4.75, -3.75, -4.38, -4.3, 0.67, 1.1, Color("#4fa36a"))
	for x in [-4.5, -4.2]:
		b.cylinder("gloss", 0.09, 0.09, 0.02, Color("#2b2d33"), Vector3(x, 0.68, -4.1))
	b.cube("gloss", -4.6, -4.15, -3.9, -3.88, 0.12, 0.5, Color("#2b2d33"))
	b.cylinder("gloss", 0.08, 0.07, 0.1, Color("#d8504a"), Vector3(-4.5, 0.74, -4.1))
	_solid(-4.8, -3.7, -4.4, -3.86, 0.0, 1.0)
	# moving boxes
	for q in [[4.0, -1.7, 0.95, 0.62, 0.0, 0.1], [4.05, -1.72, 0.7, 0.45, 0.62, 0.35], [3.35, -1.3, 0.6, 0.55, 0.0, -0.3]]:
		b.box("card", Vector3(q[2], q[3], q[2]), Color("#b98d5a"), Vector3(q[0], q[4] + q[3] / 2, q[1]), Basis(Vector3.UP, q[5]))
		b.box("matte", Vector3(q[2] + 0.005, q[3] + 0.005, 0.07), Color("#d9c08a"), Vector3(q[0], q[4] + q[3] / 2, q[1]), Basis(Vector3.UP, q[5]))
	_solid(3.45, 4.55, -2.25, -1.2, 0.0, 1.05)
	# beanbags
	for q in [[2.5, -4.7, 1.1, "#4fa36a"], [3.6, -4.75, 1.15, "#e0a02e"], [3.1, -4.05, 1.05, "#9a5fc0"], [3.05, -4.75, 0.95, "#d8504a"]]:
		_sculpt("beanbag", Vector3(q[0], 0.0 if q[3] != "#d8504a" else 0.36, q[1]), q[0] * 90, Vector3(1, 0.95, 1) * q[2] * 0.92, Color(q[3]))
	_solid(2.1, 4.1, -5.4, -3.62, 0.0, 0.8)
	# laundry basket, overflowing
	b.cylinder("matte", 0.44, 0.54, 0.75, Color("#d9cdb0"), Vector3(6.3, 0.375, 4.8), Basis.IDENTITY, 20)
	for y in [0.1, 0.28, 0.46, 0.64]:
		b.cylinder("matte", 0.47 + y * 0.12, 0.47 + y * 0.12, 0.05, Color("#b9a988"), Vector3(6.3, y, 4.8), Basis.IDENTITY, 20)
	_sculpt("laundry", Vector3(6.3, 0.74, 4.8))
	_solid(5.8, 6.85, 4.3, 5.4, 0.0, 0.85)
	# side table with a long cloth and a lamp
	b.cylinder("cloth", 0.66, 0.6, 0.72, Color("#e9e2d2"), Vector3(3.1, 0.38, 1.6), Basis.IDENTITY, 24)
	b.cylinder("cloth", 0.67, 0.67, 0.06, Color("#c08a5a"), Vector3(3.1, 0.08, 1.6), Basis.IDENTITY, 24)
	b.cylinder("wood", 0.63, 0.63, 0.03, Color("#9a6a40"), Vector3(3.1, 0.76, 1.6), Basis.IDENTITY, 24)
	b.egg("gloss", Vector3(0.2, 0.3, 0.2), Color("#3fa8a8"), Vector3(3.0, 0.92, 1.6))
	b.cylinder("glow", 0.2, 0.13, 0.22, Color("#c98a4a"), Vector3(3.0, 1.18, 1.6))
	_solid(2.45, 3.75, 0.95, 2.25, 0.0, 0.78)


func _corner() -> void: # boxes fill the gap behind the fort, which Dad could never see into
	b.place = Transform3D.IDENTITY
	b.box("card", Vector3(0.72, 0.6, 0.68), Color("#8a6a48"), Vector3(-5.3, 0.3, 5.06), Basis(Vector3.UP, 0.06))
	b.box("card", Vector3(0.55, 0.42, 0.5), Color("#977450"), Vector3(-5.34, 0.81, 5.1), Basis(Vector3.UP, -0.25))
	_solid(-5.75, -4.9, 4.6, 5.5, 0.0, 1.0)


func _bags() -> void:
	for i in BEDS.size():
		var p := BEDS[i]
		_sculpt("sleepbag", Vector3(p.x, 0, p.y), (i % 3 - 1) * 9, Vector3.ONE, Color(BAG_COLOR[i]))
		_sculpt("pillow", Vector3(p.x, 0.02, p.y - 0.42), (i % 3 - 1) * 14)


func _lights() -> void:
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#05070d")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#6f86a8")
	env.ambient_light_energy = 0.2
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 2.0
	env.tonemap_white = 6.0
	env.ssao_enabled = true
	env.ssao_radius = 0.8
	env.ssao_intensity = 3.0
	env.ssr_max_steps = 48
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.03
	env.volumetric_fog_density = 0.035 # dust in the air, which shows the flashlight's beam
	env.volumetric_fog_albedo = Color("#b9bcc4")
	env.volumetric_fog_length = 16.0
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_ambient_inject = 0.0
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	moon.light_color = Color("#8fb0ff")
	moon.light_energy = 0.35
	moon.shadow_enabled = true
	moon.light_volumetric_fog_energy = 1.5
	moon.directional_shadow_max_distance = 25.0
	moon.transform = Transform3D.IDENTITY.translated(Vector3(3, 5, 9)).looking_at(Vector3(0, 0, 0))
	add_child(moon)
	tv_light.position = Vector3(-0.6, 1.0, -4.1)
	tv_light.light_color = Color("#7fb8ff")
	tv_light.light_energy = 1.4
	tv_light.omni_range = 7.0
	tv_light.shadow_enabled = true
	add_child(tv_light)
	for q in [[-3.1, 1.75, -4.75, "#ffb066", 1.3, 5.5], [3.0, 1.3, 1.6, "#ffa65a", 1.1, 5.0], [-4.2, 1.0, 3.1, "#ffc27a", 0.8, 3.2], [6.3, 5.2, -7.0, "#ffcf8f", 1.8, 7.0]]:
		var l := OmniLight3D.new()
		l.position = Vector3(q[0], q[1], q[2])
		l.light_color = Color(q[3])
		l.light_energy = q[4]
		l.omni_range = q[5]
		l.omni_attenuation = 1.4
		l.shadow_enabled = q[1] < 2.0
		l.light_volumetric_fog_energy = 0.5
		add_child(l)
		_lamps.append([l, q[4]])
	# ceiling light, switched off
	lamp.position = Vector3(-0.6, H, 2.6)
	add_child(lamp)
	var lb := MapBuilder.new()
	lb.cylinder("metal", 0.015, 0.015, 0.4, Color("#5a5048"), Vector3(0, -0.2, 0))
	lb.cylinder("cloth", 0.3, 0.16, 0.24, Color("#d9cdb0"), Vector3(0, -0.46, 0))
	lb.ball("matte", 0.06, Color("#efe7d6"), Vector3(0, -0.52, 0))
	lb.finish(lamp)


var _t := 0.0
var flash := 0.0                   # lightning, 0..1
var _bolt := 9.0

func _process(dt: float) -> void: # the TV flickers, and the storm
	_t += dt
	_bolt -= dt
	if _bolt <= 0.0:
		strike(randf_range(0.6, 1.0))
		_bolt = randf_range(14.0, 34.0)
	flash = maxf(0.0, flash - dt * (1.5 if flash > 0.5 else 0.7))
	if not Settings.data.scares:
		flash = 0.0
	_storm.light_energy = flash * flash * 14.0
	_storm.visible = flash > 0.01
	_sky.albedo_color = Color(1.0, 1.0, 1.0) * (0.9 + flash * 14.0)
	tv_light.light_energy = power * 1.1 * (1.3 + 0.35 * sin(_t * 7.3) * sin(_t * 2.9) + 0.25 * sin(_t * 13.0 + sin(_t * 3.0) * 4.0))
	tv_light.light_color = Color("#7fb8ff").lerp(Color("#c9a0ff"), 0.5 + 0.5 * sin(_t * 0.7))


## Lightning outside, with thunder a moment later.
func strike(strength: float) -> void:
	flash = strength
	await get_tree().create_timer(randf_range(0.5, 2.2)).timeout
	_thunder.stream = load("res://assets/sounds/thunder%d.wav" % (randi() % 2 + 1))
	_thunder.volume_db = linear_to_db(strength) - 4.0
	_thunder.pitch_scale = randf_range(0.85, 1.1)
	_thunder.play()


## Turns every lamp and the TV up or down together. 0 leaves only the moon.
func set_power(level: float) -> void:
	power = level
	for l in _lamps:
		l[0].light_energy = l[1] * level * 1.25
		l[0].visible = level > 0.01
	tv_light.visible = level > 0.01
	_glow.albedo_color = Color(1.5, 1.5, 1.5) * level + Color(0.012, 0.012, 0.018) * (1.0 - level)
