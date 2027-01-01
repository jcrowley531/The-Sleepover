extends Room
## The playroom: bunk beds, a ball pit, a doll's house, and dolls that watch you.


func _init() -> void:
	kind = "playroom"
	title = make_title(kind)
	wall = Color("#9a8296")
	wall_mat = "wallpaper"
	low = Color("#c9b9b4")
	floor_mat = "carpet"
	floor_color = Color("#6f6a7c")
	windows = [[-2.6, 0.8, 0.8, 2.3], [1.4, 0.8, 0.8, 2.3]]
	flicker = [Color("#c08aff"), Color("#ff9ac8")]
	menu_from = Vector3(0.2, 1.5, 4.9)
	menu_at = Vector3(-1.2, 1.3, -2.0)
	haunts = [Vector2(0.6, -2.9), Vector2(-1.4, -1.4), Vector2(3.4, -1.0), Vector2(-3.0, -2.0)]
	beds = [Vector2(-0.4, -3.2), Vector2(0.9, -3.2), Vector2(-4.3, -1.6), Vector2(-1.6, 2.6), Vector2(-3.0, 2.2), Vector2(4.5, 2.2), Vector2(0.0, -1.0), Vector2(4.5, -3.9)]
	nooks = [Rect2(3.0, -2.7, 2.1, 2.1), Rect2(5.5, -4.5, 1.5, 1.25)]
	posts = [Vector2(1.8, -1.9), Vector2(-3.0, 0.5), Vector2(1.4, 2.5), Vector2(-1.0, -1.1), Vector2(-1.8, 4.5), Vector2(5.4, 1.3), Vector2(-1.4, -3.5), Vector2(-6.6, -2.7), Vector2(5.0, -5.1), Vector2(-6.6, 2.9), Vector2(5.0, 4.5), Vector2(1.4, -4.7), Vector2(-3.8, -2.3), Vector2(3.0, 0.5), Vector2(-5.8, -0.3), Vector2(-4.2, 3.7)]


func _bear(at: Vector3, yaw: float) -> void: # bigger than you are
	b.place = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var fur := Color("#6a4a32")
	b.egg("cloth", Vector3(0.95, 1.0, 0.85), fur, Vector3(0, 0.5, 0))
	b.egg("cloth", Vector3(0.6, 0.65, 0.3), fur.lightened(0.25), Vector3(0, 0.5, -0.32))
	b.egg("cloth", Vector3(0.72, 0.66, 0.64), fur, Vector3(0, 1.22, -0.02))
	b.egg("cloth", Vector3(0.32, 0.26, 0.24), fur.lightened(0.25), Vector3(0, 1.12, -0.32))
	b.egg("gloss", Vector3(0.1, 0.07, 0.06), Color("#0c0a09"), Vector3(0, 1.18, -0.44))
	for s in [-1.0, 1.0]:
		b.egg("cloth", Vector3(0.25, 0.25, 0.14), fur, Vector3(s * 0.28, 1.5, 0))
		b.egg("cloth", Vector3(0.28, 0.62, 0.3), fur, Vector3(s * 0.5, 0.68, -0.12), Basis(Vector3.BACK, s * 0.5))
		b.egg("cloth", Vector3(0.34, 0.34, 0.75), fur, Vector3(s * 0.32, 0.18, -0.45), Basis(Vector3.UP, -s * 0.3))
	b.ball("gloss", 0.045, Color("#0c0a09"), Vector3(-0.15, 1.28, -0.29)) # one eye is gone
	b.limb("matte", Vector3(0.11, 1.25, -0.315), Vector3(0.19, 1.31, -0.29), 0.008, Color("#1a1412"))
	b.limb("matte", Vector3(0.11, 1.31, -0.315), Vector3(0.19, 1.25, -0.29), 0.008, Color("#1a1412"))
	b.place = Transform3D.IDENTITY


func _furnish() -> void:
	b.cylinder("carpet", 1.7, 1.7, 0.02, Color("#8a4a4e"), Vector3(0.2, 0.01, -2.0), Basis.IDENTITY, 40)
	b.cylinder("carpet", 1.35, 1.35, 0.024, Color("#b0a48c"), Vector3(0.2, 0.012, -2.0), Basis.IDENTITY, 40)
	# bunk beds
	var frame := Color("#7a6a58")
	for x in [-6.9, -5.75]:
		for z in [-5.35, -3.2]:
			b.cube("wood", x - 0.05, x + 0.05, z - 0.05, z + 0.05, 0.0, 2.0, frame)
	for y in [0.3, 1.4]:
		b.cube("wood", -6.9, -5.75, -5.35, -3.2, y - 0.08, y, frame)
		b.egg("cloth", Vector3(1.1, 0.26, 2.15), Color("#8f8a96"), Vector3(-6.33, y + 0.08, -4.28))
		_sculpt("pillow", Vector3(-6.33, y + 0.16, -5.0), 5)
	b.cube("wood", -5.79, -5.72, -5.3, -3.9, 1.6, 1.7, frame)
	for k in 5:
		b.limb("wood", Vector3(-5.66, 0.3 + k * 0.3, -3.7), Vector3(-5.66, 0.3 + k * 0.3, -3.3), 0.02, frame)
	_sculpt("sleepbag", Vector3(-6.33, 1.5, -4.3), 4, Vector3(0.9, 1, 1), Color("#5f6a8a"))
	_solid(-6.98, -5.68, -5.45, -3.12, 0.0, 0.5)
	_screen(Vector3(1.2, 0.3, 2.2), Transform3D(Basis.IDENTITY, Vector3(-6.33, 1.45, -4.28)))
	# a little bed, neatly made
	b.cube("wood", -4.2, -3.1, -5.42, -3.4, 0.12, 0.34, Color("#8f8478"))
	b.cube("wood", -4.2, -3.1, -5.46, -5.38, 0.0, 1.0, Color("#8f8478"))
	b.egg("cloth", Vector3(1.1, 0.34, 2.0), Color("#8a5f66"), Vector3(-3.65, 0.4, -4.4))
	_sculpt("pillow", Vector3(-3.65, 0.5, -5.05), 0)
	_doll(Vector3(-3.65, 0.62, -4.75), 180, 0.55, 3)
	_solid(-4.25, -3.05, -5.45, -3.35, 0.0, 0.66)
	# wardrobe, not quite shut
	b.cube("wood", -2.4, -1.1, -5.45, -4.85, 0.0, 2.15, Color("#5f4636"))
	b.cube("matte", -1.79, -1.73, -4.87, -4.84, 0.1, 2.05, Color("#020202"))
	for s in [[-2.37, -1.79], [-1.72, -1.13]]:
		b.cube("wood", s[0], s[1], -4.86, -4.82, 0.08, 2.08, Color("#6f5442"))
	_solid(-2.45, -1.05, -5.45, -4.8, 0.0, 2.15)
	# a shelf of dolls, all facing the room
	b.cube("wood", 0.0, 2.6, -5.45, -5.05, 0.0, 0.8, Color("#8a7a68"))
	b.cube("wood", 0.0, 2.6, -5.45, -5.15, 1.42, 1.47, Color("#8a7a68"))
	for k in 5:
		_doll(Vector3(0.28 + k * 0.52, 0.83, -5.2), 180 + (k * 37) % 21 - 10, 0.48, k % 4)
	for k in 4:
		_doll(Vector3(0.5 + k * 0.54, 1.5, -5.25), 180 + (k * 53) % 25 - 12, 0.42, (k + 2) % 4)
	_solid(-0.02, 2.62, -5.45, -5.0, 0.0, 0.85)
	_light(Vector3(1.3, 2.4, -3.6), "#ffcf9a", 0.5, 3.4)
	# the doll's house
	b.cube("wood", 3.0, 3.9, -5.4, -4.85, 0.0, 1.0, Color("#9a8a90"))
	b.gable("wood", 0.52, 0.45, Color("#6a3a3c"), Vector3(3.45, 1.0, -4.9), 0.0)
	b.gable("wood", 0.52, 0.45, Color("#6a3a3c"), Vector3(3.45, 1.0, -5.3), 0.0)
	for s in [-1.0, 1.0]:
		b.box("wood", Vector3(0.68, 0.04, 0.62), Color("#5a2f32"), Vector3(3.45 + s * 0.25, 1.24, -5.12), Basis(Vector3.BACK, -s * 0.71))
	for q in [[3.15, 0.2], [3.55, 0.2], [3.15, 0.62], [3.55, 0.62]]:
		b.cube("glow", q[0], q[0] + 0.22, -4.86, -4.84, q[1], q[1] + 0.24, Color("#d98a3a"))
	_solid(2.95, 3.95, -5.45, -4.82, 0.0, 1.1)
	_light(Vector3(3.45, 0.6, -4.4), "#ff9a4a", 0.7, 3.5)
	# the blanket fort
	_fort(Vector2(4.05, -1.65), 90.0)
	# a wall of toy blocks
	for x in 5:
		for y in 2 if x % 4 == 0 else 3:
			b.cube("wood", -2.6 + x * 0.42, -2.2 + x * 0.42, 0.2, 0.6, y * 0.4, 0.39 + y * 0.4, Color(BAG_COLOR[(x * 3 + y) % 8]))
	_solid(-2.62, -0.48, 0.18, 0.62, 0.0, 1.0)
	# low bookcase across the room
	b.cube("wood", 1.5, 1.95, -0.6, 2.0, 0.0, 1.05, Color("#8a7a68"))
	for k in 18:
		b.cube("matte", 1.44, 1.52, -0.5 + k * 0.135, -0.4 + k * 0.135, 0.15 if k % 2 else 0.6, 0.45 if k % 2 else 0.92, Color(BAG_COLOR[(k * 5) % 8]).darkened(0.2))
	_solid(1.45, 1.97, -0.62, 2.02, 0.0, 1.06)
	b.ball("glow", 0.11, Color("#b080e0"), Vector3(1.72, 1.16, 1.6)) # a night light that won't stay one colour
	_tv_at(Vector3(1.72, 1.4, 1.6), 7.0)
	# ball pit
	b.cylinder("matte", 1.05, 1.1, 0.5, Color("#5f6a8a"), Vector3(0.9, 0.25, 4.1), Basis.IDENTITY, 32)
	for k in 90:
		var a := k * 2.4
		var d := 0.95 * sqrt((k + 0.5) / 90.0)
		b.ball("gloss", 0.085, Color(BAG_COLOR[(k * 3) % 8]), Vector3(0.9 + cos(a) * d, 0.5 + 0.05 * sin(k * 1.7), 4.1 + sin(a) * d))
	_solid(-0.1, 1.9, 3.1, 5.1, 0.0, 0.6)
	# the bear in the corner
	_bear(Vector3(-6.2, 0, 4.7), 220)
	_solid(-6.85, -5.5, 4.0, 5.4, 0.0, 1.45)
	# toy chest, rocking horse, easel and curtains
	b.cube("wood", -6.95, -6.2, -0.3, 1.0, 0.0, 0.62, Color("#5f7a8a"))
	_solid(-X, -6.15, -0.33, 1.03, 0.0, 0.64)
	_doll(Vector3(-6.6, 0.66, 0.3), -90, 0.5, 0)
	_horse(Vector3(-4.7, 0, 0.6), 30)
	_solid(-5.15, -4.25, 0.2, 1.0, 0.0, 0.85)
	for z in [3.4, 4.3]:
		b.limb("wood", Vector3(4.2, 0.0, z), Vector3(4.45, 1.3, 3.85), 0.022, frame)
	b.box("matte", Vector3(0.04, 0.85, 0.9), Color("#b9b4a4"), Vector3(4.3, 0.82, 3.85), Basis(Vector3.BACK, -0.15))
	for q in [[0.95, 3.7], [0.8, 3.95], [0.95, 4.1]]: # a child's drawing of someone tall
		b.ball("matte", 0.03, Color("#3a1414"), Vector3(4.26, q[0], q[1] - 0.05))
	b.limb("matte", Vector3(4.25, 0.55, 3.85), Vector3(4.28, 1.02, 3.85), 0.014, Color("#1a1212"))
	b.ball("matte", 0.06, Color("#1a1212"), Vector3(4.28, 1.08, 3.85))
	_solid(4.1, 4.5, 3.4, 4.3, 0.0, 1.2)
	for c in windows:
		b.limb("metal", Vector3(c[0] - 1.4, 2.55, 5.3), Vector3(c[0] + 1.4, 2.55, 5.3), 0.02, Color("#8a7a5a"))
		for s in [-1.0, 1.0]:
			_sculpt("drape", Vector3(c[0] + s * 1.1, 0.0, 5.27), 0, Vector3(0.9, 1.01, 1), Color("#8a8a98"))
	for q in [[2.9, 4.8, 1.0, "#5f7a5a"], [-4.3, 4.6, 1.05, "#7a5a7a"], [6.1, 4.6, 1.1, "#8a6a3a"]]:
		_sculpt("beanbag", Vector3(q[0], 0, q[1]), q[0] * 90, Vector3(1, 0.95, 1) * q[2], Color(q[3]))
		_solid(q[0] - 0.48, q[0] + 0.48, q[1] - 0.48, q[1] + 0.48, 0.0, 0.66)
	for k in 14:
		b.box("gloss", Vector3(0.07, 0.05, 0.07), Color(BAG_COLOR[k % 8]), Vector3(-1.2 + fposmod(k * 0.43, 1.4), 0.03, 1.1 + fposmod(k * 0.71, 0.8)), Basis(Vector3.UP, k))
	_light(Vector3(-4.9, 1.7, -4.9), "#ffb066", 1.0, 5.0)
	b.cylinder("glow", 0.16, 0.1, 0.18, Color("#d9a05a"), Vector3(-4.9, 1.0, -5.1))
	b.cylinder("wood", 0.22, 0.22, 0.9, frame, Vector3(-4.9, 0.45, -5.1))
	_solid(-5.15, -4.65, -5.4, -4.85, 0.0, 0.92)
	_light(Vector3(-3.0, 1.6, 4.4), "#ffa65a", 0.7, 4.5)
	_hang(Vector3(-0.8, H, 1.6))


func _horse(at: Vector3, yaw: float) -> void:
	b.place = Transform3D(Basis(Vector3.UP, deg_to_rad(yaw)), at)
	var c := Color("#b0a590")
	b.egg("wood", Vector3(0.3, 0.32, 0.75), c, Vector3(0, 0.55, 0))
	b.limb("wood", Vector3(0, 0.62, -0.28), Vector3(0, 0.95, -0.42), 0.09, c)
	b.egg("wood", Vector3(0.17, 0.2, 0.4), c, Vector3(0, 1.0, -0.52), Basis(Vector3.RIGHT, -0.5))
	for s in [-1.0, 1.0]:
		b.ball("gloss", 0.022, Color("#0c0a09"), Vector3(s * 0.08, 1.06, -0.54))
		for z in [-0.25, 0.25]:
			b.limb("wood", Vector3(s * 0.1, 0.5, z), Vector3(s * 0.17, 0.12, z * 1.5), 0.035, c)
		for k in 6:
			var q := [-0.6 + k * 0.2, -0.6 + (k + 1) * 0.2]
			b.limb("wood", Vector3(s * 0.18, 0.05 + q[0] * q[0] * 0.25, q[0]), Vector3(s * 0.18, 0.05 + q[1] * q[1] * 0.25, q[1]), 0.022, Color("#6a3a3c"))
	for k in 6:
		b.egg("hair", Vector3(0.05, 0.16, 0.1), Color("#3a2c22"), Vector3(0, 1.08 - k * 0.07, -0.36 + k * 0.035))
	b.place = Transform3D.IDENTITY
