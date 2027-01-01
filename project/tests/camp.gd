extends SceneTree
# Crouches in one place and never moves: how often does Dad find you? Looks for safe spots that could be exploited.
func _initialize():
	var R = load("res://scripts/room.gd"); var S = load("res://scripts/sim.gd"); var room = R.make(OS.get_environment("ROOM")); root.add_child(room); await physics_frame; await physics_frame
	var start = room.nav.get_closest_point(room.beds[0]); var res := []; var per := [0, 0, 0, 0, 0, 0]; var n := 0; var secs := 0.0; seed(4)
	for i in range(0, room.nav.get_point_count(), 3):
		if room.nav.get_id_path(start, i).is_empty(): continue
		var p = room.nav.get_point_position(i); n += 1; var got := 0; var tries := 3
		for g in tries:
			var s = S.new(room, 1); s.kids[0].pos = p; s.kids[0].duck = 1.0
			for v in 6:
				s.visit = v; s._come_down()
				while s.phase == S.HUNT: s.clock = minf(s.clock, 300); s.step(1 / 30.0, {0: PackedFloat32Array([0, 0, 0, 0, 0, 2])}); secs += 1 / 30.0
				if s.kids[0].state != 0: per[v] += 1; got += 1; break
				s.phase = S.PLAY; s.kids[0].nerve = 1.0; s.clock += 25
		res.append([float(got) / tries, p])
	res.sort_custom(func(a, b): return a[0] < b[0])
	print("spots ", n, " caught by visit ", per.map(func(c): return "%d%%" % (100 * c / n / 3)), " never caught in 6 visits: ", res.filter(func(r): return r[0] == 0).size(), " half or less: ", res.filter(func(r): return r[0] <= .5).size(), " seconds ", int(secs)); print("safest ", res.slice(0, 14)); quit()
