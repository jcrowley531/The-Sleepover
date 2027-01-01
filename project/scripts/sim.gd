class_name Sim
extends RefCounted
## The rules of a night. The host runs step(); friends receive pack() and run follow().

enum {PLAY, WARN, HUNT, WON, LOST}
enum {IN, BUSTED, COWARD}                      # what has become of a kid
enum {FLYING, CEILING, FLOOR, WALL}            # where a toy is
enum {AWAY, DOWN, LOOK, WALK, UPSTAIRS}
# input layout: move x, move z, yaw, pitch, throws pressed, keys held (1 = run, 2 = crouch)
enum {MX, MZ, YAW, PITCH, THROW, HELD, INPUTS}

const COUNT := 8               # most kids in one night
const NIGHT := 390.0           # seconds from midnight to 6 AM
const TOYS := 3                # each kid's sticky aliens at the start, and the most one can carry
const NERVE_TIME := 16.0       # seconds without sticking an alien before you're a coward
const NERVE_HIT := 0.5
const WALK_SPEED := 2.7
const RUN_SPEED := 4.0
const CROUCH_SPEED := 1.3
const EYE := 1.12
const DUCK := 0.42
const THROW_SPEED := 9.5
const BEAM_ANGLE := 22.0       # half the width of Dad's flashlight, in degrees
const BEAM_RANGE := 7.5
const BEAM_TIME := 0.22        # this long in the light and you're caught
const HEAR_RUN := 6.0          # how far away he hears you running, or walking. Crouching is silent
const HEAR_WALK := 2.3
const MAX_PITCH := 1.45

class Kid:
	var i := 0
	var pos := Vector2.ZERO
	var yaw := 0.0
	var pitch := 0.0
	var toys := TOYS
	var nerve := 1.0
	var hits := 0
	var thrown := 0
	var held := 0
	var duck := 0.0
	var state := IN
	var end_clock := 0.0       # when they were sent to bed
	var lit := 0.0             # how long the flashlight has been on them
	var loud := 0.0            # how far their footsteps carry right now
	var cool := 0.0
	var count := -1
	var path := PackedVector2Array()
	var think := 0.0
	var wary := 0.0            # computer kids: when to look for better cover
	var net_pos := Vector2.ZERO
	var net_yaw := 0.0

class Toy:
	var p := Vector3.ZERO
	var v := Vector3.ZERO
	var st := FLOOR
	var t := 0.0
	var by := 0

class Father:
	var pos := Vector2(-1, -1)
	var y := 3.2
	var yaw := 0.0
	var st := AWAY
	var beam := 0.0             # which way the flashlight points
	var stops := 0              # places still to look on this visit
	var path := PackedVector2Array()
	var wait := 0.0
	var t := 0.0                # time spent looking around here
	var ears := 0.0             # seconds until he reacts to another sound
	var speed := 1.7
	var line := 0               # what he is saying: see LINES
	var looks: Array[float] = []  # directions he still wants to check from here
	var hold := 0.0
	var glance := 0.0
	var net_pos := Vector2.ZERO
	var net_y := 0.0
	var net_yaw := 0.0
	var net_beam := 0.0

const LINES := ["", "I can hear you down there.", "You woke me up.", "I'm coming downstairs.", "I told you to be quiet.", "You should all be asleep.",
	"Come out, little ones...", "Which one of you threw that?", "I can hear you breathing.", "GOT YOU.", "I SEE YOU.", "What was that?", "Something is on me.", "Nobody here...", "Go. To. Sleep.", "I'll be back."]

var room: Room
var searched := PackedFloat32Array() # when Dad last shone his light on each walking point
var kids: Array[Kid] = []
var toys: Array[Toy] = []
var names: Array = []           # one per kid, "" for a computer kid
var dad := Father.new()
var phase := PLAY
var clock := 0.0
var visit := 0                  # how many times Dad has been down
var noise := 0.0                # stuck aliens since his last visit
var limit := 7.0                # how many he will put up with
var timer := 0.0                # seconds until he comes down
var note := ""
var humans: Array = []


func _init(r: Room, how_many: int) -> void:
	room = r
	for i in how_many:
		var k := Kid.new()
		k.i = i
		k.pos = room.beds[i]
		k.net_pos = k.pos
		k.yaw = 0.0
		kids.append(k)
		names.append("")
		for n in TOYS:
			var t := Toy.new()
			t.st = -1 # in someone's pocket
			toys.append(t)
	limit = _patience()
	searched.resize(room.nav.get_point_count())
	searched.fill(-100.0)


func who(i: int) -> String:
	return names[i] if names[i] != "" else ["Max", "Zoe", "Leo", "Mia", "Sam", "Ivy", "Gus", "Pia"][i % 8]


func time_text(t := clock) -> String:
	var m := int(t / NIGHT * 360.0)
	return "%d:%02d AM" % [12 if m < 60 else m / 60, m % 60]


func active() -> Array:
	return kids.filter(func(k): return k.state == IN)


func _patience() -> float:
	return maxf(3.0, 3.0 + 2.0 * active().size() + randi_range(-1, 2) - floorf(visit * 0.5))


func dad_speed() -> float: # faster on every visit
	return minf(5.0, 1.9 + 0.4 * visit)


# ---- one step of the night (host only) ----

func step(dt: float, inputs: Dictionary) -> void:
	if phase >= WON:
		return
	humans = inputs.keys()
	clock += dt
	for k in kids:
		if k.state != IN:
			continue
		k.cool -= dt
		var inp: Variant = inputs.get(k.i)
		if inp == null:
			k.count = -1
			_bot(k, dt)
		else:
			var c := int(inp[THROW])
			var pressed := k.count >= 0 and k.count != c
			k.count = c
			k.yaw = inp[YAW]
			k.pitch = clampf(inp[PITCH], -MAX_PITCH, MAX_PITCH)
			k.held = int(inp[HELD])
			var was := k.pos
			k.pos = move(k.pos, inp[MX], inp[MZ], k.yaw, k.held, dt)
			_footsteps(k, was)
			if pressed:
				_throw(k)
		k.duck = move_toward(k.duck, 1.0 if k.held & 2 else 0.0, dt / 0.15)
		if phase == PLAY:
			k.nerve -= dt / NERVE_TIME
			if k.nerve <= 0.0:
				_out(k, COWARD)
				note = "%s chickened out!" % who(k.i)
	for t in toys:
		_toy(t, dt)
	match phase:
		PLAY:
			if noise >= limit:
				phase = WARN
				timer = maxf(1.6, 6.0 - visit * 0.6) # only his footsteps give him away
				dad.line = randi_range(1, 3) if visit == 0 else randi_range(2, 5)
				dad.pos = Vector2(-1.5, -1.0)
				dad.y = Room.UP
		WARN:
			timer -= dt
			var to := Vector2(6.28, -6.3) - dad.pos # stomping across the bedroom to the stairs
			dad.pos += to * minf(1.0, dt / maxf(0.05, timer))
			if timer <= 0.0:
				_come_down()
		HUNT:
			_hunt(dt)
	if clock >= NIGHT:
		phase = WON
		note = "The sun is up!"
	elif (humans if not humans.is_empty() else range(kids.size())).all(func(i): return kids[i].state != IN):
		phase = LOST


func _out(k: Kid, why: int) -> void:
	k.state = why
	k.end_clock = clock
	for n in k.toys: # their toys are left on the floor for the others
		var t := _pocket()
		if t:
			t.st = FLOOR
			t.p = Vector3(k.pos.x + randf_range(-0.4, 0.4), 0.05, k.pos.y + randf_range(-0.4, 0.4))
	k.toys = 0


func move(p: Vector2, mx: float, mz: float, yaw: float, held: int, dt: float) -> Vector2:
	var v := Vector2(clampf(mx, -1, 1), clampf(mz, -1, 1)).limit_length()
	if v == Vector2.ZERO:
		return p
	var fast := CROUCH_SPEED if held & 2 else (RUN_SPEED if held & 1 else WALK_SPEED)
	return room.walk(p, (Vector2(-sin(yaw), -cos(yaw)) * v.y + Vector2(cos(yaw), -sin(yaw)) * v.x) * fast * dt)


# ---- sticky aliens ----

func _pocket() -> Toy:
	for t in toys:
		if t.st == -1:
			return t
	return null


static func aim(yaw: float, pitch: float) -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))


func _throw(k: Kid) -> void:
	if k.toys < 1 or k.cool > 0.0:
		return
	var t := _pocket()
	if not t:
		return
	k.toys -= 1
	k.thrown += 1
	k.cool = 0.35
	t.st = FLYING
	t.by = k.i
	t.t = 0.0
	t.p = Vector3(k.pos.x, EYE - 0.1 - k.duck * DUCK, k.pos.y)
	t.v = aim(k.yaw, k.pitch) * THROW_SPEED


func _toy(t: Toy, dt: float) -> void:
	match t.st:
		FLYING:
			t.t += dt
			var a := t.p
			t.v.y -= 9.0 * dt
			t.p += t.v * dt
			if t.p.y >= Room.H - 0.02 and not room.over_stairs(t.p.x, t.p.z) and absf(t.p.x) < Room.X and absf(t.p.z) < Room.Z:
				t.p.y = Room.H - 0.02
				t.st = CEILING
				t.t = randf_range(7.0, 14.0)
				var k := kids[t.by]
				k.hits += 1
				k.nerve = minf(1.0, k.nerve + NERVE_HIT)
				if phase == PLAY:
					noise += 1.0
				_heard(t.p)
				return
			t.p = Vector3(clampf(t.p.x, -Room.X + 0.04, Room.X - 0.04), t.p.y, clampf(t.p.z, -Room.Z + 0.04, Room.Z - 0.04))
			var h := room.hit(a, t.p)
			if not h.is_empty() and h.normal.y < 0.5 or absf(t.p.x) > Room.X - 0.05 or absf(t.p.z) > Room.Z - 0.05:
				if not h.is_empty():
					t.p = h.position + h.normal * 0.03
				t.st = WALL
				t.t = 0.0
				_heard(t.p)
			elif not h.is_empty() or t.p.y <= 0.05:
				_land(t, h.position.y if not h.is_empty() else 0.0)
		WALL: # tumbles slowly down the wall
			t.p.y -= 0.8 * dt
			if t.p.y <= 0.06:
				_land(t, 0.0)
		CEILING:
			t.t -= dt
			if t.t <= 0.0:
				t.st = FLYING
				t.v = Vector3.ZERO
				t.p.y = Room.H - 0.12
				t.t = 0.0
		FLOOR:
			for k in kids:
				if k.state == IN and k.toys < TOYS and k.pos.distance_to(Vector2(t.p.x, t.p.z)) < 0.55:
					k.toys += 1
					t.st = -1
					return
	if t.st == FLYING and phase == HUNT and dad.y < 0.5 and Vector2(t.p.x, t.p.z).distance_to(dad.pos) < 0.4 and t.p.y < 1.95 and t.p.y > 1.2:
		t.v = Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1))
		t.p.y = 1.15
		dad.line = 12
		dad.wait = 1.1
		note = "An alien landed on Dad!"
		dad.stops += 2


func _land(t: Toy, y: float) -> void:
	t.st = FLOOR
	t.v = Vector3.ZERO
	t.p.y = y + 0.03
	if y > 0.2 or room.stuck(Vector2(t.p.x, t.p.z)): # roll it somewhere a kid can reach
		var at := room.nav.get_point_position(room.nav.get_closest_point(Vector2(t.p.x, t.p.z)))
		t.p = Vector3(at.x, 0.03, at.y)


## Dad goes to see what made a sound while he is downstairs, so a throw can lure him away.
func _heard(p: Vector3) -> void:
	if phase != HUNT or dad.y > 0.1 or dad.ears > 0.0 or not dad.st in [LOOK, WALK]:
		return
	dad.ears = 1.6
	dad.path = room.route(dad.pos, Vector2(p.x, p.z), true)
	dad.st = WALK
	dad.wait = 0.0
	dad.line = 11


func _footsteps(k: Kid, was: Vector2) -> void:
	k.loud = 0.0
	if k.pos.distance_squared_to(was) > 0.000001 and not k.held & 2:
		k.loud = HEAR_RUN if k.held & 1 else HEAR_WALK


# ---- Dad ----

func _come_down() -> void:
	phase = HUNT
	dad.speed = dad_speed()
	dad.st = DOWN
	dad.pos = Vector2(6.28, -6.3)
	dad.y = Room.UP
	dad.yaw = PI
	dad.beam = PI
	dad.ears = 0.0
	dad.stops = mini(9, 1 + int(visit * 0.9))
	for k in kids:
		k.lit = 0.0


## Where the flashlight is, and the direction it shines.
func torch_at(pos := dad.pos, y := dad.y, beam := dad.beam) -> Vector3:
	return Vector3(pos.x - sin(beam) * 0.5 + cos(beam) * 0.22, y + 1.15, pos.y - cos(beam) * 0.5 - sin(beam) * 0.22)


static func torch_dir(beam: float) -> Vector3:
	return aim(beam, -0.13)


func _lit(k: Kid) -> bool:
	var from := torch_at()
	var dir := torch_dir(dad.beam)
	for h: float in [1.12 - k.duck * 0.48, 0.6 - k.duck * 0.28]: # head, then body
		var to := Vector3(k.pos.x, h, k.pos.y) - from
		if to.length() < BEAM_RANGE and dir.angle_to(to) < deg_to_rad(BEAM_ANGLE) and room.sees(from, from + to):
			return true
	return false


func _go(dt: float, speed: float) -> bool: # follows the path; true once he is there
	if dad.path.is_empty():
		return true
	var to := dad.path[0] - dad.pos
	var l := to.length()
	if l < 0.12 + speed * dt:
		dad.pos = dad.path[0]
		dad.path.remove_at(0)
		return dad.path.is_empty()
	dad.pos += to / l * speed * dt
	dad.yaw = rotate_toward(dad.yaw, atan2(-to.x, -to.y), dt * (4.0 + speed * 1.6))
	return false


## How much a walking point is worth checking: tucked-away places, and ones he hasn't looked at for a while.
func _worth(i: int) -> float:
	var hidden := 1.0 - float(room.exposure[i])
	return (0.15 + hidden * hidden) * clampf((clock - searched[i]) / 75.0, 0.02, 1.0)


func _remember(want: float) -> void:
	for i in room.view_from(dad.pos):
		var to := room.nav.get_point_position(i) - dad.pos
		if absf(angle_difference(want, atan2(-to.x, -to.y))) < 0.36:
			searched[i] = clock


## Works out which directions to shine the light in from where he stands, best hiding places first.
func _start_look() -> void:
	dad.st = LOOK
	dad.t = 0.0
	dad.hold = 0.0
	dad.looks.clear()
	room.prepare()
	var bins := PackedFloat32Array()
	bins.resize(20)
	for i in room.view_from(dad.pos):
		var to := room.nav.get_point_position(i) - dad.pos
		bins[posmod(roundi(atan2(-to.x, -to.y) / TAU * 20.0), 20)] += _worth(i)
	var picked := []
	for n in 2 + mini(3, (visit + 1) / 2):
		var best := -1
		for k in 20:
			if bins[k] > 0.0 and (best < 0 or bins[k] > bins[best]):
				best = k
		if best < 0:
			break
		picked.append(best * TAU / 20.0)
		for d in [-2, -1, 0, 1, 2]:
			bins[posmod(best + d, 20)] = 0.0
	if randf() < minf(0.5, 0.1 + visit * 0.1): # and behind him, in case somebody is following
		picked.append(dad.yaw + PI)
	var at := dad.beam
	while not picked.is_empty(): # in the order that takes the least turning
		picked.sort_custom(func(a, b): return absf(angle_difference(at, a)) < absf(angle_difference(at, b)))
		at = picked.pop_front()
		dad.looks.append(at)


## Picks where to go next: wherever shows him the most places he hasn't checked. Later on he also trusts his hunches.
func _next_stop() -> void:
	dad.t = 0.0
	dad.hold = 0.0
	if dad.stops <= 0:
		dad.path = room.route(dad.pos, Room.STAIR_FOOT, true)
		dad.st = UPSTAIRS
		dad.line = randi_range(13, 15)
		return
	dad.stops -= 1
	room.prepare()
	var left := active()
	var hunch := Vector2.INF
	if randf() < minf(0.7, 0.05 + visit * 0.09) and not left.is_empty():
		hunch = left.pick_random().pos
	var best := -1.0
	var to := dad.pos
	for n in room.posts.size():
		var p: Vector2 = room.posts[n]
		var far := p.distance_to(dad.pos)
		if far < 1.0:
			continue
		var score := 0.0
		for i in room.views[n]:
			score += _worth(i)
		score *= randf_range(0.6, 1.4) / (4.0 + far)
		if hunch != Vector2.INF:
			score *= 1.0 + 3.0 * exp(-p.distance_to(hunch) / 2.5)
		if score > best:
			best = score
			to = p
	dad.path = room.route(dad.pos, to, true)
	dad.st = WALK


func _hunt(dt: float) -> void:
	dad.t += dt
	dad.ears -= dt
	for k in kids:
		if k.state != IN:
			continue
		k.lit = k.lit + dt if _lit(k) else 0.0
		if k.lit > BEAM_TIME or dad.y < 0.5 and k.pos.distance_to(dad.pos) < 0.62:
			_out(k, BUSTED)
			note = "%s got caught!" % who(k.i)
			dad.line = 9 if dad.line != 9 else 10
			dad.wait = 0.9
		elif k.loud > 0.0 and k.pos.distance_to(dad.pos) < k.loud:
			_heard(Vector3(k.pos.x, 0, k.pos.y))
	if dad.wait > 0.0:
		dad.wait -= dt
		return
	match dad.st:
		DOWN:
			var z := dad.pos.y + maxf(2.4, dad.speed) * dt
			dad.pos = Vector2(6.28, z)
			dad.y = Room.stair_y(z)
			dad.yaw = PI
			_point(0.0, dt)
			if z >= Room.STAIR_FOOT.y:
				dad.pos = Room.STAIR_FOOT
				dad.y = 0.0
				_start_look()
				dad.line = 6
		LOOK: # turns to each place worth checking, one after another
			if dad.looks.is_empty():
				_next_stop()
				return
			var want: float = dad.looks[0]
			dad.yaw = rotate_toward(dad.yaw, want, dt * 3.5)
			dad.beam = rotate_toward(dad.beam, want + sin(dad.t * 4.0) * 0.22, dt * (3.2 + visit * 0.15))
			if absf(angle_difference(dad.beam, want)) < 0.3:
				dad.hold += dt
				if dad.hold > maxf(0.35, 0.75 - visit * 0.05):
					_remember(want)
					dad.looks.remove_at(0)
					dad.hold = 0.0
		WALK:
			dad.hold -= dt
			if dad.hold <= 0.0: # glances to either side as he goes
				dad.hold = randf_range(0.5, 1.0)
				dad.glance = randf_range(0.3, 0.6 + minf(0.7, visit * 0.15)) * (-1.0 if dad.glance > 0.0 else 1.0)
			_point(dad.glance, dt)
			if _go(dt, dad.speed):
				_start_look()
				dad.line = [6, 7, 8][randi() % 3]
		UPSTAIRS:
			_point(0.0 if dad.path.is_empty() else sin(dad.t * 1.8) * 0.9, dt)
			if dad.path.is_empty():
				var z := dad.pos.y - maxf(2.4, dad.speed) * dt
				dad.pos = Vector2(6.28, z)
				dad.y = Room.stair_y(z)
				dad.yaw = 0.0
				if z < -6.2:
					_all_clear()
			else:
				_go(dt, dad.speed)


func _point(turn: float, dt: float) -> void:
	dad.beam = rotate_toward(dad.beam, dad.yaw + turn, dt * 7.0)


func _all_clear() -> void:
	phase = PLAY
	dad.st = AWAY
	dad.line = 0
	visit += 1
	noise = 0.0
	limit = _patience()
	note = "He's gone. For now."
	for k in kids:
		k.path = PackedVector2Array()
		k.think = randf_range(0.0, 1.0)


# ---- computer kids ----

func _bot(k: Kid, dt: float) -> void:
	k.think -= dt
	k.held = 0
	var was := k.pos
	if phase == PLAY:
		_bot_play(k, dt)
	else:
		_bot_sneak(k, dt)
	_footsteps(k, was)


## Keeps furniture between themselves and Dad.
func _bot_sneak(k: Kid, dt: float) -> void:
	k.wary -= dt
	var away := phase == WARN or dad.y > 1.0
	var from := Vector3(5.9, 1.3, 1.6) if away else torch_at()
	var next := from # where he will be in a moment
	if not away and not dad.path.is_empty():
		var ahead := dad.pos.move_toward(dad.path[0], dad.speed * 1.1)
		next = Vector3(ahead.x, 1.15, ahead.y)
	if k.wary <= 0.0:
		k.wary = randf_range(0.25, 0.55)
		if away and k.path.is_empty() and room.cover_at(k.pos) < 0.7 or not away and (_shown(k.pos, from) or _shown(k.pos, next)) and _looking(k.pos) and (room.cover_at(k.pos) < 0.75 or k.pos.distance_to(dad.pos) < 3.5):
			var best := 1e9
			var to := k.pos
			for n in 40:
				var p := room.open_spot()
				var d := p.distance_to(k.pos)
				if d > (16.0 if away else 6.0):
					continue
				var gap := minf(Vector2(from.x, from.z).distance_to(p), Vector2(next.x, next.z).distance_to(p))
				var score := d * (0.5 if away else 1.0) - room.cover_at(p) * (22.0 if away else 9.0) + (9.0 if _shown(p, from) else 0.0) + (9.0 if _shown(p, next) else 0.0) + maxf(0.0, 3.5 - gap) * 3.0
				if not away and d > 0.3: # not straight through the light
					var way := (p - k.pos) / d
					var dir := torch_dir(dad.beam)
					score += maxf(0.0, way.dot(Vector2(dir.x, dir.z) * -1.0)) * 2.0
				if score < best:
					best = score
					to = p
			k.path = room.route(k.pos, to)
	if k.path.is_empty():
		k.held = 2
		return
	k.held = 1 if away else (2 if k.pos.distance_to(dad.pos) < 4.0 else 0)
	_bot_walk(k, dt, [WALK_SPEED, RUN_SPEED, CROUCH_SPEED][k.held])


## Whether Dad is turned roughly this way, so staying put is risky.
func _looking(p: Vector2) -> bool:
	var to := p - dad.pos
	return to.length() < 1.6 or absf(angle_difference(dad.yaw, atan2(-to.x, -to.y))) < 1.5


func _shown(p: Vector2, from: Vector3) -> bool:
	return room.sees(from, Vector3(p.x, 0.62, p.y))


func _bot_play(k: Kid, dt: float) -> void:
	if k.toys > 0:
		var roomy := absf(k.pos.x) < 5.6 and absf(k.pos.y) < 4.2 and not room.over_stairs(k.pos.x + 1.2, k.pos.y - 1.2)
		if not roomy and k.path.is_empty(): # too close to a wall for a clean throw
			k.path = room.route(k.pos, room.beds[randi() % room.beds.size()])
		elif k.path.is_empty() and k.think <= 0.0:
			k.pitch = randf_range(0.95, 1.4)
			k.yaw += randf_range(-1.0, 1.0)
			_throw(k)
			k.think = randf_range(2.2, 4.8)
			if randf() < 0.35:
				k.path = room.route(k.pos, room.beds[randi() % room.beds.size()] + Vector2(randf_range(-1, 1), randf_range(-1, 1)))
	elif k.path.is_empty() and k.think <= 0.0:
		k.think = 0.5
		var near := 1e9
		for t in toys:
			if t.st == FLOOR and k.pos.distance_to(Vector2(t.p.x, t.p.z)) < near:
				near = k.pos.distance_to(Vector2(t.p.x, t.p.z))
				k.path = room.route(k.pos, Vector2(t.p.x, t.p.z))
	_bot_walk(k, dt, WALK_SPEED)


func _bot_walk(k: Kid, dt: float, speed: float) -> bool:
	if k.path.is_empty():
		return false
	var to := k.path[0] - k.pos
	var l := to.length()
	if l < 0.1 + speed * dt:
		k.path.remove_at(0)
		return k.path.is_empty()
	k.yaw = rotate_toward(k.yaw, atan2(-to.x, -to.y), dt * 10.0)
	k.pitch = move_toward(k.pitch, 0.0, dt * 4.0)
	var was := k.pos
	k.pos = room.walk(k.pos, to / l * speed * dt)
	if k.pos.distance_to(was) < speed * dt * 0.2: # caught on a corner
		k.path = PackedVector2Array()
	return false


# ---- sending the night to friends ----

func pack() -> PackedByteArray:
	var s := StreamPeerBuffer.new()
	s.put_u8(phase)
	s.put_u8(visit)
	s.put_float(clock)
	for v in [noise, limit, timer]:
		s.put_u16(int(maxf(0.0, v) * 100.0))
	s.put_u8(dad.st)
	s.put_u8(dad.line)
	for v in [dad.pos.x, dad.pos.y, dad.y, wrapf(dad.yaw, -PI, PI), wrapf(dad.beam, -PI, PI), dad.speed]:
		s.put_16(roundi(v * 1000.0))
	s.put_u8(kids.size())
	for k in kids:
		s.put_u8(k.state | (k.toys << 2))
		s.put_u8(k.held)
		s.put_u8(clampi(roundi(k.nerve * 255.0), 0, 255))
		s.put_u16(k.hits)
		s.put_u16(k.thrown)
		s.put_u16(int(k.end_clock * 10.0))
		for v in [k.pos.x, k.pos.y, wrapf(k.yaw, -PI, PI), k.pitch]:
			s.put_16(roundi(v * 1000.0))
	s.put_u8(toys.size())
	for t in toys:
		s.put_8(t.st)
		if t.st >= 0:
			for v in [t.p.x, t.p.y, t.p.z]:
				s.put_16(roundi(v * 1000.0))
		if t.st == FLYING:
			for v in [t.v.x, t.v.y, t.v.z]:
				s.put_16(roundi(v * 1000.0))
	s.put_utf8_string(note.left(60))
	return s.data_array


func unpack(bytes: PackedByteArray) -> void:
	var s := StreamPeerBuffer.new()
	s.data_array = bytes
	if bytes.size() < 30:
		return
	phase = clampi(s.get_u8(), 0, LOST)
	visit = s.get_u8()
	clock = s.get_float()
	noise = s.get_u16() / 100.0
	limit = maxf(1.0, s.get_u16() / 100.0)
	timer = s.get_u16() / 100.0
	dad.st = clampi(s.get_u8(), 0, UPSTAIRS)
	dad.line = clampi(s.get_u8(), 0, LINES.size() - 1)
	dad.net_pos = Vector2(s.get_16(), s.get_16()) / 1000.0
	dad.net_y = s.get_16() / 1000.0
	dad.net_yaw = s.get_16() / 1000.0
	dad.net_beam = s.get_16() / 1000.0
	dad.speed = s.get_16() / 1000.0
	if s.get_u8() != kids.size():
		return
	for k in kids:
		var f := s.get_u8()
		k.state = mini(f & 3, COWARD)
		k.toys = (f >> 2) & 7
		k.held = s.get_u8()
		k.nerve = s.get_u8() / 255.0
		k.hits = s.get_u16()
		k.thrown = s.get_u16()
		k.end_clock = s.get_u16() / 10.0
		k.net_pos = Vector2(s.get_16(), s.get_16()) / 1000.0
		k.net_yaw = s.get_16() / 1000.0
		k.pitch = s.get_16() / 1000.0
	for i in mini(s.get_u8(), toys.size()):
		var t := toys[i]
		t.st = clampi(s.get_8(), -1, WALL)
		if t.st >= 0:
			t.p = Vector3(s.get_16(), s.get_16(), s.get_16()) / 1000.0
		if t.st == FLYING:
			t.v = Vector3(s.get_16(), s.get_16(), s.get_16()) / 1000.0
	note = s.get_utf8_string().left(60)


## Smooths what arrived from the host between updates.
func follow(dt: float) -> void:
	var q := 1.0 - pow(0.00001, dt)
	for k in kids:
		k.pos = k.net_pos if k.pos.distance_to(k.net_pos) > 1.5 else k.pos.lerp(k.net_pos, q)
		k.yaw = lerp_angle(k.yaw, k.net_yaw, q)
		k.duck = move_toward(k.duck, 1.0 if k.held & 2 else 0.0, dt / 0.15)
	dad.pos = dad.net_pos if dad.pos.distance_to(dad.net_pos) > 2.0 else dad.pos.lerp(dad.net_pos, q)
	dad.y = lerpf(dad.y, dad.net_y, q)
	dad.yaw = lerp_angle(dad.yaw, dad.net_yaw, q)
	dad.beam = lerp_angle(dad.beam, dad.net_beam, q)
	for t in toys:
		if t.st == FLYING:
			t.v.y -= 9.0 * dt
			t.p += t.v * dt
			t.p.y = minf(t.p.y, Room.H - 0.02)
