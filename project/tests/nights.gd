extends SceneTree
# Checks the room, then plays many whole nights. MODE: bots (everyone computer), afk (you never throw), hider (you play well-ish)
func _initialize():
	var R = load("res://scripts/room.gd"); var S = load("res://scripts/sim.gd")
	var room = R.make(OS.get_environment("ROOM")); root.add_child(room); await physics_frame; await physics_frame
	var start = room.nav.get_closest_point(room.beds[0]); var bad := []
	for p in room.posts:
		if room.stuck(p): bad.append("post %s" % p)
		if room.route(R.STAIR_FOOT, p, true).is_empty(): bad.append("dad route %s" % p)
	for n in room.nooks:
		if not Array(room.nav.get_point_ids()).any(func(i): return n.has_point(room.nav.get_point_position(i)) and not room.nav.get_id_path(start, i).is_empty()): bad.append("nook %s" % n)
	for p in room.beds: if room.stuck(p): bad.append("bed %s" % p)
	var lone = Array(room.nav.get_point_ids()).filter(func(i): return room.nav.get_id_path(start, i).is_empty()).size()
	print("posts ", room.posts.size(), " problems ", bad, " points ", room.nav.get_point_count(), " unreachable ", lone)
	for n in [1, 4, 8]:
		var won := 0; var visits := []; var busted := 0; var coward := 0; var hits := []; var worst := 0.0; var first := []; var stuckf := 0; var seen := 0; var bytes := 0; var N := 14; var alive := 0
		for g in N:
			var s = S.new(room, n); var v := 0
			while s.phase < S.WON and s.clock < 400:
				var t = Time.get_ticks_usec(); s.step(1 / 30.0, {}); worst = maxf(worst, (Time.get_ticks_usec() - t) / 1000.0)
				if s.phase == S.HUNT and v == 0: v = 1; first.append(int(s.clock))
				for k in s.kids: if k.state == 0 and room.stuck(k.pos, .2): stuckf += 1
				if s.phase == S.HUNT and room._in_nook(s.dad.pos): seen += 1
				if s.active().is_empty(): break
				bytes = maxi(bytes, s.pack().size())
			if not s.active().is_empty(): won += 1
			visits.append(s.visit); alive += s.active().size()
			for k in s.kids: hits.append(k.hits); busted += 1 if k.state == 1 else 0; coward += 1 if k.state == 2 else 0
		print(n, " kids: someone survived ", won, "/", N, " kids left per night ", snappedf(float(alive) / N, .1), " busted ", busted, " cowards ", coward, " of ", n * N, " | visits ", visits, " first at ", first.min(), "-", first.max(), "s | hits/kid ", hits.reduce(func(a, b): return a + b) / hits.size(), " | wall frames ", stuckf, " dad in nook ", seen, " worst ms ", snappedf(worst, .1), " bytes ", bytes)
	# a kid who never throws
	var s = S.new(room, 4)
	while s.kids[0].state == 0 and s.phase < S.WON: s.step(1 / 30.0, {0: PackedFloat32Array([0, 0, 0, 0, 0, 0])})
	print("never throwing: state ", s.kids[0].state, " (2 = coward) at ", s.time_text(s.kids[0].end_clock), " phase ", s.phase, " note ", s.note)
	quit()
