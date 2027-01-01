extends SceneTree
var role = OS.get_environment("ROLE"); var N; var main
func say(a): print("[%s] %s" % [role, a])
func secs(t): await create_timer(t).timeout
func tap(a):
	var e = InputEventAction.new(); e.action = a; e.pressed = true; main.night._unhandled_input(e)
func _initialize():
	main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	while main.menu.screen != "main": await process_frame
	N = root.get_node("Net"); N.closed.connect(func(r): say("closed '%s'" % r)); N.match_ended.connect(func(w): say("ended won=%s: %s | %s" % [w, main.menu._message.replace("\n", " "), main.menu.results]))
	if role == "host":
		N.me = {name = "Hostess"}; say("host '%s'" % N.host_direct()); await secs(4); say("players %s" % [N.players.values().map(func(p): return p.name)]); N._rooms = ["living"]; N.start_match()
		while not main.night: await process_frame
		say("ROOM %s" % main.room.kind)
		var s = main.night.sim; say("names %s" % [N.names]); await secs(4); say("Bobby moved to %s, hits %d, toys %d" % [s.kids[1].pos.snappedf(.1), s.kids[1].hits, s.kids[1].toys])
		s.noise = 99; var at = load("res://scripts/room.gd")
		while s.phase != 2: s.kids[0].nerve = 1; s.kids[0].pos = Vector2(-6.3, 4.8); await process_frame
		for k in [2, 3]: s.kids[k].pos = Vector2(-5.2, 4.9)
		s.kids[1].pos = Vector2(2.6, 3.2); s.dad.pos = Vector2(6.28, 1.2); await secs(.4)
		s.dad.pos = Vector2(5.2, 3.7); s.dad.y = 0; s.dad.st = 2; s.dad.wait = 99; var b = atan2(2.6, .5); s.dad.yaw = b; s.dad.beam = b; await secs(1); say("Bobby in the light: state %d, note '%s'" % [s.kids[1].state, s.note])
		s.dad.wait = 0; s.dad.stops = 0; s.dad.st = 4; s.dad.path = PackedVector2Array(); s.dad.pos = Vector2(6.28, -5.5); await secs(3.5); say("phase %d visit %d names %s" % [s.phase, s.visit, N.names]); await secs(1)
		s.clock = 389; await secs(3); say("connected still %d" % N.players.size()); main.menu.open("lobby"); N._rooms = ["garage"]; N.start_match(); await secs(3); say("second night running %s ROOM %s %s" % [N.running, main.room.kind, str(main.room.solids).md5_text().left(6)]); await secs(1); N.leave("")
	else:
		await secs(1.5 if role == "bobby" else 9.0); N.me = {name = "Bobby" if role == "bobby" else "Larry"}; N.join_direct("127.0.0.1"); await secs(1.2); say("SCREEN '%s' players %d running %s" % [main.menu.screen, N.players.size(), N.running])
		while not main.night: await process_frame
		var v = main.night; var s = v.sim; await secs(.3)
		if role == "bobby":
			say("slot %d" % N.my_slot()); v.aim = Vector2(0.4, 1.2); tap("throw"); await secs(1); say("I see hits %d toys %d nerve %.2f stuck %d" % [v.me().hits, v.me().toys, v.me().nerve, s.toys.filter(func(t): return t.st == 1).size()])
			Input.action_press("forward"); var w = 0.0
			for i in 60: await process_frame; w = maxf(w, v.my_pos.distance_to(v.me().net_pos))
			Input.action_release("forward"); say("gap %.2f" % w)
			while s.phase != 2: await process_frame
			await secs(.4); say("lights %.1f, room power %.1f" % [v._lights, v.room.power]); var gap2 = 0.0
			while v.me().state == 0 and N.running: await process_frame; gap2 = maxf(gap2, absf(angle_difference(s.dad.beam, s.dad.net_beam)))
			await secs(.3); say("caught: tip '%s', viewing %s" % [main.hud.tip, s.who(v.viewed().i)])
			while s.phase == 2 and N.running: await process_frame
			await secs(.6); say("lights back %.1f" % v.room.power)
		else:
			say("late: slot %d tip '%s'" % [N.my_slot(), main.hud.tip])
			while N.my_slot() < 0 and N.running: await process_frame
			say("late now slot %d" % N.my_slot())
		for i in 60:
			await secs(.5)
			if main.night and main.room.kind == "garage": say("ROOM %s %s, host's Dad at %s" % [main.room.kind, str(main.room.solids).md5_text().left(6), main.night.sim.kids[0].pos]); break
	await secs(.3); quit()
