extends Node2D
## Planeta: mapa kafelkowa, przedmioty, stworzenia, zasady przetrwania
## i wyzwalacze "pamięci mięśniowej".

const PlayerS = preload("res://scripts/player.gd")
const CreatureS = preload("res://scripts/creature.gd")
const CompanionS = preload("res://scripts/companion.gd")

signal ending_chosen(id: String)

const TS := 16
const W := 160
const H := 120
# Obszar aktu pierwszego: kotlina otoczona granią. Reszta mapy otwiera się,
# gdy bohater pierwszy raz nada sygnał.
const IN := Rect2i(32, 24, 96, 72)
const CHUNK := 12
enum T { GRASS, GRASS2, DUST, ROCK, ACID, CRYSTAL, RUIN, WALL, MUD, SCORCH, WATER, GATE, TREE }

const COL := {
	T.GRASS: Color("#2b5a55"), T.GRASS2: Color("#27504f"), T.DUST: Color("#6b5a4a"),
	T.ROCK: Color("#3a3550"), T.ACID: Color("#6fc144"), T.CRYSTAL: Color("#2f3f6a"),
	T.RUIN: Color("#55566a"), T.WALL: Color("#2c2c3c"), T.MUD: Color("#3d4a2e"),
	T.SCORCH: Color("#2a2422"), T.WATER: Color("#2f6f9a"), T.GATE: Color("#5a4a58"), T.TREE: Color("#4a3a7a"),
}

const CRASH_T := Vector2i(80, 60)
const PART_SPOTS := {"antenna": Vector2i(82, 32), "cell": Vector2i(42, 58), "modulator": Vector2i(78, 88)}
const MONO_SPOTS := [Vector2i(72, 35), Vector2i(44, 38), Vector2i(118, 64)]
const VENT_SPOTS := [Vector2i(88, 65), Vector2i(52, 76), Vector2i(108, 44), Vector2i(20, 22), Vector2i(140, 100)]
const POND_SPOTS := [Vector2i(70, 69), Vector2i(92, 51), Vector2i(63, 49), Vector2i(106, 74), Vector2i(24, 96), Vector2i(136, 30)]
const RELAY_SPOTS := [Vector2i(80, 8), Vector2i(10, 62), Vector2i(92, 112)]
const RELAY_NAMES := ["północ", "zachód", "południe"]
const WRECK_SPOTS := {1: Vector2i(18, 102), 3: Vector2i(144, 14)}
const CAMP_SPOT := Vector2i(146, 56)
const WALK := [T.GRASS, T.GRASS2, T.DUST, T.CRYSTAL, T.RUIN, T.MUD, T.SCORCH]
const SITE_OFFS := {"still": Vector2(-56, 64), "garden": Vector2(72, 44), "shelter": Vector2(-92, 6), "dryer": Vector2(-20, -74), "lab": Vector2(60, -72)}
const RELAY_COST := {"scrap": 2, "crystals": 2}

var tiles := PackedByteArray()
var items: Array = []
var creatures: Array = []
var player: Node2D
var companion: Node2D
var cam: Camera2D
var ents: Node2D
var items_layer: Node2D
var dark: ColorRect
var crash := Vector2.ZERO
var scan_t := 0.0
var fade := 1.0
var save_t := 0.0
var was_night := false
var acid_cd := 0.0
var low_warned := false
var choice_delay := 0.0
var force_press := false
var spark_cd := 0.0
var at_lab := false
var away_warned := false
var muse_t := 50.0
var maint_day := -1
var disaster: Dictionary = {}
var bio_t := 0.0
var skip_skills := false
var bait_cd := 0.0
var rain_t := 0.0
var rain_next := 150.0
var shot: Dictionary = {}
var explored := PackedByteArray()
var last_cell := Vector2i(-1, -1)
var map_dirty := true
var anim := 0.0


class Chunk extends Node2D:
	var world: Node
	var cx := 0
	var cy := 0
	func _draw() -> void:
		world.draw_chunk(self, cx, cy)


class ItemsLayer extends Node2D:
	var world: Node
	func _draw() -> void:
		world.draw_items(self)


class Capsule extends Node2D:
	func _draw() -> void:
		var t := Time.get_ticks_msec() * 0.001
		draw_rect(Rect2(-22, -3, 44, 8), Color(0, 0, 0, 0.35))
		# kadłub wbity pod kątem
		draw_colored_polygon(PackedVector2Array([Vector2(-20, 2), Vector2(-14, -18), Vector2(12, -24), Vector2(22, -8), Vector2(18, 3)]), Color("#b8c2cc"))
		draw_colored_polygon(PackedVector2Array([Vector2(-20, 2), Vector2(-17, -8), Vector2(20, -5), Vector2(18, 3)]), Color("#7d8794"))
		draw_colored_polygon(PackedVector2Array([Vector2(-8, -16), Vector2(6, -19), Vector2(10, -10), Vector2(-6, -8)]), Color("#1d3344"))
		draw_line(Vector2(-6, -15), Vector2(2, -9), Color("#6fd0e0"), 1.0)
		draw_line(Vector2(1, -17), Vector2(-2, -11), Color("#6fd0e0"), 1.0)
		draw_rect(Rect2(12, -14, 4, 3), Color("#e06a3a"))
		# maszt nadajnika
		draw_rect(Rect2(-13, -34, 2, 18), Color("#59616c"))
		var parts: int = Game.parts.size()
		if parts > 0:
			draw_rect(Rect2(-17, -36, 10, 2), Color("#ffb04a"))
		var on := int(t * 2.0) % 2 == 0
		var lamp := Color("#ff5a4a") if parts < 3 else Color("#5aff9a")
		if on:
			draw_rect(Rect2(-13, -37, 2, 2), lamp)
			draw_circle(Vector2(-12, -36), 5.0, Color(lamp.r, lamp.g, lamp.b, 0.18))
		# dym
		for i in 3:
			var k := fmod(t * 0.35 + i * 0.33, 1.0)
			draw_circle(Vector2(14 + sin(k * 6.0 + i) * 3.0, -16 - k * 26.0), 2.0 + k * 3.0, Color(0.5, 0.5, 0.55, 0.28 * (1.0 - k)))


func _ready() -> void:
	Game.world = self
	crash = Vector2(CRASH_T.x * TS + 8, CRASH_T.y * TS + 8)
	_generate()
	_place_items()
	for cy in range(0, H, CHUNK):
		for cx in range(0, W, CHUNK):
			var ch := Chunk.new()
			ch.world = self
			ch.cx = cx
			ch.cy = cy
			add_child(ch)
	items_layer = ItemsLayer.new()
	items_layer.world = self
	add_child(items_layer)
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	var cap := Capsule.new()
	cap.position = crash
	ents.add_child(cap)
	player = PlayerS.new()
	player.world = self
	player.position = crash + Vector2(0, 22)
	if Game.loaded and Game.player_pos != Vector2.ZERO:
		player.position = Game.player_pos
	ents.add_child(player)
	companion = CompanionS.new()
	companion.world = self
	companion.visible = false
	ents.add_child(companion)
	_spawn_creatures()
	cam = Camera2D.new()
	cam.zoom = Vector2(2, 2)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = W * TS
	cam.limit_bottom = H * TS
	cam.position = player.position
	add_child(cam)
	cam.make_current()
	_make_darkness()
	was_night = Game.is_night()
	if not Game.loaded:
		Game.add_fragment("f_wake")
		Game.say("Jednostko, odezwij się.")
		Game.say("Twój indeks pamięci jest uszkodzony. Umiejętności są na miejscu. Spis treści - nie.")
		Game.say("Nie wiem, co potrafisz. Ty też nie. Dowiemy się w praniu.")
		Game.say("Nadajnik kapsuły nie działa. Brakuje trzech części: anteny, ogniwa i modulatora. Rozrzuciło je przy lądowaniu.")
		Game.say("Na razie umiesz chodzić. To już coś. Reszta sama się znajdzie.")
	else:
		Game.say("Wznawiam zapis. Dzień %d. Jesteś cały. Mniej więcej." % Game.day)


# ---------------------------------------------------------------- mapa

func _generate() -> void:
	var n := FastNoiseLite.new()
	n.seed = 7
	n.frequency = 0.09
	var b := FastNoiseLite.new()
	b.seed = 21
	b.frequency = 0.03
	var tn := FastNoiseLite.new()
	tn.seed = 33
	tn.frequency = 0.16
	tiles.resize(W * H)
	for y in H:
		for x in W:
			var bx: float = (x - IN.position.x) + b.get_noise_2d(x, y) * 10.0
			var by: float = (y - IN.position.y) + b.get_noise_2d(x + 300.0, y + 300.0) * 10.0
			var v: float = n.get_noise_2d(x, y)
			var t: int = T.GRASS if v < 0.08 else T.GRASS2
			var rock := 0.36
			if bx < 28.0:
				t = T.DUST
				rock = 0.14
			elif bx > 66.0:
				t = T.CRYSTAL if v > -0.12 else T.GRASS2
				rock = 0.42
			elif by < 20.0:
				t = T.RUIN if v > -0.05 else T.GRASS
				rock = 0.5
				if (x % 7 == 0 or y % 6 == 0) and n.get_noise_2d(x * 3.0, y * 3.0) > 0.0:
					t = T.WALL
			elif by > 52.0:
				t = T.MUD
				rock = 0.5
				if v < -0.26:
					t = T.ACID
			if v > rock:
				t = T.ROCK
			elif (t == T.GRASS or t == T.GRASS2) and tn.get_noise_2d(x, y) > 0.4:
				t = T.TREE
			if x < 2 or y < 2 or x >= W - 2 or y >= H - 2:
				t = T.ROCK
			tiles[y * W + x] = t
	# miejsce katastrofy
	for y in range(CRASH_T.y - 7, CRASH_T.y + 8):
		for x in range(CRASH_T.x - 7, CRASH_T.x + 8):
			var d := Vector2(x - CRASH_T.x, y - CRASH_T.y).length()
			if d < 3.2:
				tiles[y * W + x] = T.SCORCH
			elif d < 7.0 and _is_block(tiles[y * W + x]):
				tiles[y * W + x] = T.GRASS
	# bruzda po lądowaniu
	for i in 9:
		tiles[(CRASH_T.y - 1 - i / 3) * W + CRASH_T.x + 3 + i] = T.SCORCH
	for pc in POND_SPOTS:
		for y in range(pc.y - 3, pc.y + 4):
			for x in range(pc.x - 4, pc.x + 5):
				if Vector2((x - pc.x) * 0.75, y - pc.y).length() < 2.7 and x > 2 and y > 2 and x < W - 3 and y < H - 3:
					tiles[y * W + x] = T.WATER
	# gwarantowane przejścia do kluczowych miejsc w kotlinie
	var spots: Array = []
	for k in PART_SPOTS:
		spots.append(PART_SPOTS[k])
	spots.append_array(MONO_SPOTS)
	for i in 3:
		spots.append(VENT_SPOTS[i])
	for s in spots:
		_carve(CRASH_T, s)
		_clear(s, 2)
	# ścieżki do czterech przełęczy i dalej, do wzgórz pod maszty
	var e := IN.end
	_carve(CRASH_T, Vector2i(80, IN.position.y + 2))
	_carve(CRASH_T, Vector2i(80, e.y - 4))
	_carve(CRASH_T, Vector2i(IN.position.x + 2, 60))
	_carve(CRASH_T, Vector2i(e.x - 4, 60))
	_carve(Vector2i(80, IN.position.y - 3), RELAY_SPOTS[0])
	_carve(Vector2i(IN.position.x - 3, 60), RELAY_SPOTS[1])
	_carve(Vector2i(80, e.y + 1), RELAY_SPOTS[2])
	_carve(Vector2i(e.x + 1, 60), VENT_SPOTS[4])
	for r in RELAY_SPOTS:
		_clear(r, 2)
	_clear(VENT_SPOTS[3], 2)
	_clear(VENT_SPOTS[4], 2)
	# wraki dawnych gałązek i obóz Gałązki-4
	_carve(RELAY_SPOTS[1], WRECK_SPOTS[1])
	_carve(RELAY_SPOTS[0], WRECK_SPOTS[3])
	_carve(Vector2i(e.x + 1, 60), CAMP_SPOT)
	_clear(WRECK_SPOTS[1], 2)
	_clear(WRECK_SPOTS[3], 2)
	_clear(CAMP_SPOT, 3)
	# grań wokół kotliny
	for y in range(IN.position.y, e.y):
		for x in range(IN.position.x, e.x):
			if x < IN.position.x + 2 or x >= e.x - 2 or y < IN.position.y + 2 or y >= e.y - 2:
				tiles[y * W + x] = T.ROCK
	var open: bool = Game.flags.has("first_sent")
	for g in gate_tiles():
		tiles[g.y * W + g.x] = T.DUST if open else T.GATE
	explored.resize(W * H)
	if Game.explored_b64 != "":
		var raw := Marshalls.base64_to_raw(Game.explored_b64)
		if raw.size() == W * H:
			explored = raw


func gate_tiles() -> Array:
	var out: Array = []
	var e := IN.end
	for dx in range(-1, 3):
		for dy in 2:
			out.append(Vector2i(80 + dx, IN.position.y + dy))
			out.append(Vector2i(80 + dx, e.y - 2 + dy))
			out.append(Vector2i(IN.position.x + dy, 60 + dx))
			out.append(Vector2i(e.x - 2 + dy, 60 + dx))
	return out


func open_gates() -> void:
	for g in gate_tiles():
		tiles[g.y * W + g.x] = T.DUST
	for ch in get_children():
		if ch is Chunk:
			ch.queue_redraw()
	map_dirty = true


func explore() -> void:
	var c := Vector2i(int(player.position.x / TS), int(player.position.y / TS))
	if c == last_cell:
		return
	last_cell = c
	var see := 9.5 + (3.0 * Game.tb("lens") if Game.knows("lens") else 0.0)
	for y in range(maxi(0, c.y - 14), mini(H, c.y + 15)):
		for x in range(maxi(0, c.x - 14), mini(W, c.x + 15)):
			if Vector2(x - c.x, y - c.y).length() < see:
				explored[y * W + x] = 1
	map_dirty = true


func explored_b64() -> String:
	return Marshalls.raw_to_base64(explored)


func map_image() -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	for y in H:
		for x in W:
			var i := y * W + x
			if explored[i] == 0:
				img.set_pixel(x, y, Color(0.05, 0.06, 0.1))
			else:
				var c: Color = COL[tiles[i]]
				img.set_pixel(x, y, c.lightened(0.12))
	map_dirty = false
	return img


func _is_block(t: int) -> bool:
	return t == T.ROCK or t == T.WALL or t == T.GATE or t == T.TREE


func _carve(a: Vector2i, b: Vector2i) -> void:
	var steps: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i in steps + 1:
		var k := float(i) / float(maxi(1, steps))
		var x := int(round(lerpf(a.x, b.x, k)))
		var y := int(round(lerpf(a.y, b.y, k)))
		for oy in 2:
			for ox in 2:
				_open(x + ox, y + oy)


func _clear(c: Vector2i, r: int) -> void:
	for y in range(c.y - r, c.y + r + 1):
		for x in range(c.x - r, c.x + r + 1):
			_open(x, y)


func _open(x: int, y: int) -> void:
	if x < 2 or y < 2 or x >= W - 2 or y >= H - 2:
		return
	var t: int = tiles[y * W + x]
	if t == T.ROCK or t == T.ACID:
		tiles[y * W + x] = T.DUST
	elif t == T.WALL:
		tiles[y * W + x] = T.RUIN
	elif t == T.TREE:
		tiles[y * W + x] = T.GRASS


func tile_at(p: Vector2) -> int:
	var tx := int(floor(p.x / TS))
	var ty := int(floor(p.y / TS))
	if tx < 0 or ty < 0 or tx >= W or ty >= H:
		return T.ROCK
	return tiles[ty * W + tx]


func _solid(px: float, py: float) -> bool:
	return _is_block(tile_at(Vector2(px, py)))


func blocked(p: Vector2) -> bool:
	return _solid(p.x - 4, p.y - 3) or _solid(p.x + 4, p.y - 3) or _solid(p.x - 4, p.y + 2) or _solid(p.x + 4, p.y + 2)


func move(p: Vector2, d: Vector2) -> Vector2:
	var q := Vector2(p.x + d.x, p.y)
	if not blocked(q):
		p = q
	q = Vector2(p.x, p.y + d.y)
	if not blocked(q):
		p = q
	return p


func free_spot_near(p: Vector2, dist: float) -> Vector2:
	for i in 24:
		var a := randf() * TAU
		var q := p + Vector2(cos(a), sin(a)) * dist
		if not blocked(q) and tile_at(q) != T.ACID:
			return q
	return p


func tpos(t: Vector2i) -> Vector2:
	return Vector2(t.x * TS + 8, t.y * TS + 8)


# ---------------------------------------------------------------- przedmioty

func _place_items() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 99
	for k in PART_SPOTS:
		_item("part", tpos(PART_SPOTS[k]), k)
	for i in MONO_SPOTS.size():
		_item("monolith", tpos(MONO_SPOTS[i]), i)
	for v in VENT_SPOTS:
		_item("vent", tpos(v), 0)
	# złom z wraku blisko kapsuły
	for off in [Vector2(-60, 30), Vector2(70, -40), Vector2(40, 70), Vector2(-80, -50)]:
		_item("scrap", crash + off, 0)
	_scatter("scrap", 20, rng, true, WALK, 8.0)
	_scatter("crystal", 14, rng, true, [T.CRYSTAL])
	_scatter("crystal", 6, rng, true, WALK)
	_item("crystal", crash + Vector2(110, 60), 0)
	_item("crystal", crash + Vector2(-120, 20), 0)
	for off in [Vector2(100, -20), Vector2(-110, 70), Vector2(30, 100)]:
		_item("herb", crash + off, 0)
	for off in [Vector2(-30, 95), Vector2(95, 95), Vector2(120, -70), Vector2(-100, -80)]:
		_item("stone", crash + off, 0)
	_scatter("herb", 18, rng, true, [T.GRASS, T.GRASS2, T.RUIN])
	_scatter("stone", 22, rng, true, [T.DUST, T.GRASS2, T.MUD])
	for sid in SITE_OFFS:
		_item("site", crash + SITE_OFFS[sid], sid)
	for i in RELAY_SPOTS.size():
		_item("relay", tpos(RELAY_SPOTS[i]), i)
	# za granią: bogatsze i groźniejsze
	_scatter("scrap", 16, rng, false, WALK)
	_scatter("crystal", 18, rng, false, WALK)
	_scatter("herb", 18, rng, false, [T.GRASS, T.GRASS2, T.RUIN])
	_scatter("stone", 18, rng, false, [T.DUST, T.GRASS2, T.MUD])
	# pajęcze sieci: w ruinach i na bagnach
	_scatter("web", 9, rng, true, [T.RUIN, T.MUD])
	_scatter("web", 12, rng, false, [T.RUIN, T.MUD, T.GRASS2])
	# nocne grzyby: widać je i da się je zebrać tylko po zmroku
	_scatter("shroom", 9, rng, true, [T.MUD, T.GRASS2])
	_scatter("shroom", 12, rng, false, [T.MUD, T.GRASS2, T.RUIN])
	for wn in WRECK_SPOTS:
		_item("wreck", tpos(WRECK_SPOTS[wn]), wn)
	_item("camp", tpos(CAMP_SPOT), 0)


func _rt(rng: RandomNumberGenerator, inner: bool) -> Vector2i:
	if inner:
		return Vector2i(rng.randi_range(IN.position.x + 3, IN.end.x - 4), rng.randi_range(IN.position.y + 3, IN.end.y - 4))
	for i in 200:
		var t := Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, H - 5))
		if not IN.has_point(t):
			return t
	return Vector2i(4, 4)


func _scatter(kind: String, count: int, rng: RandomNumberGenerator, inner: bool, allowed: Array, min_crash: float = 6.0) -> void:
	var placed := 0
	var guard := 0
	while placed < count and guard < 20000:
		guard += 1
		var t := _rt(rng, inner)
		var tt: int = tiles[t.y * W + t.x]
		if not allowed.has(tt) or Vector2(t - CRASH_T).length() < min_crash:
			continue
		_item(kind, tpos(t), 0)
		placed += 1


func _item(kind: String, pos: Vector2, data: Variant) -> void:
	var idx := items.size()
	items.append({"kind": kind, "pos": pos, "data": data, "taken": Game.taken.has(idx), "idx": idx})


func _spawn_creatures() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	# [rodzaj, ile, w kotlinie?, dozwolone kafle]
	var plan := [
		["skoczek", 11, true, [T.GRASS, T.GRASS2, T.CRYSTAL]],
		["cierniak", 7, true, [T.DUST, T.MUD]],
		["skoczek", 10, false, [T.GRASS, T.GRASS2, T.CRYSTAL]],
		["cierniak", 13, false, [T.DUST, T.MUD, T.RUIN]],
		["slimak", 5, true, [T.CRYSTAL]],
		["slimak", 7, false, [T.CRYSTAL, T.GRASS2]],
	]
	for row in plan:
		var kind: String = row[0]
		var allowed: Array = row[3]
		var inner: bool = row[2]
		var n := 0
		var guard := 0
		while n < int(row[1]) and guard < 8000:
			guard += 1
			var t := _rt(rng, inner)
			var tt: int = tiles[t.y * W + t.x]
			if not allowed.has(tt) or Vector2(t - CRASH_T).length() < 11.0:
				continue
			if kind == "cierniak" and inner and tt == T.DUST and t.x > IN.position.x + 30:
				continue
			var c := CreatureS.new()
			c.world = self
			c.setup(kind, tpos(t))
			ents.add_child(c)
			creatures.append(c)
			n += 1


# ---------------------------------------------------------------- pętla gry

func _process(delta: float) -> void:
	anim += delta
	fade = maxf(0.0, fade - delta * 0.5)
	if Input.is_action_just_pressed("journal") and not Game.choice_open and not Game.lab_open:
		Game.journal_open = not Game.journal_open
		Game.map_open = false
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("map") and Game.has("map") and not Game.choice_open and not Game.lab_open and not Game.journal_open:
		Game.map_open = not Game.map_open
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("pause"):
		if Game.journal_open or Game.map_open:
			Game.journal_open = false
			Game.map_open = false
		elif not Game.choice_open and not Game.lab_open and not Game.tune_open and choice_delay <= 0.0:
			Game.paused = not Game.paused
			Sfx.play("ui_select")
	if Game.journal_open or Game.choice_open or Game.paused or Game.lab_open or Game.map_open or Game.tune_open:
		return
	choice_delay = maxf(0.0, choice_delay - delta)
	Game.play_time += delta
	Game.tod += delta / Game.DAY_LEN
	if Game.tod >= 1.0:
		Game.tod -= 1.0
		Game.day += 1
		Sfx.play("dawn")
		Game.say("Świt. Dzień %d." % Game.day)

	player.tick(delta)
	for c in creatures:
		c.tick(delta)
	companion.tick(delta)
	cam.position = cam.position.lerp(player.position + Vector2(0, -6), minf(1.0, 6.0 * delta))

	_pickups()
	_interaction()
	_survival(delta)
	_skills_input()
	_day_night()
	_production(delta)

	scan_t = maxf(0.0, scan_t - delta)
	items_layer.queue_redraw()
	_update_darkness()
	save_t += delta
	if save_t > 30.0:
		save_t = 0.0
		Game.save_game()
	Sfx.music("amb_night" if Game.is_night() else "amb_day")


func _pickups() -> void:
	for it in items:
		if it["taken"]:
			continue
		var kind: String = it["kind"]
		if kind == "monolith" or kind == "vent" or kind == "site" or kind == "relay" or kind == "wreck" or kind == "camp":
			continue
		if kind == "shroom" and Game.darkness() < 0.5:
			continue
		var pos: Vector2 = it["pos"]
		if pos.distance_to(player.position) > 11.0:
			continue
		it["taken"] = true
		Game.taken.append(it["idx"])
		match kind:
			"scrap":
				Game.gain("tech")
				Game.scrap += 1
				Sfx.play("pickup_scrap")
				if Game.once("first_scrap"):
					Game.say("Złom z poszycia. Zanieś go do kapsuły, zobaczymy, co z nim zrobisz.")
			"crystal":
				Game.gain("tech")
				Game.crystals += 1
				Sfx.play("pickup_crystal")
				if Game.once("first_crystal"):
					Game.say("Kryształ trzyma ładunek. Możesz go rozładować w siebie, kiedy zabraknie ci energii.")
			"herb":
				Game.gain("herb")
				Game.herbs += 1
				Sfx.play("pickup_herb")
				if Game.once("first_herb"):
					Game.say("Czerwone ziele. Pachnie ostro. Nie wiem, po co je zerwałeś. Ty też nie, prawda?")
				if Game.herbs >= 3 and not Game.has("herbal"):
					player.frozen = 1.5
					Game.unlock("herbal")
			"shroom":
				Game.shroom += 1
				Game.gain("herb")
				Sfx.play("pickup_herb")
				if Game.once("first_shroom"):
					Game.say("Grzyb, który świeci tylko nocą. Za dnia go nie widać. Sprawdzałam: za dnia go tam po prostu nie ma.")
			"web":
				Game.gain("silk")
				Game.silk += 1
				Sfx.play("pickup_herb")
				if Game.once("first_web"):
					Game.say("Pajęcza nić. Cienka, a nie pęka. I przewodzi prąd. Tutejsze pająki przędą kable.")
			"stone":
				Game.gain("stone")
				Game.stone += 1
				Sfx.play("pickup_stone")
				if Game.once("first_stone"):
					Game.say("Kamień. Ważysz go w dłoni, jakbyś wiedział, do czego służy. Wokół kapsuły są znaczniki. Sprawdź je.")
			"part":
				var pid: String = it["data"]
				Game.parts.append(pid)
				Sfx.play("pickup_part")
				Game.banner.emit("part", "#part %d/3" % Game.parts.size())
				Game.add_fragment("f_part%d" % Game.parts.size())
				if Game.parts.size() >= 3:
					Game.say("To wszystkie trzy. Wróć do kapsuły.")
					Game.say("Jednostko. Powinieneś o czymś wiedzieć, zanim cokolwiek nadasz.")
					Game.add_fragment("f_index")
				else:
					Game.say("Część nadajnika. Zostało: %d." % (3 - Game.parts.size()))
				Game.save_game()


func _near_item(kind: String, r: float) -> Dictionary:
	for it in items:
		if it["kind"] == kind and not it["taken"]:
			var pos: Vector2 = it["pos"]
			if pos.distance_to(player.position) < r:
				return it
	return {}


func _interaction() -> void:
	Game.prompt = ""
	var press: bool = (Input.is_action_just_pressed("interact") or force_press) and player.frozen <= 0.0
	force_press = false
	var mono := _near_item("monolith", 22.0)
	if not mono.is_empty():
		var mi: int = mono["data"]
		var read: bool = Game.monoliths.has(mi)
		Game.prompt = "@E #monolith #check" if read else "@E #monolith"
		if press:
			_touch_monolith(mi)
		return
	skip_skills = false
	var wr := _near_item("wreck", 26.0)
	if not wr.is_empty():
		_wreck(wr["data"], press)
		return
	if not _near_item("camp", 28.0).is_empty():
		_camp(press)
		return
	var site := _near_item("site", 20.0)
	if not site.is_empty() and site["data"] == "lab" and not Game.has("method"):
		site = {}
	if not site.is_empty():
		_site(site["data"], press)
		return
	var rel := _near_item("relay", 22.0)
	if not rel.is_empty():
		_relay(rel["data"], press)
		return
	if crash.distance_to(player.position) < 30.0:
		if Game.parts.size() >= 3 and Game.has("repair"):
			if not Game.flags.has("transmitter_built"):
				Game.prompt = "@E #part #arrow #signal"
			elif Game.signal_pct() >= 100:
				Game.prompt = "@E #signal #ark #check"
			else:
				Game.prompt = "@E #signal"
		else:
			Game.prompt = "@E #capsule"
		if press and choice_delay <= 0.0:
			_use_capsule()
		return
	if tile_at(player.position) == T.WATER:
		if not Game.has("filter"):
			Game.prompt = "@E #water"
			if press:
				player.frozen = 1.5
				Game.water = mini(Game.water_cap(), Game.water + 1)
				Game.gain("water")
				Sfx.play("water")
				Game.unlock("filter")
		else:
			Game.prompt = "@E #water %d/%d" % [Game.water, Game.water_cap()]
			if press:
				if Game.water >= Game.water_cap():
					Game.say("Zbiornik pełny.")
				else:
					Game.water += 1
					Game.gain("water")
					Sfx.play("water")


func _wreck(wn: int, press: bool) -> void:
	var flag := "wreck_%d" % wn
	if Game.flags.has(flag):
		Game.prompt = "#capsule #check"
		return
	Game.prompt = "@E #capsule #question"
	if not press:
		return
	Game.flags[flag] = true
	player.frozen = 1.4
	Sfx.play("monolith")
	Game.add_fragment("f_wreck%d" % wn)
	Game.scrap += 4
	Game.crystals += 2
	Game.gain("tech", 3)
	if wn == 1:
		Game.say("Kapsuła numer jeden. Rejestr mówi: utracona przy lądowaniu. Rejestr kłamie, ktoś tu mieszkał ponad rok.")
		Game.say("Czterysta dwanaście kresek. Potem się znudził albo skończył mu się paznokieć.", "O-LIVE")
	else:
		Game.say("Kapsuła numer trzy. Zamknięta od środka. Zasilanie wciąż działa.")
		Game.say("Jednostko... ona ma twoją twarz. Nie podobną. Twoją.")
		Game.say("Przystojny. Szkoda, że nie żyje. Albo żyje. Trudno powiedzieć, on też nie mruga.", "O-LIVE")
	Game.say("Zabrałeś, co się dało: złom i dwa kryształy.")
	Game.save_game()


func _camp(press: bool) -> void:
	if Game.flags.has("g4_taken") or Game.flags.has("g4_left"):
		Game.prompt = "#camp #check"
		return
	if not Game.flags.has("camp_seen"):
		Game.prompt = "@E #camp #question"
		if press:
			Game.flags["camp_seen"] = true
			player.frozen = 1.6
			Sfx.play("monolith")
			Game.add_fragment("f_camp")
			Game.say("To on. Gałązka-4. Wyłączył się sam, dawno temu. Ogniwo ma wciąż prawie pełne.")
			Game.say("Możesz mu je wyjąć. Miałbyś o jedną trzecią więcej energii. On już go nie potrzebuje.")
			Game.say("Albo możesz go zostawić. Nie umiem ci powiedzieć, co jest słuszne. Nie mam tego w spisie.")
			Game.save_game()
		return
	# wybór: zostawić go w spokoju (E) albo wyjąć mu ogniwo (F)
	Game.prompt = "@E #hand      @F #energy ++30%"
	skip_skills = true
	if press:
		Game.flags["g4_left"] = true
		player.frozen = 1.6
		player.hand_out = 2.5
		Game.add_fragment("f_rest")
		Game.crystals += 2
		Game.silk += 2
		Sfx.play("pestka_chirp")
		Game.say("Zostawiłeś go. Świecące małe przyniosły ci coś i położyły u stóp. Chyba podziękowały.")
		Game.save_game()
	elif Input.is_action_just_pressed("crystal") and player.frozen <= 0.0:
		Game.flags["g4_taken"] = true
		player.frozen = 1.6
		Game.add_fragment("f_take")
		Game.energy = Game.energy_cap()
		companion.gift_t = -300.0
		Sfx.play("use_crystal")
		Game.say("Ogniwo wpięte. Pojemność: plus trzydzieści procent. Świecące małe odeszły od ciebie na długość rzutu.")
		Game.say("Było jeszcze ciepłe. Mówi się: po kimś ciepłe posłanie. Ja mam po kimś ciepłe serce.", "O-LIVE")
		Game.save_game()


func _site(sid: String, press: bool) -> void:
	var st: Dictionary = Game.STRUCTS[sid]
	var cost: Dictionary = st["cost"]
	if Game.broken.has(sid):
		var mc: Dictionary = Game.maint_cost(sid)
		Game.prompt = "@E #wrench #%s   %s" % [sid, Game.cost_icons(mc)]
		if press:
			if not Game.can_pay(mc):
				Game.say("%s: %s. Potrzeba: %s." % [st["name"], Game.MAINT[sid]["what"], Game.cost_text(mc)])
			else:
				Game.pay(mc)
				Game.broken.erase(sid)
				Game.gain("build")
				Game.maint[sid] = Game.day + randi_range(Game.MAINT_MIN_DAYS, Game.MAINT_MAX_DAYS)
				player.frozen = 1.4
				Sfx.play("repair")
				Game.say(Game.MAINT[sid]["done"], "O-LIVE")
				Game.save_game()
		return
	if Game.built.has(sid):
		match sid:
			"still":
				Game.prompt = "@E #still #arrow #water %d" % int(Game.stock["still"])
			"garden":
				Game.prompt = "@E #garden #arrow #herb %d" % int(Game.stock["garden"])
			"shelter":
				Game.prompt = "@E #shelter #moon #arrow #sun" if Game.darkness() > 0.3 else "#shelter #check"
			"dryer":
				Game.prompt = "#dryer #check"
			"lab":
				if Game.research_id != "":
					Game.prompt = "@E #flask #%s #hourglass %d" % [Game.research_id, int(ceil(Game.research_t))]
				else:
					Game.prompt = "@E #flask"
		if press:
			_use_struct(sid)
		return
	if not Game.has("build"):
		Game.prompt = "@E #flag #question"
		if Game.stone >= 3 or Game.can_pay(cost):
			player.frozen = 1.8
			Game.unlock("build")
		elif press:
			Game.say("Znacznik geodezyjny. Kapsuła wystrzeliła cztery przy lądowaniu. Coś tu miało stanąć. Nie wiem co.")
		return
	Game.prompt = "@E #build #%s   %s" % [sid, Game.cost_icons(cost)]
	if not press:
		return
	if not Game.can_pay(cost):
		Game.say("%s: brakuje surowców. Potrzeba: %s." % [st["name"], Game.cost_text(cost)])
		return
	Game.pay(cost)
	Game.built.append(sid)
	Game.gain("build", 2)
	Game.ruins.erase(sid)
	if Game.next_disaster == 0:
		Game.next_disaster = Game.day + randi_range(Game.DISASTER_FIRST[0], Game.DISASTER_FIRST[1])
	Game.maint[sid] = Game.day + randi_range(Game.MAINT_MIN_DAYS, Game.MAINT_MAX_DAYS)
	player.frozen = 1.6
	Sfx.play("build")
	Game.banner.emit(sid, "#house %d%%" % Game.readiness())
	if sid == "garden":
		Game.add_fragment("f_cargo")
		Game.say("Jednostko, twoja klatka piersiowa jest otwarta. Zamknij ją. Powoli.")
	if sid == "dryer":
		Game.say("Cierniaki nie podejdą teraz do osady. Tego zapachu nie znoszą.")
	if sid == "shelter":
		Game.say("Dach. Nocą możesz tu przeczekać do świtu.")
	if Game.readiness() >= 100 and not Game.fragments.has("f_ready"):
		Game.add_fragment("f_ready")
		Game.say("Woda, ogród, dach, spiżarnia. Osada gotowa. Nie wiem, dla kogo. Ty wiesz?")
	Game.save_game()


func lab_pick(id: String) -> void:
	if id == "close":
		Game.lab_open = false
		choice_delay = 0.4
		return
	if id == "craft_oil":
		if Game.herbs >= 2:
			Game.herbs -= 2
			Game.oil += 1
			Sfx.play("oil")
		return
	var r: Dictionary = Game.RESEARCH[id]
	if Game.research_id != "" or Game.knows(id) or not Game.can_pay(r["cost"]):
		return
	Game.pay(r["cost"])
	Game.research_id = id
	Game.research_dec = 0
	Game.research_t = float(r["time"])
	Sfx.play("build")
	Game.say("Badanie rozpoczęte: %s. To nie zapis, więc nie zrobi się samo. Musisz przy tym stać." % r["name"])
	Game.say("Dobrze. Postoję i popatrzę, jak coś się rozkłada. Mam do tego talent.", "O-LIVE")
	Game.lab_open = false
	choice_delay = 0.4
	Game.save_game()


func tune_pick(side: int) -> void:
	var id: String = Game.research_id
	Game.tune_open = false
	choice_delay = 0.4
	if id == "":
		return
	if not Game.tune.has(id):
		Game.tune[id] = [0, 0]
	Game.tune[id][side] = int(Game.tune[id][side]) + 1
	Game.research_dec += 1
	Sfx.play("ui_confirm")
	if Game.research_dec == 2:
		Game.say("Wybrałem. Nie wiem, czy dobrze. Pierwszy raz mogę się pomylić po swojemu.", "O-LIVE")


func _research_tick(delta: float) -> void:
	at_lab = false
	if Game.research_id == "":
		return
	at_lab = Game.works("lab") and (crash + SITE_OFFS["lab"]).distance_to(player.position) < 46.0
	if not at_lab:
		if Game.research_t > 1.0 and not away_warned and (crash + SITE_OFFS["lab"]).distance_to(player.position) > 120.0:
			away_warned = true
			Game.say("Odszedłeś od pracowni. Badanie stoi. Próbki poczekają, najwyżej coś z nich wyrośnie.")
		return
	away_warned = false
	var total: float = Game.RESEARCH[Game.research_id]["time"]
	var left: float = Game.research_t / total
	if (Game.research_dec == 0 and left <= 0.66) or (Game.research_dec == 1 and left <= 0.33):
		Game.tune_open = true
		choice_delay = 0.35
		Sfx.play("ui_confirm")
		if Game.once("tune_first"):
			Game.say("Próbka zachowuje się dwojako. Musisz wybrać, w którą stronę ją pchnąć. Nie ma złej odpowiedzi. Chyba.")
		return
	Game.research_t -= delta
	if Game.research_t > 0.0:
		return
	var id: String = Game.research_id
	var r: Dictionary = Game.RESEARCH[id]
	Game.research_id = ""
	Game.known.append(id)
	Sfx.play("skill_unlock")
	Game.banner.emit(id, "#flask #check")
	Game.msg_queue.push_front({"who": "O-LIVE", "text": r["info"]})
	match id:
		"oil":
			Game.add_fragment("f_oil")
			Game.oil += 1
			Game.say("Pierwsza porcja oliwy gotowa. Tego odkrycia nie ma w żadnym zapisie. Jest twoje.")
		"blade", "acidblade":
			Game.say("Ostrze. Pestka obwąchała je i odeszła na drugi koniec osady.")
		"spark":
			Game.say("Tarcza, która nikogo nie rani. Podoba mi się, jak myślisz.")
		"panels":
			Game.say("Panele stoją przy pracowni. W osadzie już nie zabraknie ci energii, nawet nocą, dopóki bank ma zapas.")
			Game.say("Wgrano ci skórę, która łapie słońce. Ty zbudowałeś coś lepszego. Zapisuję to pod twoim imieniem.")
	Game.save_game()


func _use_struct(sid: String) -> void:
	match sid:
		"lab":
			choice_delay = 0.35
			Game.lab_open = true
		"still":
			var n := mini(int(Game.stock["still"]), Game.water_cap() - Game.water)
			if n <= 0:
				Game.say("Nic do zebrania albo zbiornik pełny.")
			else:
				Game.water += n
				Game.gain("water", n)
				Game.stock["still"] = float(Game.stock["still"]) - n
				Sfx.play("water")
		"garden":
			var g := int(Game.stock["garden"])
			if g <= 0:
				Game.say("Ziele jeszcze rośnie.")
			else:
				Game.herbs += g
				Game.gain("herb", g)
				Game.stock["garden"] = float(Game.stock["garden"]) - g
				Sfx.play("pickup_herb")
		"shelter":
			if Game.darkness() > 0.3:
				fade = 1.0
				Game.tod = 0.0
				Game.day += 1
				Game.energy = maxf(Game.energy, 70.0)
				was_night = false
				Sfx.play("dawn")
				Game.say("Świt. Dzień %d. Przeczekałeś noc pod dachem." % Game.day)
				Game.save_game()
			else:
				Game.say("Za dnia nie ma na co czekać.")


func _relay(ri: int, press: bool) -> void:
	if Game.relays.has(ri):
		Game.prompt = "#mast #check"
		return
	if Game.message == "" or Game.message == "silence":
		Game.prompt = "#hill"
		if Game.once("hill_%d" % ri):
			Game.say("Wysoko. Dobry punkt na antenę, gdybyśmy mieli co nadawać.")
		return
	if not Game.has("relay"):
		player.frozen = 1.6
		Game.unlock("relay")
		return
	Game.prompt = "@E #build #mast   %s" % Game.cost_icons(RELAY_COST)
	if not press:
		return
	if not Game.can_pay(RELAY_COST):
		Game.say("Na maszt potrzeba: %s." % Game.cost_text(RELAY_COST))
		return
	Game.pay(RELAY_COST)
	Game.gain("build", 2)
	Game.gain("tech", 2)
	Game.relays.append(ri)
	player.frozen = 1.6
	Sfx.play("build")
	Game.banner.emit("mast", "#mast %d/3  #signal %d%%" % [Game.relays.size(), Game.signal_pct()])
	Game.say("Maszt stoi. Moc sygnału: %d%%." % Game.signal_pct())
	var nb: Dictionary = Game.NEIGHBORS[mini(Game.relays.size(), Game.NEIGHBORS.size()) - 1]
	Sfx.play("signal_in")
	Game.say("Czekaj. Odbieram coś. To nie Arka.")
	for ln in nb["lines"]:
		Game.say(ln, nb["who"])
	if Game.relays.size() == 1:
		Game.add_fragment("f_neighbors")
		Game.say("Gałązki w rejestrze oznaczone jako »utracone«. One żyją. Są w tym samym układzie co my.")
	if Game.signal_pct() >= 100:
		Game.say("Sygnał się przebił. Arka odpowiada. Wróć do kapsuły, kiedy będziesz gotów ją usłyszeć.")
		Game.say("Możesz jeszcze zmienić wiadomość. Albo dokończyć osadę. Odpowiedź poczeka.")
	Game.save_game()


func _tooltip(delta: float) -> void:
	## Ustala, czemu android się przygląda (Game.tip), i uczy go przez patrzenie.
	var p: Vector2 = player.position
	var key := ""
	var best := 54.0
	for c in creatures:
		var d: float = c.position.distance_to(p)
		if d < best:
			best = d
			key = c.kind
	if companion.visible and companion.position.distance_to(p) < minf(best, 46.0):
		key = "pestka"
	if key != "":
		bio_t += delta
		if bio_t >= 6.0 / Game.tb("herd"):
			bio_t = 0.0
			Game.gain("bio")
	else:
		var bd := 30.0
		for it in items:
			if it["taken"]:
				continue
			var ip: Vector2 = it["pos"]
			var d2 := ip.distance_to(p)
			if d2 >= bd:
				continue
			var kind: String = it["kind"]
			if kind == "site":
				var sid: String = it["data"]
				if sid == "lab" and not Game.has("method") and not Game.built.has("lab"):
					continue
				kind = sid if Game.built.has(sid) else "flag"
			elif kind == "relay":
				kind = "mast" if Game.relays.has(it["data"]) else "hill"
			elif kind == "shroom" and Game.darkness() < 0.5:
				continue
			bd = d2
			key = kind
		if key == "" and crash.distance_to(p) < 36.0:
			key = "capsule"
		if key == "":
			var tt := tile_at(p)
			if tt == T.WATER:
				key = "water"
			elif tt == T.ACID:
				key = "acid"
	Game.tip = key


func _disaster_tick(delta: float) -> void:
	if disaster.is_empty():
		if Game.next_disaster > 0 and Game.day >= Game.next_disaster and Game.built.size() > 0 and player.frozen <= 0.0:
			var sid: String = Game.built[randi() % Game.built.size()]
			var kind := "worm"
			if sid == "dryer" or sid == "garden" or (sid == "lab" and randf() < 0.5):
				kind = "fire"
			disaster = {"sid": sid, "kind": kind, "t": 0.0, "done": false}
			Game.next_disaster = Game.day + randi_range(Game.DISASTER_NEXT[0], Game.DISASTER_NEXT[1])
			Sfx.play("crash" if kind == "worm" else "acid_sizzle")
		return
	disaster["t"] = float(disaster["t"]) + delta
	var dt: float = disaster["t"]
	var dsid: String = disaster["sid"]
	if disaster["kind"] == "worm" and dt < 2.6:
		cam.offset = Vector2(randf_range(-3, 3), randf_range(-3, 3))
	else:
		cam.offset = Vector2.ZERO
	if dt >= 1.5 and not disaster["done"]:
		disaster["done"] = true
		Game.built.erase(dsid)
		Game.broken.erase(dsid)
		Game.maint.erase(dsid)
		if Game.stock.has(dsid):
			Game.stock[dsid] = 0.0
		if not Game.ruins.has(dsid):
			Game.ruins.append(dsid)
		var lines: Array = Game.DISASTER_LINES[disaster["kind"]]
		Game.say(lines[0] % Game.STRUCTS[dsid]["name"])
		Game.say(lines[1], "O-LIVE")
		if dsid == "lab" and Game.research_id != "":
			Game.say("Badanie przepadło razem z pracownią. To, co już wiesz, zostaje w tobie.")
			Game.research_id = ""
		Game.save_game()
	if dt > 4.5:
		disaster = {}
		cam.offset = Vector2.ZERO


func _draw_disaster(ci: CanvasItem) -> void:
	if disaster.is_empty():
		return
	var pos: Vector2 = crash + SITE_OFFS[disaster["sid"]]
	var dt: float = disaster["t"]
	if disaster["kind"] == "worm":
		var rise := clampf(dt / 1.2, 0.0, 1.0) * clampf((4.5 - dt) / 1.2, 0.0, 1.0)
		ci.draw_circle(pos + Vector2(0, 4), 14.0, Color("#1b1410"))
		for i in 8:
			var k := float(i) / 7.0
			var seg := pos + Vector2(sin(dt * 4.0 + i * 0.7) * 5.0 * k, 4.0 - rise * 54.0 * k)
			ci.draw_circle(seg, 9.0 - k * 2.0, Color("#6a4a3a") if i % 2 == 0 else Color("#8a5a3a"))
		var head := pos + Vector2(sin(dt * 4.0 + 4.9) * 5.0, 4.0 - rise * 54.0)
		ci.draw_circle(head, 7.0, Color("#2a1420"))
		for i in 6:
			var a := i * 1.047 + dt * 2.0
			ci.draw_rect(Rect2(head.x + cos(a) * 5.0 - 1, head.y + sin(a) * 5.0 - 1, 2, 2), Color("#f0e8e0"))
		for i in 6:
			var k2 := fmod(dt * 1.5 + i * 0.17, 1.0)
			ci.draw_rect(Rect2(pos.x + cos(i * 1.1) * (10.0 + k2 * 22.0), pos.y - k2 * 26.0 + k2 * k2 * 30.0, 2, 2), Color("#57483b"))
	else:
		var fade_out := clampf((4.5 - dt) / 1.0, 0.0, 1.0)
		for i in 12:
			var k3 := fmod(dt * 1.8 + i * 0.083, 1.0)
			var fx := pos.x - 12.0 + (i * 7 % 24)
			ci.draw_circle(Vector2(fx + sin(dt * 9.0 + i) * 2.0, pos.y + 4.0 - k3 * 30.0), (6.0 - k3 * 5.0), Color(1.0, 0.45 + k3 * 0.45, 0.15, 0.85 * (1.0 - k3) * fade_out))
		for i in 5:
			var k4 := fmod(dt * 0.6 + i * 0.2, 1.0)
			ci.draw_circle(Vector2(pos.x + sin(k4 * 6.0 + i) * 6.0, pos.y - 20.0 - k4 * 40.0), 3.0 + k4 * 5.0, Color(0.2, 0.2, 0.22, 0.4 * (1.0 - k4) * fade_out))


func _maintenance() -> void:
	if Game.day == maint_day:
		return
	maint_day = Game.day
	for sid in Game.built:
		if not Game.MAINT.has(sid) or Game.broken.has(sid):
			continue
		if not Game.maint.has(sid):
			Game.maint[sid] = Game.day + randi_range(Game.MAINT_MIN_DAYS, Game.MAINT_MAX_DAYS)
		elif Game.day >= int(Game.maint[sid]):
			Game.broken.append(sid)
			Game.say("%s wymaga przeglądu: %s. Do tego czasu nie działa." % [Game.STRUCTS[sid]["name"], Game.MAINT[sid]["what"]])
			if Game.once("maint_first"):
				Game.say("Nikt mi nie mówił, że dom trzeba karmić. Jak zwierzę. Tylko nie można go potem zjeść.", "O-LIVE")


func _muse(delta: float) -> void:
	## Co jakiś czas O-LIVE komentuje to, na co patrzy. Po swojemu.
	muse_t -= delta
	if muse_t > 0.0 or Game.msg_queue.size() > 0 or player.frozen > 0.0:
		return
	muse_t = randf_range(40.0, 75.0)
	var p: Vector2 = player.position
	var ctx: Array = []
	for c in creatures:
		if c.position.distance_to(p) < 80.0:
			ctx.append(c.kind)
			break
	if Game.bonded and companion.visible and companion.position.distance_to(p) < 45.0:
		ctx.append("pestka")
	for kind in ["herb", "crystal", "web", "monolith", "vent"]:
		if not _near_item(kind, 46.0).is_empty():
			ctx.append(kind)
	if tile_at(p) == T.WATER:
		ctx.append("water")
	if at_lab:
		ctx.append("lab")
	elif crash.distance_to(p) < 60.0:
		ctx.append("capsule")
	if Game.built.size() > 0 and crash.distance_to(p) < 140.0:
		ctx.append("settlement")
	if Game.is_night():
		ctx.append("night")
	ctx.append("any")
	ctx.shuffle()
	for k in ctx:
		var pool: Array = Game.MUSINGS[k]
		for i in pool.size():
			if Game.once("muse_%s_%d" % [k, i]):
				Game.say(pool[i], "O-LIVE")
				if randf() < 0.35:
					Game.say(Game.NOA_REACTS[randi() % Game.NOA_REACTS.size()])
				return


func _production(delta: float) -> void:
	_tooltip(delta)
	_maintenance()
	_disaster_tick(delta)
	_muse(delta)
	if Game.works("still"):
		Game.stock["still"] = minf(4.0, float(Game.stock["still"]) + delta / 30.0 * _hydro())
	if Game.works("garden"):
		Game.stock["garden"] = minf(4.0, float(Game.stock["garden"]) + delta / 45.0 * _hydro())
	_research_tick(delta)
	Game.oil_t = maxf(0.0, Game.oil_t - delta)
	spark_cd = maxf(0.0, spark_cd - delta)
	bait_cd = maxf(0.0, bait_cd - delta)
	if not shot.is_empty():
		shot["t"] = float(shot["t"]) + delta
		if float(shot["t"]) > 0.25:
			shot = {}
	if not Game.has("method") and Game.water > 0 and Game.herbs > 0 and Game.stone > 0 and player.frozen <= 0.0:
		player.frozen = 2.0
		Game.unlock("method")
		Game.say("Przy kapsule jest miejsce na pracownię. Piąty znacznik: kamień 4, złom 2.")
	explore()


func _hydro() -> float:
	return 2.0 * Game.ta("hydro") if Game.knows("hydro") else 1.0


func safe_zone() -> bool:
	## Osada z suszarnią albo schronieniem: drapieżniki trzymają się z daleka.
	if not (Game.works("dryer") or Game.works("shelter")):
		return false
	return crash.distance_to(player.position) < 140.0 * Game.tb("incense") * Game.ta("resonator")


func _touch_monolith(mi: int) -> void:
	Sfx.play("monolith")
	if not Game.has("decode"):
		player.frozen = 1.5
		Game.unlock("decode")
	if not Game.monoliths.has(mi):
		Game.monoliths.append(mi)
		Game.add_fragment("f_mono%d" % Game.monoliths.size())
		if Game.monoliths.size() == 1:
			Game.say("Ktoś tu był przed tobą. Zapisuję to w twoim dzienniku.")
		elif Game.monoliths.size() == 3:
			Game.say("Współrzędne. Sprawdzam... tam naprawdę jest pusty ląd.")
		Game.save_game()
	else:
		Game.say("Kamień milczy. Wszystko, co mówił, masz już w dzienniku.")


func _use_capsule() -> void:
	if not Game.has("repair"):
		if Game.scrap > 0:
			player.frozen = 1.8
			Sfx.play("repair")
			Game.unlock("repair")
		else:
			Game.say("Nadajnik milczy. Przynieś mi cokolwiek metalowego, chcę coś sprawdzić.")
		return
	if Game.parts.size() < 3:
		Game.say("Części nadajnika: %d/3. Bez kompletu nic nie nadamy." % Game.parts.size())
		return
	if Game.once("transmitter_built"):
		Sfx.play("repair")
		Game.say("Nadajnik sprawny. Będzie nadawał w kółko to, co mu każesz. Co nadajemy?")
	choice_delay = 0.35
	Game.choice_open = true


func choose_ending(id: String) -> void:
	Game.choice_open = false
	choice_delay = 0.4
	match id:
		"back":
			return
		"await":
			Sfx.play("transmit")
			ending_chosen.emit(Game.message)
			return
		"stone":
			Game.stone -= 3
			ending_chosen.emit("silence")
			return
	var first: bool = Game.message == ""
	Game.message = id
	if id == "silence":
		Game.say("Nadajnik wyłączony. Nikt nas nie usłyszy. Możesz to jeszcze zmienić.")
		Game.say("Gałązka-4 postawiła trzy kamienie. Gdybyś chciał dostawić czwarty, przynieś tu trzy kamienie.")
	else:
		Sfx.play("transmit")
		if Game.once("first_sent"):
			Game.say("Nadano. Czekam na potwierdzenie odbioru.")
			Game.say("...")
			Game.say("Brak potwierdzenia. Pole kryształów rozprasza sygnał. Na orbitę dociera %d%% mocy." % Game.signal_pct())
			Game.say("Nie wiem, czy ktokolwiek to usłyszał. Zaznaczam na skanie trzy wzgórza. Maszt na każdym i się przebijemy.")
			Game.say("To potrwa. Znaczniki wokół kapsuły wciąż czekają. Twoje ręce chyba wiedzą, co z nimi zrobić.")
			Game.add_fragment("f_static")
			scan_t = 7.0
			open_gates()
			Sfx.play("crash", -6.0)
			Game.unlock("map")
			Game.say("Impuls nadajnika skruszył zwietrzałą skałę w czterech przełęczach grani. Kotlina jest otwarta.")
			Game.say("Za granią jest więcej wszystkiego. Także cierniaków.")
		elif not first:
			Game.say("Zmieniono nadawaną wiadomość. Moc sygnału: %d%%." % Game.signal_pct())
	Game.save_game()


func _survival(delta: float) -> void:
	var night := Game.is_night()
	var drain := 0.5 if player.moving else 0.3
	if Game.oil_t > 0.0 and player.moving:
		drain = 0.33
	if Game.knows("cooler") and Game.water > 0 and player.moving:
		drain *= 0.8 * (2.0 - Game.ta("cooler"))
	if night:
		drain += 0.45
		if Game.knows("moss"):
			drain -= 0.12 * Game.tb("moss")
		if Game.knows("herd"):
			var warm := 0
			for c in creatures:
				if c.kind == "skoczek" and c.position.distance_to(player.position) < 50.0:
					warm += 1
			drain -= 0.1 * Game.ta("herd") * mini(warm, 3)
		if Game.bonded and not Game.wary and companion.position.distance_to(player.position) < 45.0:
			drain -= 0.25
	player.charging = false
	if not _near_item("vent", 22.0).is_empty():
		drain = -9.0
		if Game.knows("steam"):
			drain = -18.0 * Game.ta("steam")
			Game.integrity = minf(100.0, Game.integrity + 1.5 * Game.tb("steam") * delta)
		if Game.once("first_vent"):
			Game.say("Źródło geotermalne. Twoje ogniwa to lubią. Zapamiętaj to miejsce na noc.")
	elif Game.has("solar") and Game.darkness() < 0.3 and player.still_t > 1.0 and not Game.raining:
		drain = -(6.0 + 3.0 * Game.tb("leaf")) if Game.knows("leaf") else -6.0
		player.charging = true
	elif Game.knows("leaf") and Game.darkness() < 0.3 and not Game.raining:
		drain = -1.2 * Game.ta("leaf")
	if Game.knows("parasol"):
		# liść-parasol: dzień i noc (trzy księżyce odbijają dość światła)
		drain -= 1.5 * Game.ta("parasol") if Game.darkness() < 0.3 else 0.6 * Game.tb("parasol")
	if Game.knows("panels") and Game.works("lab"):
		var home: bool = crash.distance_to(player.position) < 150.0
		if Game.darkness() < 0.3:
			Game.bank = minf(100.0, Game.bank + 3.0 * Game.tb("panels") * delta)
			if home:
				drain = minf(drain, -5.0 * Game.ta("panels"))
		elif home and Game.bank > 0.0 and Game.energy < 100.0:
			Game.bank = maxf(0.0, Game.bank - 5.0 * delta)
			drain = minf(drain, -4.0)
	Game.energy = clampf(Game.energy - drain * delta, 0.0, Game.energy_cap())
	_weather(delta)

	if not Game.has("solar") and Game.energy < 45.0 and Game.darkness() < 0.3:
		player.frozen = 2.6
		player.still_t = 1.0
		Sfx.play("solar_open")
		Game.unlock("solar")
	if Game.energy < 25.0 and not low_warned:
		low_warned = true
		Game.say("Energia poniżej 25%. Słońce, źródło ciepła albo kryształ. Wybierz coś.")
	elif Game.energy > 40.0:
		low_warned = false

	# kwas
	acid_cd = maxf(0.0, acid_cd - delta)
	if tile_at(player.position) == T.ACID and player.dash_t <= 0.0 and not Game.knows("resin"):
		if not Game.has("dash"):
			player.start_dash(-player.facing)
			Game.unlock("dash")
			Game.say("Kwas. Odskoczyłeś, zanim zdążyłam ostrzec.")
		elif acid_cd <= 0.0:
			acid_cd = 0.5
			damage(4.0)
			Sfx.play("acid_sizzle")
			if Game.once("acid_warn"):
				Game.say("To rozpuszcza poszycie. Zrywem przeskoczysz wąskie rozlewisko.")

	if Game.integrity < 35.0 and Game.scrap > 0 and not Game.has("repair"):
		player.frozen = 1.8
		Sfx.play("repair")
		Game.unlock("repair")
		_repair_self()

	if Game.energy <= 0.0:
		_shutdown("Energia: zero. Hibernacja awaryjna. Przeciągnęłam cię do kapsuły. Nie pytaj jak.")
		Game.energy = 40.0
		Game.tod = 0.02
		Game.day += 1
	elif Game.integrity <= 0.0:
		var lost := int(ceil(Game.scrap / 2.0))
		Game.scrap -= lost
		_shutdown("Integralność krytyczna. Restart awaryjny przy kapsule. Zużyłam na to %d szt. złomu." % lost)
		Game.integrity = 50.0
		Game.energy = maxf(Game.energy, 30.0)


func _shutdown(text: String) -> void:
	Sfx.play("shutdown")
	fade = 1.0
	player.position = crash + Vector2(0, 22)
	player.frozen = 1.5
	cam.position = player.position
	Game.say(text)
	Game.save_game()


func damage(amount: float) -> void:
	var inv := 0.6
	if Game.knows("armor"):
		amount *= 0.5 * (2.0 - Game.ta("armor"))
		inv *= Game.tb("armor")
	if Game.knows("resin"):
		amount *= 2.0 - Game.tb("resin")
	Game.integrity = maxf(0.0, Game.integrity - amount)
	player.hurt_flash = 0.2
	player.invuln = maxf(player.invuln, inv)
	Sfx.play("hurt")


func _repair_self() -> void:
	if Game.integrity >= 100.0:
		Game.say("Integralność pełna. Szkoda materiału.")
		return
	if Game.scrap > 0:
		Game.scrap -= 1
		Game.integrity = minf(100.0, Game.integrity + 30.0)
		Game.gain("tech")
	elif Game.knows("balm") and Game.herbs >= 2:
		Game.herbs -= 2
		Game.integrity = minf(100.0, Game.integrity + 20.0 * Game.ta("balm"))
		Game.gain("herb")
	else:
		Game.say("Brak złomu.")
		return
	Sfx.play("repair")


func _throw() -> void:
	## Rzut: sieć (unieruchamia, nie rani) ma pierwszeństwo przed procą.
	var use_net: bool = Game.knows("net") and Game.silk > 0
	var use_sling: bool = Game.knows("sling") and Game.stone > 0
	if not use_net and not use_sling:
		return
	var reach := 120.0 * (Game.tb("net") if use_net else Game.tb("sling"))
	var best: Node2D = null
	var bd := reach
	for c in creatures:
		var d: Vector2 = c.position - player.position
		if d.length() < bd and d.normalized().dot(player.facing) > 0.45:
			bd = d.length()
			best = c
	var to: Vector2 = player.position + player.facing * reach
	if best != null:
		to = best.position
	shot = {"a": player.position + Vector2(0, -8), "b": to + Vector2(0, -5), "t": 0.0, "kind": "net" if use_net else "stone"}
	Sfx.play("throw")
	if use_net:
		Game.silk -= 1
		if best != null:
			best.stun = 6.0 * Game.ta("net")
			best.netted = best.stun
	else:
		Game.stone -= 1
		if best != null:
			best.hit(1, player.position)
			best.kb *= Game.ta("sling")
			if best.hp <= 0:
				_kill(best)


func _weather(delta: float) -> void:
	## Deszcz: woda za darmo, ale poszycie bohatera nie jest szczelne.
	if Game.raining:
		rain_t -= delta
		if rain_t <= 0.0:
			Game.raining = false
			rain_next = randf_range(200.0, 380.0)
			Game.say("Przestało padać.")
			return
		var dry: bool = Game.knows("resin") or Game.knows("parasol")
		if Game.works("shelter") and (crash + SITE_OFFS["shelter"]).distance_to(player.position) < 36.0:
			dry = true
		if not dry and Game.integrity > 25.0:
			Game.integrity -= 0.3 * delta
		if Game.works("still"):
			Game.stock["still"] = minf(4.0, float(Game.stock["still"]) + delta / 12.0)
	else:
		rain_next -= delta
		if rain_next <= 0.0:
			Game.raining = true
			rain_t = randf_range(35.0, 60.0)
			Sfx.play("rain")
			if Game.once("first_rain"):
				Game.add_fragment("f_rain")
				Game.say("Deszcz. Twoje poszycie nie jest szczelne. Schowaj się pod dach, zanim woda znajdzie drogę do środka.")
			else:
				Game.say("Pada.")


func _skills_input() -> void:
	if player.frozen > 0.0 or skip_skills:
		return
	if Input.is_action_just_pressed("throw"):
		_throw()
	if Input.is_action_just_pressed("crystal") and Game.crystals > 0:
		if Game.energy > Game.energy_cap() - 5.0:
			Game.say("Ogniwa pełne. Zachowaj kryształ na noc.")
		else:
			Game.crystals -= 1
			Game.energy = minf(Game.energy_cap(), Game.energy + 30.0 * Game.tb("cell"))
			Sfx.play("use_crystal")
	if Input.is_action_just_pressed("oil") and Game.oil > 0:
		if Game.oil_t > 30.0:
			Game.say("Stawy jeszcze nasmarowane.")
		else:
			Game.oil -= 1
			Game.oil_t = Game.OIL_TIME * Game.tb("oil")
			Sfx.play("oil")
			if Game.once("oil_used"):
				Game.say("Nic nie zgrzyta. Pierwszy raz, odkąd się obudziłeś.")
	if Input.is_action_just_pressed("repair") and Game.has("repair"):
		_repair_self()
	if Input.is_action_just_pressed("scan") and Game.has("scan"):
		do_scan()


func do_scan() -> void:
	if Game.knows("lens"):
		scan_t = 14.0 * Game.ta("lens")
	else:
		if Game.energy < 4.0:
			return
		Game.energy -= 3.0
		scan_t = 7.0
	Sfx.play("scan_ping")


func _day_night() -> void:
	var night := Game.is_night()
	if night and not was_night:
		Sfx.play("nightfall")
		if not Game.has("scan"):
			player.frozen = 1.5
			Game.unlock("scan")
			scan_t = 7.0
			Game.say("Noc. Zimno zjada energię, a drapieżniki wychodzą dalej. Trzymaj się ciepła.")
		else:
			Game.say("Zapada noc.")
	was_night = night


# ---------------------------------------------------------------- walka

func creature_hits_player(c: Node2D) -> void:
	if player.invuln > 0.0 or player.dash_t > 0.0:
		return
	var away: Vector2 = (player.position - c.position).normalized()
	if not Game.has("dash"):
		player.start_dash(away)
		Game.unlock("dash")
		return
	if Game.knows("spark") and spark_cd <= 0.0:
		spark_cd = 6.0 / Game.tb("spark")
		c.kb = -away * 260.0
		c.stun = 2.5 * Game.ta("spark")
		c.flash = 0.3
		Sfx.play("spark")
		return
	if Game.knows("bait") and Game.herbs > 0 and bait_cd <= 0.0:
		bait_cd = 4.0 / Game.tb("bait")
		Game.herbs -= 1
		c.stun = 3.0 * Game.ta("bait")
		c.flash = 0.3
		Sfx.play("pickup_herb")
		return
	Game.hits_taken += 1
	if not Game.has("strike") and Game.hits_taken >= 2:
		player.facing = -away
		player.face_left = away.x > 0.0
		player.start_attack()
		Game.unlock("strike")
		return
	damage(c.dmg)
	if Game.hits_taken == 1:
		Game.say("Trafiło cię. Integralność spada. Uciekaj albo... nie wiem, co jeszcze umiesz.")


func player_strike(center: Vector2, radius: float) -> void:
	var power := 2 if Game.has("purge") else 1
	if Game.knows("blade"):
		power += 1
	if Game.knows("acidblade"):
		power += 1
	for c in creatures.duplicate():
		if c.position.distance_to(center) < radius + 5.0:
			c.hit(power, player.position)
			c.kb *= Game.ta("blade") * Game.ta("acidblade")
			if c.hp <= 0:
				_kill(c)


func _kill(c: Node2D) -> void:
	creatures.erase(c)
	c.queue_free()
	Game.kills += 1
	Sfx.play("creature_die")
	if c.kind == "slimak":
		Game.crystals += 2
		if Game.once("slimak_kill"):
			Game.say("Dwa kryształy z jednej skorupy. Rosły na nim sto lat.")
			Game.say("Wydajniej niż kopać. Zapisuję. Nie, nie zapisuję. Udajmy, że tego nie pomyślałem.", "O-LIVE")
	if Game.kills == 1:
		Game.say("Przestało się ruszać. Zapisuję: jedno stworzenie mniej.")
	if Game.kills >= 4 and not Game.has("purge"):
		Game.unlock("purge")
		if Game.bonded:
			Game.wary = true
			Game.say("Pestka cofa się. Patrzy na twoje ręce.")
		else:
			Game.wary = true


# ---------------------------------------------------------------- rysowanie

func draw_chunk(ci: CanvasItem, cx: int, cy: int) -> void:
	for y in range(cy, mini(cy + CHUNK, H)):
		for x in range(cx, mini(cx + CHUNK, W)):
			var t: int = tiles[y * W + x]
			var px := float(x * TS)
			var py := float(y * TS)
			var h: int = (x * 73856093 ^ y * 19349663) & 0xffff
			var base: Color = COL[t]
			if t == T.GATE:
				ci.draw_rect(Rect2(px, py, TS, TS), base.darkened(0.3))
				ci.draw_rect(Rect2(px, py, TS, 11), base)
				ci.draw_line(Vector2(px + 2 + h % 6, py + 1), Vector2(px + 8, py + 10), base.darkened(0.45), 1.0)
				ci.draw_line(Vector2(px + 8, py + 10), Vector2(px + 13 - h % 4, py + 4), base.darkened(0.45), 1.0)
				continue
			if t == T.ROCK or t == T.WALL:
				ci.draw_rect(Rect2(px, py, TS, TS), base.darkened(0.35))
				ci.draw_rect(Rect2(px, py, TS, 11), base)
				ci.draw_rect(Rect2(px + 1 + h % 5, py + 1 + (h >> 3) % 3, 5, 2), base.lightened(0.14))
				if t == T.WALL:
					ci.draw_rect(Rect2(px, py + 5, TS, 1), base.darkened(0.25))
					ci.draw_rect(Rect2(px + 3 + h % 8, py + 7, 2, 2), Color("#5ad0c0", 0.5))
				continue
			if t == T.TREE:
				var gb: Color = COL[T.GRASS]
				ci.draw_rect(Rect2(px, py, TS, TS), gb.darkened(0.12))
				ci.draw_rect(Rect2(px + 2, py + 11, 12, 4), Color(0, 0, 0, 0.28))
				ci.draw_rect(Rect2(px + 6, py + 3, 4, 11), Color("#4a3428"))
				ci.draw_rect(Rect2(px + 6, py + 3, 1, 11), Color("#6a4a38"))
				var pal_t: Array = [[Color("#5a3f8a"), Color("#7a58b8"), Color("#a884e0")], [Color("#2f7a72"), Color("#44a898"), Color("#7dd8c4")], [Color("#8a3f6a"), Color("#b8588a"), Color("#e088b0")]][h % 3]
				var sway := float(h % 3) - 1.0
				ci.draw_circle(Vector2(px + 8 + sway, py - 2), 9.0, pal_t[0])
				ci.draw_circle(Vector2(px + 4 + sway, py + 2), 5.5, pal_t[0])
				ci.draw_circle(Vector2(px + 12 + sway, py + 1), 5.5, pal_t[0])
				ci.draw_circle(Vector2(px + 7 + sway, py - 4), 6.5, pal_t[1])
				ci.draw_circle(Vector2(px + 11 + sway, py - 1), 3.5, pal_t[1])
				ci.draw_circle(Vector2(px + 5 + sway, py - 6), 2.5, pal_t[2])
				if h % 5 == 0:
					ci.draw_rect(Rect2(px + 10 + sway, py - 3, 2, 2), Color("#ffd35a"))
				continue
			ci.draw_rect(Rect2(px, py, TS, TS), base.darkened(0.04 * (h % 3)))
			if y > 0:
				var up: int = tiles[(y - 1) * W + x]
				if up == T.ROCK or up == T.WALL or up == T.GATE:
					ci.draw_rect(Rect2(px, py, TS, 4), Color(0, 0, 0, 0.26))
					ci.draw_rect(Rect2(px, py + 4, TS, 2), Color(0, 0, 0, 0.12))
				elif t == T.WATER and up != T.WATER:
					ci.draw_rect(Rect2(px, py, TS, 2), Color("#9fdcf4", 0.7))
				elif t != T.WATER and up == T.WATER:
					ci.draw_rect(Rect2(px, py, TS, 2), Color(0.1, 0.2, 0.3, 0.35))
			match t:
				T.GRASS, T.GRASS2:
					if h % 3 == 0:
						ci.draw_rect(Rect2(px + h % 12, py + (h >> 4) % 12, 1, 3), Color("#3f8a78"))
						ci.draw_rect(Rect2(px + 2 + h % 11, py + 1 + (h >> 5) % 11, 1, 2), Color("#3f8a78"))
					if h % 23 == 0:
						ci.draw_rect(Rect2(px + 5, py + 6, 2, 2), Color("#e07ad0"))
						ci.draw_rect(Rect2(px + 5, py + 8, 1, 3), Color("#3f8a78"))
				T.DUST:
					if h % 4 == 0:
						ci.draw_rect(Rect2(px + h % 13, py + (h >> 4) % 13, 2, 1), Color("#57483b"))
				T.ACID:
					ci.draw_rect(Rect2(px + h % 10, py + (h >> 4) % 12, 4, 1), Color("#b9f07a"))
					ci.draw_rect(Rect2(px + (h >> 2) % 12, py + (h >> 6) % 10, 2, 2), Color("#4d9a2e"))
				T.CRYSTAL:
					if h % 3 == 0:
						var cxp := px + 2 + h % 10
						var cyp := py + 3 + (h >> 4) % 9
						ci.draw_rect(Rect2(cxp, cyp, 2, 4), Color("#6fd0f0"))
						ci.draw_rect(Rect2(cxp, cyp - 1, 1, 1), Color("#c8f4ff"))
				T.RUIN:
					ci.draw_rect(Rect2(px, py, TS, 1), base.darkened(0.2))
					ci.draw_rect(Rect2(px, py, 1, TS), base.darkened(0.2))
					if h % 6 == 0:
						ci.draw_rect(Rect2(px + 4 + h % 6, py + 5, 4, 1), base.darkened(0.3))
				T.MUD:
					if h % 3 == 0:
						ci.draw_rect(Rect2(px + h % 11, py + (h >> 4) % 12, 4, 2), Color("#33402a"))
				T.WATER:
					ci.draw_rect(Rect2(px + h % 9, py + 3 + (h >> 4) % 10, 5, 1), Color("#6fb4dc"))
					if h % 3 == 0:
						ci.draw_rect(Rect2(px + (h >> 2) % 11, py + (h >> 6) % 12, 3, 1), Color("#255a80"))
				T.SCORCH:
					if h % 2 == 0:
						ci.draw_rect(Rect2(px + h % 12, py + (h >> 4) % 12, 3, 1), Color("#4a3a30"))


func draw_items(ci: CanvasItem) -> void:
	var p: Vector2 = cam.position
	for it in items:
		if it["taken"]:
			continue
		var pos: Vector2 = it["pos"]
		if absf(pos.x - p.x) > 260.0 or absf(pos.y - p.y) > 160.0:
			continue
		var idx: int = it["idx"]
		var bob := roundf(sin(anim * 3.0 + idx) * 1.5)
		match it["kind"]:
			"scrap":
				ci.draw_rect(Rect2(pos.x - 4, pos.y - 2, 8, 3), Color("#8a94a0"))
				ci.draw_rect(Rect2(pos.x - 2, pos.y - 4, 5, 2), Color("#b8c2cc"))
				ci.draw_rect(Rect2(pos.x + 2, pos.y - 1, 2, 1), Color("#e06a3a"))
			"crystal":
				var c := pos + Vector2(0, -5 + bob)
				ci.draw_colored_polygon(PackedVector2Array([c + Vector2(0, -5), c + Vector2(3, 0), c + Vector2(0, 5), c + Vector2(-3, 0)]), Color("#6fe0ff"))
				ci.draw_rect(Rect2(c.x - 1, c.y - 3, 1, 3), Color("#e8fbff"))
				ci.draw_circle(c, 7.0, Color(0.4, 0.9, 1.0, 0.12))
			"part":
				var c2 := pos + Vector2(0, -6 + bob)
				ci.draw_circle(c2, 10.0 + sin(anim * 4.0) * 1.5, Color(1.0, 0.7, 0.25, 0.16))
				ci.draw_rect(Rect2(c2.x - 4, c2.y - 4, 8, 8), Color("#ffb04a"))
				ci.draw_rect(Rect2(c2.x - 2, c2.y - 2, 4, 4), Color("#4a2a10"))
				ci.draw_rect(Rect2(c2.x - 1, c2.y - 7, 2, 3), Color("#d9e4ea"))
			"monolith":
				var read: bool = Game.monoliths.has(it["data"])
				ci.draw_rect(Rect2(pos.x - 7, pos.y - 1, 14, 4), Color(0, 0, 0, 0.3))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-6, 2), pos + Vector2(-5, -24), pos + Vector2(1, -28), pos + Vector2(6, -22), pos + Vector2(6, 2)]), Color("#23222e"))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-6, 2), pos + Vector2(-5, -24), pos + Vector2(-2, -25), pos + Vector2(-3, 2)]), Color("#34334a"))
				var g := Color("#7dffd0") if read else Color("#b08aff")
				g.a = 0.55 + 0.4 * sin(anim * 2.0 + idx)
				for i in 4:
					ci.draw_rect(Rect2(pos.x - 2 + (i % 2) * 3, pos.y - 20 + i * 5, 3 - (i % 2), 2), g)
			"herb":
				ci.draw_rect(Rect2(pos.x, pos.y - 6, 1, 6), Color("#3f8a78"))
				ci.draw_rect(Rect2(pos.x - 3, pos.y - 7, 3, 2), Color("#e0504a"))
				ci.draw_rect(Rect2(pos.x + 1, pos.y - 9, 3, 2), Color("#ff7a5a"))
				ci.draw_rect(Rect2(pos.x - 2, pos.y - 4, 2, 2), Color("#c03a3a"))
				if idx % 3 == 0 and Game.darkness() < 0.5:
					var ba := anim * 1.3 + idx
					var bp := pos + Vector2(cos(ba) * 9.0, -13.0 + sin(ba * 1.7) * 5.0)
					var fl := 2.0 if int(anim * 12.0 + idx) % 2 == 0 else 1.0
					ci.draw_rect(Rect2(bp.x - fl, bp.y, fl, 2), Color("#ffd35a"))
					ci.draw_rect(Rect2(bp.x + 1, bp.y, fl, 2), Color("#ffb04a"))
					ci.draw_rect(Rect2(bp.x, bp.y, 1, 2), Color("#1b1b26"))
			"shroom":
				var na := clampf((Game.darkness() - 0.4) * 2.5, 0.0, 1.0)
				if na > 0.0:
					ci.draw_circle(pos + Vector2(0, -4), 9.0 + sin(anim * 2.0 + idx) * 1.5, Color(0.49, 1.0, 0.82, 0.14 * na))
					ci.draw_rect(Rect2(pos.x - 1, pos.y - 4, 2, 4), Color(0.85, 0.9, 0.95, na))
					ci.draw_rect(Rect2(pos.x - 4, pos.y - 7, 8, 3), Color(0.49, 1.0, 0.82, na))
					ci.draw_rect(Rect2(pos.x - 3, pos.y - 8, 6, 1), Color(0.49, 1.0, 0.82, na))
					ci.draw_rect(Rect2(pos.x - 2, pos.y - 7, 1, 1), Color(1, 1, 1, na))
			"wreck":
				ci.draw_rect(Rect2(pos.x - 20, pos.y - 2, 40, 7), Color(0, 0, 0, 0.35))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-18, 3), pos + Vector2(-10, -16), pos + Vector2(14, -20), pos + Vector2(20, -4), pos + Vector2(16, 3)]), Color("#6a7480"))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-18, 3), pos + Vector2(-15, -6), pos + Vector2(18, -3), pos + Vector2(16, 3)]), Color("#4a525c"))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-5, -14), pos + Vector2(7, -16), pos + Vector2(10, -8), pos + Vector2(-3, -6)]), Color("#16242e"))
				ci.draw_rect(Rect2(pos.x - 14, pos.y - 9, 6, 3), Color("#44a898"))
				ci.draw_rect(Rect2(pos.x + 6, pos.y - 2, 8, 2), Color("#44a898"))
				ci.draw_rect(Rect2(pos.x - 2, pos.y - 19, 5, 2), Color("#5a3f8a"))
				if it["data"] == 3 and int(anim * 1.2) % 2 == 0:
					ci.draw_rect(Rect2(pos.x + 2, pos.y - 12, 2, 2), Color("#49e0d0"))
			"camp":
				ci.draw_rect(Rect2(pos.x - 22, pos.y, 44, 6), Color(0, 0, 0, 0.3))
				ci.draw_rect(Rect2(pos.x - 20, pos.y - 14, 26, 16), Color("#6a6478"))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-23, -14), pos + Vector2(-7, -25), pos + Vector2(9, -14)]), Color("#8a94a0"))
				ci.draw_rect(Rect2(pos.x - 12, pos.y - 8, 9, 10), Color("#14141c"))
				for i in 4:
					ci.draw_rect(Rect2(pos.x - 19 + i * 6, pos.y - 12 + (i % 2) * 5, 4, 1), Color("#4a4458"))
				# on: siedzi oparty o ścianę, dłoń otwarta
				ci.draw_rect(Rect2(pos.x + 10, pos.y - 12, 6, 5), Color("#8a8496"))
				ci.draw_rect(Rect2(pos.x + 9, pos.y - 7, 8, 7), Color("#7a8490"))
				ci.draw_rect(Rect2(pos.x + 9, pos.y, 12, 3), Color("#59616c"))
				ci.draw_rect(Rect2(pos.x + 18, pos.y - 4, 4, 2), Color("#9a94a6"))
				if not Game.flags.has("g4_taken"):
					for i in 3:
						var gp := pos + Vector2(8 + i * 6, 3 + (i % 2) * 2)
						ci.draw_circle(gp, 3.0 + sin(anim * 2.0 + i) * 0.6, Color(0.49, 1.0, 0.82, 0.25))
						ci.draw_rect(Rect2(gp.x - 2, gp.y - 1, 4, 2), Color("#f0a04a"))
				# czwarty kamień, niedokończony
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-34, 2), pos + Vector2(-33, -12), pos + Vector2(-28, -14), pos + Vector2(-25, 2)]), Color("#23222e"))
				ci.draw_rect(Rect2(pos.x - 31, pos.y - 9, 3, 2), Color(0.69, 0.54, 1.0, 0.6))
			"web":
				var wc := Color(0.9, 0.95, 1.0, 0.75)
				for a in 4:
					var d := Vector2(cos(a * 0.785), sin(a * 0.785)) * 7.0
					ci.draw_line(pos + Vector2(0, -6) - d, pos + Vector2(0, -6) + d, wc, 1.0)
				ci.draw_arc(pos + Vector2(0, -6), 3.0, 0.0, TAU, 8, wc, 1.0)
				ci.draw_arc(pos + Vector2(0, -6), 6.0, 0.0, TAU, 10, wc, 1.0)
				ci.draw_rect(Rect2(pos.x - 1, pos.y - 7, 2, 2), Color("#7dffd0"))
			"stone":
				ci.draw_rect(Rect2(pos.x - 4, pos.y - 3, 8, 4), Color("#8a8496"))
				ci.draw_rect(Rect2(pos.x - 3, pos.y - 5, 5, 2), Color("#a8a2b4"))
				ci.draw_rect(Rect2(pos.x - 4, pos.y, 8, 1), Color("#5a5466"))
			"site":
				_draw_site(ci, pos, it["data"])
			"relay":
				_draw_relay(ci, pos, it["data"])
			"vent":
				ci.draw_circle(pos, 8.0, Color("#3a2a2a"))
				ci.draw_circle(pos, 5.0, Color("#e0603a"))
				ci.draw_circle(pos, 3.0, Color("#ffc06a"))
				for i in 4:
					var k := fmod(anim * 0.5 + i * 0.25, 1.0)
					ci.draw_circle(pos + Vector2(sin(k * 7.0 + i) * 3.0, -k * 24.0), 2.0 + k * 3.0, Color(1, 1, 1, 0.22 * (1.0 - k)))
	_draw_disaster(ci)
	# rzut: kamień albo sieć w locie
	if not shot.is_empty():
		var k := clampf(float(shot["t"]) / 0.2, 0.0, 1.0)
		var sp: Vector2 = (shot["a"] as Vector2).lerp(shot["b"], k) + Vector2(0, -sin(k * PI) * 10.0)
		if shot["kind"] == "net":
			ci.draw_arc(sp, 3.0 + k * 5.0, 0.0, TAU, 10, Color(0.9, 0.95, 1.0, 0.9), 1.0)
			ci.draw_line(sp + Vector2(-4, 0), sp + Vector2(4, 0), Color(0.9, 0.95, 1.0, 0.7), 1.0)
			ci.draw_line(sp + Vector2(0, -4), sp + Vector2(0, 4), Color(0.9, 0.95, 1.0, 0.7), 1.0)
		else:
			ci.draw_rect(Rect2(sp.x - 1, sp.y - 1, 3, 3), Color("#a8a2b4"))
	# pyłki za dnia, świetliki nocą
	var cp: Vector2 = cam.position
	var nd := Game.darkness()
	for i in 22:
		var mx := fposmod(i * 97.3 + anim * (5.0 + i % 5), 560.0) - 280.0
		var my := fposmod(i * 53.7 + anim * (2.0 + i % 3) + sin(anim * 0.6 + i) * 14.0, 330.0) - 165.0
		if i % 2 == 0 and nd > 0.3:
			var pulse := 0.4 + 0.6 * absf(sin(anim * 1.6 + i * 1.3))
			ci.draw_circle(cp + Vector2(mx, my), 3.5, Color(0.8, 1.0, 0.5, 0.10 * pulse * nd))
			ci.draw_rect(Rect2(cp.x + mx - 1, cp.y + my - 1, 2, 2), Color(0.85, 1.0, 0.55, 0.9 * pulse * nd))
		elif nd < 0.7:
			ci.draw_rect(Rect2(cp.x + mx, cp.y + my, 1, 1), Color(1, 1, 1, 0.22 * (1.0 - nd)))


func _draw_site(ci: CanvasItem, pos: Vector2, sid: String) -> void:
	if sid == "lab" and not Game.has("method"):
		return
	if not Game.built.has(sid):
		if Game.ruins.has(sid):
			_draw_ruin(ci, pos)
		var a := 0.45 + 0.25 * sin(anim * 2.0)
		var c := Color(1.0, 0.82, 0.35, a)
		for cx in [-12.0, 10.0]:
			for cy in [-10.0, 8.0]:
				ci.draw_rect(Rect2(pos.x + cx, pos.y + cy, 2, 2), c)
		ci.draw_rect(Rect2(pos.x - 1, pos.y - 8, 1, 8), Color("#d9e4ea"))
		ci.draw_rect(Rect2(pos.x, pos.y - 8, 4, 3), Color("#ffb04a"))
		return
	ci.draw_rect(Rect2(pos.x - 13, pos.y + 6, 26, 4), Color(0, 0, 0, 0.3))
	if Game.broken.has(sid):
		if int(anim * 3.0) % 2 == 0:
			ci.draw_rect(Rect2(pos.x - 1, pos.y - 34, 3, 7), Color("#ff9a3a"))
			ci.draw_rect(Rect2(pos.x - 1, pos.y - 25, 3, 3), Color("#ff9a3a"))
		if sid == "dryer":
			for i in 9:
				var a := anim * (2.0 + i * 0.37) + i * 1.7
				ci.draw_rect(Rect2(pos.x + cos(a) * (8.0 + i), pos.y - 10 + sin(a * 1.3) * 8.0, 1, 1), Color("#1b1b26"))
	match sid:
		"still":
			ci.draw_rect(Rect2(pos.x - 8, pos.y - 14, 12, 20), Color("#8a94a0"))
			ci.draw_rect(Rect2(pos.x - 6, pos.y - 12, 8, 9), Color("#2f6f9a"))
			ci.draw_rect(Rect2(pos.x - 6, pos.y - 12, 8, 2), Color("#6fb4dc"))
			ci.draw_rect(Rect2(pos.x + 4, pos.y - 10, 7, 2), Color("#59616c"))
			ci.draw_rect(Rect2(pos.x + 9, pos.y - 10, 2, 8), Color("#59616c"))
			ci.draw_rect(Rect2(pos.x + 6, pos.y + 1, 8, 5), Color("#b8c2cc"))
			var k := fmod(anim * 0.8, 1.0)
			ci.draw_rect(Rect2(pos.x + 9, pos.y - 2 + k * 3.0, 2, 2), Color("#6fb4dc", 1.0 - k))
			ci.draw_rect(Rect2(pos.x - 3, pos.y - 17, 2, 3), Color("#6fe0ff"))
		"garden":
			ci.draw_rect(Rect2(pos.x - 13, pos.y - 9, 26, 17), Color("#3a2c22"))
			for r in 3:
				ci.draw_rect(Rect2(pos.x - 12, pos.y - 7 + r * 5, 24, 1), Color("#2a1e16"))
				for c2 in 5:
					var grown: bool = float(Game.stock["garden"]) + 1.0 > (r * 5 + c2) * 0.3
					var gx := pos.x - 11 + c2 * 5
					var gy := pos.y - 8 + r * 5
					ci.draw_rect(Rect2(gx, gy, 1, 3), Color("#3f8a78"))
					if grown:
						ci.draw_rect(Rect2(gx - 1, gy - 2, 3, 2), Color("#e0504a"))
		"shelter":
			ci.draw_rect(Rect2(pos.x - 13, pos.y - 10, 26, 18), Color("#8a8496"))
			ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-16, -10), pos + Vector2(0, -22), pos + Vector2(16, -10)]), Color("#b8c2cc"))
			ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-16, -10), pos + Vector2(0, -22), pos + Vector2(0, -10)]), Color("#7d8794"))
			ci.draw_rect(Rect2(pos.x - 4, pos.y - 4, 8, 12), Color("#1b1b26"))
			for i in 4:
				ci.draw_rect(Rect2(pos.x - 12 + i * 7, pos.y - 8 + (i % 2) * 6, 4, 1), Color("#5a5466"))
			if Game.darkness() > 0.3:
				ci.draw_rect(Rect2(pos.x - 3, pos.y - 3, 6, 10), Color(1.0, 0.8, 0.4, 0.5))
		"lab":
			ci.draw_rect(Rect2(pos.x - 13, pos.y - 4, 26, 3), Color("#b8c2cc"))
			ci.draw_rect(Rect2(pos.x - 12, pos.y - 1, 2, 8), Color("#8a8496"))
			ci.draw_rect(Rect2(pos.x + 10, pos.y - 1, 2, 8), Color("#8a8496"))
			ci.draw_rect(Rect2(pos.x - 9, pos.y - 10, 4, 6), Color("#e0504a"))
			ci.draw_rect(Rect2(pos.x - 8, pos.y - 12, 2, 2), Color("#d9e4ea"))
			ci.draw_rect(Rect2(pos.x - 2, pos.y - 8, 5, 4), Color("#6fb4dc"))
			ci.draw_rect(Rect2(pos.x + 5, pos.y - 9, 3, 5), Color("#ffd35a"))
			if Game.research_id != "":
				for i in 3:
					var k2 := fmod(anim * 0.9 + i * 0.33, 1.0)
					ci.draw_rect(Rect2(pos.x - 8 + i * 6, pos.y - 13 - k2 * 9.0, 2, 2), Color(0.5, 1.0, 0.85, 1.0 - k2))
			if Game.knows("panels"):
				for i in 3:
					var bx := pos.x + 18 + i * 11
					ci.draw_rect(Rect2(bx + 4, pos.y - 2, 1, 8), Color("#59616c"))
					ci.draw_colored_polygon(PackedVector2Array([Vector2(bx, pos.y - 2), Vector2(bx + 9, pos.y - 8), Vector2(bx + 9, pos.y - 14), Vector2(bx, pos.y - 8)]), Color("#2f4f8a"))
					ci.draw_line(Vector2(bx, pos.y - 5), Vector2(bx + 9, pos.y - 11), Color("#7dffd0"), 1.0)
		"dryer":
			ci.draw_rect(Rect2(pos.x - 12, pos.y - 16, 2, 24), Color("#8a8496"))
			ci.draw_rect(Rect2(pos.x + 10, pos.y - 16, 2, 24), Color("#8a8496"))
			ci.draw_rect(Rect2(pos.x - 13, pos.y - 17, 26, 2), Color("#b8c2cc"))
			ci.draw_rect(Rect2(pos.x - 12, pos.y - 6, 24, 1), Color("#b8c2cc"))
			for i in 5:
				var sw := roundf(sin(anim * 1.5 + i) * 0.6)
				ci.draw_rect(Rect2(pos.x - 9 + i * 4 + sw, pos.y - 15, 2, 5), Color("#c03a3a"))
				ci.draw_rect(Rect2(pos.x - 8 + i * 4 - sw, pos.y - 5, 2, 4), Color("#e0504a"))


func _draw_relay(ci: CanvasItem, pos: Vector2, ri: int) -> void:
	if not Game.relays.has(ri):
		ci.draw_rect(Rect2(pos.x - 6, pos.y, 12, 2), Color("#57483b"))
		if Game.message != "" and Game.message != "silence":
			var a := 0.5 + 0.4 * sin(anim * 3.0)
			ci.draw_rect(Rect2(pos.x - 1, pos.y - 7, 2, 7), Color("#d9e4ea"))
			ci.draw_rect(Rect2(pos.x - 2, pos.y - 10, 4, 3), Color(0.5, 0.9, 1.0, a))
		return
	ci.draw_rect(Rect2(pos.x - 6, pos.y - 1, 12, 3), Color(0, 0, 0, 0.3))
	ci.draw_rect(Rect2(pos.x - 1, pos.y - 34, 2, 34), Color("#8a94a0"))
	ci.draw_line(pos + Vector2(0, -22), pos + Vector2(-8, 0), Color("#59616c"), 1.0)
	ci.draw_line(pos + Vector2(0, -22), pos + Vector2(8, 0), Color("#59616c"), 1.0)
	ci.draw_rect(Rect2(pos.x - 5, pos.y - 36, 10, 3), Color("#ffb04a"))
	ci.draw_rect(Rect2(pos.x - 1, pos.y - 39, 2, 3), Color("#6fe0ff"))
	var k := fmod(anim * 0.7 + ri * 0.3, 1.0)
	ci.draw_arc(pos + Vector2(0, -38), 4.0 + k * 18.0, 0.0, TAU, 20, Color(0.4, 0.9, 1.0, 0.6 * (1.0 - k)), 1.0)


func _draw_ruin(ci: CanvasItem, pos: Vector2) -> void:
	ci.draw_circle(pos + Vector2(0, 2), 13.0, Color(0.1, 0.08, 0.07, 0.7))
	for i in 7:
		var a := i * 0.9
		ci.draw_rect(Rect2(pos.x + cos(a) * 9.0 - 2, pos.y + sin(a) * 6.0, 4, 3), Color("#59616c") if i % 2 == 0 else Color("#3a2c22"))


func scan_targets() -> Array:
	var out: Array = []
	for it in items:
		if it["taken"]:
			continue
		var kind: String = it["kind"]
		if kind == "part":
			out.append({"pos": it["pos"], "col": Color("#ffb04a"), "label": "part"})
		elif kind == "monolith" and not Game.monoliths.has(it["data"]):
			out.append({"pos": it["pos"], "col": Color("#b08aff"), "label": "monolith"})
		elif kind == "relay" and Game.message != "" and Game.message != "silence" and not Game.relays.has(it["data"]):
			out.append({"pos": it["pos"], "col": Color("#6fe0ff"), "label": "hill"})
		elif kind == "vent":
			out.append({"pos": it["pos"], "col": Color("#ff7a4a"), "label": "vent"})
	out.append({"pos": crash, "col": Color("#d9e4ea"), "label": "capsule"})
	if Game.knows("lens"):
		for c in creatures:
			if c.position.distance_to(player.position) < 360.0:
				var ci_icon := "skull" if c.kind == "cierniak" else ("slimak" if c.kind == "slimak" else "herd")
				out.append({"pos": c.position, "col": Color("#ff7a6a") if c.kind == "cierniak" else Color("#c9a0e0"), "label": ci_icon})
	return out


func pestka_target() -> Variant:
	## Najbliższa nieznaleziona część; Pestka potrafi ją wytropić.
	var best: Variant = null
	var bd := 1e9
	for it in items:
		if it["kind"] == "part" and not it["taken"]:
			var pos: Vector2 = it["pos"]
			var d := pos.distance_to(player.position)
			if d < bd:
				bd = d
				best = pos
	return best


# ---------------------------------------------------------------- ciemność

func _make_darkness() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	dark = ColorRect.new()
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform float darkness = 0.0;
uniform vec2 center = vec2(0.5, 0.5);
uniform float aspect = 1.78;
uniform float radius = 0.22;
uniform float dusk = 0.0;
uniform float rain = 0.0;
void fragment() {
	vec2 d = UV - center;
	d.x *= aspect;
	float r = length(d);
	r = floor(r * 60.0) / 60.0;
	float a = darkness * mix(0.25, 0.9, smoothstep(radius * 0.4, radius * 2.2, r));
	vec3 night = vec3(0.02, 0.03, 0.12);
	vec3 warm = vec3(0.95, 0.42, 0.18);
	float da = dusk * 0.2;
	vec3 c = mix(night, warm, da / max(0.001, a + da));
	COLOR = vec4(c, clamp(a * (1.0 - dusk * 0.35) + da + rain * 0.12, 0.0, 1.0));
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	dark.material = mat
	layer.add_child(dark)


func _update_darkness() -> void:
	var mat: ShaderMaterial = dark.material
	var vs := get_viewport_rect().size
	var sp: Vector2 = get_viewport().get_canvas_transform() * (player.position + Vector2(0, -7))
	mat.set_shader_parameter("darkness", Game.darkness())
	mat.set_shader_parameter("center", Vector2(sp.x / vs.x, sp.y / vs.y))
	mat.set_shader_parameter("aspect", vs.x / vs.y)
	var glow := 0.3 if (Game.bonded and not Game.wary) else 0.22
	if Game.knows("moss"):
		glow += 0.08 * Game.ta("moss")
	if Game.knows("lamp") and Game.oil > 0:
		glow += 0.07 * Game.ta("lamp")
	var dk := Game.darkness()
	mat.set_shader_parameter("dusk", sin(dk * PI) if dk > 0.0 and dk < 1.0 else 0.0)
	mat.set_shader_parameter("rain", 1.0 if Game.raining else 0.0)
	mat.set_shader_parameter("radius", glow)
