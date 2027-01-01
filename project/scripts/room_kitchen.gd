extends Room
## The kitchen and dining room, with a pantry in the corner and the fridge door left open.


func _init() -> void:
	kind = "kitchen"
	title = make_title(kind)
	wall = Color("#a39a72")
	wall_mat = "wallpaper"
	low_mat = "siding"
	low = Color("#b9b09a")
	floor_mat = "tile"
	floor_color = Color("#b5ab98")
	windows = [[0.6, 0.75, 1.0, 2.3], [3.4, 0.75, 1.0, 2.3]]
	flicker = [Color("#cfe6ff"), Color("#b8d4ff")]
	menu_from = Vector3(-0.6, 1.5, 4.7)
	menu_at = Vector3(-1.4, 1.3, -2.0)
	haunts = [Vector2(-0.3, -1.2), Vector2(-1.9, -3.4), Vector2(1.3, -2.6), Vector2(0.9, 0.1)]
	beds = [Vector2(1.0, -2.9), Vector2(1.0, -1.2), Vector2(-0.3, -2.6), Vector2(-3.4, 2.5), Vector2(-4.6, 2.5), Vector2(-2.2, 2.9), Vector2(4.4, 0.4), Vector2(4.2, -4.3)]
	nooks = [Rect2(5.5, -4.5, 1.5, 1.25)]
	posts = [Vector2(1.4, 0.9), Vector2(-0.2, 0.5), Vector2(-1.8, -2.7), Vector2(-4.2, 1.3), Vector2(3.0, -3.1), Vector2(1.0, -1.9), Vector2(-3.8, 2.9), Vector2(2.6, -1.5), Vector2(-0.6, -1.9), Vector2(6.6, 3.7), Vector2(-5.8, -4.3), Vector2(2.2, 4.9), Vector2(-1.0, 4.5), Vector2(4.6, 1.3), Vector2(0.2, -5.1), Vector2(-6.6, 4.1), Vector2(4.6, -3.7)]


func _counter(x0: float, x1: float, z0: float, z1: float, front: Vector2) -> void:
	b.cube("wood", x0 + 0.02, x1 - 0.02, z0 + 0.02, z1 - 0.02, 0.08, 0.88, Color("#6f7d6a"))
	b.cube("matte", x0 + 0.05, x1 - 0.05, z0 + 0.05, z1 - 0.05, 0.0, 0.08, Color("#1c1a18"))
	b.cube("gloss", x0 - 0.02, x1 + 0.02, z0 - 0.02, z1 + 0.02, 0.88, 0.93, Color("#4a443c"))
	var along := x1 - x0 if front.y != 0.0 else z1 - z0
	var n := maxi(1, roundi(along / 0.6))
	for k in n: # cupboard doors
		var a := (k + 0.5) * along / n
		var w := along / n / 2 - 0.03
		if front.y != 0.0:
			var z := z1 if front.y > 0 else z0
			b.cube("wood", x0 + a - w, x0 + a + w, z - 0.02, z + 0.02, 0.14, 0.82, Color("#7d8c77"))
			b.ball("metal", 0.018, Color("#b08a4a"), Vector3(x0 + a + w * 0.7, 0.72, z + front.y * 0.035))
		else:
			var x := x1 if front.x > 0 else x0
			b.cube("wood", x - 0.02, x + 0.02, z0 + a - w, z0 + a + w, 0.14, 0.82, Color("#7d8c77"))
			b.ball("metal", 0.018, Color("#b08a4a"), Vector3(x + front.x * 0.035, 0.72, z0 + a + w * 0.7))
	_solid(x0, x1, z0, z1, 0.0, 0.93)


func _chair(x: float, z: float, yaw: float) -> void:
	b.place = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), Vector3(x, 0, z))
	var c := Color("#5a3a24")
	for q in [[-0.18, -0.18], [0.18, -0.18], [-0.18, 0.18], [0.18, 0.18]]:
		b.limb("wood", Vector3(q[0], 0.02, q[1]), Vector3(q[0] * 0.95, 0.44, q[1] * 0.95), 0.02, c)
	b.cube("wood", -0.22, 0.22, -0.22, 0.22, 0.43, 0.47, c)
	for s in [-0.19, 0.19]:
		b.limb("wood", Vector3(s, 0.45, 0.2), Vector3(s, 0.98, 0.26), 0.02, c)
	for y in [0.62, 0.78, 0.94]:
		b.box("wood", Vector3(0.38, 0.07, 0.02), c, Vector3(0, y, 0.22 + (y - 0.45) * 0.1))
	b.place = Transform3D.IDENTITY
	_solid(x - 0.24, x + 0.24, z - 0.24, z + 0.24, 0.4, 0.5)


func _furnish() -> void:
	# counters round the corner, with the cooker and sink
	_counter(-6.95, -6.3, -4.75, -0.4, Vector2(1, 0))
	_counter(-6.95, -2.6, -5.45, -4.8, Vector2(0, 1))
	b.cube("gloss", -4.6, -3.9, -5.43, -4.77, 0.02, 0.95, Color("#c4c2b8"))
	b.cube("glass", -4.52, -3.98, -4.78, -4.75, 0.25, 0.62, Color("#141210"))
	b.cube("metal", -4.5, -4.0, -4.76, -4.72, 0.7, 0.73, Color("#9a9c9d"))
	for q in [[-4.42, -5.25], [-4.08, -5.25], [-4.42, -4.95], [-4.08, -4.95]]:
		b.cylinder("metal", 0.1, 0.1, 0.02, Color("#1f1f20"), Vector3(q[0], 0.96, q[1]), Basis.IDENTITY, 20)
	b.cylinder("metal", 0.15, 0.17, 0.2, Color("#5f6264"), Vector3(-4.42, 1.07, -5.2), Basis.IDENTITY, 24)
	b.cube("metal", -6.85, -6.45, -3.0, -2.3, 0.92, 0.945, Color("#9a9c9d"))
	b.limb("metal", Vector3(-6.85, 0.94, -2.65), Vector3(-6.85, 1.25, -2.65), 0.015, Color("#a9acad"))
	b.limb("metal", Vector3(-6.85, 1.25, -2.65), Vector3(-6.65, 1.22, -2.65), 0.015, Color("#a9acad"))
	for q in [[-6.95, -4.8, 2], [-3.7, -2.6, 2]]: # wall cupboards
		b.cube("wood", q[0], q[1], -5.47, -5.1, 1.5, 2.3, Color("#6f7d6a"))
		for k in 3:
			var w: float = (q[1] - q[0]) / 3
			b.cube("wood", q[0] + k * w + 0.03, q[0] + (k + 1) * w - 0.03, -5.11, -5.08, 1.54, 2.26, Color("#7d8c77"))
	# knives on a rack, one missing
	b.cube("metal", -3.55, -2.75, -5.47, -5.43, 1.28, 1.33, Color("#3a3c3d"))
	for k in 5:
		if k != 2:
			b.cube("metal", -3.48 + k * 0.16, -3.43 + k * 0.16, -5.43, -5.42, 1.06 - 0.02 * k, 1.3, Color("#a9acad"))
			b.cube("wood", -3.475 + k * 0.16, -3.435 + k * 0.16, -5.43, -5.41, 1.3, 1.42, Color("#2c1d14"))
	# the fridge, open: its light is the only one that stutters
	b.cube("gloss", -2.4, -1.55, -5.45, -4.75, 0.0, 1.9, Color("#bdbab0"))
	b.cube("glow", -2.34, -1.61, -4.76, -4.735, 0.1, 1.82, Color("#7f93a0"))
	for y in [0.5, 0.9, 1.3]:
		b.cube("matte", -2.34, -1.61, -4.735, -4.72, y, y + 0.02, Color("#3f4548"))
	b.box("gloss", Vector3(0.8, 1.84, 0.07), Color("#c9c6bc"), Vector3(-1.38, 0.96, -4.38), Basis(Vector3.UP, 1.25))
	_solid(-2.4, -1.2, -5.45, -4.72, 0.0, 1.9)
	_solid(-1.5, -1.25, -4.75, -4.0, 0.0, 1.85)
	_tv_at(Vector3(-2.0, 1.1, -4.3), 6.5)
	# the island
	_counter(-4.9, -2.4, -2.9, -1.9, Vector2(0, 1))
	b.cylinder("gloss", 0.14, 0.24, 0.1, Color("#b8a88a"), Vector3(-3.1, 0.98, -2.3), Basis.IDENTITY, 24)
	for k in 5:
		b.ball("gloss", 0.06, Color(["#8f2a24", "#7a8a3a", "#a8602a"][k % 3]), Vector3(-3.1 + cos(k * 1.3) * 0.09, 1.05, -2.3 + sin(k * 1.3) * 0.09))
	b.cube("wood", -4.5, -4.0, -2.6, -2.25, 0.93, 0.96, Color("#8a6238"))
	# the wall between kitchen and dining room
	_partition(-X, -4.5, 0.55, 0.75)
	_partition(-2.6, -0.6, 0.55, 0.75)
	# pantry
	_partition(2.3, 2.5, -Z, -2.5)
	_partition(3.7, 5.58, -2.7, -2.5)
	_shelves(2.55, 3.0, -5.4, -3.4, 2.0, 4)
	_shelves(3.3, 5.3, -5.42, -5.0, 2.0, 6)
	# the dining table, laid for people who never came down
	b.cylinder("cloth", 0.86, 0.8, 0.7, Color("#b9b0a0"), Vector3(1.9, 0.37, 2.0), Basis.IDENTITY, 28)
	b.cylinder("cloth", 0.81, 0.81, 0.03, Color("#c4bcac"), Vector3(1.9, 0.735, 2.0), Basis.IDENTITY, 28)
	_solid(1.2, 2.6, 1.3, 2.7, 0.0, 0.75)
	for k in 4:
		var a := k * PI / 2 + PI / 4
		var d := Vector3(cos(a), 0, sin(a))
		b.cylinder("gloss", 0.07, 0.12, 0.02, Color("#c9c4b6"), Vector3(1.9, 0.76, 2.0) + d * 0.52, Basis.IDENTITY, 20)
	b.cylinder("wood", 0.03, 0.05, 0.16, Color("#b08a4a"), Vector3(1.9, 0.82, 2.0))
	b.cylinder("matte", 0.016, 0.016, 0.18, Color("#d8d0b8"), Vector3(1.9, 0.98, 2.0))
	b.egg("glow", Vector3(0.022, 0.05, 0.022), Color("#ffb04a"), Vector3(1.9, 1.1, 2.0))
	_light(Vector3(1.9, 1.3, 2.0), "#ffa04a", 0.9, 5.0)
	_chair(3.05, 2.1, 90)
	_chair(1.8, 3.15, 0)
	_chair(0.7, 1.9, -75)
	# china cabinet, clock and a side table
	b.cube("wood", -6.97, -6.4, 1.5, 3.3, 0.0, 0.85, Color("#4f3220"))
	b.cube("wood", -6.97, -6.55, 1.55, 3.25, 0.85, 2.15, Color("#5a3a24"))
	b.cube("glass", -6.56, -6.53, 1.62, 3.18, 0.95, 2.05, Color("#12161a"))
	for k in 6:
		b.cylinder("gloss", 0.11, 0.11, 0.015, Color("#c9c4b6"), Vector3(-6.52, 1.25 + (k % 2) * 0.45, 1.8 + k * 0.24), Basis(Vector3.BACK, PI / 2), 20)
	_solid(-6.98, -6.4, 1.5, 3.3, 0.0, 2.15)
	_clock(4.5, 5.45)
	b.cube("wood", -3.9, -1.7, 4.75, 5.42, 0.0, 0.85, Color("#4f3220"))
	_doll(Vector3(-2.8, 0.9, 5.1), 0, 0.5, 2)
	b.egg("gloss", Vector3(0.18, 0.28, 0.18), Color("#5a7a78"), Vector3(-3.5, 0.99, 5.1))
	b.cylinder("glow", 0.19, 0.12, 0.2, Color("#c98a4a"), Vector3(-3.5, 1.23, 5.1))
	_light(Vector3(-3.5, 1.35, 4.9), "#ffa65a", 1.0, 5.0)
	_solid(-3.95, -1.65, 4.7, 5.45, 0.0, 0.86)
	for q in [[-5.9, 4.85, 0.9, 0.8, 0.1], [5.9, 4.7, 0.9, 0.7, -0.1], [3.6, -1.1, 0.8, 0.85, 0.15]]:
		_carton(q[0], q[1], q[2], q[3], 0.0, q[4])
	_light(Vector3(-5.0, 2.4, -3.2), "#ffb872", 1.0, 5.5)
	b.cylinder("metal", 0.24, 0.05, 0.16, Color("#5f4a34"), Vector3(-3.6, 2.2, -2.4), Basis.IDENTITY, 24)
	b.limb("metal", Vector3(-3.6, 2.25, -2.4), Vector3(-3.6, 3.0, -2.4), 0.01, Color("#3a332c"))
	b.ball("glow", 0.06, Color("#ffcf90"), Vector3(-3.6, 2.1, -2.4))
	_hang(Vector3(1.9, H, 2.0))
