extends SceneTree
# For each room: checks nothing is blocked, then works out where Dad should stop so every hiding place can be lit from somewhere.
# Put the printed lists in each room's posts.
func _initialize():
	var R = load("res://scripts/room.gd"); var only := OS.get_cmdline_user_args()
	for kind in (only if not only.is_empty() else Array(R.KINDS)):
		var room = R.make(kind); root.add_child(room); await physics_frame; await physics_frame
		var start = room.adult_nav.get_closest_point(R.STAIR_FOOT); var all := []; var bad := []
		for i in room.nav.get_point_ids():
			if not room.nav.get_id_path(room.nav.get_closest_point(R.STAIR_FOOT), i).is_empty(): all.append(i)
			else: bad.append(room.nav.get_point_position(i).snappedf(.1))
		for p in room.beds: if room.stuck(p): bad.append("bed %s" % p)
		for p in room.haunts: if room.stuck(p): bad.append("haunt %s" % p)
		for n in room.nooks: if not all.any(func(i): return n.has_point(room.nav.get_point_position(i))): bad.append("nook %s" % n)
		var views := {}; var k := 0
		for i in room.adult_nav.get_point_ids():
			k += 1
			if k % 2 == 0 and not room.adult_nav.get_id_path(start, i).is_empty() and not room.stuck(room.adult_nav.get_point_position(i), .3): views[i] = room.view_from(room.adult_nav.get_point_position(i))
		var left := {}; for i in all: left[i] = 2 # seen from two places if possible
		var got := []
		while got.size() < 20:
			var best = -1; var most = 0.0
			for v in views:
				var at = room.adult_nav.get_point_position(v)
				if got.any(func(g): return g.distance_to(at) < 1.3): continue
				var n := 0.0
				for i in views[v]: n += [0, .35, 1.0][left.get(i, 0)]
				if n > most: most = n; best = v
			if best < 0 or most < 1.0 and got.size() >= 14: break
			got.append(room.adult_nav.get_point_position(best).snappedf(.1))
			for i in views[best]: if left.has(i): left[i] = maxi(0, left[i] - 1)
		while got.size() < 16: # a few more, spread out, so he walks the whole room
			var far := 0.0; var next := Vector2.ZERO
			for v in views:
				var at = room.adult_nav.get_point_position(v); var near := 1e9
				for g in got: near = minf(near, g.distance_to(at))
				if near > far: far = near; next = at
			if far < 1.3: break
			got.append(next)
		print(kind, " walkable ", all.size(), " of ", room.nav.get_point_count(), " never lit ", all.filter(func(i): return left[i] == 2).map(func(i): return room.nav.get_point_position(i).snappedf(.1)), " problems ", bad)
		print("	posts = [", ", ".join(got.map(func(g): return "Vector2(%.1f, %.1f)" % [g.x, g.y])), "]"); room.queue_free(); await process_frame
	quit()
