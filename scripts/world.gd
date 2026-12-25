extends Node2D
## Planeta: mapa kafelkowa, przedmioty, stworzenia, zasady przetrwania
## i wyzwalacze "pamięci mięśniowej".

const PlayerS = preload("res://scripts/player.gd")
const CreatureS = preload("res://scripts/creature.gd")
const CompanionS = preload("res://scripts/companion.gd")

signal ending_chosen(id: String)

const W := 96
const H := 72
const TS := 16
const CHUNK := 12
enum T { GRASS, GRASS2, DUST, ROCK, ACID, CRYSTAL, RUIN, WALL, MUD, SCORCH }

const COL := {
	T.GRASS: Color("#2b5a55"), T.GRASS2: Color("#27504f"), T.DUST: Color("#6b5a4a"),
	T.ROCK: Color("#3a3550"), T.ACID: Color("#6fc144"), T.CRYSTAL: Color("#2f3f6a"),
	T.RUIN: Color("#55566a"), T.WALL: Color("#2c2c3c"), T.MUD: Color("#3d4a2e"),
	T.SCORCH: Color("#2a2422"),
}

const CRASH_T := Vector2i(48, 36)
const PART_SPOTS := {"antenna": Vector2i(50, 8), "cell": Vector2i(10, 34), "modulator": Vector2i(46, 64)}
const MONO_SPOTS := [Vector2i(40, 11), Vector2i(12, 14), Vector2i(86, 40)]
const VENT_SPOTS := [Vector2i(56, 41), Vector2i(20, 52), Vector2i(76, 20)]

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
		Game.say("Na razie umiesz chodzić: WASD albo strzałki. Reszta sama się znajdzie.")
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
	tiles.resize(W * H)
	for y in H:
		for x in W:
			var bx: float = x + b.get_noise_2d(x, y) * 10.0
			var by: float = y + b.get_noise_2d(x + 300.0, y + 300.0) * 10.0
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
	# gwarantowane przejścia do kluczowych miejsc
	var spots: Array = []
	for k in PART_SPOTS:
		spots.append(PART_SPOTS[k])
	spots.append_array(MONO_SPOTS)
	spots.append_array(VENT_SPOTS)
	for s in spots:
		_carve(CRASH_T, s)
		_clear(s, 2)


func _is_block(t: int) -> bool:
	return t == T.ROCK or t == T.WALL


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
	var placed := 0
	while placed < 20:
		var t := Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, H - 5))
		var tt: int = tiles[t.y * W + t.x]
		if _is_block(tt) or tt == T.ACID or Vector2(t - CRASH_T).length() < 8.0:
			continue
		_item("scrap", tpos(t), 0)
		placed += 1
	placed = 0
	while placed < 20:
		var t2 := Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, H - 5))
		var tt2: int = tiles[t2.y * W + t2.x]
		if _is_block(tt2) or tt2 == T.ACID:
			continue
		if placed < 14 and tt2 != T.CRYSTAL:
			continue
		_item("crystal", tpos(t2), 0)
		placed += 1
	_item("crystal", crash + Vector2(110, 60), 0)
	_item("crystal", crash + Vector2(-120, 20), 0)


func _item(kind: String, pos: Vector2, data: Variant) -> void:
	var idx := items.size()
	items.append({"kind": kind, "pos": pos, "data": data, "taken": Game.taken.has(idx), "idx": idx})


func _spawn_creatures() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var want := {"skoczek": 11, "cierniak": 7}
	for kind in want:
		var n := 0
		var guard := 0
		while n < int(want[kind]) and guard < 4000:
			guard += 1
			var t := Vector2i(rng.randi_range(4, W - 5), rng.randi_range(4, H - 5))
			var tt: int = tiles[t.y * W + t.x]
			if _is_block(tt) or tt == T.ACID or Vector2(t - CRASH_T).length() < 11.0:
				continue
			if kind == "cierniak" and not (tt == T.DUST and t.x < 30 or tt == T.MUD):
				continue
			if kind == "skoczek" and tt != T.GRASS and tt != T.GRASS2 and tt != T.CRYSTAL:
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
	if Input.is_action_just_pressed("journal") and not Game.choice_open:
		Game.journal_open = not Game.journal_open
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("pause") and Game.journal_open:
		Game.journal_open = false
	if Game.journal_open or Game.choice_open:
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
		if kind == "monolith" or kind == "vent":
			continue
		var pos: Vector2 = it["pos"]
		if pos.distance_to(player.position) > 11.0:
			continue
		it["taken"] = true
		Game.taken.append(it["idx"])
		match kind:
			"scrap":
				Game.scrap += 1
				Sfx.play("pickup_scrap")
				if Game.once("first_scrap"):
					Game.say("Złom z poszycia. Zanieś go do kapsuły, zobaczymy, co z nim zrobisz.")
			"crystal":
				Game.crystals += 1
				Sfx.play("pickup_crystal")
				if Game.once("first_crystal"):
					Game.say("Kryształ trzyma ładunek. Klawisz F: rozładujesz go w siebie.")
			"part":
				var pid: String = it["data"]
				Game.parts.append(pid)
				Sfx.play("pickup_part")
				Game.banner.emit(Game.PART_NAMES[pid], "Część nadajnika %d/3" % Game.parts.size())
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
	var press: bool = Input.is_action_just_pressed("interact") and player.frozen <= 0.0
	var mono := _near_item("monolith", 22.0)
	if not mono.is_empty():
		var mi: int = mono["data"]
		var read: bool = Game.monoliths.has(mi)
		Game.prompt = "[E] Przeczytaj jeszcze raz" if read else "[E] Dotknij kamienia"
		if press:
			_touch_monolith(mi)
		return
	if crash.distance_to(player.position) < 30.0:
		if Game.parts.size() >= 3 and Game.has("repair"):
			Game.prompt = "[E] Złóż nadajnik"
		else:
			Game.prompt = "[E] Kapsuła"
		if press and choice_delay <= 0.0:
			_use_capsule()


func _touch_monolith(mi: int) -> void:
	Sfx.play("monolith")
	if not Game.has("decode"):
		player.frozen = 1.5
		Game.unlock("decode")
	if not Game.monoliths.has(mi):
		Game.monoliths.append(mi)
		Game.add_fragment("f_mono%d" % Game.monoliths.size())
		if Game.monoliths.size() == 1:
			Game.say("Ktoś tu był przed tobą. Zapisz to w dzienniku: TAB.")
		elif Game.monoliths.size() == 3:
			Game.say("Współrzędne. Sprawdzam... tam naprawdę jest pusty ląd.")
		Game.save_game()
	else:
		Game.say("Kamień milczy. Wszystko, co mówił, masz w dzienniku (TAB).")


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
		Game.say("Nadajnik sprawny. Arka usłyszy jedno, krótkie nadanie. Co nadajemy?")
	choice_delay = 0.35
	Game.choice_open = true


func choose_ending(id: String) -> void:
	Game.choice_open = false
	choice_delay = 0.4
	if id == "back":
		return
	Sfx.play("transmit")
	ending_chosen.emit(id)


func _survival(delta: float) -> void:
	var night := Game.is_night()
	var drain := 0.5 if player.moving else 0.3
	if night:
		drain += 0.45
		if Game.bonded and not Game.wary and companion.position.distance_to(player.position) < 45.0:
			drain -= 0.25
	player.charging = false
	if not _near_item("vent", 22.0).is_empty():
		drain = -9.0
		if Game.once("first_vent"):
			Game.say("Źródło geotermalne. Twoje ogniwa to lubią. Zapamiętaj to miejsce na noc.")
	elif Game.has("solar") and Game.darkness() < 0.3 and player.still_t > 1.0:
		drain = -6.0
		player.charging = true
	Game.energy = clampf(Game.energy - drain * delta, 0.0, 100.0)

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
	if tile_at(player.position) == T.ACID and player.dash_t <= 0.0:
		if not Game.has("dash"):
			player.start_dash(-player.facing)
			Game.unlock("dash")
			Game.say("Kwas. Odskoczyłeś, zanim zdążyłam ostrzec.")
		elif acid_cd <= 0.0:
			acid_cd = 0.5
			damage(4.0)
			Sfx.play("acid_sizzle")
			if Game.once("acid_warn"):
				Game.say("To rozpuszcza poszycie. Zryw (SPACJA) przeniesie cię nad wąskim rozlewiskiem.")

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
	Game.integrity = maxf(0.0, Game.integrity - amount)
	player.hurt_flash = 0.2
	player.invuln = maxf(player.invuln, 0.6)
	Sfx.play("hurt")


func _repair_self() -> void:
	if Game.scrap <= 0:
		Game.say("Brak złomu.")
		return
	if Game.integrity >= 100.0:
		Game.say("Integralność pełna. Szkoda złomu.")
		return
	Game.scrap -= 1
	Game.integrity = minf(100.0, Game.integrity + 30.0)
	Sfx.play("repair")


func _skills_input() -> void:
	if player.frozen > 0.0:
		return
	if Input.is_action_just_pressed("crystal") and Game.crystals > 0:
		if Game.energy > 95.0:
			Game.say("Ogniwa pełne. Zachowaj kryształ na noc.")
		else:
			Game.crystals -= 1
			Game.energy = minf(100.0, Game.energy + 30.0)
			Sfx.play("use_crystal")
	if Input.is_action_just_pressed("repair") and Game.has("repair"):
		_repair_self()
	if Input.is_action_just_pressed("scan") and Game.has("scan"):
		do_scan()


func do_scan() -> void:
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
	for c in creatures.duplicate():
		if c.position.distance_to(center) < radius + 5.0:
			c.hit(power, player.position)
			if c.hp <= 0:
				_kill(c)


func _kill(c: Node2D) -> void:
	creatures.erase(c)
	c.queue_free()
	Game.kills += 1
	Sfx.play("creature_die")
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
			if t == T.ROCK or t == T.WALL:
				ci.draw_rect(Rect2(px, py, TS, TS), base.darkened(0.35))
				ci.draw_rect(Rect2(px, py, TS, 11), base)
				ci.draw_rect(Rect2(px + 1 + h % 5, py + 1 + (h >> 3) % 3, 5, 2), base.lightened(0.14))
				if t == T.WALL:
					ci.draw_rect(Rect2(px, py + 5, TS, 1), base.darkened(0.25))
					ci.draw_rect(Rect2(px + 3 + h % 8, py + 7, 2, 2), Color("#5ad0c0", 0.5))
				continue
			ci.draw_rect(Rect2(px, py, TS, TS), base.darkened(0.04 * (h % 3)))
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
			"vent":
				ci.draw_circle(pos, 8.0, Color("#3a2a2a"))
				ci.draw_circle(pos, 5.0, Color("#e0603a"))
				ci.draw_circle(pos, 3.0, Color("#ffc06a"))
				for i in 4:
					var k := fmod(anim * 0.5 + i * 0.25, 1.0)
					ci.draw_circle(pos + Vector2(sin(k * 7.0 + i) * 3.0, -k * 24.0), 2.0 + k * 3.0, Color(1, 1, 1, 0.22 * (1.0 - k)))


func scan_targets() -> Array:
	var out: Array = []
	for it in items:
		if it["taken"]:
			continue
		var kind: String = it["kind"]
		if kind == "part":
			out.append({"pos": it["pos"], "col": Color("#ffb04a"), "label": "część"})
		elif kind == "monolith" and not Game.monoliths.has(it["data"]):
			out.append({"pos": it["pos"], "col": Color("#b08aff"), "label": "kamień"})
		elif kind == "vent":
			out.append({"pos": it["pos"], "col": Color("#ff7a4a"), "label": "ciepło"})
	out.append({"pos": crash, "col": Color("#d9e4ea"), "label": "kapsuła"})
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
void fragment() {
	vec2 d = UV - center;
	d.x *= aspect;
	float r = length(d);
	r = floor(r * 60.0) / 60.0;
	float a = darkness * mix(0.25, 0.9, smoothstep(radius * 0.4, radius * 2.2, r));
	COLOR = vec4(0.02, 0.03, 0.12, a);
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
	mat.set_shader_parameter("radius", glow)
