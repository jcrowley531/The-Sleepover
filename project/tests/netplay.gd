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
		N.me = {name = "Hostess"}; say("host '%s'" % N.host_direct()); await secs(4); say("players %s" % [N.players.values().map(func(p): return p.name)]); N.start_match(); await process_frame
		var s = main.night.sim; say("names %s" % [N.names]); await secs(4); say("Bobby moved to %s, hits %d, toys %d" % [s.kids[1].pos.snappedf(.1), s.kids[1].hits, s.kids[1].toys])
		s.kids[0].nerve = 1; s.noise = 99; await secs(1); say("phase %d, Bobby spot %d" % [s.phase, s.kids[1].spot]); await secs(5); say("Bobby spot %d (hiding)" % s.kids[1].spot)
		s.timer = 0.05; await secs(.6); s.dad.plan = [s.kids[1].spot]; s.kids[0].pos = Vector2(-5.5, 2.4)
		while s.phase == 2: s.kids[0].nerve = 1; await process_frame
		say("after the visit: strikes %s, late seated %s" % [s.kids.map(func(k): return k.strikes), N.names]); await secs(1); say("names now %s" % [N.names]); await secs(3)
		s.kids[1].state = 0; s.clock = 389; await secs(3); say("connected still %d" % N.players.size()); main.menu.open("lobby"); N.start_match(); await secs(1); say("second night running %s" % N.running); await secs(1); N.leave("")
	else:
		await secs(1.5 if role == "bobby" else 9.0); N.me = {name = "Bobby" if role == "bobby" else "Larry"}; N.join_direct("127.0.0.1"); await secs(1.2)
		while not main.night: await process_frame
		var v = main.night; var s = v.sim; await secs(.3)
		if role == "bobby":
			say("slot %d" % N.my_slot()); v.aim = Vector2(0.4, 1.2); tap("throw"); await secs(1); say("I see hits %d toys %d nerve %.2f stuck %d" % [v.me().hits, v.me().toys, v.me().nerve, s.toys.filter(func(t): return t.st == 1).size()])
			Input.action_press("forward"); var w = 0.0
			for i in 60: await process_frame; w = maxf(w, v.my_pos.distance_to(v.me().net_pos))
			Input.action_release("forward"); say("gap %.2f" % w)
			while s.phase == 0: await process_frame
			var best = s.spot_near(v.my_pos, 99.0); v.my_pos = load("res://scripts/room.gd").SPOTS[best].front; say("warned %.1f s, nearest spot %d" % [s.timer, best])
			# walk there
			var t = 0.0
			while v.me().spot < 0 and t < 6:
				var p = v.room.route(v.me().net_pos, load("res://scripts/room.gd").SPOTS[best].front); v.my_pos = v.me().net_pos
				if p.size() > 0: v.aim.x = atan2(-(p[0] - v.my_pos).x, -(p[0] - v.my_pos).y)
				Input.action_press("forward")
				if s.spot_near(v.me().net_pos) >= 0: Input.action_release("forward"); tap("hide"); await secs(.3)
				t += .05; await secs(.05)
			Input.action_release("forward"); say("hid in spot %d, tip '%s'" % [v.me().spot, main.hud.tip])
			while not v.me().frozen and N.running and s.phase != 0: await process_frame
			say("caught: frozen %s strikes %d dad line '%s' headline '%s'" % [v.me().frozen, v.me().strikes, s.LINES[s.dad.line], main.hud.tip])
		else:
			say("late: slot %d tip '%s'" % [N.my_slot(), main.hud.tip])
			while N.my_slot() < 0 and N.running: await process_frame
			say("late now slot %d" % N.my_slot())
		await secs(40)
	await secs(.3); quit()
