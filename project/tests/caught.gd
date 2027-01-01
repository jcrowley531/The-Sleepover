extends SceneTree
# Gets caught on purpose: the scare must play, then the results must open. SCARES=0 tries it switched off.
func _initialize():
	var S = root.get_node("Settings"); S.data.scares = OS.get_environment("SCARES") != "0"
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	while main.menu.screen != "main": await process_frame
	for n in 2:
		root.get_node("Net").play_solo()
		while not main.night: await process_frame
		await create_timer(2.5).timeout
		var s = main.night.sim; s.noise = 99
		while s.phase != 2: s.kids[0].nerve = 1.0; await process_frame
		print("fell dark; drone %.0f dB, breathing %s" % [main._drone.volume_db, main.night._breath.playing])
		s.dad.y = 0; s.dad.st = 2; s.dad.wait = 99
		var t := 0.0
		while not main.scare.playing and t < 5: 
			s.dad.pos = s.kids[0].pos + Vector2(0, 2.0 if s.kids[0].pos.y < 2 else -2.0); s.dad.beam = atan2(-(s.kids[0].pos - s.dad.pos).x, -(s.kids[0].pos - s.dad.pos).y); s.dad.yaw = s.dad.beam; t += .016; await process_frame
		var a := Time.get_ticks_msec(); print("scare %s, menu '%s'" % [main.scare.playing, main.menu.screen])
		while main.menu.screen != "result" and Time.get_ticks_msec() - a < 8000: await process_frame
		print("results after %.1f s: %s" % [(Time.get_ticks_msec() - a) / 1000.0, main.menu._message.replace("\n", " ")]); await create_timer(.3).timeout
	quit()
