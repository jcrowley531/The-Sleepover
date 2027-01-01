extends Room
## The basement: brick walls, a glowing furnace, rows of shelves and things under dust sheets.


func _init() -> void:
	kind = "basement"
	title = make_title(kind)
	wall = Color("#8a6a5c")
	wall_mat = "brick"
	low_mat = ""
	floor_mat = "concrete"
	floor_color = Color("#8b8880")
	top_mat = "boards"
	top = Color("#6b5340")
	windows = [[-1.2, 0.45, 2.25, 2.75], [3.4, 0.45, 2.25, 2.75]]
	flicker = [Color("#ff7a2a"), Color("#ff4a18")]
	menu_from = Vector3(-0.3, 1.5, 5.0)
	menu_at = Vector3(-1.6, 1.4, -2.0)
	haunts = [Vector2(0.5, -3.2), Vector2(-1.0, -0.6), Vector2(4.6, -2.0), Vector2(-3.4, 0.2)]
	beds = [Vector2(0.6, -2.6), Vector2(1.9, -2.6), Vector2(3.2, -2.4), Vector2(-1.0, 0.9), Vector2(-3.2, 2.8), Vector2(-4.4, 2.8), Vector2(0.0, 2.4), Vector2(4.5, 3.0)]
	nooks = [Rect2(5.5, -4.5, 1.5, 1.25)]
	posts = [Vector2(-0.6, 0.1), Vector2(-2.2, -0.7), Vector2(3.8, 0.9), Vector2(-4.2, -0.7), Vector2(3.8, 4.5), Vector2(3.4, -2.3), Vector2(-3.0, 4.5), Vector2(-6.6, -3.1), Vector2(-0.2, -2.3), Vector2(-6.6, 4.1), Vector2(0.6, 3.3), Vector2(-3.4, -3.9), Vector2(5.0, -5.1), Vector2(6.6, 2.9), Vector2(-4.6, 2.1), Vector2(1.0, -4.7)]


func _furnish() -> void:
	# the boiler room, behind a brick wall
	_partition(-2.3, -2.05, -Z, -1.5)
	_partition(-X, -5.3, 0.3, 0.55)
	b.cylinder("metal", 0.72, 0.72, 1.7, Color("#4a423c"), Vector3(-5.7, 1.0, -4.3), Basis.IDENTITY, 28)
	b.cylinder("metal", 0.78, 0.78, 0.16, Color("#3a332e"), Vector3(-5.7, 0.08, -4.3), Basis.IDENTITY, 28)
	b.cylinder("metal", 0.72, 0.3, 0.3, Color("#4a423c"), Vector3(-5.7, 2.0, -4.3), Basis.IDENTITY, 28)
	b.cube("glow", -5.02, -4.98, -4.55, -4.05, 0.5, 0.85, Color("#ff6a1a"))
	for k in 5: # the grate looks like teeth
		b.cube("metal", -4.99, -4.95, -4.54 + k * 0.115, -4.5 + k * 0.115, 0.46, 0.9, Color("#26211d"))
	for a in [[Vector3(-5.7, 2.1, -4.3), Vector3(-5.7, 2.75, -4.3)], [Vector3(-5.7, 2.7, -4.3), Vector3(-1.0, 2.7, -4.3)], [Vector3(-5.7, 2.6, -4.3), Vector3(-5.7, 2.6, 4.9)], [Vector3(-5.7, 2.4, -4.3), Vector3(-6.7, 2.1, -1.0)]]:
		b.limb("metal", a[0], a[1], 0.13, Color("#6b665e"))
	_solid(-6.5, -4.95, -5.1, -3.5, 0.0, 2.2)
	_tv_at(Vector3(-4.5, 0.8, -4.1), 7.5)
	# washing machines
	for x in [-1.75, -0.95]:
		b.cube("gloss", x, x + 0.74, -5.42, -4.72, 0.0, 0.94, Color("#c9c6bc"))
		b.cylinder("metal", 0.25, 0.25, 0.04, Color("#77797a"), Vector3(x + 0.37, 0.48, -4.71), Basis(Vector3.RIGHT, PI / 2), 24)
		b.cylinder("glass", 0.19, 0.19, 0.05, Color("#12161a"), Vector3(x + 0.37, 0.48, -4.7), Basis(Vector3.RIGHT, PI / 2), 24)
	_solid(-1.8, -0.15, -5.45, -4.7, 0.0, 0.95)
	_sculpt("laundry", Vector3(-1.3, 0.96, -5.05), 30, Vector3.ONE * 0.8)
	# workbench with a pegboard of tools
	b.cube("wood", 1.5, 4.3, -5.42, -4.75, 0.86, 0.94, Color("#7a5838"))
	b.cube("wood", 1.55, 4.25, -5.4, -4.82, 0.1, 0.86, Color("#5f4630"))
	b.cube("matte", 1.5, 4.3, -5.47, -5.44, 1.2, 2.2, Color("#8f8470"))
	for k in 9:
		var x := 1.75 + k * 0.29
		b.limb("wood" if k % 2 else "metal", Vector3(x, 1.98, -5.41), Vector3(x, 1.98 - 0.2 - 0.05 * (k % 4), -5.41), 0.014, Color("#6b4428") if k % 2 else Color("#8d9294"))
		b.cube("metal", x - 0.05, x + 0.05, -5.43, -5.39, 1.5 - 0.03 * (k % 3), 1.62, Color("#7b8082"))
	_solid(1.5, 4.3, -5.45, -4.72, 0.0, 0.94)
	# rows of shelves
	_shelves(0.9, 3.3, 0.35, 0.9, 1.9, 2)
	_shelves(1.5, 3.9, 3.5, 4.05, 1.9, 5)
	_shelves(-6.95, -6.4, 1.2, 3.6, 1.9, 9)
	# posts holding up the house
	for q in [Vector2(-0.2, -1.6), Vector2(4.4, -0.9), Vector2(-3.4, 1.2)]:
		b.cube("wood", q.x - 0.14, q.x + 0.14, q.y - 0.14, q.y + 0.14, 0.0, H, Color("#5f4630"))
		_solid(q.x - 0.14, q.x + 0.14, q.y - 0.14, q.y + 0.14, 0.0, H)
	# things under dust sheets
	_sheeted(-3.05, -4.85, Vector3(1.3, 1.25, 1.1), 90)
	_sheeted(-1.5, 3.5, Vector3(1.7, 1.45, 1.2), 90)
	_sheeted(2.2, -1.1, Vector3(1.2, 1.0, 1.1), 0)
	# water heater, boxes and an old rocking chair nobody sits in
	b.cylinder("gloss", 0.34, 0.34, 1.6, Color("#a8a498"), Vector3(-6.45, 0.85, -0.6), Basis.IDENTITY, 24)
	b.limb("metal", Vector3(-6.45, 1.6, -0.6), Vector3(-6.45, 2.95, -0.6), 0.04, Color("#9a6a40"))
	_solid(-6.8, -6.1, -0.95, -0.25, 0.0, 1.65)
	for q in [[5.9, 4.6, 0.9, 0.7, 0.05], [5.0, 4.85, 0.75, 0.6, -0.1], [-5.3, 4.8, 0.9, 0.75, 0.1], [-4.5, 4.9, 0.7, 0.55, -0.12], [4.6, 1.3, 0.7, 0.9, 0.1]]:
		_carton(q[0], q[1], q[2], q[3], 0.0, q[4])
	_carton(5.85, 4.65, 0.6, 0.45, 0.7, 0.4)
	_carton(-5.25, 4.85, 0.6, 0.4, 0.75, -0.3)
	_doll(Vector3(-4.5, 0.55, 4.9), 20, 0.5, 1)
	_sculpt("armchair", Vector3(-3.3, 0, -0.6), 200)
	_solid(-3.85, -2.75, -1.15, -0.05, 0.0, 0.95)
	_light(Vector3(-4.4, 1.5, 3.6), "#ffb066", 0.6, 4.5)
	b.cylinder("glow", 0.1, 0.07, 0.14, Color("#d9a05a"), Vector3(-5.25, 1.24, 4.85))
	_hang(Vector3(0.9, H, -1.0), 1.5)
