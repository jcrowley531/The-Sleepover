class_name Sim
extends RefCounted
## The rules of a night. The host runs step(); friends receive pack() and run follow().

enum {PLAY, WARN, HUNT, WON, LOST}
enum {IN, BUSTED, COWARD}                      # what has become of a kid
enum {FLYING, CEILING, FLOOR, WALL}            # where a toy is
enum {AWAY, DOWN, LOOK, WALK, CHECK, CHASE, UPSTAIRS}
# input layout: move x, move z, yaw, pitch, throws pressed, hide presses, keys held (1 = run, 2 = crouch)
enum {MX, MZ, YAW, PITCH, THROW, HIDE, HELD, INPUTS}

const COUNT := 8               # most kids in one night
const NIGHT := 390.0           # seconds from midnight to 6 AM
const TOYS := 3                # each kid's sticky aliens at the start, and the most one can carry
const CHANCES := 2             # the second time Dad catches you, you're out
const NERVE_TIME := 40.0       # seconds without sticking an alien before you're a coward
const NERVE_HIT := 0.5
const WALK_SPEED := 2.7
const RUN_SPEED := 4.0
const CROUCH_SPEED := 1.3
const EYE := 1.12
const DUCK := 0.42
const THROW_SPEED := 9.5
const MAX_PITCH := 1.45

class Kid:
	var i := 0
	var pos := Vector2.ZERO
	var yaw := 0.0
	var pitch := 0.0
	var toys := TOYS
	var nerve := 1.0
	var strikes := 0
	var hits := 0
	var spot := -1             # the hiding spot they are in
	var held := 0
	var duck := 0.0
	var state := IN
	var end_clock := 0.0       # when they were sent to bed
	var frozen := false        # just caught: stays in bed until Dad has gone
	var seen := 0.0
	var cool := 0.0
	var count := PackedInt32Array([-1, -1])
	var last_spot := -1
	var path := PackedVector2Array()
	var think := 0.0
	var goal := -1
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
	var plan: Array = []        # hiding spots still to check on this visit
	var spot := -1              # the one he is heading for
	var path := PackedVector2Array()
	var wait := 0.0
	var speed := 1.7
	var target := -1            # the kid he is chasing
	var line := 0               # what he is saying: see LINES
	var net_pos := Vector2.ZERO
	var net_y := 0.0
	var net_yaw := 0.0

const LINES := ["", "WHAT is that NOISE?!", "I JUST got to sleep!", "That's IT. I'm coming down there!", "Don't make me come down there AGAIN!", "Do you kids know what TIME it is?!",
	"I know you're in here...", "Anybody hiding here?", "Hmm. Nobody.", "GOTCHA!", "I SEE YOU!", "What was that?!", "There's something on my HEAD!", "Must've been the pipes.", "Go. To. SLEEP.", "Next time I'm taking the TV!"]

var room: Room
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
		k.pos = Room.BEDS[i]
		k.net_pos = k.pos
		k.yaw = 0.0
		kids.append(k)
		names.append("")
		for n in TOYS:
			var t := Toy.new()
			t.st = -1 # in someone's pocket
			toys.append(t)
	limit = _patience()


func who(i: int) -> String:
	return names[i] if names[i] != "" else ["Max", "Zoe", "Leo", "Mia", "Sam", "Ivy", "Gus", "Pia"][i % 8]


func time_text(t := clock) -> String:
	var m := int(t / NIGHT * 360.0)
	return "%d:%02d AM" % [12 if m < 60 else m / 60, m % 60]


func active() -> Array:
	return kids.filter(func(k): return k.state == IN)


func _patience() -> float:
	return maxf(4.0, 4.0 + 3.0 * active().size() + randi_range(-1, 2) - floorf(visit * 0.5))


func dad_speed() -> float: # faster on every visit
	return minf(5.4, 1.7 + 0.4 * visit)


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
			k.count.fill(-1)
			_bot(k, dt)
		else:
			var pressed := [false, false]
			for n in 2:
				var c := int(inp[THROW + n])
				pressed[n] = k.count[n] >= 0 and k.count[n] != c
				k.count[n] = c
			k.yaw = inp[YAW]
			k.pitch = clampf(inp[PITCH], -MAX_PITCH, MAX_PITCH)
			k.held = int(inp[HELD])
			if k.spot < 0 and not k.frozen:
				k.pos = move(k.pos, inp[MX], inp[MZ], k.yaw, k.held, dt)
			if pressed[0]:
				_throw(k)
			if pressed[1]:
				_hide_or_leave(k)
		k.duck = move_toward(k.duck, 1.0 if k.held & 2 or k.spot >= 0 else 0.0, dt / 0.15)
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
				timer = maxf(3.0, 8.5 - visit * 0.9)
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
	k.spot = -1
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
	if k.toys < 1 or k.cool > 0.0 or k.spot >= 0 or k.frozen:
		return
	var t := _pocket()
	if not t:
		return
	k.toys -= 1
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
				if k.state == IN and k.spot < 0 and k.toys < TOYS and k.pos.distance_to(Vector2(t.p.x, t.p.z)) < 0.55:
					k.toys += 1
					t.st = -1
					return
	if t.st == FLYING and phase == HUNT and dad.y < 0.5 and Vector2(t.p.x, t.p.z).distance_to(dad.pos) < 0.4 and t.p.y < 1.95 and t.p.y > 1.2:
		t.v = Vector3(randf_range(-1, 1), 0.5, randf_range(-1, 1))
		t.p.y = 1.15
		dad.line = 12
		dad.wait = 1.1
		note = "An alien landed on Dad!"
		_more_checks(1)


func _land(t: Toy, y: float) -> void:
	t.st = FLOOR
	t.v = Vector3.ZERO
	t.p.y = y + 0.03
	if y > 0.2 or room.stuck(Vector2(t.p.x, t.p.z)): # roll it somewhere a kid can reach
		var at := room.nav.get_point_position(room.nav.get_closest_point(Vector2(t.p.x, t.p.z)))
		t.p = Vector3(at.x, 0.03, at.y)


## Dad turns toward a splat while he is downstairs, so a throw can lure him away.
func _heard(p: Vector3) -> void:
	if phase == HUNT and dad.st in [LOOK, WALK] and dad.y < 0.1:
		if dad.spot >= 0:
			dad.plan.push_front(dad.spot)
		dad.spot = -1
		dad.path = room.route(dad.pos, Vector2(p.x, p.z))
		dad.st = WALK
		dad.line = 11


# ---- hiding ----

## The free hiding spot within reach, or -1.
func spot_near(p: Vector2, reach := 1.15) -> int:
	var best := -1
	for s in Room.SPOTS.size():
		if kids.any(func(k): return k.spot == s and k.state == IN):
			continue
		var d := minf(p.distance_to(Room.SPOTS[s].front), p.distance_to(Room.SPOTS[s].at))
		if d < reach:
			reach = d
			best = s
	return best


func _hide_or_leave(k: Kid) -> void:
	if k.frozen:
		return
	if k.spot >= 0:
		k.pos = Room.SPOTS[k.spot].front
		k.spot = -1
		return
	var s := spot_near(k.pos)
	if s < 0:
		return
	k.spot = s
	k.last_spot = s
	k.pos = Room.SPOTS[s].at
	if phase == HUNT and (dad.target == k.i or _dad_sees(k, Room.SPOTS[s].front)): # he saw where you went
		dad.plan.push_front(s)
		dad.target = -1
		if dad.st == CHASE:
			_next_check()


# ---- Dad ----

func _come_down() -> void:
	phase = HUNT
	dad.speed = dad_speed()
	dad.st = DOWN
	dad.pos = Vector2(6.28, -6.3)
	dad.y = Room.UP
	dad.yaw = PI
	dad.plan = []
	dad.target = -1
	dad.spot = -1
	for k in kids:
		k.seen = 0.0
	_more_checks(mini(6, 2 + int(visit * 0.7)))


## Adds random spots to his list. He is a little more likely to look where someone hid last time.
func _more_checks(n: int) -> void:
	var left := range(Room.SPOTS.size()).filter(func(s): return not s in dad.plan and s != dad.spot)
	for i in mini(n, left.size()):
		var total := 0.0
		var odds := left.map(func(s): return 1.6 if kids.any(func(k): return k.last_spot == s and k.spot != s) else 1.0)
		for o in odds:
			total += o
		var pick := randf() * total
		for j in left.size():
			pick -= odds[j]
			if pick <= 0.0 or j == left.size() - 1:
				dad.plan.append(left[j])
				left.remove_at(j)
				break


func _dad_sees(k: Kid, at: Vector2) -> bool:
	var to := at - dad.pos
	var d := to.length()
	if d > 11.0 or dad.y > 0.6:
		return false
	if d > 1.0 and absf(angle_difference(dad.yaw, atan2(-to.x, -to.y))) > deg_to_rad(52):
		return false
	return room.sees(Vector3(dad.pos.x, 1.68, dad.pos.y), Vector3(at.x, 0.95 - k.duck * DUCK, at.y))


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


func _next_check() -> void:
	dad.target = -1
	if dad.plan.is_empty():
		dad.spot = -1
		dad.path = room.route(dad.pos, Room.STAIR_FOOT)
		dad.st = UPSTAIRS
		dad.line = randi_range(13, 15)
		return
	dad.spot = dad.plan.pop_front()
	dad.path = room.route(dad.pos, Room.SPOTS[dad.spot].front)
	dad.st = WALK


func _catch(k: Kid) -> void:
	dad.line = 9
	dad.wait = 1.4
	dad.target = -1
	k.strikes += 1
	k.spot = -1
	if k.strikes >= CHANCES:
		_out(k, BUSTED)
		note = "%s was sent to bed!" % who(k.i)
	else:
		k.frozen = true
		k.pos = Room.BEDS[k.i]
		note = "%s got a last warning!" % who(k.i)


func _hunt(dt: float) -> void:
	# anyone out in the open?
	if dad.y < 0.1 and dad.st in [LOOK, WALK, CHECK, CHASE]:
		for k in kids:
			if k.state != IN or k.spot >= 0 or k.frozen:
				k.seen = 0.0
				continue
			k.seen = clampf(k.seen + (dt if _dad_sees(k, k.pos) else -dt * 0.7), 0.0, 1.0)
			if k.seen > 0.35 and dad.st != CHASE and dad.wait <= 0.0:
				if dad.spot >= 0:
					dad.plan.push_front(dad.spot)
					dad.spot = -1
				dad.st = CHASE
				dad.target = k.i
				dad.line = 10
				dad.path = PackedVector2Array()
	if dad.wait > 0.0:
		dad.wait -= dt
		return
	match dad.st:
		DOWN:
			var z := dad.pos.y + maxf(2.2, dad.speed) * dt
			dad.pos = Vector2(6.28, z)
			dad.y = Room.stair_y(z)
			dad.yaw = PI
			if z >= Room.STAIR_FOOT.y:
				dad.pos = Room.STAIR_FOOT
				dad.y = 0.0
				dad.st = LOOK
				dad.wait = maxf(0.25, 1.0 - visit * 0.12)
				dad.line = 6
		LOOK:
			_next_check()
		WALK:
			if _go(dt, dad.speed):
				if dad.spot < 0: # he only went to see what made a noise
					dad.wait = 0.8
					dad.st = LOOK
				else:
					dad.st = CHECK
					dad.line = 7
					dad.wait = maxf(0.45, 1.3 - visit * 0.13)
					var to: Vector2 = Room.SPOTS[dad.spot].at - dad.pos
					dad.yaw = atan2(-to.x, -to.y)
		CHECK:
			var found := false
			for k in kids:
				if k.state == IN and k.spot == dad.spot and dad.spot >= 0:
					found = true
					_catch(k)
			if not found:
				dad.line = 8
				dad.wait = 0.35
			dad.spot = -1
			dad.st = LOOK
		CHASE:
			var k := kids[dad.target] if dad.target >= 0 else null
			if not k or k.state != IN or k.spot >= 0 or k.frozen:
				_next_check()
			elif k.pos.distance_to(dad.pos) < 0.85:
				_catch(k)
				dad.st = LOOK
			elif k.seen <= 0.0 and dad.path.is_empty(): # lost them
				_next_check()
			else:
				if k.seen > 0.0:
					dad.path = room.route(dad.pos, k.pos)
				_go(dt, dad.speed * 1.35)
		UPSTAIRS:
			if dad.path.is_empty():
				var z := dad.pos.y - maxf(2.2, dad.speed) * dt
				dad.pos = Vector2(6.28, z)
				dad.y = Room.stair_y(z)
				dad.yaw = 0.0
				if z < -6.2:
					_all_clear()
			else:
				_go(dt, dad.speed)


func _all_clear() -> void:
	phase = PLAY
	dad.st = AWAY
	dad.line = 0
	visit += 1
	noise = 0.0
	limit = _patience()
	note = "He's gone. For now."
	for k in kids:
		k.frozen = false
		k.goal = -1
		k.think = 0.0


# ---- computer kids ----

func _bot(k: Kid, dt: float) -> void:
	if k.frozen:
		return
	k.think -= dt
	k.held = 0
	var danger := phase != PLAY
	if danger:
		if k.spot >= 0:
			return
		if k.goal < 0 or not _free(k.goal, k):
			if k.goal == -1:
				k.goal = -2 # takes a moment to react
				k.think = randf_range(0.3, 1.6)
			if k.think > 0.0:
				return
			var best := 1e9
			for s in Room.SPOTS.size():
				if _free(s, k):
					var d: float = k.pos.distance_to(Room.SPOTS[s].front) * randf_range(0.5, 1.5) + (4.0 if s == k.last_spot else 0.0)
					if d < best:
						best = d
						k.goal = s
			if k.goal < 0:
				return
			k.path = room.route(k.pos, Room.SPOTS[k.goal].front)
		k.held = 1
		if _bot_walk(k, dt, RUN_SPEED) or k.pos.distance_to(Room.SPOTS[k.goal].front) < 0.4:
			_hide_or_leave(k)
			if k.spot < 0:
				k.goal = -2
		return
	if k.spot >= 0:
		if k.think <= -0.6:
			_hide_or_leave(k)
			k.think = 0.3
			k.goal = -1
			k.path = PackedVector2Array()
		return
	if k.toys > 0:
		var roomy := absf(k.pos.x) < 5.6 and absf(k.pos.y) < 4.2 and not room.over_stairs(k.pos.x + 1.2, k.pos.y - 1.2)
		if not roomy and k.path.is_empty(): # too close to a wall for a clean throw
			k.path = room.route(k.pos, Room.BEDS[randi() % Room.BEDS.size()])
		elif k.path.is_empty() and k.think <= 0.0:
			k.pitch = randf_range(0.95, 1.4)
			k.yaw += randf_range(-1.0, 1.0)
			_throw(k)
			k.think = randf_range(2.2, 4.8)
			if randf() < 0.35:
				k.path = room.route(k.pos, Room.BEDS[randi() % Room.BEDS.size()] + Vector2(randf_range(-1, 1), randf_range(-1, 1)))
	elif k.path.is_empty() and k.think <= 0.0:
		k.think = 0.5
		var near := 1e9
		for t in toys:
			if t.st == FLOOR and k.pos.distance_to(Vector2(t.p.x, t.p.z)) < near:
				near = k.pos.distance_to(Vector2(t.p.x, t.p.z))
				k.path = room.route(k.pos, Vector2(t.p.x, t.p.z))
	_bot_walk(k, dt, WALK_SPEED)


func _free(s: int, me: Kid) -> bool:
	return not kids.any(func(k): return k != me and k.state == IN and (k.spot == s or (k.goal == s and k.i < me.i and not k.i in humans)))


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
		k.goal = -1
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
	s.put_u8(dad.spot + 1)
	for v in [dad.pos.x, dad.pos.y, dad.y, wrapf(dad.yaw, -PI, PI), dad.speed]:
		s.put_16(roundi(v * 1000.0))
	s.put_u8(kids.size())
	for k in kids:
		s.put_u8(k.state | (4 if k.frozen else 0) | (k.strikes << 3) | (k.toys << 5))
		s.put_u8(k.spot + 1)
		s.put_u8(k.held)
		s.put_u8(clampi(roundi(k.nerve * 255.0), 0, 255))
		s.put_u16(k.hits)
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
	dad.spot = mini(s.get_u8() - 1, Room.SPOTS.size() - 1)
	dad.net_pos = Vector2(s.get_16(), s.get_16()) / 1000.0
	dad.net_y = s.get_16() / 1000.0
	dad.net_yaw = s.get_16() / 1000.0
	dad.speed = s.get_16() / 1000.0
	if s.get_u8() != kids.size():
		return
	for k in kids:
		var f := s.get_u8()
		k.state = mini(f & 3, COWARD)
		k.frozen = f & 4
		k.strikes = (f >> 3) & 3
		k.toys = (f >> 5) & 7
		k.spot = mini(s.get_u8() - 1, Room.SPOTS.size() - 1)
		k.held = s.get_u8()
		k.nerve = s.get_u8() / 255.0
		k.hits = s.get_u16()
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
		k.duck = move_toward(k.duck, 1.0 if k.held & 2 or k.spot >= 0 else 0.0, dt / 0.15)
	dad.pos = dad.net_pos if dad.pos.distance_to(dad.net_pos) > 2.0 else dad.pos.lerp(dad.net_pos, q)
	dad.y = lerpf(dad.y, dad.net_y, q)
	dad.yaw = lerp_angle(dad.yaw, dad.net_yaw, q)
	for t in toys:
		if t.st == FLYING:
			t.v.y -= 9.0 * dt
			t.p += t.v * dt
			t.p.y = minf(t.p.y, Room.H - 0.02)
