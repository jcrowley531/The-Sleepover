extends SceneTree
# One visit from Dad at a time: standing in the open, hiding, being checked, luring, leaving a spot behind his back.
var R; var S; var room
func inp(o = {}): return PackedFloat32Array([o.get("x", 0), o.get("z", 0), o.get("yaw", 0), o.get("pitch", 0), o.get("t", 0), o.get("h", 0), o.get("held", 0)])
func fresh():
	var s = S.new(room, 2); s.step(.02, {0: inp(), 1: inp()}); return s
func run(s, sec, a, b = {}):
	for i in int(sec * 60): s.step(1 / 60.0, {0: inp(a), 1: inp(b)})
func _initialize():
	R = load("res://scripts/room.gd"); S = load("res://scripts/sim.gd"); room = R.new(); root.add_child(room); await physics_frame; await physics_frame
	var s = fresh() # throw straight up
	run(s, 1.5, {pitch = 1.3, t = 1}); print("throw: hits ", s.kids[0].hits, " noise ", s.noise, " toys left ", s.kids[0].toys, " state ", s.toys.map(func(t): return t.st))
	run(s, 16, {pitch = 1.3, t = 1}); print("after it falls: ", s.toys.map(func(t): return t.st), " toys ", s.kids[0].toys)
	s = fresh(); s.kids[0].pos = Vector2(4.6, 3); s.noise = 99; var t0 = 0.0
	while s.phase != S.HUNT: run(s, .1, {}); t0 += .1
	print("warning lasted ", snappedf(t0, .1), " s"); var lines = {}
	while s.phase == S.HUNT: run(s, .1, {}); lines[s.dad.line] = 1; t0 += .1
	print("two kids standing in the open: strikes ", s.kids.map(func(k): return k.strikes), " states ", s.kids.map(func(k): return k.state), " said ", lines.keys(), " whole visit ", snappedf(t0, .1), " s")
	# hide in a spot he checks, and one he doesn't
	s = fresh(); s.kids[0].pos = R.SPOTS[3].front; s.kids[1].pos = R.SPOTS[8].front; run(s, .1, {h = 1}, {h = 1}); print("hidden in ", s.kids.map(func(k): return k.spot))
	s.noise = 99; run(s, 9, {h = 1}, {h = 1}); s.dad.plan = [3, 0]
	while s.phase == S.HUNT: run(s, .1, {h = 1}, {h = 1})
	print("he checked spot 3 and 0: strikes ", s.kids.map(func(k): return k.strikes), " spots ", s.kids.map(func(k): return k.spot), " visit ", s.visit)
	# slip out before he gets there
	s = fresh(); s.kids[0].pos = R.SPOTS[4].front; s.kids[1].pos = R.SPOTS[8].front; run(s, .1, {h = 1}, {h = 1}); s.noise = 99; run(s, 9, {h = 1}, {h = 1}); s.dad.plan = [9, 4]
	var out = 1
	while s.phase == S.HUNT:
		if s.dad.st == S.CHECK: out = 2
		run(s, .05, {h = out, held = 2, z = 1, yaw = PI} if out == 2 else {h = 1}, {h = 1})
	print("sneaked out crouching while he was at the basket: strikes ", s.kids[0].strikes, " pos ", s.kids[0].pos)
	# lure
	s = fresh(); s.kids[1].pos = R.SPOTS[8].front; s.kids[0].pos = Vector2(-5.5, 2.4); run(s, .1, {}, {h = 1}); s.noise = 99
	while s.dad.st != S.WALK: run(s, .05, {}, {h = 1})
	var toy = s._pocket(); toy.st = 0; toy.p = Vector3(2, 1, 3); toy.v = Vector3(0, 4, 9); run(s, .8, {}, {h = 1}); print("lured: line ", S.LINES[s.dad.line], " going to ", s.dad.path[-1] if s.dad.path.size() else null)
	for v in 9: s.visit = v; print("visit ", v, " speed ", snappedf(s.dad_speed(), .1), " warning ", maxf(3.0, 8.5 - v * .9), " checks ", mini(6, 2 + int(v * .7)))
	quit()
