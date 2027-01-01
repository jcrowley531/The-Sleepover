extends SceneTree
# What the flashlight does and doesn't catch, and what Dad hears.
var R; var S; var room
func inp(o = {}): return PackedFloat32Array([o.get("x", 0), o.get("z", 0), o.get("yaw", 0), o.get("pitch", 0), 0, o.get("held", 0)])
func scene(dad_at, beam, kid_at, held, other = Vector2(5, 5)):
	var s = S.new(room, 2); s.phase = S.HUNT; s.dad.y = 0; s.dad.st = S.LOOK; s.dad.pos = dad_at; s.dad.yaw = beam; s.dad.beam = beam; s.dad.wait = 99; s.dad.stops = 9
	s.kids[0].pos = kid_at; s.kids[0].held = held; s.kids[0].duck = 1.0 if held == 2 else 0.0; s.kids[1].pos = other; return s
func caught(s, held, sec = .5):
	for i in int(sec * 60): s.step(1 / 60.0, {0: inp({held = held}), 1: inp({held = 2})})
	return s.kids[0].state == 1
func face(a, b): return atan2(-(b - a).x, -(b - a).y)
func _initialize():
	R = load("res://scripts/room.gd"); S = load("res://scripts/sim.gd"); room = R.new(); root.add_child(room); await physics_frame; await physics_frame
	var d = Vector2(-0.6, -2.7); var far = Vector2(5.2, 3.7)
	for c in [["open floor, in the beam", d, Vector2(2.3, -2.9), 0, 0, true], ["open floor, beam pointing away", d, Vector2(2.3, -2.9), 2, 0, false], ["open floor crouched, in the beam", d, Vector2(2.5, -2.2), 0, 2, true],
		["crouched behind the couch", d, Vector2(-.6, 1.7), 0, 2, false], ["standing behind the couch", d, Vector2(-.6, 1.7), 0, 0, true], ["crouched behind the armchair", Vector2(-1, -1.5) * 0 + Vector2(-2.9, -.4), Vector2(-5.5, -1.1), 0, 2, false],
		["crouched behind cushions", Vector2(-1.75, 1.9), Vector2(-1.5, 3.7), 0, 2, false], ["behind the boxes", Vector2(1.8, .6), Vector2(4.95, -2.2), 0, 2, false], ["inside the fort, light on its side", Vector2(-5.4, 1.2), Vector2(-4.6, 3.9), 0, 2, false],
		["in the cupboard, light from the side", Vector2(4.6, -.4), Vector2(6.3, -3.9), 0, 2, false], ["in the cupboard, light at the door", Vector2(4.7, -3.9), Vector2(6.3, -3.9), 0, 2, true], ["far across the room", Vector2(-6.3, -4), Vector2(5, 4), 0, 0, false]]:
		var s = scene(c[1], face(c[1], c[2]) + c[3], c[2], c[4]); var got = caught(s, c[4]); print("ok  " if got == c[5] else "BAD ", c[0], ": caught ", got, " stuck ", room.stuck(c[2]))
	for h in [[1, "running"], [0, "walking"], [2, "crouching"]]:
		var s = scene(Vector2(-2.9, 2.2), 0.0, Vector2(1.5, 2.6), h[0]); s.dad.wait = 0; s.dad.t = 0; var l = s.dad.line
		for i in 12: s.step(1 / 60.0, {0: inp({held = h[0], x = 1}), 1: inp({held = 2})})
		print(h[1], " 4.4 m away: he heard it ", s.dad.line == 11)
	for v in [0, 3, 6, 8]: var q = S.new(room, 4); q.visit = v; print("visit ", v, " speed ", q.dad_speed(), " places ", mini(11, 4 + v), " quiet before he comes ", maxf(1.6, 4.6 - v * .45))
	quit()
