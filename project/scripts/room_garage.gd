extends Room
## The garage: Dad's old car in the middle, tools, tyres and a big metal door.


func _init() -> void:
	kind = "garage"
	title = make_title(kind)
	wall = Color("#9a958a")
	wall_mat = "boards"
	low_mat = ""
	floor_mat = "concrete"
	floor_color = Color("#9a978f")
	top_mat = "plaster"
	top = Color("#a5a196")
	windows = [[-3.1, 0.36, 1.78, 2.14], [-2.1, 0.36, 1.78, 2.14], [-1.1, 0.36, 1.78, 2.14], [-0.1, 0.36, 1.78, 2.14], [3.6, 0.75, 1.0, 2.2]]
	flicker = [Color("#ffe2a8"), Color("#ffd28a")]
	menu_from = Vector3(1.0, 1.5, 4.9)
	menu_at = Vector3(-1.2, 1.2, -1.5)
	haunts = [Vector2(-0.6, -2.6), Vector2(2.9, -1.2), Vector2(-4.4, -0.3), Vector2(1.4, -3.4)]
	beds = [Vector2(-3.6, 2.9), Vector2(-2.3, 2.9), Vector2(-1.0, 2.9), Vector2(0.3, 2.9), Vector2(3.3, 0.6), Vector2(4.6, 0.6), Vector2(3.6, -2.4), Vector2(-4.9, -2.6)]
	nooks = [Rect2(5.5, -4.5, 1.5, 1.25)]
	posts = [Vector2(2.2, -0.3), Vector2(-3.8, 0.5), Vector2(1.4, -2.3), Vector2(-2.6, 1.3), Vector2(3.8, -1.1), Vector2(-3.8, -4.3), Vector2(0.2, 0.9), Vector2(-0.2, -4.3), Vector2(6.6, 4.5), Vector2(-6.6, 4.1), Vector2(1.8, 4.9), Vector2(5.0, -4.7), Vector2(-1.8, 4.5), Vector2(-6.6, -1.1), Vector2(6.2, 1.3), Vector2(-2.2, -1.9)]


func _furnish() -> void:
	_car()
	# the big door
	for k in 4:
		b.cube("metal", -3.75, 0.55, 5.42, 5.47, 0.05 + k * 0.44, 0.47 + k * 0.44, Color("#a9a598"))
	b.cube("metal", -3.75, 0.55, 5.42, 5.47, 2.16, 2.5, Color("#a9a598"))
	for x in [-3.8, 0.6]:
		b.cube("metal", x - 0.04, x + 0.04, 5.3, 5.48, 0.0, 2.6, Color("#5f6468"))
		b.limb("metal", Vector3(x, 2.55, 5.3), Vector3(x, 2.8, 1.5), 0.025, Color("#5f6468"))
	b.cube("metal", -1.9, -1.3, 5.38, 5.43, 0.9, 0.95, Color("#4a4e50"))
	# workbench, pegboard and the red tool chest
	b.cube("wood", -4.6, -1.5, -5.42, -4.72, 0.86, 0.94, Color("#7a5838"))
	b.cube("wood", -4.55, -1.55, -5.4, -4.8, 0.08, 0.86, Color("#5f4630"))
	b.cube("matte", -4.6, -1.5, -5.47, -5.44, 1.2, 2.3, Color("#8f8470"))
	for k in 10:
		var x := -4.35 + k * 0.29
		b.limb("wood" if k % 3 else "metal", Vector3(x, 2.1, -5.41), Vector3(x, 1.85 - 0.06 * (k % 4), -5.41), 0.014, Color("#6b4428") if k % 3 else Color("#8d9294"))
		b.cylinder("metal", 0.07, 0.07, 0.02, Color("#7b8082"), Vector3(x, 1.72 - 0.06 * (k % 4), -5.41), Basis(Vector3.RIGHT, PI / 2), 12)
	b.cube("metal", -3.5, -3.1, -5.15, -4.9, 0.94, 1.12, Color("#3f5a4a"))
	_solid(-4.6, -1.5, -5.45, -4.7, 0.0, 0.94)
	b.cube("gloss", -1.2, -0.3, -5.42, -4.85, 0.1, 1.25, Color("#8f2a24"))
	for k in 5:
		b.cube("gloss", -1.16, -0.34, -4.86, -4.83, 0.16 + k * 0.215, 0.34 + k * 0.215, Color("#a8332b"))
		b.cube("metal", -1.0, -0.5, -4.84, -4.8, 0.28 + k * 0.215, 0.31 + k * 0.215, Color("#b9bcbd"))
	_solid(-1.25, -0.25, -5.45, -4.8, 0.0, 1.27)
	# tyres
	for q in [[0.55, -4.9, 4], [1.35, -4.95, 3], [5.0, 4.8, 3]]:
		for k in q[2]:
			b.cylinder("matte", 0.34, 0.34, 0.2, Color("#1c1c1d"), Vector3(q[0] + (k % 2) * 0.03, 0.11 + k * 0.215, q[1]), Basis.IDENTITY, 24)
			b.cylinder("matte", 0.18, 0.18, 0.202, Color("#090909"), Vector3(q[0] + (k % 2) * 0.03, 0.112 + k * 0.215, q[1]), Basis.IDENTITY, 20)
		_solid(q[0] - 0.36, q[0] + 0.38, q[1] - 0.36, q[1] + 0.36, 0.0, 0.215 * q[2])
	# the chest freezer, humming
	b.cube("gloss", 2.3, 4.2, -5.42, -4.66, 0.0, 0.86, Color("#c4c2b8"))
	b.cube("gloss", 2.28, 4.22, -5.43, -4.64, 0.88, 0.96, Color("#d4d2c8"))
	b.cube("metal", 3.1, 3.4, -4.65, -4.61, 0.84, 0.9, Color("#77797a"))
	_solid(2.28, 4.22, -5.45, -4.62, 0.0, 0.96)
	_shelves(-6.95, -6.4, -4.9, -1.6, 2.0, 3)
	_shelves(-6.95, -6.4, 0.2, 2.4, 2.0, 8)
	# bins, plywood sheets and boxes
	for x in [-6.3, -5.4]:
		b.cylinder("metal", 0.3, 0.36, 0.95, Color("#4f5a52"), Vector3(x, 0.48, 4.8), Basis.IDENTITY, 20)
		b.cylinder("metal", 0.39, 0.36, 0.08, Color("#3f4a42"), Vector3(x, 1.0, 4.8), Basis.IDENTITY, 20)
	_solid(-6.7, -5.0, 4.4, 5.4, 0.0, 1.05)
	for k in 4:
		b.box("wood", Vector3(0.03, 1.35, 1.9), Color(["#a07a4a", "#8a6a42", "#967048", "#7a5c3a"][k]), Vector3(1.75 + k * 0.05, 0.68, 2.6 + k * 0.05), Basis(Vector3.BACK, 0.05))
	_solid(1.65, 2.05, 1.6, 3.65, 0.0, 1.33)
	for q in [[2.5, -3.2, 0.8, 0.95, 0.1], [4.7, -1.5, 0.9, 0.7, -0.08], [-5.2, 0.6, 0.8, 0.9, 0.12], [3.2, 4.85, 0.9, 0.75, 0.05]]:
		_carton(q[0], q[1], q[2], q[3], 0.0, q[4])
	_carton(4.65, -1.45, 0.6, 0.5, 0.7, 0.3)
	_bike(Vector3(4.9, 0, 2.9), 80)
	_solid(4.55, 5.25, 2.2, 3.7, 0.3, 0.6)
	# oil on the floor
	for q in [[-1.4, 1.9, 0.5], [0.4, -1.9, 0.35], [-3.9, -1.9, 0.3]]:
		b.egg("glass", Vector3(q[2] * 2, 0.006, q[2] * 1.5), Color("#0c0d10"), Vector3(q[0], 0.003, q[1]))
	_light(Vector3(-3.0, 1.9, -4.5), "#ffb872", 1.0, 5.0)
	b.cylinder("metal", 0.2, 0.05, 0.16, Color("#3f5a4a"), Vector3(-3.0, 2.15, -4.7), Basis.IDENTITY, 20)
	b.ball("glow", 0.05, Color("#ffcf90"), Vector3(-3.0, 2.06, -4.7))
	_hang(Vector3(2.9, H, 1.9), 1.5)


func _car() -> void: # along x, its nose to the right
	var paint := Color("#3d5a5c")
	var z := -0.5
	b.cube("gloss", -3.1, 1.5, z - 0.85, z + 0.85, 0.32, 0.82, paint)
	b.cube("gloss", -2.95, 1.35, z - 0.8, z + 0.8, 0.82, 0.9, paint)
	b.cube("glass", -2.0, -0.05, z - 0.7, z + 0.7, 0.88, 1.32, Color("#0e1316"))
	b.cube("gloss", -1.85, -0.3, z - 0.73, z + 0.73, 1.32, 1.4, paint)
	for s in [-1.0, 1.0]:
		for q in [[-2.05, -1.8], [-1.05, -1.05], [0.0, -0.35]]: # pillars
			b.limb("gloss", Vector3(q[0], 0.88, z + s * 0.72), Vector3(q[1], 1.34, z + s * 0.7), 0.035, paint)
		for x in [-2.25, 0.65]:
			b.cylinder("matte", 0.33, 0.33, 0.2, Color("#17181a"), Vector3(x, 0.33, z + s * 0.78), Basis(Vector3.RIGHT, PI / 2), 28)
			b.cylinder("metal", 0.19, 0.19, 0.22, Color("#8d8f90"), Vector3(x, 0.33, z + s * 0.78), Basis(Vector3.RIGHT, PI / 2), 20)
			b.cylinder("matte", 0.4, 0.4, 0.02, Color("#101112"), Vector3(x, 0.36, z + s * 0.853), Basis(Vector3.RIGHT, PI / 2), 28)
		b.cylinder("glow", 0.11, 0.11, 0.03, Color("#ffe6b0"), Vector3(1.51, 0.64, z + s * 0.58), Basis(Vector3.BACK, PI / 2), 20) # the lights were left on
		b.cube("gloss", -3.13, -3.09, z + s * 0.6 - 0.15, z + s * 0.6 + 0.15, 0.56, 0.7, Color("#6a1a18"))
		b.cube("metal", -1.3, -1.12, z + s * 0.86, z + s * 0.88, 0.68, 0.71, Color("#b9bcbd"))
	for x in [-3.2, 1.5]:
		b.cube("metal", x, x + 0.1, z - 0.86, z + 0.86, 0.34, 0.48, Color("#a9acad"))
	for k in 7:
		b.cube("metal", 1.5, 1.53, z - 0.36 + k * 0.11, z - 0.32 + k * 0.11, 0.54, 0.74, Color("#a9acad"))
	_doll(Vector3(-0.55, 1.42, z), -70, 0.45, 3)
	_solid(-3.2, 1.6, z - 0.87, z + 0.87, 0.0, 0.9)
	_solid(-2.05, 0.0, z - 0.74, z + 0.74, 0.9, 1.4)
	_tv_at(Vector3(1.9, 0.65, z), 7.0)


func _bike(at: Vector3, yaw: float) -> void:
	b.place = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)) * Basis(Vector3.RIGHT, 0.12), at)
	for x in [-0.5, 0.5]:
		var m := TorusMesh.new()
		m.inner_radius = 0.27
		m.outer_radius = 0.31
		b.solid("matte", m, Color("#1a1a1b"), Vector3(x, 0.31, 0), Basis(Vector3.RIGHT, PI / 2))
	for q in [[Vector3(-0.5, 0.31, 0), Vector3(-0.1, 0.32, 0)], [Vector3(-0.5, 0.31, 0), Vector3(-0.2, 0.7, 0)], [Vector3(-0.1, 0.32, 0), Vector3(-0.22, 0.8, 0)], [Vector3(-0.1, 0.32, 0), Vector3(0.38, 0.72, 0)], [Vector3(-0.2, 0.7, 0), Vector3(0.36, 0.74, 0)], [Vector3(0.5, 0.31, 0), Vector3(0.34, 0.92, 0)]]:
		b.limb("gloss", q[0], q[1], 0.018, Color("#8f2a24"))
	b.limb("metal", Vector3(0.33, 0.92, -0.22), Vector3(0.33, 0.92, 0.22), 0.014, Color("#8d8f90"))
	b.egg("leather", Vector3(0.24, 0.06, 0.13), Color("#2a211b"), Vector3(-0.23, 0.82, 0))
	b.place = Transform3D.IDENTITY
