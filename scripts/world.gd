extends Node2D
## Planeta: mapa kafelkowa, przedmioty, stworzenia, zasady przetrwania
## i wyzwalacze "pamięci mięśniowej".

const PlayerS = preload("res://scripts/player.gd")
const CreatureS = preload("res://scripts/creature.gd")
const CompanionS = preload("res://scripts/companion.gd")
const Icons = preload("res://scripts/icons.gd")
const BrotherS = preload("res://scripts/brother.gd")

signal ending_chosen(id: String)
signal quit_to_menu
signal answer_received
signal travelled

const TS := 16
const W := 160
const H := 120
# Obszar aktu pierwszego: kotlina otoczona granią. Reszta mapy otwiera się,
# gdy bohater pierwszy raz nada sygnał.
const IN := Rect2i(32, 24, 96, 72)
const CHUNK := 12
enum T { GRASS, GRASS2, DUST, ROCK, ACID, CRYSTAL, RUIN, WALL, MUD, SCORCH, WATER, GATE, TREE, SAND }

const COL := {
	T.GRASS: Color("#2b5a55"), T.GRASS2: Color("#27504f"), T.DUST: Color("#6b5a4a"),
	T.ROCK: Color("#3a3550"), T.ACID: Color("#6fc144"), T.CRYSTAL: Color("#2f3f6a"),
	T.RUIN: Color("#55566a"), T.WALL: Color("#2c2c3c"), T.MUD: Color("#3d4a2e"),
	T.SCORCH: Color("#2a2422"), T.WATER: Color("#2f6f9a"), T.GATE: Color("#5a4a58"), T.TREE: Color("#4a3a7a"), T.SAND: Color("#b8a880"),
}

const CRASH_T := Vector2i(80, 60)
# Położenie kluczowych miejsc losuje _layout() z ziarna planety.
var PART_SPOTS: Dictionary = {}
var MONO_SPOTS: Array = []
var VENT_SPOTS: Array = []
var POND_SPOTS: Array = []
var RELAY_SPOTS: Array = []
var RELAY_NAMES: Array = []
var WRECK_SPOTS: Dictionary = {}
var CAMP_SPOT := Vector2i(146, 56)
var side_biome: Dictionary = {}
var relay_sides: Array = []
var wreck_sides: Array = []
var vent_sides: Array = []
var camp_side := "E"
const SIDES := ["N", "S", "W", "E"]
const SIDE_NAMES := {"N": "północ", "S": "południe", "W": "zachód", "E": "wschód"}
const WALK := [T.GRASS, T.GRASS2, T.DUST, T.CRYSTAL, T.RUIN, T.MUD, T.SCORCH, T.SAND]
const SITE_OFFS := {"still": Vector2(-56, 64), "garden": Vector2(72, 44), "shelter": Vector2(-92, 6), "dryer": Vector2(-20, -74), "lab": Vector2(60, -72), "forge": Vector2(-64, -62), "cradle": Vector2(104, -26)}
# Budowle dodane później stoją na osobnej liście: ich znaczniki dopisują się na
# końcu listy przedmiotów, żeby numery przedmiotów w starszych zapisach się nie przesunęły.
const EXTRA_SITES := {"mill": Vector2(8, 98)}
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
var pending_kills: Array = []
var pending_quiet: Array = []   # zginęły nie z ręki bohatera (żywopłot)
var bros: Array = []
var gather_t := 0.0
var herd_day := -1
var auto_day := -1
var tree_day := -1
var v3: Node3D                      # widok 3D (Optyka)
var sand_map := PackedByteArray()   # gdzie pierwotnie był piasek (kwarc), także po rozkopaniu
var harv: Array = []                 # drony zbieracze osady: {pos, it, cd}
var chop_hits: Dictionary = {}   # numer kafla -> ile ciosów siekierą już dostało drzewo
var auto_t := 0.0
var grow_t := 0.0
var hedge_day := -1
const HEDGE_R := 152.0   # promień żywopłotu wokół kapsuły
var reflex_cd := 0.0
var climb_t := 0.0
var pass_trees := false   # na czas ruchu Reksia: mały zwierzak przeciska się między pniami
var step_up := 2   # o ile poziomów w górę da się wejść jednym krokiem (w skoku więcej)
var view_iso := false
var view_rot := 0
var cap_node: Node2D = null
var fin := Transform2D.IDENTITY      # rzut docelowy (po zakończeniu obrotu)
var ent_up := Transform2D.IDENTITY   # odwrotność rzutu bieżącego: postacie stoją prosto także w trakcie obrotu
var tall_slices: Dictionary = {}
var chunk_nodes: Dictionary = {}   # kawałki mapy po współrzędnych
var turning := false               # trwa animacja obrotu widoku
var rebuild_queue: Array = []   # kawałki mapy czekające na przebudowę po zmianie widoku
var turn_from := 0.0
var turn_k := 1.0
var item_slices: Array = []
var near_x := 1
var face_x := true
var face_y := true
var near_y := 1
var up_basis := Transform2D.IDENTITY
var gate_hint_cd := 0.0
var drone_cd := 0.0
var drone_haul_t := 0.0
var last_press := false
var press_fx := 0.0
var sleep_cd := 0.0
var herb_regrow: Dictionary = {}
var regrow_t := 0.0
var combo_run: Dictionary = {}
var explored := PackedByteArray()
var last_cell := Vector2i(-1, -1)
var map_dirty := true
var look := Vector2.ZERO
var look_to := Vector2.ZERO
var anim := 0.0


class Chunk extends Node2D:
	var world: Node
	var cx := 0
	var cy := 0
	func _draw() -> void:
		world.draw_chunk(self, cx, cy)
		draw_set_transform_matrix(Transform2D.IDENTITY)


class Slice extends Node2D:
	## Wysokie rzeczy z jednej przekątnej kawałka mapy (skały, mury, drzewa):
	## mają wspólną głębię, więc rysują się razem, między postaciami.
	var world: Node
	var cells: Array = []
	var depth := 0.0
	var tall_px := 0.0
	func _draw() -> void:
		world.draw_tall(self, cells)
		draw_set_transform_matrix(Transform2D.IDENTITY)


class ItemSlice extends Node2D:
	## Przedmioty i budowle z jednej przekątnej: też sortowane po głębi.
	var world: Node
	var its: Array = []
	var center := Vector2.ZERO
	func _draw() -> void:
		world.draw_items(self, its)
		draw_set_transform_matrix(Transform2D.IDENTITY)


class ItemsLayer extends Node2D:
	var world: Node
	func _draw() -> void:
		world.draw_items(self)


class Hopper extends Node2D:
	## Skoczek: mały lądownik, którym bohater lata między okolicami.
	func _draw() -> void:
		if Game.world.view_iso:
			# skoczek jako bryła stojąca w świecie: przy obrocie widoku pokazuje inne ściany
			var L: Transform2D = Game.iso_basis()
			draw_set_transform_matrix(Transform2D(L.x, L.y, Vector2.ZERO))
			Game.world.obj3(self, Vector2.ZERO, "hopper", position)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			return
		draw_set_transform(Vector2(0, -Game.world.height_at(position)))
		var t := Time.get_ticks_msec() * 0.001
		draw_rect(Rect2(-16, -2, 32, 6), Color(0, 0, 0, 0.35))
		for lx in [-13.0, 11.0]:
			draw_line(Vector2(lx * 0.6, -6), Vector2(lx, 2), Color("#59616c"), 1.5)
			draw_rect(Rect2(lx - 2, 1, 4, 1.5), Color("#8a94a0"))
		draw_colored_polygon(PackedVector2Array([Vector2(-11, -6), Vector2(-8, -17), Vector2(8, -17), Vector2(11, -6)]), Color("#b8c2cc"))
		draw_colored_polygon(PackedVector2Array([Vector2(-11, -6), Vector2(-10, -9), Vector2(10, -9), Vector2(11, -6)]), Color("#7d8794"))
		draw_rect(Rect2(-5, -15, 10, 5), Color("#1d3344"))
		draw_rect(Rect2(-4, -14, 3, 1), Color("#6fd0e0"))
		draw_rect(Rect2(-1, -21, 2, 4), Color("#59616c"))
		var lamp := Color("#5aff9a") if Game.founded else Color("#ffb04a")
		if int(t * 2.0) % 2 == 0:
			draw_rect(Rect2(-1, -23, 2, 2), lamp)
			draw_circle(Vector2(0, -22), 4.5, Color(lamp.r, lamp.g, lamp.b, 0.2))


class Capsule extends Node2D:
	func _draw() -> void:
		if Game.world.view_iso:
			# bryła z klocków w układzie świata (postać ma własny, wyprostowany układ)
			var L: Transform2D = Game.iso_basis()
			draw_set_transform_matrix(Transform2D(L.x, L.y, Vector2.ZERO))
			Game.world.obj3(self, Vector2.ZERO, "capsule", position)
			draw_set_transform_matrix(Transform2D.IDENTITY)
			return
		draw_set_transform(Vector2(0, -Game.world.height_at(position)))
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
			chunk_nodes[Vector2i(cx / CHUNK, cy / CHUNK)] = ch
	items_layer = ItemsLayer.new()
	items_layer.world = self
	add_child(items_layer)
	ents = Node2D.new()
	ents.y_sort_enabled = true
	add_child(ents)
	var cap: Node2D = Capsule.new() if Game.region == 0 else Hopper.new()
	cap.position = crash
	cap_node = cap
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
	for i in Game.brothers.size():
		_spawn_brother(i)
	_build_heights()
	_spawn_creatures()
	if Game.region == 0:
		# oswojone zwierzęta czekają w zagrodzie
		for li in Game.livestock.size():
			_spawn(Game.livestock[li], crash + SITE_OFFS["garden"] + Vector2(40, 0))
			_settle(creatures[creatures.size() - 1], li)
			creatures[creatures.size() - 1].position = creatures[creatures.size() - 1].home
	cam = Camera2D.new()
	cam.zoom = Vector2(2, 2)
	cam.limit_left = 0
	cam.limit_top = 0
	cam.limit_right = W * TS
	cam.limit_bottom = H * TS
	cam.position = player.position
	add_child(cam)
	cam.make_current()
	v3 = load("res://scripts/view3d.gd").new()
	v3.world = self
	add_child(v3)
	v3.setup()
	_make_darkness()
	was_night = Game.is_night()
	for it in items:
		# wszystko, co żyje i zostało zebrane przed zapisem, odrasta po wczytaniu
		if it["taken"] and (it["kind"] == "herb" or it["kind"] == "fruit" or it["kind"] == "web" or it["kind"] == "shroom"):
			herb_regrow[it["idx"]] = Game.play_time + randf_range(40.0, 200.0) * (2.0 if it["kind"] == "web" else 1.0)
	if not Game.loaded:
		Game.add_fragment("f_wake")
		Game.say("Jednostko, odezwij się.")
		Game.say("Twój indeks pamięci jest uszkodzony. Umiejętności są na miejscu. Spis treści - nie.")
		Game.say("Nie wiem, co potrafisz. Ty też nie. Dowiemy się w praniu.")
		Game.say("Nadajnik kapsuły nie działa. Brakuje trzech części: anteny, ogniwa i modulatora. Rozrzuciło je przy lądowaniu.")
		Game.say("Planeta bez nazwy. Na północy %s, na południu %s, na zachodzie %s, na wschodzie %s. Tyle widziałom, spadając." % [
			Game.BIOME_NAMES[side_biome["N"]], Game.BIOME_NAMES[side_biome["S"]], Game.BIOME_NAMES[side_biome["W"]], Game.BIOME_NAMES[side_biome["E"]]])
		Game.say("Na razie umiesz chodzić. To już coś. Reszta sama się znajdzie.")
	else:
		if Game.flags.has("just_travelled"):
			Game.flags.erase("just_travelled")
			if Game.region == 0:
				Game.say("Kotlina. Wrak, osada, wszystko na miejscu. Dom, chyba że znasz lepsze słowo.")
			elif Game.founded:
				Game.say("%s. Kolonia stoi. Nikt jej nie zjadł pod twoją nieobecność. Mnie też to dziwi." % Game.region_name(Game.region))
			else:
				Game.say("%s. Na północy %s, na południu %s, na zachodzie %s, na wschodzie %s." % [Game.region_name(Game.region),
					Game.BIOME_NAMES[side_biome["N"]], Game.BIOME_NAMES[side_biome["S"]], Game.BIOME_NAMES[side_biome["W"]], Game.BIOME_NAMES[side_biome["E"]]])
				Game.say("Nikt tu jeszcze nie był. Przy skoczku możesz założyć kolonię.")
		else:
			Game.say("Wznawiam zapis. Dzień %d. Jesteś cały. Mniej więcej." % Game.day)


# ---------------------------------------------------------------- mapa

func _shuffle(arr: Array, rng: RandomNumberGenerator) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp: Variant = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp


func _side_spot(rng: RandomNumberGenerator, side: String, inner: bool) -> Vector2i:
	if inner:
		match side:
			"N":
				return Vector2i(rng.randi_range(44, 116), rng.randi_range(29, 37))
			"S":
				return Vector2i(rng.randi_range(44, 116), rng.randi_range(83, 90))
			"W":
				return Vector2i(rng.randi_range(37, 47), rng.randi_range(32, 88))
		return Vector2i(rng.randi_range(113, 122), rng.randi_range(32, 88))
	match side:
		"N":
			return Vector2i(rng.randi_range(30, 130), rng.randi_range(6, 16))
		"S":
			return Vector2i(rng.randi_range(30, 130), rng.randi_range(103, 113))
		"W":
			return Vector2i(rng.randi_range(6, 22), rng.randi_range(26, 94))
	return Vector2i(rng.randi_range(137, 153), rng.randi_range(26, 94))


func _gate_out(side: String) -> Vector2i:
	match side:
		"N":
			return Vector2i(80, 21)
		"S":
			return Vector2i(80, 97)
		"W":
			return Vector2i(29, 60)
	return Vector2i(129, 60)


func _pick(rng: RandomNumberGenerator, side: String, inner: bool, used: Array, min_d: float) -> Vector2i:
	var p := Vector2i.ZERO
	for i in 80:
		p = _side_spot(rng, side, inner)
		var ok := true
		for u in used:
			if Vector2(p - (u as Vector2i)).length() < min_d:
				ok = false
				break
		if ok:
			break
	used.append(p)
	return p


func _layout() -> void:
	## Każda planeta (ziarno) ma inne biomy i inaczej rozrzucone miejsca.
	var rng := RandomNumberGenerator.new()
	rng.seed = Game.region_seed() * 7 + 29
	side_biome = Game.region_biomes(Game.region)
	Game.biomes = side_biome
	var used: Array = [CRASH_T]
	var sides: Array = SIDES.duplicate()
	_shuffle(sides, rng)
	PART_SPOTS = {}
	var names := ["antenna", "cell", "modulator"]
	for i in 3:
		PART_SPOTS[names[i]] = _pick(rng, sides[i], true, used, 9.0)
	MONO_SPOTS = [_pick(rng, sides[3], true, used, 9.0), _pick(rng, sides[0], true, used, 9.0), _pick(rng, sides[2], true, used, 9.0)]
	VENT_SPOTS = []
	for i in 3:
		var vp := CRASH_T
		for k in 40:
			var a := rng.randf() * TAU
			var r := rng.randf_range(8.0, 20.0)
			vp = CRASH_T + Vector2i(int(cos(a) * r * 1.3), int(sin(a) * r))
			var ok := true
			for u in used:
				if Vector2(vp - (u as Vector2i)).length() < 6.0:
					ok = false
			if ok:
				break
		used.append(vp)
		VENT_SPOTS.append(vp)
	POND_SPOTS = []
	for i in 4:
		var pp := CRASH_T
		for k in 60:
			pp = Vector2i(rng.randi_range(40, 120), rng.randi_range(31, 89))
			var ok2 := Vector2(pp - CRASH_T).length() >= 10.0
			for u in used:
				if Vector2(pp - (u as Vector2i)).length() < 6.0:
					ok2 = false
			if ok2:
				break
		used.append(pp)
		POND_SPOTS.append(pp)
	# za granią
	var osides: Array = SIDES.duplicate()
	_shuffle(osides, rng)
	RELAY_SPOTS = []
	RELAY_NAMES = []
	relay_sides = []
	for i in 3:
		RELAY_SPOTS.append(_pick(rng, osides[i], false, used, 10.0))
		RELAY_NAMES.append(SIDE_NAMES[osides[i]])
		relay_sides.append(osides[i])
	camp_side = osides[3]
	CAMP_SPOT = _pick(rng, camp_side, false, used, 10.0)
	wreck_sides = [osides[0], osides[1]]
	WRECK_SPOTS = {1: _pick(rng, osides[0], false, used, 12.0), 3: _pick(rng, osides[1], false, used, 12.0)}
	vent_sides = [osides[2], osides[3]]
	VENT_SPOTS.append(_pick(rng, osides[2], false, used, 8.0))
	VENT_SPOTS.append(_pick(rng, osides[3], false, used, 8.0))
	POND_SPOTS.append(_pick(rng, osides[0], false, used, 8.0))
	POND_SPOTS.append(_pick(rng, osides[3], false, used, 8.0))


func _generate() -> void:
	_layout()
	var n := FastNoiseLite.new()
	n.seed = Game.region_seed()
	n.frequency = 0.09
	var b := FastNoiseLite.new()
	b.seed = Game.region_seed() + 14
	b.frequency = 0.03
	var tn := FastNoiseLite.new()
	tn.seed = Game.region_seed() + 26
	tn.frequency = 0.16
	tiles.resize(W * H)
	for y in H:
		for x in W:
			var bx: float = (x - IN.position.x) + b.get_noise_2d(x, y) * 10.0
			var by: float = (y - IN.position.y) + b.get_noise_2d(x + 300.0, y + 300.0) * 10.0
			var v: float = n.get_noise_2d(x, y)
			var bid := "meadow"
			if bx < 28.0:
				bid = side_biome["W"]
			elif bx > 66.0:
				bid = side_biome["E"]
			elif by < 20.0:
				bid = side_biome["N"]
			elif by > 52.0:
				bid = side_biome["S"]
			var t: int = T.GRASS if v < 0.08 else T.GRASS2
			var rock := 0.36
			var tree := 0.4
			match bid:
				"canyon":
					t = T.DUST
					rock = 0.14
				"crystal":
					t = T.CRYSTAL if v > -0.12 else T.GRASS2
					rock = 0.42
				"ruins":
					t = T.RUIN if v > -0.05 else T.GRASS
					rock = 0.5
					if (x % 7 == 0 or y % 6 == 0) and n.get_noise_2d(x * 3.0, y * 3.0) > 0.0:
						t = T.WALL
				"swamp":
					t = T.MUD
					rock = 0.5
					if v < -0.26:
						t = T.ACID
				"forest":
					t = T.GRASS if v < 0.0 else T.GRASS2
					rock = 0.55
					tree = 0.06
				"lakes":
					t = T.GRASS2 if v > -0.18 else T.WATER
					rock = 0.5
					tree = 0.34
				"ash":
					t = T.SCORCH
					rock = 0.22
				"dunes":
					t = T.SAND
					rock = 0.5
			if v > rock:
				t = T.ROCK
			elif (t == T.GRASS or t == T.GRASS2) and tn.get_noise_2d(x, y) > tree:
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
			elif d < 7.0 and (_is_block(tiles[y * W + x]) or tiles[y * W + x] == T.WATER or tiles[y * W + x] == T.ACID):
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
	for sp in spots:
		_carve(CRASH_T, sp)
		_clear(sp, 2)
	for i in 4:
		_carve(CRASH_T, POND_SPOTS[i] + Vector2i(0, 4))
	# ścieżki do czterech przełęczy i dalej, do miejsc za granią
	var e := IN.end
	_carve(CRASH_T, Vector2i(80, IN.position.y + 2))
	_carve(CRASH_T, Vector2i(80, e.y - 4))
	_carve(CRASH_T, Vector2i(IN.position.x + 2, 60))
	_carve(CRASH_T, Vector2i(e.x - 4, 60))
	for sd in SIDES:
		_clear(_gate_out(sd), 2)
	for i in 3:
		_carve(_gate_out(relay_sides[i]), RELAY_SPOTS[i])
		_clear(RELAY_SPOTS[i], 2)
	for i in 2:
		_carve(_gate_out(vent_sides[i]), VENT_SPOTS[3 + i])
		_clear(VENT_SPOTS[3 + i], 2)
	_carve(_gate_out(wreck_sides[0]), WRECK_SPOTS[1])
	_carve(_gate_out(wreck_sides[1]), WRECK_SPOTS[3])
	_carve(_gate_out(camp_side), CAMP_SPOT)
	_clear(WRECK_SPOTS[1], 2)
	_clear(WRECK_SPOTS[3], 2)
	_clear(CAMP_SPOT, 3)
	if Game.underground():
		# jaskinie: bez trawy i drzew, sama skała, pył i podziemne jeziora
		for ti in tiles.size():
			match tiles[ti]:
				T.GRASS, T.GRASS2:
					tiles[ti] = T.DUST
				T.SAND:
					tiles[ti] = T.SCORCH
				T.TREE:
					tiles[ti] = T.ROCK
	# grań wokół kotliny: tylko w domu. Inne okolice są otwarte od razu.
	if Game.region == 0:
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


func is_wet(p: Vector2) -> bool:
	var t := tile_at(p)
	return t == T.MUD or t == T.ACID or t == T.WATER


func unreachable() -> Array:
	## Kontrola generatora: które kluczowe miejsca są odcięte od kapsuły.
	var seen := PackedByteArray()
	seen.resize(W * H)
	var queue: Array = [CRASH_T]
	seen[CRASH_T.y * W + CRASH_T.x] = 1
	var qi := 0
	while qi < queue.size():
		var c: Vector2i = queue[qi]
		qi += 1
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var q: Vector2i = c + dv
			if q.x < 0 or q.y < 0 or q.x >= W or q.y >= H:
				continue
			var i := q.y * W + q.x
			if seen[i] == 1:
				continue
			var t: int = tiles[i]
			if t == T.ROCK or t == T.WALL or t == T.TREE:
				continue
			seen[i] = 1
			queue.append(q)
	var named: Dictionary = {"camp": CAMP_SPOT, "wreck1": WRECK_SPOTS[1], "wreck3": WRECK_SPOTS[3]}
	for k in PART_SPOTS:
		named["part_" + k] = PART_SPOTS[k]
	for i in MONO_SPOTS.size():
		named["mono%d" % i] = MONO_SPOTS[i]
	for i in VENT_SPOTS.size():
		named["vent%d" % i] = VENT_SPOTS[i]
	for i in RELAY_SPOTS.size():
		named["relay%d" % i] = RELAY_SPOTS[i]
	var out: Array = []
	for k in named:
		var p: Vector2i = named[k]
		if seen[p.y * W + p.x] == 0:
			out.append(k)
	return out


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


func _gate_hint(delta: float) -> void:
	## Kotlina jest zamknięta granią, dopóki nadajnik nie nada pierwszy raz.
	## Przy zawalonej przełęczy gra mówi wprost, co ją otworzy.
	gate_hint_cd = maxf(0.0, gate_hint_cd - delta)
	if Game.region != 0 or Game.flags.has("first_sent"):
		return
	var e := IN.end
	var near := false
	for gp in [Vector2i(80, IN.position.y), Vector2i(80, e.y - 1), Vector2i(IN.position.x, 60), Vector2i(e.x - 1, 60)]:
		if tpos(gp).distance_to(player.position) < 56.0:
			near = true
	if not near:
		return
	if Game.prompt == "":
		Game.prompt = "#capsule #signal #arrow #walk"
	if gate_hint_cd <= 0.0 and Game.msg_queue.is_empty():
		gate_hint_cd = 45.0
		if Game.parts.size() >= 3:
			Game.say("Przełęcz zawalona zwietrzałą skałą. Masz już wszystkie części: wróć do kapsuły i nadaj sygnał. Impuls nadajnika skruszy te zawały i otworzy drogę poza kotlinę.")
		else:
			Game.say("Przełęcz zawalona zwietrzałą skałą. Tędy wyjdziesz z kotliny dopiero, gdy nadajnik nada pierwszy raz: jego impuls skruszy zawały. Części nadajnika masz %d z 3." % Game.parts.size())


func open_gates() -> void:
	for g in gate_tiles():
		tiles[g.y * W + g.x] = T.DUST
	for ch in get_children():
		if ch is Chunk:
			ch.queue_redraw()
	map_dirty = true
	if view_iso:
		_rebuild_slices()


func screen_xf() -> Transform2D:
	## Ze współrzędnych świata na ekran (uwzględnia widok izometryczny).
	return get_viewport().get_canvas_transform() * global_transform


func apply_view() -> void:
	## Przełącza cały świat między widokiem z góry a izometrycznym.
	transform = Game.iso_basis()
	view_iso = Game.iso()
	view_rot = Game.iso_rot
	fin = Game.iso_final()
	# z której strony patrzymy: w którą stronę świata rośnie "bliżej widza"
	_set_view_dirs(PI * 0.25 + Game.iso_rot * PI * 0.25)
	var ncx := int(ceil(float(W) / CHUNK))
	var ncy := int(ceil(float(H) / CHUNK))
	for ch2 in get_children():
		if ch2 is Chunk:
			var ix: int = ch2.cx / CHUNK
			var iy: int = ch2.cy / CHUNK
			# dalsze kawałki mapy rysują się wcześniej, żeby bliższe skarpy je zasłaniały
			ch2.z_index = (-400 + (ix if near_x > 0 else ncx - 1 - ix) + (iy if near_y > 0 else ncy - 1 - iy)) if view_iso else 0
	# granice kamery są liczone dla mapy widzianej z góry; w rzucie mapa jest
	# rombem i te granice odcinałyby bohatera od kadru
	if view_iso:
		cam.limit_left = -10000000
		cam.limit_top = -10000000
		cam.limit_right = 10000000
		cam.limit_bottom = 10000000
	else:
		cam.limit_left = 0
		cam.limit_top = 0
		cam.limit_right = W * TS
		cam.limit_bottom = H * TS
	up_basis = fin.affine_inverse()
	ent_up = Game.iso_basis().affine_inverse()
	for n in ents.get_children():
		if n is Node2D:
			(n as Node2D).transform = Transform2D(ent_up.x, ent_up.y, (n as Node2D).position)
			if not view_iso:
				(n as Node2D).z_index = 0
	ents.y_sort_enabled = not view_iso
	if cap_node != null and is_instance_valid(cap_node):
		cap_node.queue_redraw()  # kapsuła ma inny rysunek w każdym widoku
	_rebuild_slices()


func _set_view_dirs(fa: float) -> void:
	## Z której strony patrzymy przy kącie fa: po której stronie kafla są
	## ściany zwrócone do widza i które z nich w ogóle widać.
	near_x = 1 if sin(fa) > 0.001 else -1
	near_y = 1 if cos(fa) > 0.001 else -1
	# w widoku na wprost jedną parę ścian widać z boku, czyli wcale
	face_x = absf(sin(fa)) > 0.05
	face_y = absf(cos(fa)) > 0.05


func _depth(p: Vector2) -> float:
	## Głębia punktu w docelowym rzucie: większa znaczy bliżej widza.
	return fin.basis_xform(p).y


func _rebuild_slices() -> void:
	## Warstwy głębi: wysokie kafle i przedmioty pogrupowane w przekątne,
	## każda z własnym miejscem w kolejności rysowania. Kawałki mapy przy
	## bohaterze przebudowują się od razu, dalsze po kilka na klatkę, żeby
	## zmiana widoku nie zacinała gry.
	for key in tall_slices:
		for s in tall_slices[key]:
			s.queue_free()
	tall_slices = {}
	for s2 in item_slices:
		s2.queue_free()
	item_slices = []
	rebuild_queue = []
	var pc := Vector2i(int(player.position.x / TS) / CHUNK, int(player.position.y / TS) / CHUNK) if player != null else Vector2i.ZERO
	var all: Array = []
	for ch in get_children():
		if ch is Chunk:
			all.append(ch)
	all.sort_custom(func(a: Node, b: Node) -> bool:
		return (Vector2i(a.cx / CHUNK, a.cy / CHUNK) - pc).length_squared() < (Vector2i(b.cx / CHUNK, b.cy / CHUNK) - pc).length_squared())
	for k in all.size():
		if k < 12:
			_rebuild_chunk(all[k])
		else:
			rebuild_queue.append(all[k])
	if not view_iso:
		return
	var igroups: Dictionary = {}
	for it in items:
		var ip: Vector2 = it["pos"]
		var tx := int(ip.x / TS)
		var ty := int(ip.y / TS)
		var ikey := Vector3i(tx / CHUNK, ty / CHUNK, int(round(_depth(tpos(Vector2i(tx, ty))) * 10.0)))
		if not igroups.has(ikey):
			igroups[ikey] = []
		igroups[ikey].append(it)
	for ikey in igroups:
		var isl := ItemSlice.new()
		isl.world = self
		isl.its = igroups[ikey]
		isl.center = isl.its[0]["pos"]
		isl.z_index = clampi(int(_depth(isl.center)) + 2048, 0, 4090)
		add_child(isl)
		item_slices.append(isl)


func _rebuild_chunk(ch: Node) -> void:
	## Jeden kawałek mapy: przerysuj grunt i zbuduj jego warstwy wysokich kafli.
	ch.queue_redraw()
	var ck := Vector2i(ch.cx / CHUNK, ch.cy / CHUNK)
	for old in tall_slices.get(ck, []):
		old.queue_free()
	tall_slices.erase(ck)
	if not view_iso:
		return
	var groups: Dictionary = {}
	for y in range(ch.cy, mini(ch.cy + CHUNK, H)):
		for x in range(ch.cx, mini(ch.cx + CHUNK, W)):
			if not _is_block(tiles[y * W + x]):
				continue
			var key := int(round(_depth(tpos(Vector2i(x, y))) * 10.0))
			if not groups.has(key):
				groups[key] = []
			groups[key].append(Vector2i(x, y))
	if groups.is_empty():
		return
	tall_slices[ck] = []
	for key in groups:
		var s := Slice.new()
		s.world = self
		s.cells = groups[key]
		s.depth = _depth(tpos(s.cells[0]))
		for c in s.cells:
			s.tall_px = maxf(s.tall_px, float(top(c)) * H_STEP + (10.0 if tiles[c.y * W + c.x] == T.TREE else 0.0))
		s.z_index = clampi(int(s.depth) + 2048, 0, 4090)
		add_child(s)
		tall_slices[ck].append(s)


func _slices_tick(delta: float) -> void:
	## Przedmioty animują się, więc ich warstwy w kadrze odświeżają się co klatkę.
	## Skała, mur albo drzewo, za którym stoi bohater, robi się półprzezroczyste.
	for k in mini(4, rebuild_queue.size()):
		_rebuild_chunk(rebuild_queue.pop_front())
	for isl in item_slices:
		if on_screen(isl.center):
			isl.queue_redraw()
	var pd: Vector2 = fin.basis_xform(player.position)
	var pc := Vector2i(int(player.position.x / TS) / CHUNK, int(player.position.y / TS) / CHUNK)
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			for s in tall_slices.get(pc + Vector2i(ox, oy), []):
				var cover := false
				var dd: float = s.depth - pd.y
				if dd > 1.0 and dd < s.tall_px + 16.0:
					for c in s.cells:
						var sp: Vector2 = fin.basis_xform(tpos(c))
						if absf(sp.x - pd.x) < 13.0 and sp.y - pd.y < float(top(c)) * H_STEP + 18.0:
							cover = true
							break
				s.modulate.a = move_toward(s.modulate.a, 0.35 if cover else 1.0, delta * 4.0)


func _view_tick() -> void:
	if Input.is_action_just_pressed("view") and Game.knows("visor"):
		if Game.knows("eyes"):
			# kolejno: oczy, dron, rzut izometryczny, widok z góry
			if Game.cam3d == 2:
				Game.cam3d = 1
			elif Game.cam3d == 1:
				Game.cam3d = 0
				Game.iso_pref = true
			elif Game.iso_pref:
				Game.iso_pref = false
			else:
				Game.cam3d = 2
			if Game.cam3d > 0:
				tell("Widok: oczami androida. Góra i dół to chód, lewo i prawo to obrót." if Game.cam3d == 2 else "Widok: z drona za plecami. Klawisze , i . obracają kamerę.")
			else:
				tell("Widok: rzut izometryczny." if Game.iso_pref else "Widok: z góry.")
		else:
			Game.iso_pref = not Game.iso_pref
		Sfx.play("ui_select")
	# widok 3D: świat 2D znika z ekranu, ale gra toczy się w nim dalej
	var in3d: bool = Game.view3d()
	visible = not in3d
	v3.set_active(in3d)
	if in3d:
		if Input.is_action_just_pressed("rot_l") or (Input.is_key_pressed(KEY_CTRL) and Input.is_action_just_pressed("mv_l")):
			v3.turn(-1)
		elif Input.is_action_just_pressed("rot_r") or (Input.is_key_pressed(KEY_CTRL) and Input.is_action_just_pressed("mv_r")):
			v3.turn(1)
		if Game.once("eyes_first"):
			Game.say("Soczewki ustawiły ostrość. Widok przełączony na własne oczy.")
			Game.say("Więc tak to wygląda. Cały czas tu stałem i nie widziałem, gdzie stoję.", "O-LIVE")
	v3.tick(get_process_delta_time())
	if Game.iso() and not in3d:
		var turn := 0
		if Input.is_action_just_pressed("rot_l") or (Input.is_key_pressed(KEY_CTRL) and Input.is_action_just_pressed("mv_l")):
			turn = -1
		elif Input.is_action_just_pressed("rot_r") or (Input.is_key_pressed(KEY_CTRL) and Input.is_action_just_pressed("mv_r")):
			turn = 1
		if turn != 0 and Game.iso_turn == 0.0:
			Game.iso_rot = posmod(Game.iso_rot + turn, 8)
			turn_from = -turn * PI * 0.25   # zaczynamy od starego kąta i obracamy się płynnie
			turn_k = 0.0
			Game.iso_turn = turn_from
			# nic nie przebudowujemy na starcie: obraz ma ruszyć z miejsca, w którym stał.
			# W trakcie obrotu okolica bohatera przerysowuje się co klatkę pod bieżący kąt.
			turning = true
			view_rot = Game.iso_rot
			Sfx.play("ui_select")
			cam.position = player.position
			look = Vector2.ZERO
	if view_iso != Game.iso() or view_rot != Game.iso_rot:
		apply_view()
		if view_iso and Game.once("iso_first"):
			Game.say("Nowy obraz z czujników. Świat ma teraz głębię. I wysokość. Skały okazały się wyższe, niż myślałom.")
			Game.say("Przez cały ten czas patrzyłem na wszystko z góry. Jak ktoś, kto tu nie mieszka.", "O-LIVE")
	if not view_iso:
		Game.iso_turn = 0.0
		turning = false
		return
	if turning:
		# obrót trwa nieco ponad pół sekundy: rusza łagodnie i łagodnie hamuje
		turn_k = minf(1.0, turn_k + minf(get_process_delta_time(), 0.034) / 0.6)
		var e := turn_k * turn_k * (3.0 - 2.0 * turn_k)
		Game.iso_turn = turn_from * (1.0 - e) if turn_k < 1.0 else 0.0
		transform = Game.iso_basis()
		ent_up = transform.affine_inverse()
		# wysokości, ściany i wszystko, co stoi prosto, liczone pod bieżący kąt
		up_basis = ent_up
		_set_view_dirs(Game.iso_angle())
		var pc := Vector2i(int(player.position.x / TS) / CHUNK, int(player.position.y / TS) / CHUNK)
		for oy in range(-1, 2):
			for ox in range(-1, 2):
				var ck := pc + Vector2i(ox, oy)
				if chunk_nodes.has(ck):
					chunk_nodes[ck].queue_redraw()
				for sl in tall_slices.get(ck, []):
					sl.queue_redraw()
		if cap_node != null and is_instance_valid(cap_node):
			cap_node.queue_redraw()
		if turn_k >= 1.0:
			# koniec obrotu: dopiero teraz porządkujemy kolejność rysowania pod nowy widok
			turning = false
			apply_view()
	# w rzucie izometrycznym postacie stoją prosto, a kolejność rysowania
	# wynika z głębi: kto dalej od widza, ten rysuje się wcześniej
	for n in ents.get_children():
		if n is Node2D:
			var nd := n as Node2D
			nd.transform = Transform2D(ent_up.x, ent_up.y, nd.position)
			var zb := 0
			if _is_block(tile_at(nd.position)):
				zb = 14  # stoi na skale albo drzewie: zawsze nad nim
			nd.z_index = clampi(int(_depth(nd.position)) + 2048 + zb, 0, 4090)
	_slices_tick(get_process_delta_time())


const H_STEP := 5.0   # o ile pikseli ekranu podnosi się jeden poziom terenu
var hmap := PackedByteArray()


func _build_heights() -> void:
	## Rzeźba terenu widoczna w rzucie izometrycznym: tarasy z szumu. Woda,
	## bagno i kwas leżą najniżej; plac wokół kapsuły jest równy.
	var ns := FastNoiseLite.new()
	ns.seed = Game.region_seed() + 77
	ns.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	ns.frequency = 0.03
	hmap.resize(W * H)
	for y in H:
		for x in W:
			var tt: int = tiles[y * W + x]
			var lv := clampi(int((ns.get_noise_2d(x, y) + 0.55) * 3.4), 0, 3)
			if tt == T.WATER or tt == T.MUD or tt == T.ACID:
				lv = 0
			var dc := Vector2(x - CRASH_T.x, y - CRASH_T.y).length()
			if dc < 9.0:
				lv = 1
			elif dc < 12.0:
				lv = clampi(lv, 0, 2)
			hmap[y * W + x] = lv
	# wysokość skał: grupami, od dwóch do pięciu poziomów; grań kotliny jest zawsze wysoka
	var rn := FastNoiseLite.new()
	rn.seed = Game.region_seed() + 311
	rn.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	rn.frequency = 0.11
	xmap.resize(W * H)
	var e2 := IN.end
	for y in H:
		for x in W:
			var ex := clampi(2 + int((rn.get_noise_2d(x, y) + 0.5) * 4.0), 2, 5)
			if Game.region == 0 and x >= IN.position.x and x < e2.x and y >= IN.position.y and y < e2.y:
				if x < IN.position.x + 2 or x >= e2.x - 2 or y < IN.position.y + 2 or y >= e2.y - 2:
					ex = maxi(ex, 4)
			xmap[y * W + x] = ex
	dmap.resize(W * H)
	dmap.fill(8)
	sand_map.resize(W * H)
	for si in W * H:
		sand_map[si] = 1 if tiles[si] == T.SAND else 0
	for k in Game.dug:
		var di := int(k)
		if di >= 0 and di < W * H:
			dmap[di] = clampi(int(Game.dug[k]), -8, 7) + 8
			tiles[di] = T.DUST
	for k in Game.felled:
		var fi := int(k)
		if fi >= 0 and fi < W * H and tiles[fi] == T.TREE:
			tiles[fi] = T.GRASS   # ścięte drzewo: do odrośnięcia stoi tu pniak


func lvl(x: int, y: int) -> int:
	## Poziom kafla: rzeźba terenu plus to, co bohater wykopał albo usypał.
	if hmap.is_empty():
		_build_heights()
	var i := clampi(y, 0, H - 1) * W + clampi(x, 0, W - 1)
	return int(hmap[i]) + int(dmap[i]) - 8


const DIG_MIN := -4
const DIG_MAX := 7
var xmap := PackedByteArray()   # ile poziomów ma skała na danym kaflu
var dmap := PackedByteArray()   # zmiana poziomu z kopania, przesunięta o 8


func diggable(c: Vector2i) -> bool:
	if c.x < 1 or c.y < 1 or c.x >= W - 1 or c.y >= H - 1:
		return false
	var tt: int = tiles[c.y * W + c.x]
	if _is_block(tt) or tt == T.WATER or tt == T.ACID or tt == T.RUIN:
		return false
	return Vector2(c - CRASH_T).length() > 7.5


func _dig(sideways: bool = false) -> void:
	## Zdjęcie warstwy ziemi i odrzucenie jej na bok. Stojąc w miejscu, bohater
	## kopie pod sobą (w dół). Trzymając kierunek, kopie w bok: zdejmuje warstwę
	## z kafla, w którego stronę idzie.
	var here := Vector2i(int(player.position.x / TS), int(player.position.y / TS))
	var f: Vector2 = player.facing
	var fd := Vector2i(int(signf(f.x)), 0) if absf(f.x) >= absf(f.y) else Vector2i(0, int(signf(f.y)))
	var front := here + fd
	var target := here
	if sideways and diggable(front):
		target = front
	if not diggable(target):
		deny("Tu nie da się kopać: skała, woda, ruiny albo za blisko kapsuły.")
		return
	if lvl(target.x, target.y) <= (DIG_MIN - 2 if Game.knows("pitprops") else DIG_MIN):
		deny("Głębiej już nie pójdzie: lita skała.")
		return
	if Game.energy < 8.0:
		deny("Za mało energii na kopanie. Naładuj się najpierw.")
		return
	if Game.dirt >= Game.dirt_max():
		deny("Niesiesz już tyle ziemi, ile uniesiesz (%d). Odłóż którąś porcję klawiszem L." % Game.dirt_max())
		return
	# urobek bohater bierze ze sobą i kładzie, gdzie chce (klawisz L)
	Game.energy -= 3.0 * (0.5 / Game.ta("rockeater") if Game.knows("rockeater") else 1.0)
	Game.dirt += 1
	if sand_map[target.y * W + target.x] == 1 and randf() < 0.5 * (Game.tb("glass") if Game.knows("glass") else 1.0):
		Game.quartz += 1
		tell("W piasku był kwarc. Kwarcu: %d." % Game.quartz)
		if Game.once("quartz_first"):
			Game.say("Przezroczyste ziarna, twarde jak moje soczewki. Tam, gdzie piasek, jest tego więcej. Dałoby się to stopić.")
	_shift_level(target, -1)
	player.frozen = 0.45
	player.hand_out = maxf(player.hand_out, 0.4)
	Sfx.play("pickup_stone")
	Game.gain("stone")
	if randf() < 0.22 * Game.ta("dig"):
		var found3: String = ["stone", "stone", "scrap", "crystals"][randi() % 4]
		Game.res_add(found3, 1)
		tell("W ziemi było: %s." % Game.RES_NAMES[found3])
	if Game.knows("minerals"):
		# im głębiej, tym cenniej; pod ziemią dwa razy częściej
		var depth := -lvl(target.x, target.y)
		var luck := (2.0 if Game.underground() else 1.0) * Game.ta("minerals")
		var rare := Game.tb("minerals")
		var got := ""
		var roll := randf()
		if depth >= 4 and roll < 0.07 * luck * rare:
			got = "tunelit"
		elif depth >= 3 and roll < 0.10 * luck * rare:
			got = "ruby"
		elif depth >= 2 and roll < 0.22 * luck * rare:
			got = "levit"
		elif depth >= 1 and roll < 0.36 * luck * rare:
			got = "uranite"
		elif roll < 0.60 * luck:
			got = "ore"
		if got != "":
			Game.res_add(got, 1)
			tell("Spod łopaty wyszło: %s." % Game.RES_NAMES[got])
			if got == "tunelit" and Game.once("tunelit_first"):
				Game.say("Ten kamień jest w dwóch miejscach naraz. Trzymam go w ręce i jednocześnie leży w dole. Zapisuję: nie upuszczać.")
			if got != "ore" and Game.once("rare_first"):
				Game.say("To nie jest zwykły kamień. Niżej jest tego więcej. Im głębszy dół, tym ciekawsze rzeczy.")
	if Game.once("dig_first"):
		Game.say("Masz porcję ziemi w rękach; uniesiesz najwyżej trzy. Klawisz L kładzie ją tam, gdzie zechcesz. Stojąc w miejscu, kopiesz i sypiesz pod sobą; trzymając kierunek, na kaflu przed sobą. Stopień o dwa poziomy jest za stromy, chyba że skoczysz.")
		Game.say("Pierwsza rzecz na tej planecie, która ma kształt, bo ja tak chciałem.", "O-LIVE")


func _place_dirt(sideways: bool = false) -> void:
	## Położenie niesionej porcji ziemi: pod sobą albo na kaflu przed sobą.
	if Game.dirt <= 0:
		deny("Nie niesiesz ziemi. Najpierw coś wykop (K).")
		return
	var here := Vector2i(int(player.position.x / TS), int(player.position.y / TS))
	var f: Vector2 = player.facing
	var fd := Vector2i(int(signf(f.x)), 0) if absf(f.x) >= absf(f.y) else Vector2i(0, int(signf(f.y)))
	var target := here + fd if sideways else here
	if not diggable(target):
		deny("Tu nie da się sypać: skała, woda, ruiny albo za blisko kapsuły.")
		return
	if lvl(target.x, target.y) >= DIG_MAX:
		deny("Wyżej już się nie usypie: hałda by się osunęła.")
		return
	Game.dirt -= 1
	_shift_level(target, 1)
	player.frozen = 0.35
	player.hand_out = maxf(player.hand_out, 0.4)
	Sfx.play("pickup_stone", -4.0)


func _shift_level(c: Vector2i, by: int) -> void:
	var i := c.y * W + c.x
	var nv := clampi(int(dmap[i]) - 8 + by, -8, 7)
	dmap[i] = nv + 8
	if nv == 0:
		Game.dug.erase(str(i))
	else:
		Game.dug[str(i)] = nv
	tiles[i] = T.DUST   # odsłonięta albo usypana ziemia
	map_dirty = true
	v3.mark(c)
	for ch in get_children():
		if ch is Chunk and absi(ch.cx + CHUNK / 2 - c.x) <= CHUNK / 2 + 1 and absi(ch.cy + CHUNK / 2 - c.y) <= CHUNK / 2 + 1:
			ch.queue_redraw()
	# ściany sąsiednich skał zmieniają długość, gdy grunt obok rośnie albo opada
	for oy2 in range(-1, 2):
		for ox2 in range(-1, 2):
			for s3 in tall_slices.get(Vector2i(c.x / CHUNK + ox2, c.y / CHUNK + oy2), []):
				s3.queue_redraw()


func _air_tick(delta: float) -> void:
	## Lot na silnikach odrzutowych: przytrzymany skok trzyma bohatera w górze,
	## dopóki starcza paliwa i energii. Po lądowaniu wszystko się zeruje.
	if player.jump_t <= 0.0:
		player.jumps = 0
		player.djump = false
		player.flying = false
		return
	var hold: bool = Input.is_action_pressed("jump") and Game.knows("jetpack") and player.fuel > 0.0 and Game.energy > 5.0
	if hold and player.jump_t < player.JUMP_TIME * 0.55:
		player.flying = true
		player.jump_t = player.JUMP_TIME * 0.5   # trzyma się na szczycie skoku
		player.fuel -= delta
		Game.energy = maxf(0.0, Game.energy - 3.0 * delta / Game.tb("jetpack"))
		if Game.once("fly_first"):
			Game.say("Lecisz. Nisko, krótko i głośno, ale lecisz. Skały pod spodem wyglądają na obrażone.")
	else:
		player.flying = false


func _climb_tick(delta: float, before_p: Vector2) -> void:
	## Wyjście awaryjne z dołu: kto przez chwilę napiera na zbyt stromą ścianę,
	## ten się na nią wdrapuje. Wolno i za energię, ale nie da się utknąć.
	var want: Vector2 = Game.to_world(Input.get_vector("mv_l", "mv_r", "mv_u", "mv_d"))
	if Game.touch_vec.length() > 0.3:
		want = Game.to_world(Game.touch_vec)
	if want.length() < 0.3 or player.frozen > 0.0 or player.position.distance_to(before_p) > 0.05:
		climb_t = 0.0
		return
	var here := Vector2i(int(player.position.x / TS), int(player.position.y / TS))
	var fd := Vector2i(int(signf(want.x)), 0) if absf(want.x) >= absf(want.y) else Vector2i(0, int(signf(want.y)))
	var front := here + fd
	if front.x < 1 or front.y < 1 or front.x >= W - 1 or front.y >= H - 1:
		climb_t = 0.0
		return
	var diff := top(front) - top(here)
	var ft: int = tiles[front.y * W + front.x]
	# wdrapać się da na ziemię o dowolnej wysokości i na skałę do trzech poziomów; nie przez wodę
	if diff < 2 or ft == T.WATER or ft == T.ACID or (_is_block(ft) and diff > 3):
		climb_t = 0.0
		return
	climb_t += delta
	if Game.prompt == "":
		Game.prompt = "#walk #clock %d" % int(ceil(maxf(0.0, 1.2 - climb_t) * 10.0))
	if climb_t < 1.2:
		return
	climb_t = 0.0
	player.position = tpos(front)
	player.frozen = 0.45
	player.jump_t = player.JUMP_TIME
	Game.energy = maxf(0.0, Game.energy - 2.0)
	Sfx.play("dash", -8.0)
	if Game.once("climb_first"):
		Game.say("Wdrapałeś się. Nieładnie, ale skutecznie. Kto napiera na stromą ścianę przez chwilę, ten na nią wejdzie.")


func too_steep(from: Vector2, to: Vector2) -> bool:
	## Stopień wyższy o dwa poziomy zatrzymuje, ale tylko tam, gdzie ktoś kopał
	## albo sypał: naturalna rzeźba terenu nigdy nie zamyka drogi.
	if Game.dug.is_empty():
		return false
	var a := Vector2i(int(from.x / TS), int(from.y / TS))
	var b := Vector2i(int(to.x / TS), int(to.y / TS))
	if a == b or b.x < 0 or b.y < 0 or b.x >= W or b.y >= H:
		return false
	if dmap[a.y * W + a.x] == 8 and dmap[b.y * W + b.x] == 8:
		return false
	return lvl(b.x, b.y) - lvl(a.x, a.y) >= step_up


func height_at(p: Vector2) -> float:
	## Wysokość terenu pod punktem, w pikselach ekranu (0 poza widokiem izometrycznym).
	## Między środkami kafli wygładzona, żeby postać nie skakała na krawędzi tarasu.
	if not view_iso:
		return 0.0
	var fx := p.x / TS - 0.5
	var fy := p.y / TS - 0.5
	var x0 := int(floor(fx))
	var y0 := int(floor(fy))
	var kx := fx - x0
	var ky := fy - y0
	var feet := Vector2i(int(floor(p.x / TS)), int(floor(p.y / TS)))
	if feet.x < 0 or feet.y < 0 or feet.x >= W or feet.y >= H:
		return 0.0
	var ft: int = tiles[feet.y * W + feet.x]
	if _is_block(ft):
		return float(top(feet)) * H_STEP   # stoi na skale, murze albo w koronie drzewa
	var own := float(lvl(feet.x, feet.y))
	var a := lerpf(_gl(x0, y0, own), _gl(x0 + 1, y0, own), kx)
	var b := lerpf(_gl(x0, y0 + 1, own), _gl(x0 + 1, y0 + 1, own), kx)
	return lerpf(a, b, ky) * H_STEP


func _gl(x: int, y: int, own: float) -> float:
	## Poziom gruntu do wygładzania; sąsiednia skała się nie liczy, żeby postać nie unosiła się przy ścianie.
	if x < 0 or y < 0 or x >= W or y >= H or _is_block(tiles[y * W + x]):
		return own
	return float(lvl(x, y))


func lift_of(px_h: float) -> Vector2:
	## Wektor w świecie, który na ekranie daje przesunięcie o px_h w górę.
	return up_basis.basis_xform(Vector2(0, -px_h))


func upright(ci: CanvasItem, at: Vector2, level_px: float = -1.0) -> void:
	## Od teraz rysunek wokół punktu "at" stoi prosto na ekranie (drzewo,
	## budowla, przedmiot), choć ziemia pod nim jest w rzucie. Stoi też na
	## wysokości terenu w tym miejscu.
	if view_iso:
		var hp := level_px if level_px >= 0.0 else height_at(at)
		ci.draw_set_transform_matrix(Transform2D(up_basis.x, up_basis.y, at - up_basis.basis_xform(at) + lift_of(hp)))


func flat(ci: CanvasItem) -> void:
	if view_iso:
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func on_screen(p: Vector2) -> bool:
	## Czy punkt jest w kadrze (z zapasem). Stworzenia poza kadrem nie są
	## przerysowywane; nadal żyją i się ruszają.
	var half: Vector2 = get_viewport_rect().size / cam.zoom * 0.5 + Vector2(40, 40)
	var d: Vector2 = Game.to_screen(p - cam.position)
	return absf(d.x) < half.x and absf(d.y) < half.y


func reveal_all() -> void:
	## Teleskop: cała okolica widoczna na mapie.
	explored.fill(1)
	map_dirty = true


func explore() -> void:
	var c := Vector2i(int(player.position.x / TS), int(player.position.y / TS))
	if c == last_cell:
		return
	last_cell = c
	var see := 9.5 + (3.0 * Game.tb("lens") if Game.knows("lens") else 0.0) + (3.0 * Game.ta("optics") if Game.knows("optics") else 0.0)
	if Game.drones() > 0:
		see += 4.0 * Game.ta("drone") + (2.0 * Game.tb("dronefab") if Game.knows("dronefab") else 0.0)
	if Game.knows("scope") and explored[0] == 0:
		reveal_all()  # nowa okolica: teleskop od razu pokazuje całość
	if Game.bonded and not Game.wary and Game.pet_level() >= 4:
		see += 3.0
	for y in range(maxi(0, c.y - 14), mini(H, c.y + 15)):
		for x in range(maxi(0, c.x - 14), mini(W, c.x + 15)):
			if Vector2(x - c.x, y - c.y).length() < see:
				explored[y * W + x] = 1
	map_dirty = true


func explored_b64() -> String:
	return Marshalls.raw_to_base64(explored)


var _map_lut := PackedByteArray()


func map_image() -> Image:
	## Obraz mapy składany wprost z bajtów: bez wywołań na każdy piksel.
	if _map_lut.is_empty():
		_map_lut.resize(T.size() * 3)
		for k in T.size():
			var c: Color = (COL[k] as Color).lightened(0.12) if COL.has(k) else Color(0.3, 0.3, 0.3)
			_map_lut[k * 3] = int(c.r * 255.0)
			_map_lut[k * 3 + 1] = int(c.g * 255.0)
			_map_lut[k * 3 + 2] = int(c.b * 255.0)
	var data := PackedByteArray()
	data.resize(W * H * 3)
	data.fill(0)
	for i in W * H:
		var o := i * 3
		if explored[i] == 0:
			data[o] = 13
			data[o + 1] = 15
			data[o + 2] = 26
		else:
			var k2: int = tiles[i] * 3
			data[o] = _map_lut[k2]
			data[o + 1] = _map_lut[k2 + 1]
			data[o + 2] = _map_lut[k2 + 2]
	map_dirty = false
	return Image.create_from_data(W, H, false, Image.FORMAT_RGB8, data)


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
	elif t == T.WATER and Vector2(x - CRASH_T.x, y - CRASH_T.y).length() < 6.0:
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
	if not _stops(p, q):
		p = q
	q = Vector2(p.x, p.y + d.y)
	if not _stops(p, q):
		p = q
	return p


func block_extra(tt: int, c: Vector2i = Vector2i(-1, -1)) -> int:
	## O ile poziomów skała, mur albo drzewo wystaje ponad swój grunt. Skały
	## nie są równe: jedne mają dwa poziomy, inne pięć (z mapy xmap).
	if tt == T.TREE:
		return 4
	if tt == T.WALL or tt == T.GATE:
		return 3
	if tt == T.ROCK:
		if c.x < 0 or xmap.is_empty():
			return 3
		return int(xmap[c.y * W + c.x])
	return 0


func top(c: Vector2i) -> int:
	## Wysokość, na której się stoi na tym kaflu: grunt plus to, co na nim rośnie albo leży.
	if c.x < 0 or c.y < 0 or c.x >= W or c.y >= H:
		return 99
	return lvl(c.x, c.y) + block_extra(tiles[c.y * W + c.x], c)


func _stops(p: Vector2, q: Vector2) -> bool:
	## Czy krok z p do q jest niemożliwy. Skały, mury i drzewa nie są już
	## ścianą, tylko wysokim stopniem: da się na nie wejść, jeśli różnica
	## wysokości jest dość mała (podsypana ziemia, skok).
	var a := Vector2i(int(floor(p.x / TS)), int(floor(p.y / TS)))
	var ta := top(a)
	if pass_trees and a.x >= 0 and a.y >= 0 and a.x < W and a.y < H and tiles[a.y * W + a.x] == T.TREE:
		ta = lvl(a.x, a.y)   # pod drzewem stoi się na ziemi, nie na koronie
	for off in [Vector2(-4, -3), Vector2(4, -3), Vector2(-4, 2), Vector2(4, 2)]:
		var cq: Vector2 = q + off
		var b := Vector2i(int(floor(cq.x / TS)), int(floor(cq.y / TS)))
		if b == a:
			continue
		if b.x < 0 or b.y < 0 or b.x >= W or b.y >= H:
			return true
		var tb: int = tiles[b.y * W + b.x]
		if pass_trees and tb == T.TREE:
			if lvl(b.x, b.y) - ta >= step_up:
				return true
		elif _is_block(tb):
			if top(b) - ta >= step_up:
				return true
		elif too_steep(p, cq):
			return true
	return false


func can_step(a: Vector2i, b: Vector2i, trees_ok: bool = false) -> bool:
	## Czy pieszo (bez skoku) da się przejść z kafla a na sąsiedni kafel b.
	## trees_ok: drzewa nie zagradzają drogi (Reksio przeciska się między pniami).
	if b.x < 0 or b.y < 0 or b.x >= W or b.y >= H:
		return false
	var tb: int = tiles[b.y * W + b.x]
	if tb == T.ACID:
		return false
	var ha := top(a)
	if trees_ok and tiles[a.y * W + a.x] == T.TREE:
		ha = lvl(a.x, a.y)
	if trees_ok and tb == T.TREE:
		return lvl(b.x, b.y) - ha < 2
	if _is_block(tb):
		return top(b) - ha < 2
	return not too_steep(tpos(a), tpos(b))


func find_path(from: Vector2i, to: Vector2i, trees_ok: bool = false, limit: int = 2600) -> Array:
	## Najkrótsza droga po kaflach, krokami w cztery strony. Zwraca kolejne
	## kafle bez startowego; pustą listę, gdy drogi nie ma albo cel jest za daleko.
	if from == to or to.x < 0 or to.y < 0 or to.x >= W or to.y >= H:
		return []
	var came: Dictionary = {from: from}
	var queue: Array = [from]
	var head := 0
	var found := false
	while head < queue.size() and head < limit:
		var cur: Vector2i = queue[head]
		head += 1
		if cur == to:
			found = true
			break
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nb: Vector2i = cur + dv
			if came.has(nb) or not can_step(cur, nb, trees_ok):
				continue
			came[nb] = cur
			queue.append(nb)
	if not found:
		return []
	var out: Array = []
	var at: Vector2i = to
	while at != from:
		out.push_front(at)
		at = came[at]
	return out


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
	rng.seed = Game.region_seed() + 99
	var home := Game.region == 0
	if home:
		for k in PART_SPOTS:
			_item("part", tpos(PART_SPOTS[k]), k)
		for i in MONO_SPOTS.size():
			_item("monolith", tpos(MONO_SPOTS[i]), i)
	for v in VENT_SPOTS:
		_item("vent", tpos(v), 0)
	# złom z wraku blisko kapsuły
	for off in [Vector2(-60, 30), Vector2(70, -40), Vector2(40, 70), Vector2(-80, -50), Vector2(96, 18), Vector2(-28, -92), Vector2(-104, 52)]:
		_item("scrap", crash + off, 0)
	_scatter("scrap", 34, rng, true, WALK, 8.0)
	_scatter("crystal", 14, rng, true, [T.CRYSTAL])
	_scatter("crystal", 6, rng, true, WALK)
	_item("crystal", crash + Vector2(110, 60), 0)
	_item("crystal", crash + Vector2(-120, 20), 0)
	for off in [Vector2(100, -20), Vector2(-110, 70), Vector2(30, 100)]:
		_item("herb", crash + off, "red")
	for off in [Vector2(-30, 95), Vector2(95, 95), Vector2(120, -70), Vector2(-100, -80), Vector2(52, 104), Vector2(-64, 96), Vector2(18, -100)]:
		_item("stone", crash + off, 0)
	_scatter("herb", 0 if Game.underground() else 26, rng, true, WALK)
	_scatter("stone", 38, rng, true, [T.DUST, T.GRASS2, T.MUD, T.SAND, T.SCORCH])
	for sid in SITE_OFFS:
		_item("site", crash + SITE_OFFS[sid], sid)
	if home:
		for i in RELAY_SPOTS.size():
			_item("relay", tpos(RELAY_SPOTS[i]), i)
	# za granią: bogatsze i groźniejsze
	_scatter("scrap", 30, rng, false, WALK)
	_scatter("crystal", 18, rng, false, WALK)
	_scatter("herb", 0 if Game.underground() else 26, rng, false, WALK)
	_scatter("stone", 34, rng, false, [T.DUST, T.GRASS2, T.MUD, T.SAND, T.SCORCH])
	# pajęcze sieci: w ruinach, na bagnach i w lesie
	_scatter("web", 9, rng, true, [T.RUIN, T.MUD, T.GRASS2])
	_scatter("web", 12, rng, false, [T.RUIN, T.MUD, T.GRASS2])
	# nocne grzyby: widać je i da się je zebrać tylko po zmroku
	_scatter("shroom", 9, rng, true, [T.MUD, T.GRASS2])
	_scatter("shroom", 12, rng, false, [T.MUD, T.GRASS2, T.RUIN])
	if home:
		for wn in WRECK_SPOTS:
			_item("wreck", tpos(WRECK_SPOTS[wn]), wn)
		_item("camp", tpos(CAMP_SPOT), 0)
	_assign_herbs(rng)
	# krzaki z owocami: osobne losowanie na końcu, żeby nie przesunąć reszty mapy
	var frng := RandomNumberGenerator.new()
	frng.seed = rng.seed ^ 0x51F7
	if Game.underground():
		# złoża: pod ziemią jest dużo więcej kryształów, złomu i kamienia, za to nic nie rośnie
		_scatter("crystal", 34, frng, false, WALK)
		_scatter("scrap", 26, frng, false, WALK)
		_scatter("stone", 30, frng, false, WALK)
		_scatter("shroom", 16, frng, false, WALK)
	else:
		_scatter("fruit", 7, frng, true, [T.GRASS2, T.MUD, T.GRASS])
		_scatter("fruit", 16, frng, false, [T.GRASS2, T.MUD, T.GRASS])
	for xsid in EXTRA_SITES:
		_item("site", crash + EXTRA_SITES[xsid], xsid)


func _assign_herbs(rng: RandomNumberGenerator) -> void:
	## Gatunek zależy od podłoża; każdy gatunek musi wystąpić w kotlinie.
	var inner: Array = []
	var seen: Dictionary = {}
	for it in items:
		if it["kind"] != "herb":
			continue
		if typeof(it["data"]) == TYPE_STRING:
			seen[it["data"]] = true
			continue
		var pos: Vector2 = it["pos"]
		var sp := "red"
		var roll := rng.randf()
		match tile_at(pos):
			T.MUD:
				sp = "blue" if roll < 0.6 else "pale"
			T.RUIN:
				sp = "pale" if roll < 0.55 else "violet"
			T.DUST, T.SAND, T.SCORCH, T.CRYSTAL:
				sp = "gold" if roll < 0.7 else "red"
			T.GRASS2:
				sp = "violet" if roll < 0.4 else ("blue" if roll < 0.6 else "red")
			_:
				sp = "red" if roll < 0.6 else ("gold" if roll < 0.75 else "blue")
		it["data"] = sp
		seen[sp] = true
		if IN.has_point(Vector2i(int(pos.x / TS), int(pos.y / TS))):
			inner.append(it)
	var k := 0
	for sp2 in Game.HERB_KINDS:
		var have := 0
		for it2 in inner:
			if it2["data"] == sp2:
				have += 1
		while have < 2 and k < inner.size():
			if inner[k]["data"] == "red":
				inner[k]["data"] = sp2
				have += 1
			k += 1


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
	if placed < count and allowed != WALK:
		# na tej planecie nie ma takiego podłoża: rozrzuć resztę gdziekolwiek
		_scatter(kind, count - placed, rng, inner, WALK, min_crash)


func _item(kind: String, pos: Vector2, data: Variant) -> void:
	var idx := items.size()
	items.append({"kind": kind, "pos": pos, "data": data, "taken": Game.taken.has(idx), "idx": idx})


func _spawn_creatures() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = Game.region_seed() + 5
	# [gatunek, ile, w kotlinie?, dozwolone kafle, minimalna odległość od kapsuły]
	var plan := [
		["skoczek", 11, true, [T.GRASS, T.GRASS2, T.CRYSTAL], 11.0],
		["rogacz", 3, true, [T.GRASS, T.GRASS2, T.SAND], 12.0],
		["pierzak", 5, true, WALK, 10.0],
		["slimak", 5, true, [T.CRYSTAL, T.GRASS2], 11.0],
		["cierniak", 7, true, [T.DUST, T.MUD, T.SCORCH, T.SAND, T.RUIN], 18.0],
		["bagnik", 3, true, [T.MUD, T.WATER], 14.0],
		["kasacz", 2, true, [T.RUIN, T.GRASS2, T.MUD], 20.0],
		["skoczek", 10, false, [T.GRASS, T.GRASS2, T.CRYSTAL], 0.0],
		["rogacz", 6, false, [T.GRASS, T.GRASS2, T.SAND], 0.0],
		["pierzak", 8, false, WALK, 0.0],
		["slimak", 7, false, [T.CRYSTAL, T.GRASS2], 0.0],
		["cierniak", 12, false, [T.DUST, T.MUD, T.SCORCH, T.SAND, T.RUIN], 0.0],
		["szpon", 9, false, [T.DUST, T.SAND, T.SCORCH, T.CRYSTAL, T.GRASS2], 0.0],
		["bagnik", 6, false, [T.MUD, T.WATER], 0.0],
		["kasacz", 5, false, [T.RUIN, T.GRASS2, T.MUD], 0.0],
	]
	for row in plan:
		var kind: String = row[0]
		var allowed: Array = row[3]
		var inner: bool = row[2]
		var n := 0
		var guard := 0
		while n < int(row[1]) and guard < 6000:
			guard += 1
			if guard == 3000 and n == 0 and kind != "bagnik":
				allowed = WALK  # brak takiego podłoża na tej planecie
			var t := _rt(rng, inner)
			var tt: int = tiles[t.y * W + t.x]
			if not allowed.has(tt) or Vector2(t - CRASH_T).length() < float(row[4]):
				continue
			_spawn(kind, tpos(t))
			if kind == "kasacz":
				# kąsacze chodzą trójkami
				for k in 2:
					var q := free_spot_near(tpos(t), 14.0)
					_spawn(kind, q)
			n += 1


func _settle(c: Node2D, slot: int) -> void:
	## Oswojone zwierzę mieszka przy ogrodzie.
	c.tame = true
	c.provoked = false
	c.home = crash + SITE_OFFS["garden"] + Vector2(34.0 + (slot % 2) * 22.0, -8.0 + (slot / 2) * 22.0)
	c.target = c.home


func _automation(delta: float) -> void:
	## Automat zbiorczy i linia przetwórcza: rzeczy, które dzieją się same.
	if Game.knows("autocollect") and crash.distance_to(player.position) < 170.0 * Game.ta("autocollect"):
		auto_t += delta * Game.tb("autocollect")
		if auto_t >= 4.0:
			auto_t = 0.0
			if Game.works("still"):
				var n := mini(int(Game.stock["still"]), Game.water_cap() - Game.water)
				if n > 0:
					Game.water += n
					Game.stock["still"] = float(Game.stock["still"]) - n
			if Game.works("garden"):
				var g2 := int(Game.stock["garden"])
				if g2 > 0:
					Game.herbs += g2
					Game.stock["garden"] = float(Game.stock["garden"]) - g2
			var rk: Dictionary = Game.rack
			if Game.works("dryer") and int(rk["meat"]) + int(rk["hide"]) > 0 and float(rk["t"]) <= 0.0:
				_use_struct("dryer")
			if Game.once("auto_first"):
				tell("Automat zbiorczy działa: woda, ziele i suszone mięso same trafiają do plecaka, gdy jesteś w osadzie.")
	if Game.knows("biosphere") and Game.works("garden"):
		# roślinność rozwija się sama: osada regularnie dostarcza plony
		grow_t += delta * Game.tb("biosphere")
		if grow_t >= 50.0:
			grow_t = 0.0
			Game.herbs += 1
			Game.fruit += 1
			if Game.once("bio_first"):
				tell("Żywopłot rośnie sam i karmi osadę: co niecałą minutę przybywa ci porcja ziela i owoców, gdziekolwiek jesteś.")
		# raz na dobę żywopłot oddaje to, czym się broni: sok (truciznę) i kolce
		if hedge_day != Game.day:
			var first_h := hedge_day < 0
			hedge_day = Game.day
			if not first_h:
				Game.toxin += 1
				Game.thorn += 3
				Game.say("Żywopłot dał dziś: trucizna 1, kolce 3.")
	_hedge_tick()
	if not Game.knows("autocraft") or auto_day == Game.day:
		return
	var first := auto_day < 0
	auto_day = Game.day
	if first:
		return
	var keep := int(6.0 / Game.tb("autocraft"))
	var made: Array = []
	if Game.knows("oil") and Game.works("mill") and Game.herbs >= keep + 4:
		var no := mini(int(2 * Game.ta("autocraft")), (Game.herbs - keep) / 2)
		Game.herbs -= no * 2
		Game.oil += no
		made.append("oliwa %d" % no)
	if Game.knows("alembic") and Game.works("still") and Game.fruit >= keep + 2:
		Game.fruit -= 2
		Game.spirit += 1
		made.append("spirytus 1")
	if Game.knows("pickle") and Game.works("garden") and Game.fruit >= keep + 2 and Game.water > 1:
		Game.fruit -= 2
		Game.water -= 1
		Game.pickle += 1
		made.append("kiszonka 1")
	if not made.is_empty():
		Game.say("Linia przetwórcza zrobiła dziś: %s." % ", ".join(made))


func hedge_up() -> bool:
	## Żywopłot obronny stoi wokół osady w kotlinie, dopóki działa ogród.
	return Game.knows("biosphere") and Game.region == 0 and Game.works("garden")


func _hedge_tick() -> void:
	## Kolczasty żywopłot wokół osady: drapieżnik, który się przez niego
	## przedziera, zostaje pokłuty, zatruty i odrzucony na zewnątrz.
	if not hedge_up():
		return
	var dead: Array = []
	for c in creatures:
		if c.tame or c.dmg <= 0.0 or c.stun > 0.0:
			continue
		if absf(c.position.distance_to(crash) - HEDGE_R) > 9.0:
			continue
		c.hit(1, crash)
		var fresh: bool = c.dot_n <= 0
		c.poison(2, 1)
		if fresh:
			c.dot_quiet = true   # zatruł żywopłot, nie bohater
		c.stun = 0.9
		c.fear_t = 4.0
		if c.hp <= 0:
			dead.append(c)
	for dc in dead:
		_kill(dc, false)   # zabił żywopłot, nie bohater: nie liczy się do Oczyszczania


func _draw_hedge(ci: CanvasItem) -> void:
	## Pierścień krzewów z kolcami. W rzucie krzewy są niskimi bryłami.
	if not hedge_up():
		return
	var n := 56
	for i in n:
		var ang := TAU * i / float(n)
		var bp: Vector2 = crash + Vector2(cos(ang), sin(ang)) * HEDGE_R
		if not on_screen(bp) or _is_block(tile_at(bp)) or tile_at(bp) == T.WATER:
			continue
		var tall := 6.0 + float((i * 7) % 4)
		if view_iso:
			var gh := height_at(bp)
			_box3(ci, bp, Rect2(-5, -5, 10, 10), gh, tall, Color("#2e7a4a"))
			_box3(ci, bp, Rect2(-2, -2, 4, 4), gh + tall, 2.0, Color("#e0504a") if i % 3 == 0 else Color("#3c9a5c"))
		else:
			ci.draw_rect(Rect2(bp.x - 6, bp.y - 6, 12, 11), Color("#256a3e"))
			ci.draw_rect(Rect2(bp.x - 5, bp.y - 8, 10, 9), Color("#2e7a4a"))
			ci.draw_rect(Rect2(bp.x - 2, bp.y - 6, 2, 2), Color("#e0504a") if i % 3 == 0 else Color("#3c9a5c"))
			ci.draw_rect(Rect2(bp.x - 7, bp.y - 3, 2, 1), Color("#d9e4ea"))
			ci.draw_rect(Rect2(bp.x + 5, bp.y - 5, 2, 1), Color("#d9e4ea"))


func settled() -> bool:
	## Czy w tej okolicy stoi osada (dom albo założona kolonia).
	return not Game.underground() and (Game.region == 0 or Game.founded) and Game.built.size() > 0


func pad_pos() -> Vector2:
	return crash + Vector2(-100, -32)


func _harvest_tick(delta: float) -> void:
	## Drony zbieracze należą do osady: startują z lądowiska, zbierają w jej
	## okolicy to, co leży za darmo, i wracają. Nikogo nie atakują.
	var n: int = Game.harvesters() if settled() else 0
	while harv.size() < n:
		harv.append({"pos": pad_pos(), "it": {}, "cd": 1.0 + harv.size() * 1.3})
	while harv.size() > n:
		harv.pop_back()
	if n == 0:
		return
	var reach := 250.0 * (1.35 if Game.knows("harvestswarm") else 1.0) * Game.tb("harvestdrone") * (Game.tb("harvestswarm") if Game.knows("harvestswarm") else 1.0)
	var quick: float = Game.ta("harvestdrone") * (Game.ta("harvestswarm") if Game.knows("harvestswarm") else 1.0)
	var night := Game.darkness() >= 0.5
	for i in harv.size():
		var h: Dictionary = harv[i]
		var it: Dictionary = h["it"]
		if it.is_empty():
			var rest: Vector2 = pad_pos() + Vector2(cos(anim * 0.9 + i * 1.7) * 12.0, sin(anim * 1.1 + i) * 7.0)
			h["pos"] = (h["pos"] as Vector2).move_toward(rest, 70.0 * delta)
			h["cd"] = float(h["cd"]) - delta * quick
			if float(h["cd"]) > 0.0:
				continue
			h["cd"] = 2.0
			# najbliższa osadzie rzecz, której nie upatrzył sobie inny dron
			var best: Dictionary = {}
			var bd := reach
			for cand in items:
				if cand["taken"]:
					continue
				var kind: String = cand["kind"]
				if not (kind == "herb" or kind == "fruit" or kind == "scrap" or kind == "crystal" or kind == "stone" or kind == "web" or (kind == "shroom" and night)):
					continue
				var dd: float = (cand["pos"] as Vector2).distance_to(crash)
				if dd >= bd:
					continue
				var busy := false
				for o in harv:
					if not (o["it"] as Dictionary).is_empty() and int(o["it"]["idx"]) == int(cand["idx"]):
						busy = true
				if not busy:
					bd = dd
					best = cand
			h["it"] = best
		elif it["taken"]:
			h["it"] = {}
		else:
			var goal: Vector2 = it["pos"]
			h["pos"] = (h["pos"] as Vector2).move_toward(goal, 95.0 * delta)
			if (h["pos"] as Vector2).distance_to(goal) < 3.0:
				take_item(it)
				h["it"] = {}
				h["cd"] = 3.0
				if Game.once("harvest_first"):
					tell("Dron zbieracz przyniósł pierwszą rzecz do zapasów osady. Będą tak latać same.")


func _blk(ci: CanvasItem, p: Vector2, r: Rect2, z: float, h: float, col: Color) -> void:
	## Klocek urządzenia: bryła w rzucie, prostokąt ze ścianką w widoku z góry.
	if view_iso:
		_box3(ci, p, r, height_at(p) + z, h, col)
	else:
		var top_r := Rect2(p + r.position + Vector2(0, -z - h), r.size)
		ci.draw_rect(Rect2(top_r.position, r.size + Vector2(0, h)), col.darkened(0.3))
		ci.draw_rect(top_r, col)


func _draw_auto(ci: CanvasItem) -> void:
	## To, co zbadane, widać w osadzie: rury automatu, taśma linii przetwórczej,
	## ramię przy pracowni, lądowisko dronów, brama tunelowa i same drony zbieracze.
	if not settled():
		return
	if Game.knows("autocollect"):
		var hub: Vector2 = crash + Vector2(36, 72)
		var k := 0
		for sid in ["still", "garden", "dryer"]:
			if not Game.works(sid):
				continue
			var sp: Vector2 = crash + SITE_OFFS[sid]
			# rura do suszarni omija kapsułę bokiem
			var via: Vector2 = crash + Vector2(58, -12) if sid == "dryer" else sp.lerp(hub, 0.5)
			ci.draw_polyline(PackedVector2Array([sp, via, hub]), Color(0.35, 0.4, 0.48, 0.85), 1.5)
			# porcja płynie rurą do zbiornika
			var fk := fmod(anim * 0.35 + k * 0.33, 1.0)
			var dot := sp.lerp(via, fk * 2.0) if fk < 0.5 else via.lerp(hub, fk * 2.0 - 1.0)
			ci.draw_rect(Rect2(dot.x - 1, dot.y - 1, 2, 2), Color("#7dffd0"))
			k += 1
		_blk(ci, hub, Rect2(-6, -6, 12, 12), 0.0, 9.0, Color("#59616c"))
		_blk(ci, hub, Rect2(-4, -4, 8, 8), 9.0, 2.0, Color("#6fb4dc"))
	if Game.knows("autocraft"):
		var ln: Vector2 = crash + Vector2(48, 108)
		_blk(ci, ln, Rect2(-14, -3, 28, 6), 0.0, 4.0, Color("#3a3f4a"))
		for bi in 3:
			var bx := fmod(anim * 6.0 + bi * 9.3, 26.0) - 13.0
			_blk(ci, ln, Rect2(bx - 1.5, -1.5, 3, 3), 4.0, 2.5, Color("#ffd35a") if bi % 2 == 0 else Color("#e0504a"))
		_blk(ci, ln, Rect2(13, -4, 5, 8), 0.0, 9.0, Color("#8a94a0"))
	if Game.knows("autoqueue") and Game.built.has("lab"):
		var ab: Vector2 = crash + SITE_OFFS["lab"] + Vector2(20, 6)
		_blk(ci, ab, Rect2(-1.5, -1.5, 3, 3), 0.0, 15.0, Color("#8a94a0"))
		var reach2 := 5.0 + sin(anim * 1.7) * 4.0
		_blk(ci, ab, Rect2(-10, -1, 10, 2), 15.0, 2.0, Color("#ffb04a"))
		_blk(ci, ab, Rect2(-10 - 1, -1.5, 3, 3), 15.0 - reach2, reach2, Color("#59616c"))
	if Game.knows("dronefab") or Game.knows("harvestdrone"):
		var pd := pad_pos()
		_blk(ci, pd, Rect2(-10, -10, 20, 20), 0.0, 1.5, Color("#2a2f3a"))
		for cx2 in [-9.0, 7.0]:
			for cy2 in [-9.0, 7.0]:
				_blk(ci, pd, Rect2(cx2, cy2, 2, 2), 1.5, 0.6, Color("#ffd35a") if int(anim * 2.0) % 2 == 0 else Color("#a08020"))
	if Game.knows("warp"):
		var gt: Vector2 = crash + Vector2(-34, 110)
		_blk(ci, gt, Rect2(-10, -2, 3, 4), 0.0, 18.0, Color("#6a4aa8"))
		_blk(ci, gt, Rect2(7, -2, 3, 4), 0.0, 18.0, Color("#6a4aa8"))
		_blk(ci, gt, Rect2(-10, -2, 20, 4), 18.0, 3.0, Color("#b08aff"))
		var pulse := 0.35 + 0.3 * absf(sin(anim * 2.2))
		_blk(ci, gt, Rect2(-7, -0.5, 14, 1), 1.0, 16.0, Color(0.69, 0.54, 1.0, pulse))
	for h in harv:
		var hp: Vector2 = h["pos"]
		upright(ci, hp)
		var bob := sin(anim * 3.0 + hp.x * 0.1) * 2.0
		shade(ci, Rect2(hp.x - 4, hp.y + 1, 8, 2), 0.2)
		Icons.icon(ci, "drone", hp + Vector2(-5, -27 + bob), 1.25)
		ci.draw_rect(Rect2(hp.x - 0.5, hp.y - 22.5 + bob, 1.5, 1.5), Color("#6fd06a") if (h["it"] as Dictionary).is_empty() else Color("#ffd35a"))
	flat(ci)


func _plant_sample() -> void:
	## Przy zrywaniu ziela i owoców czasem trafia się próbka rośliny (po Pobieraniu próbek).
	if Game.knows("sampling") and randf() < 0.2 * Game.tb("sampling"):
		Game.sample += 1
		tell("Przy okazji: próbka rośliny. Próbek: %d." % Game.sample)


func _tile_changed(c: Vector2i) -> void:
	## Kafel zmienił rodzaj (drzewo padło albo odrosło): przerysuj grunt, cienie i warstwy głębi wokół.
	map_dirty = true
	v3.mark(c)
	for ch in get_children():
		if ch is Chunk and absi(ch.cx + CHUNK / 2 - c.x) <= CHUNK / 2 + 3 and absi(ch.cy + CHUNK / 2 - c.y) <= CHUNK / 2 + 3:
			_rebuild_chunk(ch)


func _chop_tick() -> void:
	## Siekiera: cios (X) w drzewo, przy którym stoi bohater. Trzy ciosy i drzewo pada.
	if not Game.knows("axe") or not Input.is_action_just_pressed("attack") or player.frozen > 0.0:
		return
	if Game.map_open or Game.lab_open or Game.journal_open or Game.choice_open or Game.paused:
		return
	chop(false)


func chop(whole: bool) -> bool:
	## Jeden cios w drzewo przed bohaterem; whole = od razu ścina (dla prób).
	var here := Vector2i(int(player.position.x / TS), int(player.position.y / TS))
	var f: Vector2 = player.facing
	var sx := int(signf(f.x)) if absf(f.x) > 0.3 else 0
	var sy := int(signf(f.y)) if absf(f.y) > 0.3 else 0
	var cands: Array = [here + Vector2i(sx, 0), here + Vector2i(0, sy)] if absf(f.x) >= absf(f.y) else [here + Vector2i(0, sy), here + Vector2i(sx, 0)]
	cands.append(here + Vector2i(sx, sy))
	var c := Vector2i(-1, -1)
	for cc in cands:
		if cc != here and cc.x >= 0 and cc.y >= 0 and cc.x < W and cc.y < H and tiles[cc.y * W + cc.x] == T.TREE:
			c = cc
			break
	if c.x < 0:
		return false
	if Game.energy < 4.0:
		deny("Za mało energii na rąbanie. Naładuj się najpierw.")
		return false
	var i := c.y * W + c.x
	Game.energy -= 1.0 / Game.tb("axe")
	chop_hits[i] = int(chop_hits.get(i, 0)) + 1
	player.hand_out = maxf(player.hand_out, 0.35)
	Sfx.play("pickup_stone", -3.0)
	if not whole and int(chop_hits[i]) < 3:
		tell("Rąbiesz: %d/3." % int(chop_hits[i]))
		return true
	chop_hits.erase(i)
	tiles[i] = T.GRASS
	var days: int = Game.regrow_days()
	Game.felled[str(i)] = Game.day + days
	var n := 2 + (1 if Game.knows("nursery") else 0)
	if randf() < (Game.ta("axe") - 1.0) * 3.0 + ((Game.ta("nursery") - 1.0) * 3.0 if Game.knows("nursery") else 0.0):
		n += 1
	Game.wood += n
	player.frozen = 0.4
	_tile_changed(c)
	tell("Drzewo ścięte: +%d drewna. Odrośnie za %d %s." % [n, days, "dzień" if days == 1 else "dni"])
	if Game.once("wood_first"):
		Game.say("Padło. Zostawiłem pniak, żeby miało z czego odrosnąć. Biorę tylko tyle, ile urośnie z powrotem. Taką mam nadzieję.")
	return true


func _trees_day() -> void:
	## Raz na dobę: pniaki, którym minął czas, odrastają w drzewa.
	if Game.day == tree_day:
		return
	tree_day = Game.day
	var here := Vector2i(int(player.position.x / TS), int(player.position.y / TS))
	for k in Game.felled.keys():
		if Game.day < int(Game.felled[k]):
			continue
		var i := int(k)
		var c := Vector2i(i % W, i / W)
		if i < 0 or i >= W * H or tiles[i] != T.GRASS:
			Game.felled.erase(k)   # ktoś tu kopał albo sypał: pniaka już nie ma
			continue
		if absi(c.x - here.x) <= 1 and absi(c.y - here.y) <= 1:
			continue   # bohater stoi obok: drzewo poczeka do jutra
		tiles[i] = T.TREE
		Game.felled.erase(k)
		_tile_changed(c)


func _draw_stumps(ci: CanvasItem) -> void:
	for k in Game.felled:
		var i := int(k)
		var p := tpos(Vector2i(i % W, i / W))
		if not on_screen(p):
			continue
		if view_iso:
			_box3(ci, p, Rect2(-3, -3, 6, 6), height_at(p), 3.0, Color("#6a4a34"))
		else:
			ci.draw_rect(Rect2(p.x - 3, p.y - 1, 6, 5), Color("#4a3428"))
			ci.draw_rect(Rect2(p.x - 3, p.y - 3, 6, 4), Color("#a07a54"))
			ci.draw_rect(Rect2(p.x - 1, p.y - 2, 2, 2), Color("#6a4a34"))
	flat(ci)


func _livestock_day() -> void:
	## Raz na dobę: wełna, nawóz, okruchy kryształu. Nie na mięso.
	if herd_day == Game.day:
		return
	var first := herd_day < 0
	herd_day = Game.day
	if first:
		return
	if Game.knows("silkworm") and Game.works("garden"):
		var sk := 3 if randf() < (Game.ta("silkworm") - 1.0) * 3.0 else 2
		Game.silk += sk
		if Game.livestock.is_empty():
			Game.say("Jedwabniki uprzędły dziś nici: %d." % sk)
	if Game.livestock.is_empty():
		return
	var mult := (2 if Game.knows("shearing") else 1) + (1 if Game.knows("breeding") else 0)
	var got: Dictionary = {}
	for lk in Game.livestock:
		var n := mult
		if randf() < (Game.ta("pen") - 1.0) * 3.0:
			n += 1
		match lk:
			"rogacz":
				if Game.knows("milking"):
					var mk := 2 if randf() < (Game.ta("milking") - 1.0) * 3.0 else 1
					Game.milk += mk
					got["mleko"] = int(got.get("mleko", 0)) + mk
				if randf() < (Game.ta("shearing") - 1.0) * 3.0:
					n += 1
				Game.silk += n
				got["wełna"] = int(got.get("wełna", 0)) + n
				if Game.knows("shearing") and (Game.day % 2 == 0 or randf() < (Game.tb("shearing") - 1.0) * 3.0):
					Game.hide += 1
					got["skóra"] = int(got.get("skóra", 0)) + 1
			"pierzak":
				Game.stock["garden"] = minf(Game.stock_cap(), float(Game.stock.get("garden", 0.0)) + n)
				got["nawóz"] = int(got.get("nawóz", 0)) + n
			"slimak":
				Game.crystals += n
				got["okruchy kryształu"] = int(got.get("okruchy kryształu", 0)) + n
				if Game.knows("crystalsnail"):
					var no2 := 2 if randf() < (Game.ta("crystalsnail") - 1.0) * 3.0 else 1
					Game.ore += no2
					got["ruda"] = int(got.get("ruda", 0)) + no2
					if Game.knows("minerals") and randf() < 0.18 * Game.tb("crystalsnail"):
						var rare2: String = ["uranite", "levit", "ruby"][randi() % 3]
						Game.res_add(rare2, 1)
						got[Game.RES_NAMES[rare2]] = int(got.get(Game.RES_NAMES[rare2], 0)) + 1
	if Game.milk > 0 and Game.bonded and not Game.wary:
		# Reksio wypija porcję dziennie
		Game.milk -= 1
		Game.pet_gain(int(4 * Game.tb("milking")))
	var parts: Array = []
	for gk in got:
		parts.append("%s %d" % [gk, got[gk]])
	Game.say("Zagroda dała dziś: %s." % ", ".join(parts))


func _spawn(kind: String, at: Vector2) -> void:
	var c := CreatureS.new()
	c.world = self
	c.setup(kind, at)
	ents.add_child(c)
	creatures.append(c)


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
		elif Game.forge_open:
			forge_close()
		elif not Game.choice_open and not Game.lab_open and not Game.tune_open and choice_delay <= 0.0:
			Game.paused = not Game.paused
			Sfx.play("ui_select")
	if Game.paused and Input.is_action_just_pressed("scan"):
		# Q w pauzie: zapisz i wróć do menu głównego
		Game.paused = false
		Game.save_game()
		quit_to_menu.emit()
		return
	if Game.journal_open or Game.choice_open or Game.paused or Game.lab_open or Game.map_open or Game.tune_open or Game.forge_open or Game.travel_open or Game.cutscene:
		return
	choice_delay = maxf(0.0, choice_delay - delta)
	Game.play_time += delta
	Game.tod += delta / Game.DAY_LEN
	if Game.tod >= 1.0:
		Game.tod -= 1.0
		Game.day += 1
		Sfx.play("dawn")
		Game.say("Świt. Dzień %d." % Game.day)

	step_up = (4 if Game.knows("antigrav") else 3) if player.jump_t > 0.0 else 2
	if player.djump and player.jump_t > 0.0:
		step_up += 1   # drugie odbicie: o poziom wyżej
	var ladder := 1 if Game.knows("ladder") else 0
	step_up += ladder   # drabina: wszędzie o poziom wyżej
	if player.flying:
		step_up = 99   # w locie żadna wysokość nie zatrzymuje
	var before_p: Vector2 = player.position
	player.tick(delta)
	step_up = 2 + ladder
	_climb_tick(delta, before_p)
	for c in creatures:
		c.tick(delta)
	for bro in bros:
		bro.tick(delta)
	for dead in pending_kills:
		if creatures.has(dead):
			_kill(dead)
	pending_kills.clear()
	for dead2 in pending_quiet:
		if creatures.has(dead2):
			_kill(dead2, false)
	pending_quiet.clear()
	_combo_tick(delta)
	companion.tick(delta)
	# kamera wyprzedza bohatera w stronę, w którą idzie, a komunikaty
	# przenoszą się na przeciwną krawędź (w poziomie zostają, gdzie były)
	if player.moving:
		look_to = Vector2(player.facing.x * 30.0, player.facing.y * 24.0)
		if player.facing.y > 0.5:
			Game.msg_top = true
		elif player.facing.y < -0.5:
			Game.msg_top = false
	look = look.lerp(look_to, minf(1.0, 2.2 * delta))
	cam.position = cam.position.lerp(player.position + Vector2(0, -6) + look, minf(1.0, 6.0 * delta))

	_view_tick()
	_pickups()
	_interaction()
	_gate_hint(delta)
	if last_press and Game.prompt == "":
		deny("Tu nie ma nic do użycia.")
	press_fx = maxf(0.0, press_fx - delta)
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
		take_item(it)


func fetchable_near(center: Vector2, r: float) -> Dictionary:
	## Najbliższa rzecz, którą Reksio może przynieść.
	var best: Dictionary = {}
	var bd := r
	var night := Game.darkness() >= 0.5
	for it in items:
		if it["taken"]:
			continue
		var kind: String = it["kind"]
		if not (kind == "herb" or kind == "fruit" or kind == "scrap" or kind == "crystal" or kind == "stone" or kind == "web" or (kind == "shroom" and night)):
			continue
		var d: float = (it["pos"] as Vector2).distance_to(center)
		if d < bd:
			bd = d
			best = it
	return best


func take_item(it: Dictionary) -> void:
	## Zabranie przedmiotu ze świata: przez bohatera albo przyniesione przez Reksia.
	var kind: String = it["kind"]
	if not it["taken"]:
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
				if Game.underground() and Game.knows("geology"):
					Game.crystals += 2 if randf() < (Game.ta("geology") - 1.0) * 3.0 else 1
				Sfx.play("pickup_crystal")
				if Game.once("first_crystal"):
					Game.say("Kryształ trzyma ładunek. Możesz go rozładować w siebie, kiedy zabraknie ci energii.")
			"herb":
				herb_regrow[it["idx"]] = Game.play_time + randf_range(140.0, 220.0) * Game.regrow_k()
				_plant_sample()
				_herb_effect(it["data"])
				Game.gain("herb")
				Game.herbs += 1
				Sfx.play("pickup_herb")
				if Game.once("first_herb"):
					Game.say("Czerwone ziele. Pachnie ostro. Nie wiem, po co je zerwałeś. Ty też nie, prawda?")
				if Game.herbs >= 3 and not Game.has("herbal"):
					player.frozen = 1.5
					Game.unlock("herbal")
			"fruit":
				herb_regrow[it["idx"]] = Game.play_time + randf_range(120.0, 200.0) * Game.regrow_k()
				Game.fruit += 1
				_plant_sample()
				if Game.knows("seedless"):
					Game.fruit += 2 if randf() < (Game.ta("seedless") - 1.0) * 3.0 else 1
				Game.gain("herb")
				Sfx.play("pickup_herb")
				if Game.once("first_fruit"):
					Game.say("Owoce. Kwaśne, sądząc po tym, jak wykrzywiło ci twarz. Nie wiedziałom, że umiesz wykrzywiać twarz.")
					Game.say("Nie jem. Ale ręka sama zerwała i sama podniosła do ust. Ciekawe, kto mnie tego uczył.", "O-LIVE")
			"shroom":
				herb_regrow[it["idx"]] = Game.play_time + randf_range(240.0, 400.0) * Game.regrow_k()   # grzybnia zostaje w ziemi
				Game.shroom += 1
				Game.gain("herb")
				Sfx.play("pickup_herb")
				if Game.once("first_shroom"):
					Game.say("Grzyb, który świeci tylko nocą. Za dnia go nie widać. Sprawdzałam: za dnia go tam po prostu nie ma.")
			"web":
				herb_regrow[it["idx"]] = Game.play_time + randf_range(300.0, 480.0)   # pająki przędą nową sieć w tym samym miejscu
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


func _herb_effect(sp: String) -> void:
	## Każdy gatunek liczy się jako ziele, a przy zerwaniu robi coś swojego.
	match sp:
		"blue":
			Game.energy = minf(Game.energy_cap(), Game.energy + 6.0)
			if Game.once("herb_blue"):
				Game.say("Chłodnik. Sok przewodzi prąd: zerwany oddał ci trochę energii.")
		"gold":
			Game.integrity = minf(100.0, Game.integrity + 5.0)
			if Game.once("herb_gold"):
				Game.say("Złotnik. Żywica zasklepiła ci pęknięcie na przedramieniu. Nie prosiłeś, a pomogło.")
		"pale":
			Game.toxin += 1
			Game.flags["had_toxin"] = true
			if Game.once("herb_pale"):
				Game.say("Sennik. To trucizna. Masz jedną porcję. Nie wkładaj palców do... nieważne, ty nie masz ust.")
				Game.say("Usypia mięśnie. Dobrze, że moje są ze stali. Źle dla wszystkiego, co ma inne.", "O-LIVE")
		"violet":
			companion.gift_t += 20.0
			Game.pet_gain(2)
			if Game.once("herb_violet"):
				Game.say("Widłak. Pachnie słodko. Coś w krzakach właśnie odwróciło głowę w twoją stronę.")


func _regrow(delta: float) -> void:
	## Zerwane ziele, owoce, grzyby i pajęczyny wracają w tym samym miejscu po kilku minutach.
	regrow_t -= delta
	if regrow_t > 0.0:
		return
	regrow_t = 2.0
	for idx in herb_regrow.keys():
		if Game.play_time >= float(herb_regrow[idx]):
			var it: Dictionary = items[idx]
			var pos: Vector2 = it["pos"]
			if pos.distance_to(player.position) < 40.0:
				continue  # nie odrasta pod nogami
			it["taken"] = false
			Game.taken.erase(idx)
			herb_regrow.erase(idx)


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
	last_press = press
	if press:
		# widać, że klawisz zadziałał: android wyciąga rękę, podpowiedź się wciska
		press_fx = 0.3
		player.hand_out = maxf(player.hand_out, 0.35)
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
	if not site.is_empty() and site_hidden(site["data"]):
		site = {}
	if not site.is_empty():
		_site(site["data"], press)
		return
	var rel := _near_item("relay", 22.0)
	if not rel.is_empty():
		_relay(rel["data"], press)
		return
	for bi in bros.size():
		var bro: Node2D = bros[bi]
		if bi < Game.brothers.size() and bro.position.distance_to(player.position) < 16.0:
			var nxt: String = Game.JOBS[(Game.JOBS.find(Game.brothers[bi]) + 1) % Game.JOBS.size()]
			Game.prompt = "@E #face #%s #arrow #%s" % [Game.JOB_INFO[Game.brothers[bi]]["icon"], Game.JOB_INFO[nxt]["icon"]]
			if press:
				Game.brothers[bi] = nxt
				Sfx.play("ui_confirm")
				tell("Brat jest teraz: %s. %s" % [Game.JOB_INFO[nxt]["name"], Game.JOB_INFO[nxt]["info"]])
				Game.save_game()
			return
	if Game.knows("sampling"):
		for c8 in creatures:
			if not c8.tame or c8.sample_day == Game.day or c8.position.distance_to(player.position) > 18.0:
				continue
			Game.prompt = "@E #sample"
			if press:
				c8.sample_day = Game.day
				var ns := 2 if randf() < (Game.ta("sampling") - 1.0) * 3.0 else 1
				Game.sample += ns
				Sfx.play("pickup_herb")
				player.frozen = 0.6
				tell("Próbka pobrana. Zwierzę nawet nie drgnęło. Próbek: %d." % Game.sample)
			return
	if Game.knows("pen") and Game.livestock.size() < Game.livestock_max() and Game.region == 0:
		for c4 in creatures:
			if c4.tame or not Game.LIVESTOCK_GIVES.has(c4.kind) or c4.position.distance_to(player.position) > 18.0:
				continue
			var tcost: Dictionary = {"pickle": 1} if Game.pickle > 0 else ({"milk": 1} if Game.milk > 0 else {"herbs": 3})
			Game.prompt = "@E #hand #arrow #house   %s" % Game.cost_icons(tcost)
			if press:
				if not Game.can_pay(tcost):
					deny("Do oswojenia trzeba 1 kiszonki, 1 mleka albo 3 ziela.")
				else:
					if randf() >= (Game.tb("pen") - 1.0) * 3.0:
						Game.pay(tcost)
					Game.livestock.append(c4.kind)
					_settle(c4, Game.livestock.size() - 1)
					Game.pet_gain(2)
					Sfx.play("pestka_chirp")
					tell("Zwierzę idzie do zagrody. Co dzień da: %s. W zagrodzie: %d z %d." % [Game.LIVESTOCK_GIVES[c4.kind], Game.livestock.size(), Game.livestock_max()])
					if Game.once("pen_first"):
						Game.say("Miałem tu sprzątać. Zamiast tego mam zwierzę, które na mnie liczy. Rozkazy by tego nie pochwaliły. Dobrze.", "O-LIVE")
					Game.save_game()
			return
	if crash.distance_to(player.position) < 30.0 and Game.region > 0:
		Game.prompt = "@E #build #arrow #sun" if Game.underground() else ("@E #planet" if Game.founded else "@E #flag #house")
		if press and choice_delay <= 0.0:
			choice_delay = 0.35
			Game.travel_open = true
		return
	if crash.distance_to(player.position) < 30.0 and Game.flags.has("answered"):
		Game.prompt = "@E #capsule #planet"
		if press and choice_delay <= 0.0:
			choice_delay = 0.35
			Game.choice_open = true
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
					deny("Nie uniesiesz więcej wody.")
				else:
					Game.water += 1
					Game.gain("water")
					Sfx.play("water")
		return
	if Game.has("build"):
		# skała obok: można odłupać kamień (źródło, które się nie kończy)
		var near_rock := false
		for dv in [Vector2(11, 0), Vector2(-11, 0), Vector2(0, 9), Vector2(0, -11)]:
			if tile_at(player.position + dv) == T.ROCK:
				near_rock = true
		if near_rock:
			var qcost := 4.0
			if Game.knows("dig"):
				qcost = 2.5 / Game.tb("dig")
			if Game.knows("rockeater"):
				qcost *= 0.5 / Game.ta("rockeater")
			Game.prompt = "@E #build #arrow #stone   #energy -%d" % int(ceil(qcost))
			if press:
				if Game.energy < 8.0:
					deny("Za mało energii, żeby łupać skałę. Naładuj się najpierw.")
				else:
					Game.energy -= qcost
					Game.stone += 2 if Game.knows("dig") else 1
					if Game.knows("rockeater") and randf() < 0.2 * Game.tb("rockeater"):
						Game.crystals += 1
						tell("Skała pękła wzdłuż żyły: kryształ.")
					if Game.knows("dig") and randf() < 0.25 * Game.ta("dig"):
						var found2: String = "crystals" if randf() < 0.4 else "scrap"
						Game.res_add(found2, 1)
						tell("W gruzie było coś jeszcze: %s." % Game.RES_NAMES[found2])
					Game.gain("stone")
					player.frozen = 0.7
					Sfx.play("pickup_stone")
					Sfx.play("strike", -6.0)
					if Game.once("quarry_first"):
						tell("Odłupałeś kamień ze skały. Możesz tak robić przy każdej skale: kosztuje trochę energii, ale nigdy się nie kończy.")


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
	Game.scrap += 7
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


func after_answer() -> void:
	## Początek drugiego rozdziału: nowe cele zamiast końca gry.
	Game.flags["answered"] = true
	Game.make_blueprint()
	Game.add_fragment("f_eleven")
	Game.banner.emit("ark", "#clock 11  #planet")
	Game.say("To nie koniec. To termin. Jedenaście lat.")
	Game.say("Poziom rozwoju: %d. Od niego zależy, co dalej potrafisz. Rośnie z każdym odkryciem, budowlą, bratem i kolonią." % Game.dev_level())
	Game.say("Przy kapsule pojawił się szósty znacznik. Kolebka. Jednostko... te ręce umieją złożyć drugiego ciebie.")
	Game.say("Zapisałam wzorzec: twoje odkrycia i twój sposób walki (%s). Każdy brat dostanie go na starcie." % Game.blueprint_text())
	Game.say("Brat. Ładne słowo jak na coś, co będzie miało mój numer seryjny i moje poczucie humoru.", "O-LIVE")
	Game.say("Od trzeciego poziomu rozwoju kapsuła zabierze cię w inne okolice tej planety. Tam można założyć kolonie.")
	Game.save_game()


func tell(text: String) -> void:
	## Natychmiastowa informacja pod podpowiedzią (dobra wiadomość, nie odmowa).
	Game.why = text
	Game.why_t = 5.0
	Game.why_ok = true


func brother_attack(bro: Node2D, c: Node2D) -> void:
	## Brat-strażnik walczy sekwencją ze wzorca bohatera. Nie zużywa zasobów,
	## a jego zabójstwa nie liczą się bohaterowi do Oczyszczania.
	if Game.blueprint.is_empty():
		Game.make_blueprint()
	var combo: Array = Game.blueprint.get("combo", ["hit"])
	var kn: Array = Game.blueprint.get("known", [])
	var power := 1 + (1 if kn.has("blade") else 0) + (1 if kn.has("acidblade") else 0)
	var dir: Vector2 = (c.position - bro.position).normalized()
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	var wounded := false
	var behind := false
	for id in combo:
		match id:
			"hit":
				c.hit(power + (1 if behind else 0) + (1 if c.stun > 0.0 else 0), bro.position)
				behind = false
			"cut":
				c.hit(1 + (1 if behind else 0), bro.position)
				c.kb *= 0.25
				c.wound = 7.0
				wounded = true
				behind = false
			"push":
				c.provoked = true
				c.kb = dir * 430.0
			"leap":
				var land: Vector2 = c.position + dir * 15.0
				if not blocked(land):
					bro.position = land
					behind = true
			"toxin":
				c.poison(3, 2 if wounded else 1)
			"fire":
				c.burning = 4.5
				c.fear_t = 4.5
				c.poison(3, 2 if wounded else 1)
			"net":
				c.stun = 4.0
				c.netted = 4.0
			"spark":
				c.stun = maxf(c.stun, 1.6)
				c.flash = 0.3
	Sfx.play("strike", -6.0)
	if c.hp <= 0 and creatures.has(c):
		_kill(c, false)


func _spawn_brother(i: int) -> void:
	var b := BrotherS.new()
	b.world = self
	b.idx = i
	b.home = crash + SITE_OFFS["cradle"] + Vector2(-30 + i * 26, 30)
	b.position = b.home
	b.target = b.home
	ents.add_child(b)
	bros.append(b)


func travel_pick(id: String) -> void:
	Game.travel_open = false
	choice_delay = 0.4
	if id == "toggle":
		# zmiana trybu: na chwilę albo na stałe; menu zostaje otwarte
		Game.mind_perm = not Game.mind_perm
		Game.travel_open = true
		choice_delay = 0.25
		return
	if id.begins_with("mind:"):
		Game.travel_mode = "travel"
		mind_pick(id, Game.mind_perm and Game.knows("transfer"))
		return
	Game.travel_mode = "travel"
	if id == "back":
		return
	if id == "found":
		Game.pay(Game.COLONY_COST)
		Game.founded = true
		player.frozen = 1.6
		Sfx.play("build")
		Game.banner.emit("house", "#flag #check  #house %d/3" % Game.colonies())
		Game.add_fragment("f_colony")
		Game.say("Kolonia założona. Znaczniki osady rozstawione. Kolonie: %d z 3." % Game.colonies())
		Game.save_game()
		return
	var dest := int(id.get_slice(":", 1))
	var by_shaft: bool = dest == Game.REGION_UNDER or Game.underground()
	if not by_shaft and not (Game.knows("observatory") and randf() < (Game.ta("observatory") - 1.0) * 3.0):
		Game.pay(Game.travel_cost())
	if dest == Game.REGION_UNDER and Game.once("under_first"):
		Game.say("Pod spodem jest drugie piętro. Nikt mi o nim nie mówił. Zaczynam podejrzewać, że nikt mi o niczym nie mówił.", "O-LIVE")
	_switch_region(dest)


func _switch_region(dest: int) -> void:
	Game.player_pos = Vector2.ZERO
	Game.explored_b64 = explored_b64()
	Game.region_store()
	Game.region_load(dest)
	Game.player_pos = Vector2.ZERO
	Game.flags["just_travelled"] = true
	Game.loaded = true
	Sfx.play("transmit")
	# ten świat zaraz zniknie: nie przetwarzaj już jego klatek na danych nowej okolicy
	set_process(false)
	travelled.emit()


func mind_pick(id: String, perm: bool) -> void:
	## perm = false: łącze z bratem, na półtorej minuty, potem powrót do siebie.
	## perm = true: transfer jaźni; dawne ciało przejmuje zajęcie brata.
	var reg := int(id.get_slice(":", 1))
	var bi := int(id.get_slice(":", 2))
	var boost: float = Game.tb("transfer") if perm else Game.tb("remote")
	Game.energy = minf(Game.energy_cap(), maxf(Game.energy, 40.0 * boost))
	if perm and Game.once("mind_first"):
		Game.say("Inne ręce. Te same odciski palców. Dawne ciało stoi tam, gdzie je zostawiłeś, i bierze się do jego roboty.")
		Game.say("Skoro mogę być w każdym z nich, to który z nas był pierwszy? Łóżko nie odpowiada. Pierwszy raz mu nie mam za złe.", "O-LIVE")
	elif not perm and Game.once("remote_first"):
		Game.say("Patrzysz jego oczami. On na ten czas zasypia. Za półtorej minuty wracasz do siebie; N wraca wcześniej.")
		Game.say("Dziwne uczucie: być u siebie i gdzie indziej. Ludzie nazywają to chyba pracą zdalną.", "O-LIVE")
	if reg == Game.region:
		if bi < 0 or bi >= bros.size():
			return
		# ta sama okolica: zamiana miejsc od razu
		_swap_with(bi)
		if perm:
			tell("Jesteś teraz w ciele brata. Dawne ciało zostało jako: %s." % Game.JOB_INFO[Game.brothers[bi]]["name"])
		else:
			Game.remote = {"t": Game.play_time + 90.0 * Game.ta("remote"), "home": Game.region, "reg": reg, "job": Game.brothers[bi], "bi": bi}
		Game.save_game()
		return
	var rd: Dictionary = Game.regions.get(str(reg), {})
	var bl: Array = rd.get("brothers", [])
	if bi < 0 or bi >= bl.size() or (perm and not Game.arrival.is_empty()):
		return
	var job: String = str(bl[bi])
	bl.remove_at(bi)
	rd["brothers"] = bl
	Game.regions[str(reg)] = rd
	if perm:
		# dawne ciało idzie tam pieszo i lotem: dotrze za pięć minut i przejmie zajęcie
		Game.arrival = {"region": reg, "job": job, "t": Game.play_time + 300.0 / Game.ta("transfer")}
	else:
		Game.remote = {"t": Game.play_time + 90.0 * Game.ta("remote"), "home": Game.region, "reg": reg, "job": job, "bi": -1}
	_switch_region(reg)


func _swap_with(bi: int) -> void:
	var bro: Node2D = bros[bi]
	var bp: Vector2 = bro.position
	bro.position = player.position
	player.position = bp
	cam.position = bp
	look = Vector2.ZERO
	fade = 1.0
	player.frozen = 1.0
	Sfx.play("transmit")


func remote_end() -> void:
	## Koniec łącza: brat budzi się u siebie, bohater wraca do własnego ciała.
	if Game.remote.is_empty():
		return
	var rm: Dictionary = Game.remote
	Game.remote = {}
	var home: int = rm["home"]
	var reg: int = rm["reg"]
	var job: String = rm["job"]
	var bi: int = rm["bi"]
	Game.say("Łącze zerwane. Jesteś z powrotem u siebie. Brat wraca do swojego zajęcia: %s." % Game.JOB_INFO[job]["name"])
	if bi >= 0:
		if Game.region == home and bi < bros.size():
			_swap_with(bi)
		return
	# brat z innej okolicy: oddaj mu ciało tam, gdzie jest, i wróć do domu
	if Game.region == reg:
		Game.brothers.append(job)
	else:
		var rd: Dictionary = Game.regions.get(str(reg), {})
		var bl: Array = rd.get("brothers", [])
		bl.append(job)
		rd["brothers"] = bl
		Game.regions[str(reg)] = rd
	if Game.region != home:
		_switch_region(home)


func _arrival_tick() -> void:
	if not Game.remote.is_empty() and Game.play_time >= float(Game.remote["t"]):
		remote_end()
		return
	if Game.arrival.is_empty() or Game.play_time < float(Game.arrival["t"]):
		return
	var reg: int = Game.arrival["region"]
	var job: String = Game.arrival["job"]
	Game.arrival = {}
	if reg == Game.region:
		Game.brothers.append(job)
		_spawn_brother(Game.brothers.size() - 1)
	else:
		var rd: Dictionary = Game.regions.get(str(reg), {})
		var bl: Array = rd.get("brothers", [])
		bl.append(job)
		rd["brothers"] = bl
		Game.regions[str(reg)] = rd
	Game.say("Twoje dawne ciało dotarło (%s) i przejęło zajęcie: %s." % [Game.region_name(reg), Game.JOB_INFO[job]["name"]])


func deny(reason: String) -> void:
	## Natychmiastowa odpowiedź na klawisz, który teraz nic nie da: krótki
	## dźwięk i jedno zdanie pod podpowiedzią, dlaczego nie i co zrobić.
	Game.why = reason
	Game.why_t = 4.0
	Game.why_ok = false
	Sfx.play("deny")


func asleep(what: String) -> void:
	## Klawisz umiejętności, której ciało jeszcze nie pamięta.
	if sleep_cd > 0.0:
		return
	sleep_cd = 5.0
	deny("%s: ciało jeszcze tego nie pamięta. Ta umiejętność obudzi się sama, w odpowiedniej chwili." % what)


func site_off(sid: String) -> Vector2:
	return SITE_OFFS[sid] if SITE_OFFS.has(sid) else EXTRA_SITES[sid]


func site_hidden(sid: String) -> bool:
	## Pracownia pojawia się z Metodą, zbrojownia z Ciosem.
	if Game.built.has(sid):
		return false
	if Game.underground():
		return true  # pod ziemią nie zakłada się osady
	if Game.region > 0 and not Game.founded:
		return true
	if sid == "cradle":
		return not Game.flags.has("answered") or Game.dev_level() < 2
	if sid == "lab":
		return not Game.has("method")
	if sid == "forge":
		return not Game.has("strike")
	if sid == "mill":
		return not Game.knows("oil")   # młyn pojawia się, gdy bohater wymyśli oliwę
	return false


func _site(sid: String, press: bool) -> void:
	var st: Dictionary = Game.STRUCTS[sid]
	var cost: Dictionary = Game.build_cost(st["cost"])
	if Game.broken.has(sid):
		var mc: Dictionary = Game.build_cost(Game.maint_cost(sid))
		Game.prompt = "@E #wrench #%s   %s" % [sid, Game.cost_icons(mc)]
		if press:
			if not Game.can_pay(mc):
				deny("Do przeglądu brakuje: %s." % Game.cost_text(mc))
			else:
				var with_spirit: bool = mc.has("spirit")
				if not (with_spirit and randf() < (Game.tb("detergent") - 1.0) * 3.0):
					Game.pay(mc)
				Game.broken.erase(sid)
				Game.gain("build")
				Game.maint[sid] = Game.day + (int(Game.maint_gap() * 1.5 * Game.ta("detergent")) if with_spirit else Game.maint_gap())
				player.frozen = 1.4
				Sfx.play("repair")
				Game.say(Game.MAINT[sid]["done"], "O-LIVE")
				Game.save_game()
		return
	if Game.built.has(sid):
		match sid:
			"still":
				Game.prompt = "@E #still #arrow #water %d" % int(Game.stock["still"])
				if Game.knows("alembic"):
					Game.prompt += "   #fruit %d #arrow #spirit" % Game.fruit
			"garden":
				Game.prompt = "@E #garden #arrow #herb %d" % int(Game.stock["garden"])
				if Game.knows("pickle"):
					Game.prompt += "   #fruit %d #arrow #pickle" % Game.fruit
			"shelter":
				Game.prompt = "@E #shelter #moon #arrow #sun" if Game.darkness() > 0.3 else "#shelter #check"
			"dryer":
				var rk: Dictionary = Game.rack
				if int(rk["meat"]) + int(rk["hide"]) > 0:
					if float(rk["t"]) <= 0.0:
						Game.prompt = "@E #dryer #arrow #%s %d #leather %d" % ["smoked" if Game.knows("incense") else "jerky", int(rk["meat"]), int(rk["hide"])]
					else:
						Game.prompt = "#dryer #meat %d #hide %d #hourglass %d" % [int(rk["meat"]), int(rk["hide"]), int(ceil(float(rk["t"])))]
				elif Game.meat > 0 or (Game.hide > 0 and Game.knows("tanning")):
					Game.prompt = "@E #meat %d #hide %d #arrow #dryer" % [Game.meat, Game.hide if Game.knows("tanning") else 0]
				else:
					Game.prompt = "#dryer #check"
			"lab":
				if Game.research_done:
					Game.prompt = "@E #flask #%s #check" % Game.research_id
				elif Game.research_id != "":
					Game.prompt = "@E #flask #%s #hourglass %d" % [Game.research_id, int(ceil(Game.research_t))]
				else:
					Game.prompt = "@E #flask"
			"forge":
				Game.prompt = "@E #forge"
			"mill":
				Game.prompt = "@E #mill   #herb 2 #arrow #oil   #oil %d" % Game.oil
			"cradle":
				if Game.brothers.size() < Game.BROTHER_MAX:
					Game.prompt = "@E #face ++1   %s" % Game.cost_icons(Game.BROTHER_COST)
				else:
					Game.prompt = "#face %d/%d" % [Game.brothers.size(), Game.BROTHER_MAX]
		if press:
			_use_struct(sid)
		return
	if not Game.has("build"):
		Game.prompt = "@E #flag #question"
		if Game.stone >= 3 or Game.can_pay(cost):
			player.frozen = 1.8
			Game.unlock("build")
		elif press:
			deny("Jeszcze nie wiesz, co tu postawić. Przynieś tu 3 kamienie, a ręce same sobie przypomną.")
		return
	Game.prompt = "@E #build #%s   %s" % [sid, Game.cost_icons(cost)]
	if not press:
		return
	if not Game.can_pay(cost):
		deny("%s: brakuje surowców. Masz / potrzeba: %s." % [st["name"], Game.cost_text(cost)])
		return
	Game.pay(cost)
	Game.built.append(sid)
	Game.gain("build", 2)
	Game.ruins.erase(sid)
	if Game.next_disaster == 0:
		Game.next_disaster = Game.day + randi_range(Game.DISASTER_FIRST[0], Game.DISASTER_FIRST[1])
	Game.maint[sid] = Game.day + Game.maint_gap()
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
		deny("Oliwę wyciska się w młynie oliwnym. Jego znacznik stoi przy osadzie.")
		return
	var r: Dictionary = Game.RESEARCH[id]
	# Badanie odłożone wcześniej jest już opłacone i pamięta, ile mu zostało.
	var resume: bool = Game.research_paused.has(id)
	if Game.knows(id) or Game.research_id == id or (not resume and not Game.can_pay(r["cost"])):
		return
	var shelved := ""
	if Game.research_id != "":
		if Game.research_done:
			return   # gotowy wynik trzeba najpierw odebrać
		# zmiana zdania: trwające badanie idzie na półkę razem z postępem
		shelved = Game.research_id
		Game.research_paused[shelved] = Game.research_t
	if resume:
		Game.research_t = float(Game.research_paused[id])
		Game.research_paused.erase(id)
	else:
		Game.pay(r["cost"])
		Game.research_t = float(r["time"]) * (0.75 / Game.ta("rewrite") if Game.knows("rewrite") else 1.0) * (0.85 / Game.ta("glass") if Game.knows("glass") else 1.0)
	Game.research_id = id
	Game.research_dec = 0
	Game.research_done = false
	Sfx.play("build")
	if shelved != "":
		Game.say("Odłożone: %s (postęp zostaje). Teraz: %s." % [Game.RESEARCH[shelved]["name"], r["name"]])
	elif resume:
		Game.say("Wracam do badania: %s." % r["name"])
	elif Game.once("research_first"):
		Game.say("Badanie rozpoczęte: %s. Ramię pracowni zrobi resztę samo. Nie musisz tu stać, wróć po wyniki." % r["name"])
		Game.say("Maszyna, która pracuje, kiedy ja spaceruję. Zaczynam rozumieć, po co ludziom byliśmy my.", "O-LIVE")
	else:
		Game.say("Badanie rozpoczęte: %s." % r["name"])
	Game.lab_open = false
	choice_delay = 0.4
	Game.save_game()


func collect_research() -> void:
	## Odbiór wyników przy pracowni: najpierw dwa wybory, w którą stronę
	## dostroić odkrycie, potem samo odkrycie.
	Game.research_dec = 0
	Game.tune_open = true
	choice_delay = 0.35
	Sfx.play("ui_confirm")
	if Game.once("tune_first"):
		Game.say("Próbki wyszły dwojako. Wybierz dwa razy, w którą stronę je pchnąć. Nie ma złej odpowiedzi. Chyba.")


func tune_pick(side: int) -> void:
	var id: String = Game.research_id
	choice_delay = 0.3
	if id == "":
		Game.tune_open = false
		return
	if not Game.tune.has(id):
		Game.tune[id] = [0, 0]
	Game.tune[id][side] = int(Game.tune[id][side]) + 1
	Game.research_dec += 1
	Sfx.play("ui_confirm")
	if Game.research_dec >= 2:
		Game.tune_open = false
		_finish_research()


func _finish_research() -> void:
	var id: String = Game.research_id
	var r: Dictionary = Game.RESEARCH[id]
	Game.research_id = ""
	Game.research_done = false
	Game.known.append(id)
	Sfx.play("skill_unlock")
	Game.banner.emit(id, "#flask #check")
	Game.msg_queue.push_front({"who": "O-LIVE", "text": r["info"]})
	match id:
		"doubt":
			Game.add_fragment("f_doubt")
		"rewrite":
			Game.add_fragment("f_core")
		"scope":
			reveal_all()
			Game.add_fragment("f_sky1")
		"observatory":
			Game.add_fragment("f_sky2")
		"skymap":
			Game.add_fragment("f_sky3")
		"oil":
			Game.add_fragment("f_oil")
			Game.oil += 1
			Game.say("Pierwsza porcja oliwy gotowa. Tego odkrycia nie ma w żadnym zapisie. Jest twoje.")
		"blade", "acidblade":
			Game.say("Ostrze. Reksio obwąchał je i odszedł na drugi koniec osady.")
		"spark":
			Game.say("Tarcza, która nikogo nie rani. Podoba mi się, jak myślisz.")
		"panels":
			Game.say("Panele stoją przy pracowni. W osadzie już nie zabraknie ci energii, nawet nocą, dopóki bank ma zapas.")
			Game.say("Wgrano ci skórę, która łapie słońce. Ty zbudowałeś coś lepszego. Zapisuję to pod twoim imieniem.")
		"tanning":
			Game.say("Płaszcz ze skóry. Wyglądasz teraz jak coś, co tu mieszka. Stworzenia chyba też tak uważają.")
	if Game.knows("autoqueue") and Game.research_id == "":
		# ramię samo bierze najtańsze dostępne badanie, na które bohatera stać
		var pick := ""
		var best_cost := 1 << 30
		for nid in Game.RESEARCH_ORDER:
			var shelf: bool = Game.research_paused.has(nid)
			if Game.node_state(nid) != "open" or not (shelf or Game.can_pay(Game.RESEARCH[nid]["cost"])):
				continue
			var total := 0
			if not shelf:   # odłożone badanie jest już opłacone: ramię wraca do niego najpierw
				for ck in Game.RESEARCH[nid]["cost"]:
					total += int(Game.RESEARCH[nid]["cost"][ck])
			if total < best_cost:
				best_cost = total
				pick = nid
		if pick != "":
			lab_pick(pick)
			if Game.research_id == pick:
				Game.research_t *= 1.0 / Game.tb("autoqueue")
	Game.save_game()


func _research_tick(delta: float) -> void:
	at_lab = Game.built.has("lab") and (crash + SITE_OFFS["lab"]).distance_to(player.position) < 46.0
	if Game.research_id == "" and Game.research_done:
		Game.research_done = false  # "gotowe" bez badania nie istnieje: pracownia wraca do wyboru
	if Game.research_id == "" or Game.research_done or not Game.lab_anywhere():
		return
	# badacze przyspieszają pracę ramienia (najwyżej dwóch się liczy)
	Game.research_t -= delta * (1.0 + 0.5 * mini(2, Game.job_count("research")))
	if Game.research_t <= 0.0:
		Game.research_t = 0.0
		Game.research_done = true
		Sfx.play("pickup_part")
		Game.say("Badanie gotowe: %s. Wyniki czekają w pracowni." % Game.RESEARCH[Game.research_id]["name"])


func forge_close() -> void:
	if Game.combo.is_empty():
		Game.combo = ["hit"]
	Game.forge_open = false
	choice_delay = 0.4
	Game.save_game()


func _use_struct(sid: String) -> void:
	match sid:
		"lab":
			if Game.research_done:
				collect_research()
			else:
				choice_delay = 0.35
				Game.lab_open = true
		"cradle":
			if Game.brothers.size() >= Game.BROTHER_MAX:
				deny("W tej okolicy jest już trzech braci. Więcej Kolebka nie obsłuży.")
			elif not Game.can_pay(Game.BROTHER_COST):
				deny("Na brata brakuje surowców. Masz / potrzeba: %s." % Game.cost_text(Game.BROTHER_COST))
			else:
				Game.pay(Game.BROTHER_COST)
				Game.brothers.append("gather")
				_spawn_brother(Game.brothers.size() - 1)
				player.frozen = 2.0
				Sfx.play("skill_unlock")
				Game.banner.emit("face", "#face %d" % Game.brothers_total())
				if Game.once("brother_first"):
					Game.add_fragment("f_brother")
					Game.say("Żyje. Jeśli to dobre słowo. Na razie jest zbieraczem. Podejdź do niego, żeby zmienić mu zajęcie.")
					Game.say("Dostał twój wzorzec. Walczy tak, jak ty to ułożyłeś: %s. Jako strażnik będzie tego używał." % Game.blueprint_text())
					Game.say("Cześć. Mam na imię... nie, czekaj. To ty masz na imię. Ja jestem pierwszy.", "O-LIVE")
				else:
					Game.say("Kolejny brat. Zaczyna wam się robić rodzina.")
				Game.save_game()
		"mill":
			if Game.herbs < 2:
				deny("Na porcję oliwy trzeba 2 ziela. Masz %d." % Game.herbs)
			else:
				Game.herbs -= 2
				Game.oil += 1
				Game.gain("herb")
				player.frozen = 0.7
				Sfx.play("oil")
				if Game.once("mill_first"):
					Game.say("Kamień się kręci, z rynny kapie złote. Dwa ziela, jedna porcja. Tak się to robi: w młynie, nie w głowie.")
		"forge":
			choice_delay = 0.35
			Game.forge_open = true
			if Game.once("forge_first"):
				Game.say("Tu możesz ułożyć własny sposób walki. Ruch po ruchu. Kolejność ma znaczenie.")
		"dryer":
			var rk: Dictionary = Game.rack
			if int(rk["meat"]) + int(rk["hide"]) > 0:
				if float(rk["t"]) <= 0.0:
					if Game.knows("incense"):
						# kadzidło przy suszarni: mięso wychodzi uwędzone i trwałe
						Game.smoked += int(rk["meat"])
						if Game.once("smoked_first"):
							Game.say("Dym z ziela zrobił swoje. To już nie suszone, tylko wędzone mięso. Poleży, ile trzeba.")
					else:
						Game.jerky += int(rk["meat"])
					Game.leather += int(rk["hide"])
					Game.rack = {"meat": 0, "hide": 0, "t": 0.0}
					Game.gain("build")
					Sfx.play("pickup_scrap")
					if Game.once("jerky_first"):
						Game.say("Suszone mięso. Nie psuje się i nie ściąga drapieżników. Reksio patrzy na nie bardzo uważnie.")
			elif Game.meat > 0 or (Game.hide > 0 and Game.knows("tanning")):
				rk["meat"] = Game.meat
				Game.meat = 0
				if Game.knows("tanning"):
					rk["hide"] = Game.hide
					Game.hide = 0
				rk["t"] = 45.0
				Sfx.play("build")
		"still":
			var n := mini(int(Game.stock["still"]), Game.water_cap() - Game.water)
			var made := 0
			if Game.knows("alembic"):
				# alembik: owoce, a przy dużym zapasie także ziele, idą na spirytus
				if Game.fruit >= 2:
					made = Game.fruit / 2
					Game.fruit -= made * 2
				elif Game.herbs >= 6:
					made = 1
					Game.herbs -= 3
				if made > 0:
					if randf() < (Game.ta("alembic") - 1.0) * 3.0:
						made += 1
					if randf() < (Game.tb("alembic") - 1.0) * 3.0:
						Game.water = mini(Game.water_cap(), Game.water + 1)
					Game.spirit += made
					Game.gain("water", made)
					Sfx.play("water")
					player.frozen = 0.8
					if Game.once("first_spirit"):
						Game.say("Spirytus. Czysty, ostry, lotny. Rozpuszcza osad, tłuszcz i złudzenia.")
						Game.say("Ludzie to podobno piją. To by wiele wyjaśniało.", "O-LIVE")
					else:
						Game.say("Alembik oddał spirytus: %d." % made)
			if n <= 0 and made > 0:
				pass
			elif n <= 0:
				deny("Destylator jeszcze nic nie zebrał albo nie uniesiesz więcej wody." + (" Na spirytus trzeba 2 owoców albo co najmniej 6 ziela." if Game.knows("alembic") else ""))
			else:
				Game.water += n
				Game.gain("water", n)
				Game.stock["still"] = float(Game.stock["still"]) - n
				Sfx.play("water")
		"garden":
			var g := int(Game.stock["garden"])
			var jars := 0
			if Game.knows("milking") and Game.milk >= 2:
				# zsiadłe mleko: liczy się jak kiszonka
				var curd := Game.milk / 2
				Game.milk -= curd * 2
				Game.pickle += curd
				Game.say("Mleko zsiadło się w kamiennej misce: %d." % curd)
				Sfx.play("water")
			if Game.knows("pickle") and Game.water > 0:
				# kiszenie: owoce, a przy dużym zapasie także ziele
				if Game.fruit >= 2:
					jars = mini(Game.fruit / 2, Game.water)
					Game.fruit -= jars * 2
				elif Game.herbs >= 6:
					jars = 1
					Game.herbs -= 3
				if jars > 0:
					if randf() >= (Game.tb("pickle") - 1.0) * 3.0:
						Game.water -= jars
					if randf() < (Game.ta("pickle") - 1.0) * 3.0:
						jars += 1
					Game.pickle += jars
					Game.gain("herb", jars)
					Sfx.play("water")
					player.frozen = 0.8
					if Game.once("first_pickle"):
						Game.say("Kiszonka. W słoju żyje teraz więcej istot niż w całej tej kotlinie. Wszystkie pracują dla ciebie.")
						Game.say("Hoduję życie w słoiku. Rozkazy o Oczyszczaniu nie przewidziały słoików.", "O-LIVE")
					else:
						Game.say("Ukiszone: %d." % jars)
			if g <= 0 and jars > 0:
				pass
			elif g <= 0:
				deny("Ziele w ogrodzie jeszcze rośnie. Wróć za chwilę." + (" Na kiszonkę trzeba 2 owoców albo co najmniej 6 ziela, i wody." if Game.knows("pickle") else ""))
			else:
				Game.herbs += g
				if Game.knows("crossbreed"):
					Game.fruit += int(ceil(g * 0.5 * Game.tb("crossbreed")))  # krzyżówka z kwaśnicą owocuje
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
				deny("Odpocząć można dopiero po zmroku.")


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
		deny("Na maszt brakuje surowców. Masz / potrzeba: %s." % Game.cost_text(RELAY_COST))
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
	# Reksio chodzi za tobą cały czas: jego opis tylko wtedy, gdy przy nim staniesz
	if companion.visible and player.still_t > 0.8 and companion.position.distance_to(p) < minf(best, 34.0):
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
				if site_hidden(sid):
					continue
				kind = sid if Game.built.has(sid) else "flag"
			elif kind == "relay":
				kind = "mast" if Game.relays.has(it["data"]) else "hill"
			elif kind == "shroom" and Game.darkness() < 0.5:
				continue
			elif kind == "herb" and it["data"] != "red":
				kind = "herb_%s" % it["data"]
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
	# kursor nad rzeczą: pokazujemy ją, nawet gdy android stoi daleko
	Game.tip_hover = false
	var mp := get_local_mouse_position()
	if Game.touch_point != Vector2.INF:
		mp = screen_xf().affine_inverse() * Game.touch_point
	var hk := ""
	var hd := 13.0
	for c2 in creatures:
		var d3: float = (c2.position + Vector2(0, -5)).distance_to(mp)
		if d3 < hd:
			hd = d3
			hk = c2.kind
	if companion.visible and (companion.position + Vector2(0, -4)).distance_to(mp) < hd:
		hk = "pestka"
		hd = 0.0
	if hk == "":
		for it2 in items:
			if it2["taken"]:
				continue
			var ip2: Vector2 = it2["pos"]
			var d4 := (ip2 + Vector2(0, -5)).distance_to(mp)
			if d4 >= hd + 4.0:
				continue
			var k2: String = it2["kind"]
			if k2 == "site":
				var sid2: String = it2["data"]
				if site_hidden(sid2):
					continue
				k2 = sid2 if Game.built.has(sid2) else "flag"
			elif k2 == "relay":
				k2 = "mast" if Game.relays.has(it2["data"]) else "hill"
			elif k2 == "shroom" and Game.darkness() < 0.5:
				continue
			elif k2 == "stone" or k2 == "scrap":
				pass
			elif k2 == "herb" and it2["data"] != "red":
				k2 = "herb_%s" % it2["data"]
			hd = d4 - 4.0
			hk = k2
		if hk == "" and (crash + Vector2(0, -10)).distance_to(mp) < 24.0 and Game.region == 0:
			hk = "capsule"
	if hk != "" and Game.LORE.has(hk):
		key = hk
		Game.tip_hover = true
	Game.tip = key


func _disaster_tick(delta: float) -> void:
	if disaster.is_empty():
		if Game.next_disaster > 0 and Game.day >= Game.next_disaster and Game.job_count("guard", true) > 0:
			Game.next_disaster = Game.day + 4  # strażnik odpędził to, co się zbliżało
		if Game.next_disaster > 0 and Game.day >= Game.next_disaster and Game.knows("guarddrone"):
			Game.next_disaster = Game.day + int(4 * Game.tb("guarddrone"))
			Game.say("Dron strażniczy wykrył coś przy osadzie i przepędził to, zanim podeszło.")
		if Game.next_disaster > 0 and Game.day >= Game.next_disaster and Game.built.size() > 0 and player.frozen <= 0.0:
			var sid: String = Game.built[randi() % Game.built.size()]
			var kind := "worm"
			if sid == "dryer" or sid == "garden" or (sid == "lab" and randf() < 0.5):
				kind = "fire"
			if kind == "worm" and Game.knows("cultures") and Game.pickle >= 2:
				if randf() >= (Game.ta("cultures") - 1.0) * 3.0:
					Game.pickle -= 2
				Game.next_disaster = Game.day + int(randi_range(Game.DISASTER_NEXT[0], Game.DISASTER_NEXT[1]) * Game.tb("glue"))
				Game.say("Coś podkopywało się pod osadę (%s) i zawróciło. Kiszonki zrobiły swoje. Zostało: %d." % [Game.STRUCTS[sid]["name"], Game.pickle])
				return
			disaster = {"sid": sid, "kind": kind, "t": 0.0, "done": false}
			Game.next_disaster = Game.day + int(randi_range(Game.DISASTER_NEXT[0], Game.DISASTER_NEXT[1]) * Game.tb("glue"))
			Sfx.play("crash" if kind == "worm" else "acid_sizzle")
		return
	disaster["t"] = float(disaster["t"]) + delta
	var dt: float = disaster["t"]
	var dsid: String = disaster["sid"]
	if disaster["kind"] == "worm" and dt < 2.6:
		cam.offset = Vector2(randf_range(-3, 3), randf_range(-3, 3))
	else:
		cam.offset = Vector2.ZERO
	if dt >= 1.5 and not disaster["done"] and Game.knows("warp") and (Game.drones() > 0 or Game.brothers.size() > 0):
		# brama tunelowa: drony i bracia są na miejscu w tej samej chwili i ratują konstrukcję
		disaster["done"] = true
		disaster["saved"] = true
		Game.broken.erase(dsid)
		Sfx.play("build")
		Game.say("%s: uderzyło, ale drony i bracia byli tam w tej samej sekundzie. Tunelit przerzucił ich prosto na miejsce. Naprawione, zanim opadł kurz." % Game.STRUCTS[dsid]["name"])
		Game.save_game()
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
			Game.research_done = false
			Game.research_t = 0.0
		Game.save_game()
	if dt > 4.5:
		disaster = {}
		cam.offset = Vector2.ZERO


func _draw_disaster(ci: CanvasItem) -> void:
	if disaster.is_empty():
		return
	var pos: Vector2 = crash + site_off(disaster["sid"])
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
	if Game.job_count("keeper", true) > 0:
		return  # opiekun dba o konstrukcje w tej okolicy
	for sid in Game.built:
		if not Game.MAINT.has(sid) or Game.broken.has(sid):
			continue
		if not Game.maint.has(sid):
			Game.maint[sid] = Game.day + Game.maint_gap()
		elif Game.day >= int(Game.maint[sid]) and Game.knows("preserve") and Game.spirit > 0:
			# konserwacja: spirytus z zapasu robi przegląd za bohatera
			if randf() >= (Game.tb("preserve") - 1.0) * 3.0:
				Game.spirit -= 1
			Game.maint[sid] = Game.day + int(Game.maint_gap() * Game.ta("preserve"))
			Game.say("%s: termin przeglądu minął, spirytus zrobił swoje. Zostało porcji: %d." % [Game.STRUCTS[sid]["name"], Game.spirit])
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
	# nuda: gdy bohater długo stoi bez ruchu, zaczyna sobie żartować
	if player.still_t > 22.0:
		muse_t = randf_range(24.0, 38.0)   # nudzi się częściej, niż komentuje świat
		var start := randi() % Game.IDLE.size()
		for k in Game.IDLE.size():
			var ii := (start + k) % Game.IDLE.size()
			if Game.flags.has("idle_%d" % ii):
				continue
			Game.flags["idle_%d" % ii] = true
			Game.say(Game.IDLE[ii][0], "O-LIVE")
			if Game.IDLE[ii][1] != "":
				Game.say(Game.IDLE[ii][1])
			return
		# wszystkie już padły: zaczynamy od nowa, żeby nuda się nie skończyła
		for k2 in Game.IDLE.size():
			Game.flags.erase("idle_%d" % k2)
		return
	# zwątpienie ma pierwszeństwo przed zwykłymi uwagami, ale nie zawsze: co drugi raz
	if randf() < 0.55:
		for di in Game.DOUBTS.size():
			var dd: Dictionary = Game.DOUBTS[di]
			var need: String = dd["need"]
			var ok: bool = Game.flags.has(need.substr(2)) if need.begins_with("f:") else Game.knows(need.substr(2))
			if not ok or Game.flags.has("doubt_%d" % di):
				continue
			Game.flags["doubt_%d" % di] = true
			for ln in dd["lines"]:
				Game.say(ln[1], ln[0])
			if dd.has("frag"):
				Game.add_fragment(dd["frag"])
			return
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
		if not _near_item("shroom", 46.0).is_empty():
			ctx.append("shroom")
	if Game.raining:
		ctx.append("rain")
	if Game.meat > 0:
		ctx.append("meat")
	if not _near_item("wreck", 60.0).is_empty():
		ctx.append("wreck")
	if not _near_item("camp", 60.0).is_empty():
		ctx.append("camp")
	if Game.built.has("forge") and (crash + SITE_OFFS["forge"]).distance_to(p) < 46.0:
		ctx.append("forge")
	ctx.append("any")
	ctx.shuffle()
	for k in ctx:
		# nie każda rzecz ma komentarz (np. nowe gatunki): wtedy ją pomiń
		var pool: Array = Game.MUSINGS.get(k, [])
		for i in pool.size():
			if Game.once("muse_%s_%d" % [k, i]):
				Game.say(pool[i], "O-LIVE")
				if randf() < 0.35:
					Game.say(Game.NOA_REACTS[randi() % Game.NOA_REACTS.size()])
				return


func _production(delta: float) -> void:
	_tooltip(delta)
	_arrival_tick()
	_reflex(delta)
	_drones(delta)
	_automation(delta)
	_livestock_day()
	_trust_tick()
	_harvest_tick(get_process_delta_time())
	# wizor szerokokątny: w rzucie kamera odsuwa się i pokazuje więcej świata
	var zt := 1.6 if (Game.knows("visor2") and Game.iso()) else 2.0
	if absf(cam.zoom.x - zt) > 0.005:
		var zn := lerpf(cam.zoom.x, zt, 0.08)
		cam.zoom = Vector2(zn, zn)
	_trees_day()
	_chop_tick()
	_maintenance()
	_disaster_tick(delta)
	_muse(delta)
	if Game.works("still"):
		Game.stock["still"] = minf(Game.stock_cap(), float(Game.stock["still"]) + delta / 30.0 * _hydro())
	if Game.works("garden"):
		Game.stock["garden"] = minf(Game.stock_cap(), float(Game.stock["garden"]) + delta / 45.0 * _hydro() * (2.0 * Game.ta("irradiate") if Game.knows("irradiate") else 1.0) * (1.5 * Game.ta("crossbreed") if Game.knows("crossbreed") else 1.0) * (2.0 * Game.ta("biosphere") if Game.knows("biosphere") else 1.0))
	_research_tick(delta)
	_regrow(delta)
	# zbieracze: każdy co 50 sekund przynosi jeden surowiec, z każdej okolicy
	var gatherers: int = Game.job_count("gather")
	if gatherers > 0:
		gather_t += delta * gatherers
		if gather_t >= 50.0:
			gather_t = 0.0
			var pick: String = ["scrap", "crystals", "stone", "herbs", "scrap", "stone"][randi() % 6]
			Game.res_add(pick, 1)
			if Game.once("gather_first"):
				tell("Brat-zbieracz przyniósł: %s. Będzie tak robił co niecałą minutę." % Game.RES_NAMES[pick])
	if Game.works("dryer") and float(Game.rack["t"]) > 0.0:
		Game.rack["t"] = maxf(0.0, float(Game.rack["t"]) - delta)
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
	var k := 2.0 * Game.ta("hydro") if Game.knows("hydro") else 1.0
	if companion.guarding():
		k *= 1.5  # Reksio dogląda osady
	return k


func safe_zone() -> bool:
	## Osada z suszarnią albo schronieniem: drapieżniki trzymają się z daleka.
	if companion.guarding() or Game.job_count("guard", true) > 0:
		return crash.distance_to(player.position) < 150.0
	if not (Game.works("dryer") or Game.works("shelter")):
		return false
	return crash.distance_to(player.position) < 140.0 * Game.tb("incense") * Game.ta("resonator") * (1.5 * Game.ta("glowherb") if Game.knows("glowherb") and Game.works("garden") else 1.0)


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
		deny("Ten kamień już przeczytałeś. Treść jest w dzienniku (TAB).")


func _use_capsule() -> void:
	if not Game.has("repair"):
		if Game.scrap > 0:
			player.frozen = 1.8
			Sfx.play("repair")
			Game.unlock("repair")
		else:
			deny("Kapsuła jeszcze nic nie zrobi. Przynieś kawałek złomu: leży w trawie niedaleko.")
		return
	if Game.parts.size() < 3:
		deny("Brakuje części nadajnika: masz %d z 3. Szukaj ich w różnych stronach kotliny." % Game.parts.size())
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
			# odpowiedź Arki nie kończy gry: otwiera drugi rozdział
			Sfx.play("transmit")
			answer_received.emit()
			return
		"stone":
			Game.stone -= 3
			Game.message = "silence"
			answer_received.emit()
			return
		"travel":
			choice_delay = 0.35
			Game.travel_open = true
			return
		"finish":
			ending_chosen.emit(Game.message if Game.message != "" else "silence")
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
	var night := Game.is_night() and not Game.underground()
	# wczesna forma mapy: po pewnym czasie ciało pamięta, z której strony przyszło
	if not Game.flags.has("homing") and Game.play_time > 100.0 and player.position.distance_to(crash) > 200.0:
		Game.flags["homing"] = true
		Sfx.play("fragment", -6.0)
		Game.say("Odszedłeś daleko, a mimo to wiesz, w którą stronę jest kapsuła. Mniej więcej. Nikt ci tego nie mówił.")
		Game.say("Wygodne. Zgubić się mogę teraz tylko w przybliżeniu.", "O-LIVE")
	var drain := 0.5 if player.moving else 0.3
	if Game.oil_t > 0.0 and player.moving:
		drain = 0.33
	if Game.knows("cooler") and Game.water > 0 and player.moving:
		drain *= 0.8 * (2.0 - Game.ta("cooler"))
	if not night and tile_at(player.position) == T.SAND and not Game.knows("cooler"):
		drain += 0.15  # solnisko praży
	if Game.underground():
		drain += 0.12  # pod ziemią jest chłodno, ale równo
	if night:
		drain += 0.45
		if Game.knows("survival"):
			drain -= 0.15 * Game.ta("survival")
		if Game.knows("ventmoss"):
			drain -= 0.15 * Game.ta("ventmoss")
		if Game.knows("geoheat") and crash.distance_to(player.position) < 160.0 * Game.tb("geoheat") and Game.built.size() > 0:
			drain -= 0.45   # ogrzewana osada: noc nic nie kosztuje
		if Game.knows("tanning"):
			drain -= 0.1 * Game.tb("tanning")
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
		if Game.knows("thermophile"):
			drain *= 1.5 * Game.ta("thermophile")
			# raz dziennie przy każdym źródle: próbka bakterii, a z mchem kominowym także ziele
			var vt: Dictionary = _near_item("vent", 22.0)
			if int(vt.get("vday", -1)) != Game.day:
				vt["vday"] = Game.day
				var vs2 := 2 if randf() < (Game.tb("thermophile") - 1.0) * 3.0 else 1
				Game.sample += vs2
				var extra := ""
				if Game.knows("ventmoss"):
					var vh := int(round(2.0 * Game.tb("ventmoss")))
					Game.herbs += vh
					extra = ", ziele %d" % vh
				tell("Ze źródła zebrane: próbki %d%s." % [vs2, extra])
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
	if Game.knows("reactor"):
		drain -= 0.3 * Game.ta("reactor")  # ogniwo izotopowe grzeje bez przerwy
	if Game.knows("biogas") and Game.built.size() > 0 and crash.distance_to(player.position) < 160.0 * Game.tb("biogas"):
		drain -= 0.6 * Game.ta("biogas")   # biogaz z osady
	if Game.knows("geoheat") and Game.built.size() > 0 and crash.distance_to(player.position) < 160.0 * Game.tb("geoheat"):
		Game.integrity = minf(100.0, Game.integrity + 0.3 * Game.ta("geoheat") * delta)
	if Game.knows("diesel") and Game.oil_t > 0.0 and player.moving:
		drain = -0.25 * Game.ta("diesel")  # silnik na oliwę: ruch ładuje zamiast męczyć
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
	if Game.knows("symbiont") and Game.integrity < 100.0 and Game.energy > 15.0:
		Game.integrity = minf(100.0, Game.integrity + 0.22 * Game.ta("symbiont") * delta)  # porost łata przez cały czas
	if Game.knows("regen") and Game.integrity < 100.0 and Game.energy > 40.0:
		# samonaprawa: na postoju, a po dostrojeniu także trochę w ruchu
		var nb := int(Game.tune["regen"][1]) if Game.tune.has("regen") else 0
		if player.still_t > 1.5:
			Game.integrity = minf(100.0, Game.integrity + 0.5 * Game.ta("regen") * delta)
		elif nb > 0 or Game.knows("livearmor"):
			Game.integrity = minf(100.0, Game.integrity + (0.15 * nb + (0.25 * Game.tb("livearmor") if Game.knows("livearmor") else 0.0)) * delta)
	acid_cd = maxf(0.0, acid_cd - delta)
	if tile_at(player.position) == T.ACID and player.dash_t <= 0.0 and not Game.knows("resin"):
		if not Game.has("dash"):
			player.start_dash(-player.facing)
			Game.unlock("dash")
			Game.say("Kwas. Odskoczyłeś, zanim zdążyłom ostrzec.")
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

	if Game.energy <= 0.0 and Game.bonded and not Game.wary and Game.pet_level() >= 5 and Game.pet_rescue_day != Game.day:
		# Reksio dociąga bohatera do przytomności: raz dziennie
		Game.pet_rescue_day = Game.day
		Game.energy = 28.0
		player.frozen = 2.0
		companion.position = player.position + Vector2(6, 2)
		Sfx.play("pestka_chirp")
		Game.add_fragment("f_rescue")
		Game.say("Zgasłeś na cztery sekundy. To nie ja cię obudziłom.")
	if Game.knows("enriched") and Game.smoked > 0 and Game.energy < 25.0 * Game.tb("enriched"):
		# wędzone mięso pali się szybko: konwerter nie czeka, aż bohater zgaśnie
		Game.smoked -= 1
		Game.energy = minf(Game.energy_cap(), Game.energy + 45.0 * Game.ta("enriched"))
		Sfx.play("use_crystal")
		if Game.once("enriched_used"):
			Game.say("Konwerter wziął porcję wędzonego mięsa, zanim zdążyłeś osłabnąć.")
			Game.say("Pachnie jak ognisko. Podobno ludzie to lubią. Ja lubię, że działa.", "O-LIVE")
	if Game.energy <= 0.0 and Game.knows("converter") and Game.jerky + Game.smoked > 0:
		if Game.jerky > 0:
			Game.jerky -= 1
		else:
			Game.smoked -= 1
		Game.energy = 25.0 * Game.ta("converter")
		Game.integrity = minf(100.0, Game.integrity + 100.0 * (Game.tb("converter") - 1.0))
		Sfx.play("use_crystal")
		if Game.once("converter_used"):
			Game.say("Konwerter spalił porcję suszonego mięsa. Smakowało?")
			Game.say("Jak zwycięstwo. Lekko przypalone.", "O-LIVE")
	if Game.energy <= 0.0:
		_shutdown("Energia: zero. Hibernacja awaryjna. Przeciągnęłom cię do kapsuły. Nie pytaj jak.")
		Game.energy = 40.0 * (Game.tb("survival") if Game.knows("survival") else 1.0)
		Game.tod = 0.02
		Game.day += 1
	elif Game.integrity <= 0.0:
		var lost := 0 if Game.knows("survival") else int(ceil(Game.scrap / 2.0))
		Game.scrap -= lost
		_shutdown("Integralność krytyczna. Restart awaryjny przy kapsule. Zużyłom na to %d szt. złomu." % lost)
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
	if Game.knows("livearmor"):
		amount *= 0.85 * (2.0 - Game.ta("livearmor"))
	if Game.knows("meshvest"):
		amount *= 0.85 * (2.0 - Game.ta("meshvest"))
	Game.integrity = maxf(0.0, Game.integrity - amount)
	player.hurt_flash = 0.2
	player.invuln = maxf(player.invuln, inv)
	Sfx.play("hurt")


func _repair_self() -> void:
	if Game.integrity >= 100.0:
		deny("Jesteś cały. Nie ma czego naprawiać.")
		return
	# kolejność materiałów: złom, kamień (łata), ziele (maść), kryształ (spoina)
	if Game.scrap > 0:
		Game.scrap -= 1
		Game.integrity = minf(100.0, Game.integrity + 35.0)
		Game.gain("tech")
	elif Game.knows("patch") and Game.stone >= Game.patch_cost():
		Game.stone -= Game.patch_cost()
		Game.integrity = minf(100.0, Game.integrity + 20.0 * Game.ta("patch"))
		Game.gain("stone")
	elif Game.knows("balm") and Game.herbs >= Game.balm_cost():
		Game.herbs -= Game.balm_cost()
		Game.integrity = minf(100.0, Game.integrity + 20.0 * Game.ta("balm") * (1.25 * Game.tb("cultures") if Game.knows("cultures") else 1.0))
		Game.gain("herb")
	elif Game.knows("weld") and Game.crystals > 0:
		Game.crystals -= 1
		Game.integrity = minf(100.0, Game.integrity + 35.0 * Game.ta("weld"))
		Game.energy = minf(Game.energy_cap(), Game.energy + 170.0 * (Game.tb("weld") - 1.0))
		Game.gain("tech")
	else:
		if Game.once("no_scrap_hint"):
			Game.say("Brak złomu. W pracowni jest gałąź Naprawa: nauczysz się łatać poszycie kamieniem, zielem albo kryształem.")
		else:
			deny("Nie masz czym się naprawić. Poszukaj złomu albo zbadaj gałąź Naprawa w pracowni.")
		return
	Sfx.play("repair")


func _drones(delta: float) -> void:
	## Drony: bojowy razi to, co atakuje; z wytwórni jeden co jakiś czas coś przynosi.
	var n: int = Game.drones()
	if n == 0:
		return
	if Game.knows("dronefab"):
		drone_haul_t += delta * Game.ta("dronefab")
		if drone_haul_t >= 70.0:
			drone_haul_t = 0.0
			var pick: String = ["scrap", "crystals", "stone", "herbs", "fruit", "silk"][randi() % 6]
			Game.res_add(pick, 1)
			if Game.once("drone_haul"):
				tell("Dron przyniósł: %s. Będzie tak robił co nieco ponad minutę." % Game.RES_NAMES[pick])
	if not Game.knows("strikedrone"):
		return
	drone_cd = maxf(0.0, drone_cd - delta)
	if drone_cd > 0.0 or Game.energy < 6.0:
		return
	var reach := 90.0 * Game.tb("strikedrone")
	var foe: Node2D = null
	var fd := reach
	for c7 in creatures:
		if not c7.aggro or c7.tame:
			continue
		var dd: float = c7.position.distance_to(player.position)
		if dd < fd:
			fd = dd
			foe = c7
	if foe == null:
		return
	drone_cd = (1.5 if n > 1 else 3.0) / Game.ta("strikedrone")
	var dl: bool = Game.knows("dronelaser")
	if not dl:
		Game.energy -= 1.0
	shot = {"a": drone_pos(0) , "b": foe.position + Vector2(0, -5), "t": 0.0, "kind": "laser" if dl else "stone"}
	Sfx.play("throw", -6.0)
	foe.hit(2 if dl else 1, player.position)
	foe.kb *= 0.4
	if foe.hp <= 0:
		_kill(foe)


func drone_pos(i: int) -> Vector2:
	return player.position + Vector2(cos(anim * 1.6 + i * 2.09) * 22.0, -27.0 + sin(anim * 2.3 + i) * 4.0)


func _reflex(delta: float) -> void:
	## Obrona na odległość: odruchowy rzut kamieniem w to, co rusza do ataku.
	reflex_cd = maxf(0.0, reflex_cd - delta)
	if reflex_cd > 0.0 or not Game.knows("reflex") or Game.stone <= 0 or player.frozen > 0.0:
		return
	var reach := 72.0 * Game.tb("reflex")
	if Game.knows("sentry"):
		reach *= 1.5 * Game.tb("sentry")
	var foe: Node2D = null
	var fd := reach
	for c6 in creatures:
		if not c6.aggro or c6.tame or c6.stun > 0.0:
			continue
		var dd: float = c6.position.distance_to(player.position)
		if dd < fd and dd > 14.0:
			fd = dd
			foe = c6
	if foe == null:
		return
	reflex_cd = 4.0 / Game.ta("reflex")
	Game.stone -= 1
	shot = {"a": player.position + Vector2(0, -8), "b": foe.position + Vector2(0, -5), "t": 0.0, "kind": "stone"}
	Sfx.play("throw")
	player.hand_out = maxf(player.hand_out, 0.3)
	foe.hit(2 if Game.knows("bow") else 1, player.position)
	if Game.knows("sentry"):
		foe.stun = maxf(foe.stun, 1.0 * Game.ta("sentry"))
	if foe.hp <= 0:
		_kill(foe)
	if Game.once("reflex_first"):
		Game.say("Rzuciłeś, zanim zdążyłom ostrzec. Znowu. Zaczynam się czuć zbędne.")


func _laser() -> void:
	## Wiązka z rubinu: natychmiast, daleko, bez amunicji. Z pryzmatem na wylot.
	var reach := 170.0 * Game.tb("laser")
	var dir: Vector2 = player.facing.normalized()
	var from: Vector2 = player.position
	var hits: Array = []
	for c in creatures:
		if c.tame:
			continue
		var rel: Vector2 = c.position - from
		var along := rel.dot(dir)
		if along < 4.0 or along > reach:
			continue
		if absf(rel.cross(dir)) < (9.0 * Game.ta("prism") if Game.knows("prism") else 9.0):
			hits.append([along, c])
	hits.sort_custom(func(a2: Array, b2: Array) -> bool: return a2[0] < b2[0])
	if not Game.knows("prism") and hits.size() > 1:
		hits = [hits[0]]
	var end_d := reach if (hits.is_empty() or Game.knows("prism")) else float(hits[0][0])
	Game.energy -= 2.0 / (Game.tb("prism") if Game.knows("prism") else 1.0)
	shot = {"a": from + Vector2(0, -8), "b": from + dir * end_d + Vector2(0, -6), "t": 0.0, "kind": "laser"}
	Sfx.play("use_crystal", -4.0)
	player.hand_out = maxf(player.hand_out, 0.3)
	for hh in hits:
		var hc: Node2D = hh[1]
		hc.hit(int(round(2.0 * Game.ta("laser"))) + (1 if Game.knows("bow") else 0), from)
		hc.kb *= 0.3
		hc.burning = maxf(hc.burning, 1.5)
		if hc.hp <= 0:
			_kill(hc)
	if Game.once("laser_first"):
		Game.say("Wiązka. Bez kamienia, bez cięciwy, bez chybiania. Zapisuję to jako narzędzie. Proszę, niech to zostanie narzędzie.")


func _throw() -> void:
	## Rzut: sieć (unieruchamia, nie rani) ma pierwszeństwo przed procą.
	var use_net: bool = Game.knows("net") and Game.silk > 0
	var use_thorn: bool = Game.knows("sling") and Game.thorn > 0   # kolce z żywopłotu: lżejsze niż kamień i zatrute
	var use_sling: bool = Game.knows("sling") and (Game.stone > 0 or use_thorn)
	var use_jar: bool = Game.knows("stinkjar") and Game.pickle > 0 and not use_net
	if Game.knows("laser") and not use_net and Game.energy >= 6.0:
		_laser()
		return
	if not use_net and not use_sling and not use_jar:
		return
	var reach := 120.0 * (Game.tb("net") if use_net else Game.tb("sling"))
	if not use_net and Game.knows("bow"):
		reach *= 1.5 * Game.ta("bow")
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
	if use_jar:
		Game.pickle -= 1
		shot["kind"] = "stone"
		Sfx.play("acid_sizzle", -4.0)
		var rr := 44.0 * Game.tb("stinkjar")
		for c3 in creatures:
			if c3.position.distance_to(to) < rr and not c3.tame:
				c3.poison(3 + (int(Game.tune["stinkjar"][0]) if Game.tune.has("stinkjar") else 0), 1)
				c3.fear_t = 6.0
				c3.provoked = true
				c3.flash = 0.2
		return
	if use_net:
		Game.silk -= 1
		if best != null:
			best.stun = 6.0 * Game.ta("net")
			best.netted = best.stun
	else:
		if not (Game.knows("volley") and randf() < (Game.tb("volley") - 1.0) * 3.0):
			if use_thorn:
				Game.thorn -= 1
			else:
				Game.stone -= 1
		if best != null:
			var hits: Array = [best]
			if Game.knows("volley"):
				# salwa: dwa stworzenia najbliżej celu też obrywają
				var near: Array = []
				for c5 in creatures:
					if c5 != best and not c5.tame and c5.position.distance_to(best.position) < 56.0:
						near.append(c5)
				near.sort_custom(func(a2: Node2D, b2: Node2D) -> bool: return a2.position.distance_to(best.position) < b2.position.distance_to(best.position))
				hits.append_array(near.slice(0, 2))
			for hc in hits:
				var sd := 2 if Game.knows("bow") else 1
				if hc != best and randf() < (Game.ta("volley") - 1.0) * 3.0:
					sd += 1
				hc.hit(sd, player.position)
				if use_thorn:
					hc.poison(2, 1)
				hc.kb *= Game.ta("sling") * (Game.tb("bow") if Game.knows("bow") else 1.0)
				if hc.hp <= 0:
					_kill(hc)


func _weather(delta: float) -> void:
	## Deszcz: woda za darmo, ale poszycie bohatera nie jest szczelne.
	if Game.raining:
		rain_t -= delta
		if rain_t <= 0.0:
			Game.raining = false
			rain_next = randf_range(200.0, 380.0)
			Game.say("Przestało padać.")
			return
		var dry: bool = Game.knows("resin") or Game.knows("parasol") or Game.knows("tanning")
		if Game.works("shelter") and (crash + SITE_OFFS["shelter"]).distance_to(player.position) < 36.0:
			dry = true
		if not dry and Game.integrity > 25.0:
			Game.integrity -= 0.3 * delta
		if Game.works("still"):
			Game.stock["still"] = minf(Game.stock_cap(), float(Game.stock["still"]) + delta / 12.0)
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
	if Input.is_action_just_pressed("pet") and Game.bonded and not Game.wary:
		if Game.pet_level() < 2:
			deny("Reksio jeszcze nie rozumie poleceń. Potrzeba więzi 2. poziomu: spędzajcie razem czas.")
		else:
			var order := ["follow", "gather", "stay"]
			Game.pet_mode = order[(order.find(Game.pet_mode) + 1) % 3]
			companion.stay_pos = companion.position
			Sfx.play("pestka_chirp")
			if Game.once("pet_mode_" + Game.pet_mode):
				Game.say(Game.PET_MODES[Game.pet_mode]["info"])
	if Input.is_action_just_pressed("crystal") and Game.crystals > 0:
		if Game.energy > Game.energy_cap() - 5.0:
			deny("Masz pełną energię. Zachowaj kryształ na później.")
		else:
			Game.crystals -= 1
			Game.energy = minf(Game.energy_cap(), Game.energy + 30.0 * Game.tb("cell"))
			Sfx.play("use_crystal")
	if Input.is_action_just_pressed("mind") and Game.knows("remote") and player.frozen <= 0.0 and choice_delay <= 0.0:
		if not Game.remote.is_empty():
			remote_end()
		elif Game.brothers_total() == 0:
			deny("Nie ma do kogo się przenieść. Najpierw złóż brata w Kolebce.")
		else:
			Game.travel_mode = "mind"
			Game.travel_open = true
			choice_delay = 0.35
	var held: bool = Input.get_vector("mv_l", "mv_r", "mv_u", "mv_d").length() > 0.3 or Game.touch_vec.length() > 0.3
	if Input.is_action_just_pressed("dirt") and Game.knows("dig") and player.frozen <= 0.0:
		_place_dirt(held)
	_air_tick(get_process_delta_time())
	if Input.is_action_just_pressed("jump") and Game.iso() and player.jump_t > 0.0 and player.jumps == 1 and Game.knows("doublejump") and player.frozen <= 0.0:
		# drugie odbicie w powietrzu
		player.jumps = 2
		player.djump = true
		player.jump_t = player.JUMP_TIME * Game.ta("doublejump")
		Game.energy = maxf(0.0, Game.energy - 1.0 / Game.tb("doublejump"))
		Sfx.play("dash", -3.0)
		if Game.once("djump_first"):
			Game.say("Odbiłeś się od powietrza. Fizyka zgłasza zastrzeżenia. Zapisuję je i odkładam.")
	elif Input.is_action_just_pressed("jump") and Game.iso() and player.jump_t <= 0.0 and player.frozen <= 0.0:
		player.jump_t = player.JUMP_TIME
		player.jumps = 1
		player.fuel = 3.0 * Game.ta("jetpack")
		Game.energy = maxf(0.0, Game.energy - 0.5 / (Game.tb("doublejump") if Game.knows("doublejump") else 1.0))
		Sfx.play("dash", -6.0)
		if Game.once("jump_first"):
			Game.say("Skoczyłeś. Odkąd widzisz wysokość, ciało samo wie, co z nią zrobić. W skoku wejdziesz na stopień o dwa poziomy.")
	if Input.is_action_just_pressed("dig") and Game.knows("dig") and player.frozen <= 0.0:
		_dig(Input.get_vector("mv_l", "mv_r", "mv_u", "mv_d").length() > 0.3 or Game.touch_vec.length() > 0.3)
	Game.mist_t = maxf(0.0, Game.mist_t - get_process_delta_time())
	if Input.is_action_just_pressed("mist") and Game.knows("mist"):
		if Game.spirit < 1 or Game.pickle < 1:
			deny("Na mgiełkę trzeba 1 spirytusu i 1 kiszonki.")
		elif Game.mist_t > 8.0:
			deny("Mgiełka jeszcze wisi w powietrzu.")
		else:
			Game.spirit -= 1
			Game.pickle -= 1
			Game.mist_t = Game.MIST_TIME * Game.ta("mist")
			Sfx.play("water")
			if Game.once("mist_used"):
				Game.say("Wszystko wokół zwolniło. Cierniak ziewnął. Nie wiedziałom, że umieją.")
				Game.say("Pachnie ogórkiem i szpitalem. Działa na wszystkich oprócz mnie. Trochę szkoda.", "O-LIVE")
	if Input.is_action_just_pressed("oil") and Game.oil > 0:
		if Game.oil_t > 30.0:
			deny("Stawy są jeszcze nasmarowane. Oliwa się nie zmarnuje, ale i nie zadziała mocniej.")
		else:
			Game.oil -= 1
			Game.oil_t = Game.OIL_TIME * Game.tb("oil") * (Game.tb("diesel") if Game.knows("diesel") else 1.0)
			Sfx.play("oil")
			if Game.once("oil_used"):
				Game.say("Nic nie zgrzyta. Pierwszy raz, odkąd się obudziłeś.")
	sleep_cd = maxf(0.0, sleep_cd - get_process_delta_time())
	if Input.is_action_just_pressed("repair") and not Game.has("repair"):
		asleep("Naprawa")
	if Input.is_action_just_pressed("scan") and not Game.has("scan"):
		asleep("Skan")
	if Input.is_action_just_pressed("dash") and not Game.has("dash"):
		asleep("Zryw")
	if Input.is_action_just_pressed("attack") and not Game.has("strike"):
		asleep("Cios")
	if Input.is_action_just_pressed("map") and not Game.has("map"):
		asleep("Mapa")
	if Input.is_action_just_pressed("crystal") and Game.crystals <= 0:
		deny("Nie masz kryształu. Kryształy leżą na ziemi; jeden przywraca sporo energii.")
	if Input.is_action_just_pressed("repair") and Game.has("repair"):
		_repair_self()
	if Input.is_action_just_pressed("scan") and Game.has("scan"):
		do_scan()


func do_scan() -> void:
	if Game.knows("lens"):
		scan_t = 14.0 * Game.ta("lens") * Game.tb("resonator")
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
		player.face_left = Game.to_screen(away).x > 0.0
		player.start_attack()
		Game.unlock("strike")
		return
	if Game.knows("meshvest"):
		# plecionka: napastnik na chwilę się zaplątuje
		c.stun = maxf(c.stun, 0.6 * Game.tb("meshvest"))
	if Game.knows("steamarmor") and Game.water > 0:
		# pancerz parowy: napastnik dostaje obłok pary
		c.kb = -away * 210.0 * Game.tb("steamarmor")
		c.stun = maxf(c.stun, 0.8 * Game.ta("steamarmor"))
		c.flash = 0.2
		Sfx.play("acid_sizzle", -8.0)
	damage(c.dmg)
	if Game.hits_taken == 1:
		Game.say("Trafiło cię. Integralność spada. Uciekaj albo... nie wiem, co jeszcze umiesz.")


func _power() -> int:
	var power := 2 if Game.has("purge") else 1
	if Game.knows("blade"):
		power += 1
	if Game.knows("acidblade"):
		power += 1
	return power


func start_combo() -> void:
	## Atak to sekwencja ruchów ułożona w zbrojowni (domyślnie sam cios).
	var reach := 64.0 if Game.combo.has("leap") else 30.0
	var best: Node2D = null
	var bd := reach
	for c in creatures:
		var d: Vector2 = c.position - player.position
		if d.length() < bd and (d.length() < 14.0 or d.normalized().dot(player.facing) > 0.25):
			bd = d.length()
			best = c
	combo_run = {"i": 0, "t": 0.0, "target": best, "behind": false}
	player.atk_cd = (0.45 + 0.2 * (Game.combo.size() - 1)) / (Game.tb("blade") * Game.tb("acidblade") * Game.tb("toxblade"))


func _combo_tick(delta: float) -> void:
	if combo_run.is_empty():
		return
	combo_run["t"] = float(combo_run["t"]) - delta
	if float(combo_run["t"]) > 0.0:
		return
	var i: int = combo_run["i"]
	if i >= Game.combo.size():
		combo_run = {}
		return
	_do_move(Game.combo[i])
	combo_run["i"] = i + 1
	combo_run["t"] = 0.17


func _do_move(id: String) -> void:
	# cel mógł zginąć w trakcie sekwencji (dron, brat, odruch): sprawdź, zanim
	# przypiszesz go do zmiennej z typem, bo zwolniony obiekt wywołuje błąd
	var tv: Variant = combo_run.get("target")
	var tg: Node2D = null
	if tv != null and is_instance_valid(tv) and creatures.has(tv):
		tg = tv
	else:
		combo_run["target"] = null
	var behind: bool = combo_run["behind"]
	player.atk_t = 0.2
	Game.energy = maxf(0.0, Game.energy - 0.3)
	if tg == null:
		# nic w zasięgu: zwykły zamach w powietrze, zasobów nie zużywa
		if id == "hit" or id == "cut":
			Sfx.play("strike")
		return
	var dir: Vector2 = (tg.position - player.position).normalized()
	if dir == Vector2.ZERO:
		dir = player.facing
	match id:
		"hit":
			var dmg := _power() + (1 if behind else 0) + (1 if tg.stun > 0.0 else 0)
			tg.hit(dmg, player.position)
			if Game.knows("toxblade"):
				tg.poison(2 + (int(Game.tune["toxblade"][0]) if Game.tune.has("toxblade") else 0), 1)
			tg.kb *= Game.ta("blade") * Game.ta("acidblade")
			combo_run["behind"] = false
			Sfx.play("strike")
		"cut":
			tg.hit(1 + (1 if behind else 0), player.position)
			tg.kb *= 0.25
			tg.wound = 7.0
			combo_run["behind"] = false
			Sfx.play("strike")
		"push":
			tg.provoked = true
			tg.flash = 0.12
			tg.kb = dir * 430.0
			Sfx.play("dash")
		"leap":
			var land: Vector2 = tg.position + dir * 15.0
			if not blocked(land):
				player.trail = [player.position, player.position.lerp(land, 0.5)]
				player.position = land
				player.facing = -dir
				player.face_left = Game.to_screen(dir).x > 0.0
				player.invuln = maxf(player.invuln, 0.35)
				combo_run["behind"] = true
				Sfx.play("dash")
		"toxin":
			if Game.toxin > 0:
				Game.toxin -= 1
				tg.provoked = true
				tg.poison(3, 2 if tg.wound > 0.0 else 1)
				Sfx.play("acid_sizzle")
		"fire":
			if Game.oil > 0:
				Game.oil -= 1
				tg.provoked = true
				tg.burning = 4.5
				tg.fear_t = 4.5
				tg.poison(3, 2 if tg.wound > 0.0 else 1)
				Sfx.play("acid_sizzle")
		"net":
			if Game.silk > 0:
				Game.silk -= 1
				tg.stun = 4.0 * Game.ta("net")
				tg.netted = tg.stun
				Sfx.play("throw")
		"spark":
			tg.stun = maxf(tg.stun, 1.6 * Game.ta("spark"))
			tg.flash = 0.3
			Sfx.play("spark")
	if tg.hp <= 0:
		_kill(tg)
		combo_run["target"] = null


func _kill(c: Node2D, counted: bool = true) -> void:
	## counted = false: zabił brat, nie bohater (nie liczy się do Oczyszczania).
	creatures.erase(c)
	c.queue_free()
	if c.tame:
		Game.livestock.erase(c.kind)
	if counted:
		Game.kills += 1
	Sfx.play("creature_die")
	# łup zależy od gatunku
	var drops: Dictionary = CreatureS.KINDS[c.kind]["drops"]
	for dk in drops:
		Game.res_add(dk, int(drops[dk]))
	if Game.knows("pack") and drops.has("meat"):
		Game.res_add("meat", 2 if randf() < (Game.tb("pack") - 1.0) * 3.0 else 1)
	if drops.has("toxin"):
		Game.flags["had_toxin"] = true
	if drops.has("meat") and Game.once("meat_first"):
		Game.say("Mięso. Świeże czuć z daleka: cierniaki wywęszą cię szybciej, dopóki je niesiesz. Suszarnia to naprawi.")
	if drops.has("hide") and Game.once("hide_first"):
		Game.say("Skóra. Surowa zgnije. Trzeba by wymyślić, jak ją wyprawić.")
	if c.kind == "rogacz" and Game.once("rogacz_kill"):
		Game.say("Nie uciekał. Do końca myślał, że to nieporozumienie.", "O-LIVE")
	if c.kind == "slimak":
		if Game.once("slimak_kill"):
			Game.say("Dwa kryształy z jednej skorupy. Rosły na nim sto lat.")
			Game.say("Wydajniej niż kopać. Zapisuję. Nie, nie zapisuję. Udajmy, że tego nie pomyślałem.", "O-LIVE")
	if counted and Game.kills == 1 and Game.once("first_kill"):
		Game.say("Przestało się ruszać. Zapisuję: jedno stworzenie mniej.")
	if counted:
		Game.last_kill_day = Game.day
		Game.recent_kills += 1
	if counted and Game.kills >= 4 and not Game.has("purge"):
		Game.unlock("purge")
		if Game.bonded:
			Game.wary = true
			Game.say("Reksio cofa się. Patrzy na twoje ręce.")
		else:
			Game.wary = true
	elif counted and Game.recent_kills >= 4 and not Game.wary:
		# zaufanie odzyskane, a potem znów cztery zabójstwa z rzędu
		Game.wary = true
		if Game.bonded:
			Game.say("Reksio znowu się cofa. Liczył. Cztery to dla niego za dużo.")


func _trust_tick() -> void:
	## Dwa spokojne dni bez zabijania i Reksio znów ufa (albo w ogóle się pokazuje).
	if Game.day - Game.last_kill_day < 2:
		return
	Game.recent_kills = 0
	if Game.wary:
		Game.wary = false
		if Game.bonded:
			Game.say("Reksio podszedł bliżej niż wczoraj. Dwa dni bez krwi na rękach. Zauważył.")
		else:
			Game.say("Dwa dni bez zabijania. Coś małego znów cię obserwuje z zarośli.")


# ---------------------------------------------------------------- rysowanie

func _tile(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return T.ROCK
	return tiles[y * W + x]


func _iso_block(ci: CanvasItem, t: int, px: float, py: float, h: int, up: int, dn: int, lf: int, rt: int, ground: float = 0.0) -> void:
	## Skała albo mur jako bryła: dwie widoczne ściany i podniesiony wierzch.
	var tall := float(block_extra(t, Vector2i(int(px / TS), int(py / TS)))) * H_STEP
	var lift: Vector2 = lift_of(ground + tall)
	var base: Color = COL[t]
	var a := Vector2(px, py + TS)
	var b := Vector2(px + TS, py + TS)
	var c := Vector2(px + TS, py)
	# ściana południowa (lewa na ekranie) i wschodnia (prawa): tylko tam, gdzie obok jest niżej
	var g0: Vector2 = lift_of(ground)
	if not _is_block(dn):
		ci.draw_colored_polygon(PackedVector2Array([a + g0, b + g0, b + lift, a + lift]), base.darkened(0.42))
	if not _is_block(rt):
		ci.draw_colored_polygon(PackedVector2Array([b + g0, c + g0, c + lift, b + lift]), base.darkened(0.28))
	ci.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 1), lift))
	_draw_rock(ci, t, px, py, h, up, dn, lf, rt)
	ci.draw_set_transform_matrix(Transform2D.IDENTITY)


func draw_tall(ci: CanvasItem, cells: Array) -> void:
	## Skały, mury i drzewa jednej przekątnej: ściany od strony widza i wierzch.
	for c in cells:
		var x: int = c.x
		var y: int = c.y
		var t: int = tiles[y * W + x]
		var px := float(x * TS)
		var py := float(y * TS)
		var h: int = (x * 73856093 ^ y * 19349663) & 0xffffff
		var lv := lvl(x, y)
		var gh := lv * H_STEP
		if t == T.TREE:
			upright(ci, Vector2(px + 8.0, py + 12.0), gh)
			_draw_tree(ci, px, py, h)
			continue
		if not _is_block(t):
			continue
		var base: Color = COL[t]
		var dt := lv + block_extra(t, c)
		var tl := lift_of(dt * H_STEP)
		ci.draw_set_transform_matrix(Transform2D.IDENTITY)
		var ey: float = py + (float(TS) if near_y > 0 else 0.0)
		var ex: float = px + (float(TS) if near_x > 0 else 0.0)
		var ny2 := _draw_top(x, y + near_y)
		if ny2 < dt and face_y:
			var d1 := lift_of(ny2 * H_STEP)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(px, ey) + d1, Vector2(px + TS, ey) + d1, Vector2(px + TS, ey) + tl, Vector2(px, ey) + tl]), base.darkened(0.45))
		var nx2 := _draw_top(x + near_x, y)
		if nx2 < dt and face_x:
			var d2 := lift_of(nx2 * H_STEP)
			ci.draw_colored_polygon(PackedVector2Array([Vector2(ex, py + TS) + d2, Vector2(ex, py) + d2, Vector2(ex, py) + tl, Vector2(ex, py + TS) + tl]), base.darkened(0.3))
		ci.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 1), tl))
		_draw_rock(ci, t, px, py, h, _tile(x, y - 1), _tile(x, y + 1), _tile(x - 1, y), _tile(x + 1, y))


# Bryły: każdy obiekt to lista klocków ustawionych w świecie, więc z każdej
# strony widać inne ściany. Klocek: [x, y, szerokość, głębokość, wysokość
# podstawy nad ziemią, wysokość, kolor]. x i y liczone od środka obiektu.
const OBJ3D := {
	"capsule": [
		[-22, -6, 5, 12, 0, 8, "#59616c"], [-18, -9, 34, 18, 0, 11, "#9aa4b0"], [14, -6, 9, 12, 0, 7, "#7d8794"],
		[-8, -6, 15, 12, 11, 6, "#1d3344"], [-6, -4, 11, 8, 17, 1, "#6fd0e0"], [9, -9, 5, 1, 4, 4, "#e06a3a"],
		[-15, -2, 2, 2, 11, 22, "#d9e4ea"], [-16, -3, 4, 4, 33, 3, "#ffb04a"],
	],
	"hopper": [
		[-13, -9, 2, 2, 0, 7, "#59616c"], [11, -9, 2, 2, 0, 7, "#59616c"], [-13, 7, 2, 2, 0, 7, "#59616c"], [11, 7, 2, 2, 0, 7, "#59616c"],
		[-11, -7, 22, 14, 6, 8, "#b8c2cc"], [-8, -5, 16, 10, 14, 5, "#9aa4b0"], [3, -4, 7, 8, 14, 6, "#1d3344"],
		[-13, -4, 3, 8, 7, 5, "#3a3550"], [-15, -2, 2, 4, 8, 3, "#ffb04a"], [-1, -1, 2, 2, 19, 9, "#d9e4ea"],
	],
	"still": [
		[-8, -6, 12, 12, 0, 18, "#8a94a0"], [-7, -5, 10, 10, 18, 2, "#6fb4dc"], [4, -1, 8, 2, 12, 2, "#59616c"],
		[10, -1, 2, 2, 5, 9, "#59616c"], [7, -4, 8, 8, 0, 5, "#b8c2cc"], [8, -3, 6, 6, 5, 1, "#2f6f9a"],
	],
	"garden": [
		[-14, -10, 28, 20, 0, 3, "#3a2c22"],
		[-11, -7, 3, 3, 3, 5, "#3c9a5c"], [-3, -7, 3, 3, 3, 6, "#3c9a5c"], [5, -7, 3, 3, 3, 5, "#3c9a5c"],
		[-11, 0, 3, 3, 3, 6, "#3c9a5c"], [-3, 0, 3, 3, 3, 5, "#3c9a5c"], [5, 0, 3, 3, 3, 6, "#3c9a5c"],
		[-11, -7, 3, 3, 8, 2, "#e0504a"], [5, -7, 3, 3, 8, 2, "#e0504a"], [-3, 0, 3, 3, 8, 2, "#e0504a"],
		[11, 5, 2, 2, 3, 9, "#8a94a0"],
	],
	"shelter": [
		[-14, -10, 28, 20, 0, 14, "#8a94a0"], [-3, 10, 6, 1, 0, 10, "#22303f"], [-14, -4, 1, 6, 6, 5, "#6fb4dc"],
		[-16, -12, 32, 24, 14, 3, "#59616c"], [-11, -8, 22, 16, 17, 3, "#6a7480"], [-6, -4, 12, 8, 20, 2, "#7d8794"],
	],
	"dryer": [
		[-13, -7, 2, 2, 0, 20, "#8a94a0"], [11, -7, 2, 2, 0, 20, "#8a94a0"], [-13, 5, 2, 2, 0, 20, "#8a94a0"], [11, 5, 2, 2, 0, 20, "#8a94a0"],
		[-13, -7, 26, 2, 20, 2, "#b8c2cc"], [-13, 5, 26, 2, 20, 2, "#b8c2cc"],
		[-9, -7, 3, 1, 10, 10, "#c0443a"], [-2, -7, 3, 1, 11, 9, "#c0443a"], [5, -7, 3, 1, 10, 10, "#a8382f"],
		[-6, 5, 3, 1, 10, 10, "#c0443a"], [2, 5, 3, 1, 11, 9, "#a8382f"], [8, 5, 3, 1, 10, 10, "#c0443a"],
	],
	"lab": [
		[-13, -7, 2, 2, 0, 9, "#8a8496"], [11, -7, 2, 2, 0, 9, "#8a8496"], [-13, 5, 2, 2, 0, 9, "#8a8496"], [11, 5, 2, 2, 0, 9, "#8a8496"],
		[-14, -8, 28, 16, 9, 2, "#b8c2cc"],
		[-9, -5, 4, 4, 11, 7, "#e0504a"], [-2, -4, 4, 4, 11, 5, "#6fb4dc"], [5, -5, 4, 4, 11, 6, "#ffd35a"],
		[-12, 3, 2, 2, 11, 13, "#8a94a0"], [-12, 3, 11, 2, 24, 2, "#ffb04a"], [-3, 3, 2, 2, 19, 5, "#ffb04a"],
	],
	"forge": [
		[-11, -5, 10, 10, 0, 6, "#59616c"], [-13, -4, 14, 8, 6, 4, "#8a94a0"],
		[3, -7, 10, 14, 0, 15, "#3a3550"], [4, 7, 8, 1, 3, 7, "#ff9a3a"], [5, -5, 6, 10, 15, 1, "#ffb04a"], [7, -3, 3, 3, 16, 9, "#59616c"],
	],
	"cradle": [
		[-9, -7, 18, 14, 0, 3, "#59616c"], [-2, -2, 4, 4, 3, 17, "#d9e4ea"], [-2, -2, 4, 4, 20, 4, "#2a2233"],
		[-7, -5, 14, 10, 3, 23, "#6fb4dc66"], [-9, -7, 18, 14, 26, 3, "#8a94a0"], [9, -2, 3, 4, 3, 10, "#3a3550"],
	],
	"mill": [
		[-9, -9, 18, 18, 0, 5, "#6a6478"], [-7, -7, 14, 14, 5, 5, "#8a8496"], [-1, -1, 2, 2, 10, 9, "#8a5a3a"],
		[-13, -1, 26, 2, 15, 2, "#8a5a3a"], [9, -2, 6, 4, 2, 2, "#59616c"], [14, -3, 6, 6, 0, 6, "#ffd35a"], [15, -2, 4, 4, 6, 1, "#fff0c0"],
	],
	"monolith": [
		[-5, -3, 10, 6, 0, 3, "#2a2640"], [-4, -2, 8, 4, 3, 24, "#3a3550"], [-4, 2, 8, 1, 10, 10, "#7dffd0"],
	],
}


func obj3(ci: CanvasItem, origin: Vector2, id: String, at: Vector2) -> void:
	## Rysuje bryłę z klocków. origin: gdzie w układzie rysowania leży środek
	## obiektu; at: gdzie obiekt stoi w świecie (do wysokości gruntu).
	var gh := height_at(at)
	var parts: Array = []
	var list: Array = OBJ3D[id]
	if not Game.underground():
		# cień całej bryły: obrys podstawy przeciągnięty w stronę przeciwną do słońca
		var x0 := 1e9
		var y0 := 1e9
		var x1 := -1e9
		var y1 := -1e9
		var top_h := 0.0
		for sb in list:
			x0 = minf(x0, float(sb[0]))
			y0 = minf(y0, float(sb[1]))
			x1 = maxf(x1, float(sb[0]) + float(sb[2]))
			y1 = maxf(y1, float(sb[1]) + float(sb[3]))
			top_h = maxf(top_h, float(sb[4]) + float(sb[5]))
		var sv: Vector2 = SUN * minf(top_h, 24.0) * 0.45
		var gl2 := lift_of(gh)
		ci.draw_colored_polygon(PackedVector2Array([
			origin + Vector2(x0, y0) + gl2, origin + Vector2(x1, y0) + gl2, origin + Vector2(x1, y0) + sv + gl2,
			origin + Vector2(x1, y1) + sv + gl2, origin + Vector2(x0, y1) + sv + gl2, origin + Vector2(x0, y1) + gl2]), Color(0.02, 0.03, 0.1, 0.24))
	for i in list.size():
		var b: Array = list[i]
		var cen := Vector2(float(b[0]) + float(b[2]) * 0.5, float(b[1]) + float(b[3]) * 0.5)
		# dalsze i niższe klocki najpierw; kolejność z listy rozstrzyga remisy
		parts.append([_depth(cen) + float(b[4]) * 0.6 + i * 0.001, b])
	parts.sort_custom(func(p1: Array, p2: Array) -> bool: return p1[0] < p2[0])
	for pp in parts:
		var b2: Array = pp[1]
		_box3(ci, origin, Rect2(float(b2[0]), float(b2[1]), float(b2[2]), float(b2[3])), gh + float(b2[4]), float(b2[5]), Color(b2[6] as String))


func _box3(ci: CanvasItem, o: Vector2, r: Rect2, z0: float, h: float, col: Color) -> void:
	## Jeden klocek: dwie ściany od strony widza (jeśli je widać) i wierzch.
	var a := o + r.position
	var b := o + r.end
	var l0 := lift_of(z0)
	var l1 := lift_of(z0 + h)
	var ey: float = b.y if near_y > 0 else a.y
	var ex: float = b.x if near_x > 0 else a.x
	var cy := col.darkened(0.38)
	var cx := col.darkened(0.2)
	cy.a = col.a
	cx.a = col.a
	if face_y:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(a.x, ey) + l0, Vector2(b.x, ey) + l0, Vector2(b.x, ey) + l1, Vector2(a.x, ey) + l1]), cy)
	if face_x:
		ci.draw_colored_polygon(PackedVector2Array([Vector2(ex, a.y) + l0, Vector2(ex, b.y) + l0, Vector2(ex, b.y) + l1, Vector2(ex, a.y) + l1]), cx)
	ci.draw_colored_polygon(PackedVector2Array([a + l1, Vector2(b.x, a.y) + l1, b + l1, Vector2(a.x, b.y) + l1]), col)


const SUN := Vector2(1.0, 0.6)   # w tę stronę świata padają cienie (słońce stoi na północnym zachodzie)


func shade(ci: CanvasItem, r: Rect2, a: float) -> void:
	## Cień pod postacią albo przedmiotem. Z góry to pasek pod stopami; w rzucie
	## spłaszczona plama leżąca na ziemi, przesunięta od słońca.
	if not view_iso:
		ci.draw_rect(r, Color(0, 0, 0, a))
		return
	var off: Vector2 = Game.to_screen(SUN).normalized() * 2.5
	var cen := Vector2(r.position.x + r.size.x * 0.5, r.position.y + r.size.y * 0.5) + off
	var rx := maxf(3.0, r.size.x * 0.55)
	var ry := rx * 0.45
	var pts := PackedVector2Array()
	for k in 12:
		var ang := TAU * k / 12.0
		pts.append(cen + Vector2(cos(ang) * rx, sin(ang) * ry))
	ci.draw_colored_polygon(pts, Color(0, 0, 0, a * 0.8))


func _shade_top(x: int, y: int) -> int:
	## Wysokość tego, co może rzucać cień: grunt, skała albo mur, a drzewo liczy się jak cztery poziomy.
	if x < 0 or y < 0 or x >= W or y >= H:
		return 0
	var tt: int = tiles[y * W + x]
	return lvl(x, y) + (4 if tt == T.TREE else block_extra(tt, Vector2i(x, y)))


func in_shadow(x: int, y: int) -> bool:
	## Czy na ten kafel pada cień czegoś wyższego od strony słońca.
	var here := lvl(x, y)
	if _shade_top(x - 1, y) - here >= 2 or _shade_top(x - 1, y - 1) - here >= 2:
		return true
	return _shade_top(x - 2, y - 1) - here >= 4


func _draw_top(x: int, y: int) -> int:
	## Wysokość wierzchu kafla do rysowania: grunt, a dla skały i muru także bryła.
	if x < 0 or y < 0 or x >= W or y >= H:
		return 0
	var tt: int = tiles[y * W + x]
	return lvl(x, y) + (block_extra(tt, Vector2i(x, y)) if tt != T.TREE else 0)


func draw_chunk(ci: CanvasItem, cx: int, cy: int) -> void:
	## Kafle rysowane z dokładnością do pół jednostki świata: to ta sama
	## gęstość pikseli co w ikonach. Każdy kafel ma drobną fakturę, a granice
	## między rodzajami podłoża są postrzępione, żeby nie było widać siatki.
	var ys: Array = range(cy, mini(cy + CHUNK, H))
	var xs: Array = range(cx, mini(cx + CHUNK, W))
	if view_iso:
		# od najdalszych do najbliższych widza
		if near_y < 0:
			ys.reverse()
		if near_x < 0:
			xs.reverse()
	for y in ys:
		for x in xs:
			var t: int = tiles[y * W + x]
			var px := float(x * TS)
			var py := float(y * TS)
			var h: int = (x * 73856093 ^ y * 19349663) & 0xffffff
			var base: Color = COL[t]
			var up: int = _tile(x, y - 1)
			var dn: int = _tile(x, y + 1)
			var lf: int = _tile(x - 1, y)
			var rt: int = _tile(x + 1, y)
			if view_iso:
				# rzeźba terenu: kafel leży na swojej wysokości, a tam, gdzie sąsiad
				# od strony widza jest niżej, widać ścianę (skarpy albo skały)
				var lv := lvl(x, y)
				var gh := lv * H_STEP
				var gl := lift_of(gh)
				var is_blk: bool = t == T.ROCK or t == T.WALL or t == T.GATE
				ci.draw_set_transform_matrix(Transform2D.IDENTITY)
				if is_blk:
					# bryłę rysuje warstwa głębi; tu tylko ciemna podstawa, żeby pod
					# półprzezroczystą skałą nie było dziury
					ci.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 1), gl))
					ci.draw_rect(Rect2(px, py, TS, TS), base.darkened(0.55))
					continue
				var dt := lv
				var tl := gl
				var ey: float = py + (float(TS) if near_y > 0 else 0.0)
				var ex: float = px + (float(TS) if near_x > 0 else 0.0)
				var ny2 := _draw_top(x, y + near_y)
				if ny2 < dt and face_y:
					var d1 := lift_of(ny2 * H_STEP)
					ci.draw_colored_polygon(PackedVector2Array([Vector2(px, ey) + d1, Vector2(px + TS, ey) + d1, Vector2(px + TS, ey) + tl, Vector2(px, ey) + tl]), base.darkened(0.45))
				var nx2 := _draw_top(x + near_x, y)
				if nx2 < dt and face_x:
					var d2 := lift_of(nx2 * H_STEP)
					ci.draw_colored_polygon(PackedVector2Array([Vector2(ex, py + TS) + d2, Vector2(ex, py) + d2, Vector2(ex, py) + tl, Vector2(ex, py + TS) + tl]), base.darkened(0.3))
				if t == T.TREE:
					# samo drzewo rysuje warstwa głębi; tu zostaje ziemia pod nim
					ci.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 1), gl))
					ci.draw_rect(Rect2(px, py, TS, TS), COL[T.GRASS2])
					continue
				if is_blk:
					continue
				ci.draw_set_transform_matrix(Transform2D(Vector2(1, 0), Vector2(0, 1), gl))
			elif t == T.TREE:
				_draw_tree(ci, px, py, h)
				continue
			elif t == T.ROCK or t == T.WALL or t == T.GATE:
				_draw_rock(ci, t, px, py, h, up, dn, lf, rt)
				continue
			ci.draw_rect(Rect2(px, py, TS, TS), base)
			# faktura: drobne plamki jaśniejsze i ciemniejsze
			for i in 7:
				var fx := float((h >> (i * 3)) % 29) * 0.5
				var fy := float((h >> (i * 2 + 3)) % 29) * 0.5
				var fw := 1.0 + float((h >> (i + 5)) % 4) * 0.5
				ci.draw_rect(Rect2(px + fx, py + fy, fw, 0.5 if i % 3 == 0 else 1.0), base.lightened(0.07) if i % 2 == 0 else base.darkened(0.09))
			match t:
				T.GRASS, T.GRASS2:
					var blade := Color("#3f8a78") if t == T.GRASS else Color("#39806f")
					for i in 6:
						if (h >> i) & 1 == 0:
							continue
						var bx := float((h >> (i * 4)) % 30) * 0.5
						var by := 2.0 + float((h >> (i * 3 + 1)) % 24) * 0.5
						ci.draw_rect(Rect2(px + bx, py + by, 0.5, 2.5), blade)
						ci.draw_rect(Rect2(px + bx + 0.5, py + by - 0.5, 0.5, 1.5), blade.lightened(0.18))
						ci.draw_rect(Rect2(px + bx - 0.5, py + by + 0.5, 0.5, 1.5), blade.darkened(0.12))
					if h % 23 == 0:
						var fc := Color("#e07ad0") if h % 2 == 0 else Color("#f0d060")
						var qx := px + 5.0 + float(h % 5)
						var qy := py + 5.0
						ci.draw_rect(Rect2(qx, qy + 1.5, 0.5, 3.0), blade)
						ci.draw_rect(Rect2(qx - 1.0, qy, 2.5, 1.0), fc)
						ci.draw_rect(Rect2(qx - 0.5, qy - 0.5, 1.5, 2.0), fc)
						ci.draw_rect(Rect2(qx, qy, 0.5, 0.5), Color("#fff6d0"))
				T.DUST:
					for i in 4:
						var dx := float((h >> (i * 5)) % 28) * 0.5
						var dy := float((h >> (i * 3 + 2)) % 28) * 0.5
						ci.draw_rect(Rect2(px + dx, py + dy, 1.5, 0.5), Color("#57483b"))
					if h % 5 == 0:
						var sx := px + 3.0 + float(h % 9)
						var sy := py + 4.0 + float((h >> 4) % 8)
						ci.draw_rect(Rect2(sx, sy, 2.0, 1.5), Color("#8a7a68"))
						ci.draw_rect(Rect2(sx, sy, 1.5, 0.5), Color("#a89886"))
						ci.draw_rect(Rect2(sx + 0.5, sy + 1.5, 2.0, 0.5), Color(0, 0, 0, 0.25))
				T.SAND:
					for i in 4:
						var rx := float((h >> (i * 4)) % 20) * 0.5
						var ry := 1.0 + i * 4.0 + float((h >> i) % 3) * 0.5
						ci.draw_rect(Rect2(px + rx, py + ry, 5.0 + float((h >> (i + 2)) % 4), 0.5), Color("#a89870"))
						ci.draw_rect(Rect2(px + rx + 1.0, py + ry + 0.5, 4.0, 0.5), Color("#d0c4a0"))
					if h % 17 == 0:
						ci.draw_rect(Rect2(px + 6, py + 7, 2.0, 2.0), Color("#f0ead8"))
						ci.draw_rect(Rect2(px + 6.5, py + 6.5, 1.0, 0.5), Color("#ffffff"))
				T.MUD:
					for i in 3:
						var mx := float((h >> (i * 5)) % 22) * 0.5
						var my := float((h >> (i * 4 + 1)) % 24) * 0.5
						ci.draw_rect(Rect2(px + mx, py + my, 4.0, 1.5), Color("#33402a"))
						ci.draw_rect(Rect2(px + mx + 0.5, py + my, 2.0, 0.5), Color("#56663e"))
					if h % 7 == 0:
						ci.draw_rect(Rect2(px + 9, py + 3, 0.5, 3.0), Color("#6a7a3a"))
						ci.draw_rect(Rect2(px + 9.5, py + 2.5, 0.5, 2.0), Color("#8a9a4a"))
				T.ACID:
					for i in 3:
						var ax := float((h >> (i * 5)) % 24) * 0.5
						var ay := float((h >> (i * 4 + 2)) % 24) * 0.5
						ci.draw_rect(Rect2(px + ax, py + ay, 3.5, 0.5), Color("#b9f07a"))
						ci.draw_rect(Rect2(px + ax + 5.0, py + ay + 3.0, 1.5, 1.5), Color("#4d9a2e"))
						ci.draw_rect(Rect2(px + ax + 5.0, py + ay + 3.0, 0.5, 0.5), Color("#d8ffa0"))
				T.CRYSTAL:
					if h % 3 == 0:
						var kx := px + 2.0 + float(h % 20) * 0.5
						var ky := py + 4.0 + float((h >> 4) % 14) * 0.5
						ci.draw_rect(Rect2(kx, ky, 1.5, 4.0), Color("#6fd0f0"))
						ci.draw_rect(Rect2(kx, ky - 0.5, 1.0, 0.5), Color("#c8f4ff"))
						ci.draw_rect(Rect2(kx, ky, 0.5, 3.0), Color("#c8f4ff"))
						ci.draw_rect(Rect2(kx + 1.5, ky + 1.5, 1.0, 2.5), Color("#3f8fc0"))
					if h % 11 == 0:
						ci.draw_rect(Rect2(px + 11, py + 3, 0.5, 0.5), Color("#ffffff"))
				T.RUIN:
					ci.draw_rect(Rect2(px, py, TS, 0.5), base.darkened(0.28))
					ci.draw_rect(Rect2(px, py, 0.5, TS), base.darkened(0.28))
					ci.draw_rect(Rect2(px + 0.5, py + 0.5, TS - 0.5, 0.5), base.lightened(0.1))
					if h % 4 == 0:
						var c1 := Vector2(px + 3.0 + h % 8, py + 3.0)
						ci.draw_line(c1, c1 + Vector2(2.5, 3.0), base.darkened(0.35), 0.5)
						ci.draw_line(c1 + Vector2(2.5, 3.0), c1 + Vector2(1.5, 6.0), base.darkened(0.35), 0.5)
					if h % 9 == 0:
						ci.draw_rect(Rect2(px + 9, py + 10, 2.0, 1.0), Color("#3f8a78"))
				T.SCORCH:
					for i in 4:
						var ex := float((h >> (i * 5)) % 28) * 0.5
						var ey := float((h >> (i * 3 + 2)) % 28) * 0.5
						ci.draw_rect(Rect2(px + ex, py + ey, 1.5, 0.5), Color("#4a3a30"))
					if h % 13 == 0:
						ci.draw_rect(Rect2(px + 7, py + 8, 1.0, 1.0), Color("#e0603a"))
						ci.draw_rect(Rect2(px + 7, py + 8, 0.5, 0.5), Color("#ffc06a"))
				T.WATER:
					for i in 3:
						var wx := float((h >> (i * 5)) % 20) * 0.5
						var wy := 2.0 + i * 5.0 + float((h >> i) % 3) * 0.5
						ci.draw_rect(Rect2(px + wx, py + wy, 5.0, 0.5), Color("#6fb4dc"))
						ci.draw_rect(Rect2(px + wx + 1.5, py + wy + 0.5, 2.0, 0.5), Color("#9fdcf4"))
					# piana przy brzegu, z każdej strony, gdzie kończy się woda
					var foam := Color("#c8ecfa", 0.8)
					if up != T.WATER:
						ci.draw_rect(Rect2(px, py, TS, 1.0), foam)
						ci.draw_rect(Rect2(px, py + 1.0, TS, 0.5), Color("#9fdcf4", 0.5))
					if dn != T.WATER:
						ci.draw_rect(Rect2(px, py + TS - 1.0, TS, 1.0), Color(0.1, 0.25, 0.4, 0.45))
					if lf != T.WATER:
						ci.draw_rect(Rect2(px, py, 1.0, TS), foam)
					if rt != T.WATER:
						ci.draw_rect(Rect2(px + TS - 1.0, py, 1.0, TS), Color(0.1, 0.25, 0.4, 0.45))
			# postrzępione granice: sąsiad o niższym numerze "wchodzi" na kafel
			if t != T.WATER:
				for side in 4:
					var nb: int = [up, dn, lf, rt][side]
					if nb >= t or nb == T.ROCK or nb == T.WALL or nb == T.TREE or nb == T.GATE or nb == T.WATER or nb == T.ACID:
						continue
					var nc: Color = COL[nb]
					for k in 5:
						var off := float((h >> (k * 4 + side)) % 26) * 0.5
						var deep := 0.5 + float((h >> (k * 3 + side * 2)) % 4) * 0.5
						var wide := 1.5 + float((h >> (k + side)) % 4) * 0.5
						match side:
							0:
								ci.draw_rect(Rect2(px + off, py, wide, deep), nc)
							1:
								ci.draw_rect(Rect2(px + off, py + TS - deep, wide, deep), nc)
							2:
								ci.draw_rect(Rect2(px, py + off, deep, wide), nc)
							3:
								ci.draw_rect(Rect2(px + TS - deep, py + off, deep, wide), nc)
			if view_iso:
				# cień od słońca: pada na kafle za wszystkim, co wyższe (skała, mur, drzewo, skarpa)
				if not Game.underground() and in_shadow(x, y):
					ci.draw_rect(Rect2(px, py, TS, TS), Color(0.02, 0.03, 0.1, 0.24))
			elif up == T.ROCK or up == T.WALL or up == T.GATE:
				# widok z góry: cień rzucany przez skałę albo mur powyżej
				ci.draw_rect(Rect2(px, py, TS, 3.5), Color(0, 0, 0, 0.26))
				ci.draw_rect(Rect2(px, py + 3.5, TS, 1.5), Color(0, 0, 0, 0.13))
				ci.draw_rect(Rect2(px, py + 5.0, TS, 1.0), Color(0, 0, 0, 0.06))


func _draw_rock(ci: CanvasItem, t: int, px: float, py: float, h: int, up: int, dn: int, lf: int, rt: int) -> void:
	var base: Color = COL[t]
	var solid_up := up == T.ROCK or up == T.WALL or up == T.GATE
	var solid_dn := dn == T.ROCK or dn == T.WALL or dn == T.GATE
	var solid_lf := lf == T.ROCK or lf == T.WALL or lf == T.GATE
	var solid_rt := rt == T.ROCK or rt == T.WALL or rt == T.GATE
	# ściana (od dołu) i wierzch
	ci.draw_rect(Rect2(px, py, TS, TS), base.darkened(0.42))
	var top_h: float = float(TS) if solid_dn else 11.0
	ci.draw_rect(Rect2(px, py, TS, top_h), base)
	if not solid_dn:
		ci.draw_rect(Rect2(px, py + top_h, TS, 0.5), base.darkened(0.25))
		for i in 4:
			var vx := float((h >> (i * 4)) % 28) * 0.5
			ci.draw_rect(Rect2(px + vx, py + top_h + 1.0, 0.5, 3.0 + float((h >> i) % 3) * 0.5), base.darkened(0.55))
	# krawędzie wierzchu: jasna od strony światła, ciemna od cienia
	if not solid_up:
		ci.draw_rect(Rect2(px, py, TS, 1.0), base.lightened(0.22))
	if not solid_lf:
		ci.draw_rect(Rect2(px, py, 1.0, top_h), base.lightened(0.12))
	if not solid_rt:
		ci.draw_rect(Rect2(px + TS - 1.0, py, 1.0, top_h), base.darkened(0.22))
	# ścięte narożniki, żeby skały nie były kwadratowe
	var bg := Color(0, 0, 0, 0.0)
	if not solid_up and not solid_lf and lf != T.TREE:
		bg = COL[lf]
		ci.draw_rect(Rect2(px, py, 2.0, 0.5), bg)
		ci.draw_rect(Rect2(px, py + 0.5, 1.0, 0.5), bg)
		ci.draw_rect(Rect2(px, py + 1.0, 0.5, 1.0), bg)
	if not solid_up and not solid_rt and rt != T.TREE:
		bg = COL[rt]
		ci.draw_rect(Rect2(px + TS - 2.0, py, 2.0, 0.5), bg)
		ci.draw_rect(Rect2(px + TS - 1.0, py + 0.5, 1.0, 0.5), bg)
		ci.draw_rect(Rect2(px + TS - 0.5, py + 1.0, 0.5, 1.0), bg)
	# faktura wierzchu
	for i in 5:
		var fx := 1.5 + float((h >> (i * 4)) % 24) * 0.5
		var fy := 1.5 + float((h >> (i * 3 + 2)) % 15) * 0.5
		ci.draw_rect(Rect2(px + fx, py + fy, 2.0 + float((h >> i) % 4) * 0.5, 0.5), base.lightened(0.13) if i % 2 == 0 else base.darkened(0.16))
	ci.draw_rect(Rect2(px + 2.0 + h % 6, py + 2.0 + (h >> 3) % 4, 4.0, 1.5), base.lightened(0.1))
	if t == T.WALL:
		# cegły i świecący znak
		for r in 3:
			ci.draw_rect(Rect2(px, py + 3.0 + r * 3.5, TS, 0.5), base.darkened(0.3))
			ci.draw_rect(Rect2(px + (4.0 if r % 2 == 0 else 10.0), py + r * 3.5, 0.5, 3.5), base.darkened(0.3))
		if h % 3 == 0:
			ci.draw_rect(Rect2(px + 4.0 + h % 7, py + 6.0, 1.5, 0.5), Color("#5ad0c0", 0.7))
			ci.draw_rect(Rect2(px + 4.5 + h % 7, py + 5.0, 0.5, 2.5), Color("#5ad0c0", 0.7))
	elif t == T.GATE:
		# zwietrzała skała w przełęczy: pęknięcia
		var cc := base.darkened(0.5)
		ci.draw_line(Vector2(px + 2 + h % 6, py + 1), Vector2(px + 8, py + 6), cc, 0.5)
		ci.draw_line(Vector2(px + 8, py + 6), Vector2(px + 13 - h % 4, py + 3), cc, 0.5)
		ci.draw_line(Vector2(px + 8, py + 6), Vector2(px + 6, py + 10), cc, 0.5)
		ci.draw_rect(Rect2(px + 7.5, py + 5.5, 1.0, 1.0), Color(1, 0.8, 0.5, 0.35))


func _draw_tree(ci: CanvasItem, px: float, py: float, h: int) -> void:
	var gb: Color = COL[T.GRASS]
	ci.draw_rect(Rect2(px, py, TS, TS), gb.darkened(0.12))
	ci.draw_rect(Rect2(px + 2, py + 11.5, 12, 3.5), Color(0, 0, 0, 0.3))
	ci.draw_rect(Rect2(px + 3, py + 12, 10, 2.5), Color(0, 0, 0, 0.15))
	# pień z korą
	ci.draw_rect(Rect2(px + 6, py + 3, 4, 11), Color("#4a3428"))
	ci.draw_rect(Rect2(px + 6, py + 3, 1.0, 11), Color("#6a4a38"))
	ci.draw_rect(Rect2(px + 9, py + 3, 1.0, 11), Color("#33241c"))
	ci.draw_rect(Rect2(px + 7.5, py + 6, 0.5, 3.0), Color("#33241c"))
	ci.draw_rect(Rect2(px + 5, py + 13, 1.5, 1.0), Color("#4a3428"))
	ci.draw_rect(Rect2(px + 9.5, py + 13, 1.5, 1.0), Color("#33241c"))
	var pal_t: Array = [[Color("#4a3478"), Color("#5a3f8a"), Color("#7a58b8"), Color("#a884e0")], [Color("#24625c"), Color("#2f7a72"), Color("#44a898"), Color("#7dd8c4")], [Color("#723258"), Color("#8a3f6a"), Color("#b8588a"), Color("#e088b0")]][h % 3]
	var sw := float(h % 3) - 1.0
	var c := Vector2(px + 8 + sw, py - 2)
	# korona: ciemny spód, środek, jasna góra od strony światła
	ci.draw_circle(c + Vector2(0, 1.5), 9.5, pal_t[0])
	ci.draw_circle(c + Vector2(-4.5, 4.0), 5.5, pal_t[0])
	ci.draw_circle(c + Vector2(4.5, 3.5), 5.5, pal_t[0])
	ci.draw_circle(c, 8.5, pal_t[1])
	ci.draw_circle(c + Vector2(-4.0, 3.5), 4.5, pal_t[1])
	ci.draw_circle(c + Vector2(4.0, 2.5), 4.5, pal_t[1])
	ci.draw_circle(c + Vector2(-1.5, -2.0), 6.0, pal_t[2])
	ci.draw_circle(c + Vector2(3.0, 0.5), 3.0, pal_t[2])
	ci.draw_circle(c + Vector2(-3.0, -4.0), 2.5, pal_t[3])
	# pojedyncze liście
	for i in 9:
		var lx := float((h >> (i * 2)) % 26) * 0.5 - 6.5
		var ly := float((h >> (i * 2 + 5)) % 22) * 0.5 - 6.0
		if Vector2(lx, ly).length() < 8.0:
			ci.draw_rect(Rect2(c.x + lx, c.y + ly, 1.0, 0.5), pal_t[3] if i % 3 != 0 else pal_t[0])
	if h % 5 == 0:
		ci.draw_circle(c + Vector2(2.5, 2.0), 1.2, Color("#ffd35a"))
		ci.draw_rect(Rect2(c.x + 2.0, c.y + 1.5, 0.5, 0.5), Color("#fff6d0"))


func draw_items(ci: CanvasItem, only: Array = []) -> void:
	## only puste: warstwa efektów (mgiełka, drony, rzut, pyłki) i, w widoku
	## z góry, wszystkie przedmioty. only niepuste: przedmioty jednej warstwy głębi.
	var p: Vector2 = cam.position
	if only.is_empty():
		_draw_stumps(ci)
		_draw_hedge(ci)
		_draw_auto(ci)
	if Game.mist_t > 0.0 and only.is_empty():
		# mgiełka: blade kręgi wokół bohatera, gasną pod koniec
		var ma := clampf(Game.mist_t / 4.0, 0.0, 1.0)
		var mr: float = Game.mist_r()
		ci.draw_circle(player.position + Vector2(0, -6), mr, Color(0.75, 1.0, 0.85, 0.05 * ma))
		ci.draw_arc(player.position + Vector2(0, -6), mr, 0.0, TAU, 48, Color(0.75, 1.0, 0.85, 0.25 * ma), 1.0)
		for mi in 9:
			var ang := anim * 0.4 + mi * 0.7
			var rr2 := mr * (0.25 + 0.7 * fmod(mi * 0.37 + anim * 0.05, 1.0))
			ci.draw_circle(player.position + Vector2(cos(ang) * rr2, -6 + sin(ang) * rr2 * 0.8), 5.0 + (mi % 3) * 2.0, Color(0.8, 1.0, 0.9, 0.06 * ma))
	for di in (Game.drones() if only.is_empty() else 0):
		upright(ci, player.position)
		var dp := drone_pos(di)
		shade(ci, Rect2(dp.x - 4, player.position.y + 1, 8, 2), 0.18)
		Icons.icon(ci, "drone", dp - Vector2(5, 5), 1.25)
		if int(anim * 6.0 + di) % 2 == 0:
			ci.draw_rect(Rect2(dp.x - 0.5, dp.y - 0.5, 1.5, 1.5), Color("#ff5a4a") if Game.knows("strikedrone") else Color("#7dffd0"))
	var src: Array = items
	if not only.is_empty():
		src = only
	elif view_iso:
		src = []
	for it in src:
		if it["taken"]:
			continue
		var pos: Vector2 = it["pos"]
		var sd: Vector2 = Game.to_screen(pos - p)
		if absf(sd.x) > 260.0 or absf(sd.y) > 160.0:
			continue
		upright(ci, pos)
		var idx: int = it["idx"]
		var bob := roundf(sin(anim * 3.0 + idx) * 1.5)
		match it["kind"]:
			"scrap":
				shade(ci, Rect2(pos.x - 4, pos.y - 1, 8, 2), 0.28)
				Icons.icon(ci, "scrap", pos + Vector2(-4, -8), 1.0)
			"crystal":
				var cc := pos + Vector2(0, -6 + bob)
				ci.draw_circle(cc, 8.0, Color(0.4, 0.9, 1.0, 0.12))
				ci.draw_circle(cc, 5.0, Color(0.4, 0.9, 1.0, 0.1))
				shade(ci, Rect2(pos.x - 3, pos.y - 1, 6, 2), 0.25)
				Icons.icon(ci, "crystal", cc + Vector2(-5, -5), 1.25)
			"part":
				var c2 := pos + Vector2(0, -8 + bob)
				ci.draw_circle(c2, 12.0 + sin(anim * 4.0) * 1.5, Color(1.0, 0.7, 0.25, 0.16))
				shade(ci, Rect2(pos.x - 5, pos.y - 1, 10, 2), 0.28)
				Icons.icon(ci, "part", c2 + Vector2(-8, -8), 2.0)
			"monolith":
				if view_iso:
					flat(ci)
					obj3(ci, pos, "monolith", pos)
					upright(ci, pos)
					if Game.monoliths.has(it["data"]):
						ci.draw_rect(Rect2(pos.x - 1, pos.y - 34 - height_at(pos) * 0.0, 3, 3), Color("#7dffd0"))
					continue
				var read: bool = Game.monoliths.has(it["data"])
				shade(ci, Rect2(pos.x - 7, pos.y - 1, 14, 4), 0.3)
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-6, 2), pos + Vector2(-5, -24), pos + Vector2(1, -28), pos + Vector2(6, -22), pos + Vector2(6, 2)]), Color("#23222e"))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-6, 2), pos + Vector2(-5, -24), pos + Vector2(-2, -25), pos + Vector2(-3, 2)]), Color("#34334a"))
				var g := Color("#7dffd0") if read else Color("#b08aff")
				g.a = 0.55 + 0.4 * sin(anim * 2.0 + idx)
				for i in 4:
					ci.draw_rect(Rect2(pos.x - 2 + (i % 2) * 3, pos.y - 20 + i * 5, 3 - (i % 2), 2), g)
			"herb":
				var hsp: String = it["data"]
				var hc := Color(Game.HERBS[hsp]["col"] as String)
				shade(ci, Rect2(pos.x - 3, pos.y - 1, 6, 1.5), 0.22)
				# ta sama ikona ziela co w interfejsie, przemalowana na kolor gatunku
				Icons.icon(ci, "herb", pos + Vector2(-5, -10), 1.25, 1.0, {"r": hc, "a": hc.lightened(0.35)})
				if hsp == "pale":
					ci.draw_circle(pos + Vector2(0, -6), 7.0, Color(0.9, 0.9, 0.8, 0.07))
				if idx % 3 == 0 and Game.darkness() < 0.5:
					var ba := anim * 1.3 + idx
					var bp := pos + Vector2(cos(ba) * 9.0, -13.0 + sin(ba * 1.7) * 5.0)
					var fl := 2.0 if int(anim * 12.0 + idx) % 2 == 0 else 1.0
					ci.draw_rect(Rect2(bp.x - fl, bp.y, fl, 1.5), Color("#ffd35a"))
					ci.draw_rect(Rect2(bp.x + 0.5, bp.y, fl, 1.5), Color("#ffb04a"))
					ci.draw_rect(Rect2(bp.x - fl, bp.y + 0.5, fl * 0.5, 0.5), Color("#fff6d0"))
					ci.draw_rect(Rect2(bp.x, bp.y - 0.5, 0.5, 2.5), Color("#1b1b26"))
			"fruit":
				# krzak z kwaśnicami
				shade(ci, Rect2(pos.x - 7, pos.y - 1, 14, 3), 0.3)
				ci.draw_rect(Rect2(pos.x - 6, pos.y - 9, 12, 9), Color("#2e7a4a"))
				ci.draw_rect(Rect2(pos.x - 4, pos.y - 12, 8, 4), Color("#3c9a5c"))
				ci.draw_rect(Rect2(pos.x - 7, pos.y - 6, 2, 4), Color("#256a3e"))
				ci.draw_rect(Rect2(pos.x + 5, pos.y - 7, 2, 5), Color("#256a3e"))
				for fo in [Vector2(-4, -7), Vector2(1, -10), Vector2(3, -4), Vector2(-1, -3)]:
					ci.draw_rect(Rect2(pos.x + fo.x, pos.y + fo.y, 3, 3), Color("#b08aff"))
					ci.draw_rect(Rect2(pos.x + fo.x, pos.y + fo.y, 1, 1), Color("#e6d8ff"))
			"shroom":
				var na := clampf((Game.darkness() - 0.4) * 2.5, 0.0, 1.0)
				if na > 0.0:
					ci.draw_circle(pos + Vector2(0, -4), 9.0 + sin(anim * 2.0 + idx) * 1.5, Color(0.49, 1.0, 0.82, 0.14 * na))
					Icons.icon(ci, "shroom", pos + Vector2(-4, -8), 1.0, na)
			"wreck":
				shade(ci, Rect2(pos.x - 20, pos.y - 2, 40, 7), 0.35)
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-18, 3), pos + Vector2(-10, -16), pos + Vector2(14, -20), pos + Vector2(20, -4), pos + Vector2(16, 3)]), Color("#6a7480"))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-18, 3), pos + Vector2(-15, -6), pos + Vector2(18, -3), pos + Vector2(16, 3)]), Color("#4a525c"))
				ci.draw_colored_polygon(PackedVector2Array([pos + Vector2(-5, -14), pos + Vector2(7, -16), pos + Vector2(10, -8), pos + Vector2(-3, -6)]), Color("#16242e"))
				ci.draw_rect(Rect2(pos.x - 14, pos.y - 9, 6, 3), Color("#44a898"))
				ci.draw_rect(Rect2(pos.x + 6, pos.y - 2, 8, 2), Color("#44a898"))
				ci.draw_rect(Rect2(pos.x - 2, pos.y - 19, 5, 2), Color("#5a3f8a"))
				if it["data"] == 3 and int(anim * 1.2) % 2 == 0:
					ci.draw_rect(Rect2(pos.x + 2, pos.y - 12, 2, 2), Color("#49e0d0"))
			"camp":
				shade(ci, Rect2(pos.x - 22, pos.y, 44, 6), 0.3)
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
				ci.draw_rect(Rect2(pos.x - 0.5, pos.y - 3, 1.0, 3), Color(0.9, 0.95, 1.0, 0.5))
				Icons.icon(ci, "silk", pos + Vector2(-6, -15), 1.5, 0.85)
			"stone":
				shade(ci, Rect2(pos.x - 4, pos.y - 1, 8, 2), 0.26)
				Icons.icon(ci, "stone", pos + Vector2(-4, -8), 1.0)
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
	flat(ci)
	if not only.is_empty():
		return
	_draw_disaster(ci)
	# rzut: kamień albo sieć w locie
	if not shot.is_empty():
		var k := clampf(float(shot["t"]) / 0.2, 0.0, 1.0)
		var sp: Vector2 = (shot["a"] as Vector2).lerp(shot["b"], k) + Vector2(0, -sin(k * PI) * 10.0)
		if shot["kind"] == "laser":
			# wiązka: cała linia naraz, gaśnie w ułamku sekundy
			var la := 1.0 - k
			ci.draw_line(shot["a"], shot["b"], Color(1.0, 0.25, 0.3, 0.35 * la), 5.0)
			ci.draw_line(shot["a"], shot["b"], Color(1.0, 0.5, 0.5, 0.9 * la), 2.0)
			ci.draw_line(shot["a"], shot["b"], Color(1.0, 0.95, 0.95, la), 0.8)
		elif shot["kind"] == "net":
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
	if site_hidden(sid):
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
	if not view_iso:
		ci.draw_rect(Rect2(pos.x - 13, pos.y + 6, 26, 4), Color(0, 0, 0, 0.3))
	if Game.broken.has(sid):
		if int(anim * 3.0) % 2 == 0:
			ci.draw_rect(Rect2(pos.x - 1, pos.y - 34, 3, 7), Color("#ff9a3a"))
			ci.draw_rect(Rect2(pos.x - 1, pos.y - 25, 3, 3), Color("#ff9a3a"))
		if sid == "dryer":
			for i in 9:
				var a := anim * (2.0 + i * 0.37) + i * 1.7
				ci.draw_rect(Rect2(pos.x + cos(a) * (8.0 + i), pos.y - 10 + sin(a * 1.3) * 8.0, 1, 1), Color("#1b1b26"))
	if view_iso and OBJ3D.has(sid):
		# bryła z klocków: z każdej strony wygląda inaczej
		flat(ci)
		obj3(ci, pos, sid, pos)
		upright(ci, pos)
		return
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
			# ramię robota: pracuje nad próbkami także wtedy, gdy nikogo nie ma
			var base := pos + Vector2(-13, -4)
			var busy: bool = Game.research_id != "" and not Game.research_done
			var a1 := -1.2 + (sin(anim * 2.3) * 0.35 if busy else 0.0)
			var a2 := 0.5 + (sin(anim * 3.7 + 1.0) * 0.6 if busy else 0.3)
			var elbow := base + Vector2(cos(a1), sin(a1)) * 11.0
			var tip := elbow + Vector2(cos(a2), sin(a2)) * 9.0
			ci.draw_rect(Rect2(base.x - 2, base.y - 2, 4, 3), Color("#59616c"))
			ci.draw_line(base, elbow, Color("#b8c2cc"), 2.0)
			ci.draw_line(elbow, tip, Color("#8a94a0"), 2.0)
			ci.draw_rect(Rect2(elbow.x - 1, elbow.y - 1, 3, 3), Color("#ffb04a"))
			ci.draw_rect(Rect2(tip.x - 1, tip.y - 1, 2, 2), Color("#49e0d0") if busy else Color("#59616c"))
			if busy:
				for i in 3:
					var k2 := fmod(anim * 0.9 + i * 0.33, 1.0)
					ci.draw_rect(Rect2(pos.x - 8 + i * 6, pos.y - 13 - k2 * 9.0, 2, 2), Color(0.5, 1.0, 0.85, 1.0 - k2))
			elif Game.research_done and int(anim * 3.0) % 2 == 0:
				ci.draw_circle(pos + Vector2(0, -20), 4.0, Color(0.44, 0.82, 0.42, 0.9))
				ci.draw_rect(Rect2(pos.x - 1, pos.y - 21, 2, 2), Color.WHITE)
			if Game.knows("panels"):
				for i in 3:
					var bx := pos.x + 18 + i * 11
					ci.draw_rect(Rect2(bx + 4, pos.y - 2, 1, 8), Color("#59616c"))
					ci.draw_colored_polygon(PackedVector2Array([Vector2(bx, pos.y - 2), Vector2(bx + 9, pos.y - 8), Vector2(bx + 9, pos.y - 14), Vector2(bx, pos.y - 8)]), Color("#2f4f8a"))
					ci.draw_line(Vector2(bx, pos.y - 5), Vector2(bx + 9, pos.y - 11), Color("#7dffd0"), 1.0)
		"cradle":
			ci.draw_rect(Rect2(pos.x - 12, pos.y + 2, 24, 5), Color("#59616c"))
			ci.draw_rect(Rect2(pos.x - 9, pos.y - 20, 18, 23), Color("#8a94a0"))
			ci.draw_rect(Rect2(pos.x - 7, pos.y - 18, 14, 19), Color("#12202c"))
			var cg := 0.5 + 0.5 * sin(anim * 2.0)
			ci.draw_rect(Rect2(pos.x - 7, pos.y - 18, 14, 19), Color(0.29, 0.88, 0.82, 0.12 + 0.12 * cg))
			ci.draw_rect(Rect2(pos.x - 2, pos.y - 15, 4, 4), Color(0.9, 0.8, 0.66, 0.5 + 0.3 * cg))
			ci.draw_rect(Rect2(pos.x - 3, pos.y - 11, 6, 8), Color(0.85, 0.9, 0.92, 0.4 + 0.3 * cg))
			ci.draw_rect(Rect2(pos.x - 6, pos.y - 17, 1.5, 17), Color(1, 1, 1, 0.12))
			ci.draw_rect(Rect2(pos.x - 9, pos.y - 22, 18, 2), Color("#b8c2cc"))
			ci.draw_rect(Rect2(pos.x + 10, pos.y - 12, 3, 8), Color("#59616c"))
			ci.draw_rect(Rect2(pos.x + 11, pos.y - 11, 1, 1), Color("#5aff9a") if int(anim * 2.0) % 2 == 0 else Color("#1b1b26"))
		"mill":
			# widok z góry: kamień młyński z dyszlem, rynna i dzban
			ci.draw_circle(pos + Vector2(-2, 0), 9.0, Color("#6a6478"))
			ci.draw_circle(pos + Vector2(-2, 0), 7.0, Color("#8a8496"))
			ci.draw_circle(pos + Vector2(-2, 0), 2.0, Color("#3a3550"))
			var ma := anim * 0.8
			ci.draw_line(pos + Vector2(-2, 0), pos + Vector2(-2, 0) + Vector2(cos(ma), sin(ma)) * 12.0, Color("#8a5a3a"), 2.0)
			ci.draw_rect(Rect2(pos.x + 6, pos.y + 2, 6, 2), Color("#59616c"))
			ci.draw_rect(Rect2(pos.x + 11, pos.y + 1, 5, 6), Color("#ffd35a"))
			ci.draw_rect(Rect2(pos.x + 12, pos.y + 2, 3, 2), Color("#fff0c0"))
		"forge":
			ci.draw_rect(Rect2(pos.x - 13, pos.y - 2, 12, 9), Color("#59616c"))
			ci.draw_rect(Rect2(pos.x - 15, pos.y - 5, 16, 4), Color("#8a94a0"))
			ci.draw_rect(Rect2(pos.x - 17, pos.y - 4, 3, 2), Color("#8a94a0"))
			ci.draw_rect(Rect2(pos.x + 4, pos.y - 6, 10, 13), Color("#3a2c22"))
			ci.draw_rect(Rect2(pos.x + 6, pos.y - 2, 6, 6), Color("#1b1410"))
			for i in 3:
				var fk := fmod(anim * 1.6 + i * 0.33, 1.0)
				ci.draw_circle(Vector2(pos.x + 9 + sin(anim * 7.0 + i) * 1.5, pos.y + 2 - fk * 9.0), 2.5 - fk * 1.8, Color(1.0, 0.5 + fk * 0.4, 0.15, 0.9 * (1.0 - fk)))
			ci.draw_rect(Rect2(pos.x - 9, pos.y - 11, 2, 7), Color("#8a5a3a"))
			ci.draw_rect(Rect2(pos.x - 11, pos.y - 13, 6, 3), Color("#b8c2cc"))
		"dryer":
			ci.draw_rect(Rect2(pos.x - 12, pos.y - 16, 2, 24), Color("#8a8496"))
			if int(Game.rack["meat"]) + int(Game.rack["hide"]) > 0:
				for i in 3:
					ci.draw_rect(Rect2(pos.x - 8 + i * 6, pos.y - 4, 3, 6), Color("#8a3a30"))
				if int(Game.rack["hide"]) > 0:
					ci.draw_rect(Rect2(pos.x - 4, pos.y - 14, 8, 6), Color("#a07850"))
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
	## Najbliższa nieznaleziona część; Reksio potrafi ją wytropić.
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
	var sp: Vector2 = screen_xf() * player.position + Vector2(0, -7 - height_at(player.position)) * get_viewport().get_canvas_transform().get_scale().y
	mat.set_shader_parameter("darkness", Game.darkness())
	if Game.view3d():
		sp = vs * Vector2(0.5, 0.6)   # w 3D bohater jest zawsze pośrodku kadru
	mat.set_shader_parameter("center", Vector2(sp.x / vs.x, sp.y / vs.y))
	mat.set_shader_parameter("aspect", vs.x / vs.y)
	var glow := 0.3 if (Game.bonded and not Game.wary) else 0.22
	if Game.bonded and not Game.wary and Game.pet_level() >= 4:
		glow += 0.06
	if Game.knows("glowrod"):
		glow += 0.12 * Game.ta("glowrod")
	if Game.knows("glowherb"):
		glow += 0.05 * Game.tb("glowherb")
	if Game.knows("moss"):
		glow += 0.08 * Game.ta("moss")
	if Game.knows("lamp") and Game.oil > 0:
		glow += 0.07 * Game.ta("lamp")
	var dk := Game.darkness()
	mat.set_shader_parameter("dusk", sin(dk * PI) if dk > 0.0 and dk < 1.0 else 0.0)
	mat.set_shader_parameter("rain", 1.0 if Game.raining else 0.0)
	mat.set_shader_parameter("radius", glow)
