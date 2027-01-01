class_name NightView
extends Node3D
## Plays a night: reads the keys and mouse, runs or follows the rules, and moves everything you see and hear.

signal caught                      # Dad got me

var sim: Sim
var room: Room
var hud: Hud
var camera := Camera3D.new()
var figures: Array[Figure] = []
var dad: Figure
var aim := Vector2(0.0, 0.2)
var my_pos := Vector2.ZERO
var throws := 0
var paused := false
var _toys: Array[Node3D] = []
var _was_toy := PackedInt32Array()
var _was_carry := PackedInt32Array()
var _was_state := PackedInt32Array()
var _was_phase := -1
var _was_line := 0
var _was_note := ""
var _send_t := 0.0
var _last_state := PackedByteArray()
var _shake := 0.0
var _stomp_t := 0.0
var _heart_t := 0.0
var _bob := 0.0
var _last_at := Vector2.ZERO
var _hand: Node3D
var _duck := 0.0
var _lights := 1.0
var _voice := AudioStreamPlayer3D.new()
var _breath := AudioStreamPlayer3D.new()
var _creak_t := 6.0
var _dip := 0.0
var _dip_t := 12.0
var _hour := 0
var fear := 0.0                    # 0..1, how close he is: closes in the edges of the picture


func _init(r: Room, h: Hud) -> void:
	room = r
	hud = h


func _ready() -> void:
	sim = Sim.new(room, Net.slots.size())
	sim.names = Net.names.duplicate()
	add_child(camera)
	camera.near = 0.04
	camera.far = 60.0
	camera.make_current()
	for k in sim.kids:
		var f := Figure.kid(k.i)
		f.steps.stream = load("res://assets/sounds/step.wav")
		f.steps.volume_db = -14.0
		add_child(f)
		figures.append(f)
		_was_carry.append(k.toys)
		_was_state.append(k.state)
	dad = Figure.father()
	dad.steps.stream = load("res://assets/sounds/stomp.wav")
	dad.steps.max_distance = 30.0
	dad.steps.unit_size = 6.0
	dad.visible = false
	add_child(dad)
	_voice.unit_size = 8.0
	_voice.max_distance = 40.0
	add_child(_voice)
	_breath.stream = Sounds.loop("breath")
	_breath.unit_size = 2.4
	_breath.max_distance = 9.0
	_breath.position = Vector3(0, 1.7, -0.1)
	dad.add_child(_breath)
	for t in sim.toys:
		var n := Figure.alien()
		n.visible = false
		add_child(n)
		_toys.append(n)
		_was_toy.append(t.st)
	_hand = Node3D.new()
	var held := Figure.alien()
	held.rotation = Vector3(1.05, 0.45, 0.1)
	held.position = Vector3(0, 0.035, -0.01)
	held.name = "alien"
	_hand.add_child(held)
	var i := maxi(0, Net.my_slot())
	figures[0]._mesh(_hand, "hold", Vector3.ZERO, {skin = Color(Figure.SKIN[i % 8]), pajama = Color(Figure.PJ[i % 8]).lerp(Color("#55504a"), 0.45)}).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(_hand)
	Net.roster_changed.connect(_roster)
	_roster()
	var m := me()
	if m:
		my_pos = m.pos


func me() -> Sim.Kid:
	var k := Net.my_slot()
	return sim.kids[k] if k >= 0 and k < sim.kids.size() else null


func _roster() -> void:
	sim.names = Net.names.duplicate()
	for i in figures.size():
		figures[i].tag.text = sim.who(i)
	var m := me()
	if m:
		my_pos = m.pos


# ---- input ----

func _unhandled_input(e: InputEvent) -> void:
	if paused or not Net.running:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s: float = 0.0024 * Settings.data.mouse
		aim.x = wrapf(aim.x - e.relative.x * s, -PI, PI)
		aim.y = clampf(aim.y - e.relative.y * s, -Sim.MAX_PITCH, Sim.MAX_PITCH)
	elif e.is_action_pressed("throw"):
		throws += 1
	elif e.is_action_pressed("view"):
		Settings.put("third", not Settings.data.third)


func _input_now() -> PackedFloat32Array:
	var v := Vector2.ZERO if paused else Input.get_vector("left", "right", "back", "forward")
	var held := 0 if paused else (1 if Input.is_physical_key_pressed(KEY_SHIFT) else 0) | (2 if Input.is_physical_key_pressed(KEY_CTRL) else 0)
	return PackedFloat32Array([v.x, v.y, aim.x, aim.y, throws % 4096, held])


# ---- every frame ----

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if Net.running:
		if Net.is_host():
			_run(dt)
		else:
			_follow(dt)
	_listen()
	_draw_people(dt)
	_draw_toys()
	_draw_camera(dt)
	_draw_mood(dt)
	_update_hud()


func _run(dt: float) -> void:
	var inputs := {}
	for i in Net.slots.size():
		var id: int = Net.slots[i]
		if id == 1:
			inputs[i] = _input_now()
		elif id != 0:
			inputs[i] = Net.inputs.get(id, PackedFloat32Array([0, 0, sim.kids[i].yaw, 0, 0, 0]))
	sim.step(dt, inputs)
	if sim.phase == Sim.PLAY and Net.players.size() > Net.slots.filter(func(id): return id != 0).size():
		if Net.seat_waiting(sim.active().map(func(k): return k.i)):
			Net._send_roster()
	_send_t += dt
	if _send_t > 0.033 or sim.phase >= Sim.WON:
		_send_t = 0.0
		Net.send_state(sim.pack())
	if sim.phase >= Sim.WON:
		Net.end_match(sim.phase == Sim.WON)


func _follow(dt: float) -> void:
	_send_t += dt
	if _send_t > 0.016:
		_send_t = 0.0
		Net.send_input(_input_now())
	if Net.latest != _last_state:
		_last_state = Net.latest
		sim.unpack(_last_state)
	sim.follow(dt)
	var k := me()
	if not k or k.state != Sim.IN:
		return
	var inp := _input_now()
	my_pos = sim.move(my_pos, inp[Sim.MX], inp[Sim.MZ], aim.x, int(inp[Sim.HELD]), dt)
	var gap := k.net_pos - my_pos
	if gap.length() > 1.6:
		my_pos = k.net_pos
	else:
		my_pos += gap * minf(1.0, dt * (1.0 if inp[Sim.MX] or inp[Sim.MZ] else 6.0))


## Whose view to show: mine, or another kid's once I'm out.
func viewed() -> Sim.Kid:
	var m := me()
	if m and m.state == Sim.IN:
		return m
	var left := sim.active()
	return left[0] if not left.is_empty() else (m if m else sim.kids[0])


## Turns changes in the night into sounds and messages.
func _listen() -> void:
	var m := me()
	if sim.phase != _was_phase:
		_was_phase = sim.phase
		match sim.phase:
			Sim.WARN:
				_stomp_t = 0.0
			Sim.PLAY:
				if sim.visit > 0:
					_ui("clear")
	if sim.dad.line != _was_line:
		_was_line = sim.dad.line
		if _was_line > 0:
			hud.say(Sim.LINES[_was_line])
			var clip := "dad_gotcha" if _was_line in [9, 10] else ("dad_hmm" if _was_line in [6, 7, 8, 11, 13] else ("dad1" if _was_line % 2 else "dad2"))
			_voice.stream = load("res://assets/sounds/%s.wav" % clip)
			_voice.position = Vector3(sim.dad.pos.x, sim.dad.y + 1.6, sim.dad.pos.y)
			_voice.play()
	if sim.note != _was_note:
		_was_note = sim.note
		if sim.note != "":
			hud.add_note(sim.note)
	for i in sim.kids.size():
		var k := sim.kids[i]
		if k.toys < _was_carry[i] and k.state == Sim.IN:
			figures[i].throwing = 1.0
			_sound("throw", Vector3(k.pos.x, 1, k.pos.y), 0.0)
		elif k.toys > _was_carry[i] and k == m:
			_ui("pickup")
		_was_carry[i] = k.toys
		if k.state != _was_state[i]:
			_was_state[i] = k.state
			if k.state == Sim.COWARD:
				_ui("chicken")
			elif k.state == Sim.BUSTED:
				if k == m:
					_shake = 1.0
					caught.emit()
				else:
					_sound("scream%d" % (i % 2 + 1), Vector3(k.pos.x, 1, k.pos.y), 4.0)


func _draw_people(dt: float) -> void:
	var view := viewed()
	for i in figures.size():
		var k := sim.kids[i]
		var f := figures[i]
		var first: bool = k == view and not Settings.data.third
		var at := k.pos if k != me() or Net.is_host() else my_pos
		f.visible = k.state == Sim.IN and not first
		f.tag.visible = k != me() and sim.phase == Sim.PLAY # no names in the dark
		f.pose(Vector3(at.x, 0, at.y), aim.x if k == me() else k.yaw, dt, k.duck, k.pitch)
	dad.visible = sim.phase == Sim.HUNT
	if dad.visible:
		dad.pose(Vector3(sim.dad.pos.x, sim.dad.y + 0.11 * smoothstep(0.0, 0.15, sim.dad.y), sim.dad.pos.y), sim.dad.yaw, dt)
		var turn := angle_difference(sim.dad.yaw, sim.dad.beam)
		dad.arms[1].rotation.y = turn
		dad.beam.visible = not room.env.volumetric_fog_enabled
		dad.head.rotation.y = clampf(turn, -0.9, 0.9)
		var from := sim.torch_at()
		dad.torch.global_transform = Transform3D(Basis.looking_at(Sim.torch_dir(sim.dad.beam)), from)

func _draw_toys() -> void:
	for i in _toys.size():
		var t := sim.toys[i]
		var n := _toys[i]
		var was := _was_toy[i]
		n.visible = t.st >= 0
		if t.st != was:
			_was_toy[i] = t.st
			if t.st == Sim.CEILING:
				_sound("splat", t.p, 2.0)
				_sound("thump", t.p + Vector3.UP * 0.3, 4.0)
				_dust(t.p)
				_shake = maxf(_shake, 0.12)
			elif t.st == Sim.WALL:
				_sound("splat", t.p, -4.0)
			elif t.st == Sim.FLYING and was == Sim.CEILING:
				_sound("peel", t.p, 0.0)
		if t.st < 0:
			continue
		n.position = t.p
		var wob := sin(Time.get_ticks_msec() / 200.0 + i * 1.7) * 0.06
		match t.st:
			Sim.CEILING:
				n.basis = Basis(Vector3.BACK, PI) * Basis(Vector3.UP, i * 1.9 + wob)
				n.scale = Vector3(1.55, 1.0 + wob * 2.0, 1.55)
			Sim.WALL:
				var up := Vector3(-signf(t.p.x), 0, 0) if absf(t.p.x) > Room.X - 0.2 else Vector3(0, 0, -signf(t.p.z))
				n.basis = Basis(up.cross(Vector3.UP), up, Vector3.DOWN).orthonormalized() * Basis(Vector3.UP, wob * 4.0)
				n.scale = Vector3.ONE * 1.5
			Sim.FLYING:
				n.basis = Basis(Vector3(0.6, 0.8, 0).normalized(), Time.get_ticks_msec() / 70.0 + i)
				n.scale = Vector3.ONE * 1.4
			_:
				n.basis = Basis(Vector3.UP, i * 2.1)
				n.scale = Vector3.ONE * 1.5


func _draw_camera(dt: float) -> void:
	var k := viewed()
	var mine := k == me()
	if mine and Net.is_host():
		my_pos = k.pos
	var at := my_pos if mine else k.pos
	var yaw := aim.x if mine else k.yaw
	var pitch := aim.y if mine else clampf(k.pitch, -0.3, 0.6)
	var want_duck := 1.0 if (mine and not paused and Input.is_physical_key_pressed(KEY_CTRL)) or (not mine and k.held & 2) else 0.0
	_duck = move_toward(_duck, want_duck, dt / 0.15)
	var moved := at.distance_to(_last_at)
	_last_at = at
	if moved < 0.5:
		_bob += moved * 6.0
	_shake = maxf(0.0, _shake - dt * 1.6)
	var eye := Vector3(at.x, Sim.EYE - _duck * Sim.DUCK + absf(sin(_bob)) * 0.018, at.y)
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, pitch)
	var third: bool = Settings.data.third or not mine
	if third:
		var pivot := eye + Vector3.UP * 0.18
		var back := turn * Vector3(0.32, 0.1, 2.0)
		var hit := room.hit(pivot, pivot + back)
		if not hit.is_empty():
			back *= maxf(0.12, (pivot.distance_to(hit.position) - 0.15) / back.length())
		eye = pivot + back
		eye.x = clampf(eye.x, -Room.X + 0.15, Room.X - 0.15)
		eye.z = clampf(eye.z, -Room.Z + 0.15, Room.Z - 0.15)
		eye.y = clampf(eye.y, 0.2, Room.H - 0.12)
	var jolt := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.025
	camera.transform = Transform3D(turn, eye + jolt)
	camera.fov = Settings.data.fov - fear * 6.0
	var held := _hand.get_node("alien") as Node3D
	_hand.visible = mine and not third and k.state == Sim.IN
	held.visible = k.toys > 0
	var fling := figures[k.i].throwing
	_hand.position = Vector3(0.27, -0.23 - absf(sin(_bob)) * 0.01, -0.46) + Vector3(-0.05, 0.16, -0.16) * sin(fling * PI)
	held.scale = Vector3.ONE * (0.62 if fling < 0.2 else 0.01)


func _draw_mood(dt: float) -> void:
	# footsteps on the ceiling while he comes for the stairs
	if sim.phase == Sim.WARN:
		_stomp_t -= dt
		if _stomp_t <= 0.0:
			_stomp_t = maxf(0.2, 0.46 - sim.visit * 0.035)
			_sound("stomp", Vector3(sim.dad.pos.x, Room.UP, sim.dad.pos.y), 6.0)
			_shake = maxf(_shake, 0.3)
	room.lamp.rotation.x = sin(Time.get_ticks_msec() / 170.0) * (0.02 + _shake * 0.35)
	room.lamp.rotation.z = sin(Time.get_ticks_msec() / 230.0) * (0.02 + _shake * 0.25)
	var k := viewed()
	var near := 0.0
	if sim.phase == Sim.HUNT and k.state == Sim.IN and sim.dad.y < 1.5:
		var d := k.pos.distance_to(sim.dad.pos)
		near = smoothstep(5.5, 1.2, d)
		_heart_t -= dt
		if d < 5.0 and _heart_t <= 0.0:
			_heart_t = 0.55 + d * 0.12
			_ui("heart")
	fear = move_toward(fear, near, dt * 0.8)
	if dad.visible != _breath.playing:
		_breath.playing = dad.visible
	_haunt(dt)
	# the lights sag as he wakes, and go out when he comes down
	var want := 1.0
	if sim.phase == Sim.WARN:
		want = 0.35 + 0.4 * absf(sin(Time.get_ticks_msec() / 1000.0 * 4.5)) # slow enough not to strobe
	elif sim.phase == Sim.HUNT:
		want = 0.0
	else:
		want = 1.0 - _dip
	_lights = move_toward(_lights, want, dt * 5.0)
	room.set_power(_lights)
	# the sky warms up in the last hour
	var dawn := smoothstep(0.86, 1.0, sim.clock / Sim.NIGHT)
	room.env.ambient_light_color = Color("#6f86a8").lerp(Color("#ffb99a"), dawn)
	room.env.ambient_light_energy = lerpf(0.075, 0.26, _lights) + dawn * 0.3
	room.moon.light_color = Color("#8fb0ff").lerp(Color("#ffb27a"), dawn)
	room.moon.light_energy = lerpf(0.25, 0.4, _lights) + dawn * 0.9


func _update_hud() -> void:
	var m := me()
	var k := viewed()
	hud.time = sim.time_text(minf(sim.clock, Sim.NIGHT - 0.01))
	hud.progress = clampf(sim.clock / Sim.NIGHT, 0, 1)
	hud.temper = clampf(sim.noise / sim.limit, 0, 1) if sim.phase == Sim.PLAY else 1.0
	hud.awake = sim.phase == Sim.HUNT
	hud.nerve = k.nerve
	hud.toys = k.toys
	hud.thrown = k.thrown
	hud.playing = k == m
	hud.tip = ""
	if not m:
		hud.tip = "Watching. You join in once Dad goes back to bed."
	elif m.state != Sim.IN:
		hud.tip = ("Dad caught you." if m.state == Sim.BUSTED else "You chickened out.") + " Watching %s." % sim.who(k.i)
	elif sim.phase == Sim.PLAY and m.toys == 0:
		hud.tip = "Out of aliens! Grab the ones that fall."
	elif sim.phase == Sim.PLAY and m.hits == 0:
		hud.tip = "Look up and click to stick an alien to the ceiling."
	hud.board = board() if not paused and Input.is_physical_key_pressed(KEY_TAB) else []
	hud.queue_redraw()


## Everyone's night so far: [name, aliens stuck, what became of them, is me, aliens thrown].
func board() -> Array:
	var list := sim.kids.duplicate()
	list.sort_custom(func(a, b): return a.i < b.i if a.hits == b.hits else a.hits > b.hits)
	return list.map(func(k): return [sim.who(k.i), k.hits, "Still up" if k.state == Sim.IN else ("Caught, " if k.state == Sim.BUSTED else "Coward, ") + sim.time_text(k.end_clock), k == me(), k.thrown])


## The house making noises, the power dipping, and the clock striking.
func _haunt(dt: float) -> void:
	var quiet := sim.phase == Sim.PLAY
	_creak_t -= dt
	if _creak_t <= 0.0:
		_creak_t = randf_range(5.0, 13.0) * (0.6 if sim.noise > sim.limit * 0.5 else 1.0)
		var at := Vector3(randf_range(-6, 6), Room.UP, randf_range(-5, 5))
		if quiet and sim.visit > 0 and randf() < 0.3:
			_sound("whisper", Vector3(at.x, 1.4, at.z), -5.0)
		elif quiet and randf() < 0.3: # somebody turning over upstairs
			for i in 2 + randi() % 2:
				_sound("stomp", at + Vector3(i * 0.5, 0, 0), -7.0, 0.55 * i)
		else:
			_sound("creak%d" % (randi() % 3 + 1), at, 1.0 if quiet else -3.0)
	_dip_t -= dt
	if quiet and _dip_t <= 0.0:
		_dip_t = randf_range(18.0, 40.0)
		_dip = 0.75
		_sound("buzz", Vector3(0, 2.8, 0), -6.0)
	_dip = maxf(0.0, _dip - dt * 0.5)
	var hour := int(sim.clock / Sim.NIGHT * 6.0)
	if hour > _hour and hour < 6:
		_sound("chime", Vector3(5, 1.6, -4.5), 2.0)
	_hour = hour


# ---- effects ----

func _ui(sound: String) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = load("res://assets/sounds/%s.wav" % sound)
	p.finished.connect(p.queue_free)
	add_child(p)
	p.play()


func _sound(sound: String, at: Vector3, loud: float, wait := 0.0) -> void:
	var p := AudioStreamPlayer3D.new()
	p.stream = load("res://assets/sounds/%s.wav" % sound)
	p.volume_db = loud
	p.unit_size = 5.0
	p.pitch_scale = randf_range(0.93, 1.07)
	p.max_distance = 30.0
	p.finished.connect(p.queue_free)
	add_child(p)
	p.position = at
	if wait > 0.0:
		get_tree().create_timer(wait, false).timeout.connect(p.play)
	else:
		p.play()


func _dust(at: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = 14
	p.lifetime = 1.1
	p.position = at
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	p.direction = Vector3.DOWN
	p.spread = 80.0
	p.initial_velocity_min = 0.3
	p.initial_velocity_max = 1.0
	p.gravity = Vector3(0, -1.6, 0)
	var q := SphereMesh.new()
	q.radius = 0.016
	q.height = 0.032
	q.radial_segments = 6
	q.rings = 3
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("#b9b6c4")
	q.material = m
	p.mesh = q
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true
