extends Node
## Switches between the menus and the night, and applies the settings.

var room := Room.make(Room.KINDS.pick_random())
var _loading := 0
var menu := Menu.new()
var hud := Hud.new()
var night: NightView
var backdrop := Camera3D.new()
var scare := Scare.new()
var film := ShaderMaterial.new()
var _visitor := Figure.father()     # stands in the dark behind the menu
var _was_flash := 0.0
var _spin := 0.0
var _crickets := AudioStreamPlayer.new() # rain, really
var _drone := AudioStreamPlayer.new()
var _show: Array[Node3D] = []      # aliens on the ceiling behind the menu


func _ready() -> void:
	add_child(room)
	var layer := CanvasLayer.new()
	add_child(layer)
	var picture := ColorRect.new()
	picture.set_anchors_preset(Control.PRESET_FULL_RECT)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	film.shader = load("res://shaders/film.gdshader")
	picture.material = film
	layer.add_child(picture)
	add_child(scare)
	_visitor.torch.queue_free()
	_visitor.torch = null
	_visitor.arms[1].get_child(0).visible = false
	add_child(_visitor)
	hud.visible = false
	layer.add_child(hud)
	layer.add_child(menu)
	add_child(backdrop)
	backdrop.fov = 66
	for i in 9:
		var a := Figure.alien()
		a.position = Vector3(-3.6 + fposmod(i * 2.17, 6.4), Room.H - 0.02, -3.4 + fposmod(i * 1.43, 4.6))
		a.basis = Basis(Vector3.BACK, PI) * Basis(Vector3.UP, i * 1.9)
		a.scale = Vector3.ONE * 1.6
		add_child(a)
		_show.append(a)
	_crickets.stream = Sounds.loop("rain")
	add_child(_crickets)
	_crickets.play()
	_drone.stream = Sounds.loop("drone")
	add_child(_drone)
	_drone.play()
	Net.fill = Settings.data.fill
	if Settings.data.name != "":
		Net.me.name = Net.clean_name(Settings.data.name)
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	Net.match_started.connect(_begin)
	Net.match_ended.connect(_ended)
	Net.closed.connect(_closed)
	menu.resume_pressed.connect(_pause.bind(false))
	menu.leave_match_pressed.connect(func(): Net.leave(""))
	Updater.progress.connect(func(text: String): menu.open("wait", text))
	_place_visitor()
	menu.open("wait", "")
	await get_tree().physics_frame
	await get_tree().physics_frame
	room.prepare()
	await preload("res://scripts/signed_updates.gd").check(Updater)
	menu.open("lobby" if Net.mode != "" else "main")


func _process(dt: float) -> void:
	var hunt := night != null and night.sim.phase == Sim.HUNT
	film.set_shader_parameter("fear", night.fear if night else 0.15)
	_drone.volume_db = move_toward(_drone.volume_db, (-5.0 + night.fear * 6.0) if hunt else -15.0, dt * 9.0)
	_visitor.visible = night == null
	if night:
		return
	_spin += dt * 0.11
	backdrop.position = room.menu_from + Vector3(sin(_spin) * 0.4, 0, 0)
	backdrop.look_at(room.menu_at + Vector3(sin(_spin) * 0.3, sin(_spin * 0.7) * 0.1, 0))
	room.set_power(0.32 + 0.1 * sin(Time.get_ticks_msec() / 900.0) * sin(Time.get_ticks_msec() / 370.0))
	if _was_flash > 0.25 and room.flash <= 0.25: # he has moved each time the lightning fades
		_place_visitor()
	_was_flash = room.flash


var _spot := 0
func _place_visitor() -> void:
	var spot: Vector2 = room.haunts[_spot % room.haunts.size()]
	var at := Vector3(spot.x, 0, spot.y)
	_spot += 1
	var to := room.menu_from - at
	_visitor.pose(at, atan2(-to.x, -to.z), 0.016)
	for k in 2:
		_visitor.arms[k].rotation = Vector3(0.05, 0, -0.06 if k == 0 else 0.06)
	_visitor.head.rotation = Vector3(0.12, 0, 0.28)


func _begin() -> void:
	_clear_night()
	_loading += 1
	var mine := _loading
	if Net.room_kind != room.kind:
		menu.open("wait", "Going down to %s…" % Room.make_title(Net.room_kind))
		await get_tree().process_frame
		await get_tree().process_frame
		if mine != _loading:
			return
		remove_child(room)
		room.queue_free()
		room = Room.make(Net.room_kind)
		add_child(room)
		_apply_settings()
		await get_tree().physics_frame
		await get_tree().physics_frame
		if mine != _loading: # left, or a new night began meanwhile
			return
		room.prepare()
	for a in _show:
		a.visible = false
	night = NightView.new(room, hud)
	add_child(night)
	night.caught.connect(scare.play)
	menu.close()
	hud.clear()
	hud.visible = true
	hud.add_note("Tonight: " + room.title)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _clear_night() -> void:
	if night:
		night.queue_free()
		night = null
	hud.visible = false
	for a in _show:
		a.visible = true
	room.set_power(1.0)
	room.env.ambient_light_color = Color("#6f86a8")
	room.env.ambient_light_energy = 0.09
	room.moon.light_color = Color("#8fb0ff")
	room.moon.light_energy = 0.35
	backdrop.make_current()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _ended(won: bool) -> void:
	_loading += 1
	if not night:
		return
	night._listen() # anything that happened on the last step, such as Dad getting me
	if scare.playing:
		await scare.done
		if not night:
			return
	var k := night.me()
	var title := "You survived the night!"
	if k and k.state == Sim.COWARD:
		title = "You chickened out!"
	elif k and k.state == Sim.BUSTED:
		title = "Caught!"
	elif not k:
		title = "The night is over."
	var rows := night.board()
	var made_it := won and (not k or k.state == Sim.IN)
	var note := "The sun came up and Dad never got everyone." if won else "Every kid at the controls is in bed. Dad wins."
	if won and k and k.state != Sim.IN:
		note = "The others made it to sunrise without you."
	_clear_night()
	menu.results = rows
	menu.open("result", title + "\n" + note)
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/sounds/%s.wav" % ("win" if made_it else "lose"))
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _closed(reason: String) -> void:
	_loading += 1
	_clear_night()
	menu.open("main", reason)


func _pause(on: bool) -> void:
	if not night:
		return
	night.paused = on
	if Net.mode == "solo":
		night.process_mode = PROCESS_MODE_DISABLED if on else PROCESS_MODE_INHERIT
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	if on:
		menu.open("pause")
	else:
		menu.close()


func _input(e: InputEvent) -> void:
	if e.is_action_pressed("menu") and night:
		_pause(not night.paused)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and night and not night.paused:
		_pause(true)


func _apply_settings() -> void:
	var s: Dictionary = Settings.data
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, s.volume)))
	_crickets.volume_db = -14.0
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if s.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
	var q: int = clampi(s.quality, 0, 2)
	var v := get_viewport()
	v.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q]
	v.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if q == 0 else Viewport.SCREEN_SPACE_AA_DISABLED
	v.scaling_3d_scale = [0.75, 1.0, 1.0][q]
	v.positional_shadow_atlas_size = [2048, 4096, 8192][q]
	room.env.ssao_enabled = q > 0
	room.env.glow_enabled = q > 0
	room.env.ssil_enabled = q == 2
	room.env.ssr_enabled = q == 2
	room.env.volumetric_fog_enabled = q > 0
