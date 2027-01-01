extends SceneTree
# Plays game after game: every room should come up once before any repeats, and each one should work.
func _initialize():
	var main = load("res://scenes/main.tscn").instantiate(); root.add_child(main)
	while main.menu.screen != "main": await process_frame
	var N = root.get_node("Net"); var seen := []
	for n in 12:
		var t = Time.get_ticks_msec(); N.play_solo()
		while not main.night: await process_frame
		seen.append(main.room.kind); var s = main.night.sim
		if n < 5: print(main.room.kind, " ready in ", Time.get_ticks_msec() - t, " ms, rooms in tree ", main.get_children().filter(func(c): return c is Node3D and "posts" in c).size())
		for i in 200: await process_frame
		if n == 3: N.leave("")
	print("order ", seen); quit()
