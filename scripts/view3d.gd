extends Node3D
## Widok 3D (odkrycie Optyka): ten sam świat pokazany w trzech wymiarach.
## Teren jest gładką rzeźbą z fakturą, skały i drzewa mają własne bryły,
## woda odbija niebo, a postacie są bryłowymi figurkami. Dwa ustawienia
## kamery: oczami androida i z drona lecącego za nim. Logika gry zostaje w
## świecie 2D; tu jest tylko obraz.

const U := 1.0 / 16.0        # jeden piksel świata w jednostkach 3D (kafel to 1 jednostka)
const CH := 12               # bok kawałka terenu w kaflach (jak w świecie 2D)
const NEAR_R := 4            # ile kawałków wokół bohatera jest zbudowanych
const PlayerS = preload("res://scripts/player.gd")
const CompanionS = preload("res://scripts/companion.gd")
const CreatureS = preload("res://scripts/creature.gd")
const Icons = preload("res://scripts/icons.gd")

const CROWNS := ["#c04a8c", "#2f988a", "#7a4ab8", "#d06a98", "#3aa0a8"]
const PICKS := {"herb": "herb", "fruit": "fruit", "scrap": "scrap", "crystal": "crystal", "stone": "stone", "web": "silk", "shroom": "shroom", "part": "part"}

var world: Node
var cam: Camera3D
var sun: DirectionalLight3D
var lamp: OmniLight3D
var env: Environment
var sky_mat: ProceduralSkyMaterial
var ground_mat: StandardMaterial3D
var rock_mat: StandardMaterial3D
var leaf_mat: StandardMaterial3D
var water_mat: StandardMaterial3D
var acid_mat: StandardMaterial3D
var glow_mat: StandardMaterial3D
var fig_mat: StandardMaterial3D
var chunks: Dictionary = {}        # Vector2i -> MeshInstance3D
var queue: Array = []              # kawałki czekające na zbudowanie
var ents: Dictionary = {}          # numer obiektu -> [Node3D, ostatnia pozycja]
var picks: Dictionary = {}         # numer przedmiotu -> Sprite3D
var builds: Dictionary = {}        # numer przedmiotu -> [klucz stanu, Node3D]
var hero: Node3D
var active := false
var yaw_to := 0.0
var region_built := -99
var walk_ph := 0.0


func _noise_tex(freq: float, normal: bool, strength: float = 4.0) -> NoiseTexture2D:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_octaves = 4
	var tx := NoiseTexture2D.new()
	tx.noise = n
	tx.width = 256
	tx.height = 256
	tx.seamless = true
	tx.as_normal_map = normal
	tx.bump_strength = strength
	if not normal:
		# faktura rozjaśnia i przyciemnia kolor podłoża, nie zastępuje go
		var g := Gradient.new()
		g.set_color(0, Color(0.62, 0.62, 0.62))
		g.set_color(1, Color(1.0, 1.0, 1.0))
		tx.color_ramp = g
	return tx


func _surface(rough: float, tex_scale: float, bump: float, grain: float) -> StandardMaterial3D:
	## Materiał z kolorem z siatki, fakturą i wypukłością nakładanymi niezależnie od kształtu.
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = rough
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(tex_scale, tex_scale, tex_scale)
	m.albedo_texture = _noise_tex(grain, false)
	m.normal_enabled = true
	m.normal_texture = _noise_tex(grain * 1.7, true, bump)
	m.normal_scale = 1.0
	return m


func setup() -> void:
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 140.0
	add_child(cam)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42.0, -62.0, 0.0)
	sun.shadow_enabled = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_max_distance = 46.0
	add_child(sun)
	lamp = OmniLight3D.new()
	lamp.omni_range = 9.0
	lamp.light_color = Color("#ffd9a0")
	add_child(lamp)
	sky_mat = ProceduralSkyMaterial.new()
	var sky := Sky.new()
	sky.sky_material = sky_mat
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.fog_enabled = true
	env.fog_aerial_perspective = 0.5
	env.fog_sky_affect = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.06
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	ground_mat = _surface(0.95, 0.55, 3.0, 0.02)
	ground_mat.cull_mode = BaseMaterial3D.CULL_DISABLED   # źdźbła trawy widać z obu stron
	rock_mat = _surface(0.85, 0.4, 9.0, 0.03)
	leaf_mat = _surface(0.9, 1.6, 6.0, 0.05)
	fig_mat = StandardMaterial3D.new()
	fig_mat.vertex_color_use_as_albedo = true
	fig_mat.vertex_color_is_srgb = true
	fig_mat.roughness = 0.7
	water_mat = StandardMaterial3D.new()
	water_mat.albedo_color = Color(0.09, 0.3, 0.42, 0.78)
	water_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water_mat.roughness = 0.04
	water_mat.metallic = 0.55
	water_mat.uv1_triplanar = true
	water_mat.uv1_world_triplanar = true
	water_mat.uv1_scale = Vector3(0.35, 0.35, 0.35)
	water_mat.normal_enabled = true
	water_mat.normal_texture = _noise_tex(0.03, true, 3.0)
	water_mat.normal_scale = 0.6
	acid_mat = water_mat.duplicate()
	acid_mat.albedo_color = Color(0.5, 0.82, 0.2, 0.85)
	acid_mat.emission_enabled = true
	acid_mat.emission = Color(0.4, 0.8, 0.1)
	acid_mat.emission_energy_multiplier = 0.5
	glow_mat = StandardMaterial3D.new()
	glow_mat.vertex_color_use_as_albedo = true
	glow_mat.vertex_color_is_srgb = true
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#ff8a3a")
	glow_mat.emission_energy_multiplier = 1.6
	hero = _humanoid(PlayerS.PAL)
	add_child(hero)
	visible = false


func set_active(on: bool) -> void:
	if on == active:
		return
	active = on
	visible = on
	cam.current = on
	if on:
		yaw_to = Game.yaw3d


func mark(c: Vector2i) -> void:
	## Kafel się zmienił (wykop, ścięte drzewo): jego kawałek i sąsiednie trzeba zbudować od nowa.
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			var k := Vector2i((c.x + ox) / CH, (c.y + oy) / CH)
			if chunks.has(k):
				(chunks[k] as Node).queue_free()
				chunks.erase(k)


func turn(steps: int) -> void:
	yaw_to += steps * PI * 0.25


# ---------------------------------------------------------------- wysokości

func _is_rock(x: int, y: int) -> bool:
	if x < 0 or y < 0 or x >= world.W or y >= world.H:
		return false
	var t: int = world.tiles[y * world.W + x]
	return t != world.T.TREE and world._is_block(t)


func _ground(x: int, y: int) -> float:
	## Wysokość gruntu na kaflu (bez skały czy drzewa, które na nim stoją); dno wody jest niżej.
	x = clampi(x, 0, world.W - 1)
	y = clampi(y, 0, world.H - 1)
	var g: float = world.lvl(x, y) * world.H_STEP * U
	var t: int = world.tiles[y * world.W + x]
	if t == world.T.WATER or t == world.T.ACID:
		g -= 0.3
	return g


func _corner(x: int, y: int) -> float:
	## Wysokość gruntu w narożniku siatki: średnia z czterech kafli, które się w nim stykają.
	return (_ground(x - 1, y - 1) + _ground(x, y - 1) + _ground(x - 1, y) + _ground(x, y)) * 0.25


func _rock_top(x: int, y: int) -> float:
	return world.top(Vector2i(x, y)) * world.H_STEP * U


func _rock_corner(x: int, y: int) -> float:
	## Wierzch skały w narożniku: średnia ze stykających się skał, z nierównością.
	var sum := 0.0
	var n := 0
	for o in [Vector2i(-1, -1), Vector2i(0, -1), Vector2i(-1, 0), Vector2i(0, 0)]:
		if _is_rock(x + o.x, y + o.y):
			sum += _rock_top(x + o.x, y + o.y)
			n += 1
	if n == 0:
		return _corner(x, y)
	var hsh: int = absi((x * 92837111) ^ (y * 689287499))
	return sum / n + (float(hsh % 100) / 100.0 - 0.5) * 0.22 - (0.18 if n < 4 else 0.0)


func h_at(p: Vector2) -> float:
	## Wysokość, na której coś stoi w punkcie świata: na skale jej wierzch, poza nią gładki grunt.
	var fx: float = p.x / world.TS
	var fy: float = p.y / world.TS
	var x := int(floor(fx))
	var y := int(floor(fy))
	if _is_rock(x, y):
		return _rock_top(x, y)
	var tx := fx - x
	var ty := fy - y
	var a := lerpf(_corner(x, y), _corner(x + 1, y), tx)
	var b := lerpf(_corner(x, y + 1), _corner(x + 1, y + 1), tx)
	var g := lerpf(a, b, ty)
	var cx := clampi(x, 0, world.W - 1)
	var cy := clampi(y, 0, world.H - 1)
	var t: int = world.tiles[cy * world.W + cx]
	if t == world.T.WATER or t == world.T.ACID:
		g = maxf(g, world.lvl(cx, cy) * world.H_STEP * U - 0.2)   # brodzi, nie chodzi po dnie
	return g


func to3(p: Vector2, up: float = 0.0) -> Vector3:
	return Vector3(p.x * U, h_at(p) + up, p.y * U)


# ---------------------------------------------------------------- klatka

func tick(delta: float) -> void:
	if not active:
		return
	if region_built != Game.region:
		# inna okolica: cały teren od nowa
		region_built = Game.region
		for k in chunks:
			(chunks[k] as Node).queue_free()
		chunks.clear()
		queue.clear()
		for k2 in picks:
			(picks[k2] as Node).queue_free()
		picks.clear()
		for k3 in builds:
			((builds[k3] as Array)[1] as Node).queue_free()
		builds.clear()
	var pl: Node2D = world.player
	var eyes: bool = Game.cam3d == 2
	# obrót: w widoku z oczu lewo i prawo skręcają, w widoku z drona obraca się kamera
	var menu: bool = Game.lab_open or Game.map_open or Game.journal_open or Game.choice_open or Game.paused or Game.travel_open or Game.tune_open
	if eyes and not menu and pl.frozen <= 0.0 and not Input.is_key_pressed(KEY_CTRL):
		var ax: float = Input.get_axis("mv_l", "mv_r") + Game.touch_vec.x
		yaw_to += clampf(ax, -1.0, 1.0) * 2.3 * delta
		Game.yaw3d = yaw_to
	else:
		Game.yaw3d = lerp_angle(Game.yaw3d, yaw_to, minf(1.0, 9.0 * delta))
	var fwd2 := Vector2(0, -1).rotated(Game.yaw3d)
	if eyes:
		pl.facing = fwd2
	var hop := 0.0
	if pl.jump_t > 0.0:
		hop = sin(PI * (1.0 - clampf(pl.jump_t / PlayerS.JUMP_TIME, 0.0, 1.0))) * 13.0
	if pl.flying:
		hop = 20.0
	var base := to3(pl.position, hop * U)
	var fwd := Vector3(fwd2.x, 0.0, fwd2.y)
	if pl.moving:
		walk_ph += delta * 9.0
	if eyes:
		cam.fov = 78.0
		var bobs: float = sin(walk_ph * 2.0) * 0.022 if pl.moving else 0.0
		cam.position = base + Vector3(0, 0.98 + bobs, 0) + fwd * 0.1
		cam.look_at(cam.position + fwd + Vector3(0, -0.1, 0), Vector3.UP)
	else:
		cam.fov = 56.0
		var want := base + Vector3(0, 3.0, 0) - fwd * 4.8
		want.y = maxf(want.y, h_at(Vector2(want.x, want.z) / U) + 0.8)   # dron nie wlatuje w zbocze
		cam.position = cam.position.lerp(want, minf(1.0, 7.0 * delta)) if cam.position.distance_to(want) < 12.0 else want
		cam.look_at(base + Vector3(0, 0.75, 0) + fwd * 0.8, Vector3.UP)
	hero.visible = not eyes
	hero.position = base
	var pf: Vector2 = pl.facing
	if pf.length() > 0.1:
		hero.rotation.y = lerp_angle(hero.rotation.y, atan2(pf.x, pf.y), minf(1.0, 12.0 * delta))
	_pose(hero, walk_ph if pl.moving else 0.0, pl.moving)
	water_mat.uv1_offset += Vector3(0.012, 0.0, 0.007) * delta
	acid_mat.uv1_offset += Vector3(0.02, 0.0, 0.011) * delta
	_light(base)
	_terrain(pl.position)
	_sync_ents(delta)
	_sync_items(pl.position)


func _light(at: Vector3) -> void:
	var dark: float = Game.darkness()
	var under: bool = Game.underground()
	var day := 1.0 - dark
	sun.visible = not under
	sun.light_energy = 0.08 + 1.15 * day
	sun.light_color = Color(1.0, 0.95, 0.86).lerp(Color(0.5, 0.62, 1.0), dark)
	var top_c := Color(0.11, 0.28, 0.6).lerp(Color(0.015, 0.02, 0.06), dark)
	var hor_c := Color(0.55, 0.7, 0.82).lerp(Color(0.05, 0.07, 0.15), dark)
	if under:
		top_c = Color(0.01, 0.01, 0.02)
		hor_c = Color(0.03, 0.03, 0.05)
	sky_mat.sky_top_color = top_c
	sky_mat.sky_horizon_color = hor_c
	sky_mat.ground_horizon_color = hor_c
	sky_mat.ground_bottom_color = hor_c.darkened(0.5)
	env.ambient_light_color = Color(0.56, 0.66, 0.8).lerp(Color(0.18, 0.24, 0.42), dark) if not under else Color(0.2, 0.2, 0.26)
	env.ambient_light_energy = 0.42 - 0.18 * dark
	env.fog_light_color = hor_c
	env.fog_density = 0.009 + 0.013 * dark + (0.03 if under else 0.0) + (0.022 if Game.raining else 0.0)
	lamp.position = at + Vector3(0, 1.1, 0)
	lamp.light_energy = (0.9 if under else 1.4 * dark) * (1.5 if Game.knows("lamp") else 1.0)


# ---------------------------------------------------------------- teren

func _terrain(pp: Vector2) -> void:
	var pc := Vector2i(int(pp.x / world.TS) / CH, int(pp.y / world.TS) / CH)
	var cols: int = int(ceil(float(world.W) / CH))
	var rows: int = int(ceil(float(world.H) / CH))
	for oy in range(-NEAR_R, NEAR_R + 1):
		for ox in range(-NEAR_R, NEAR_R + 1):
			var k := pc + Vector2i(ox, oy)
			if k.x < 0 or k.y < 0 or k.x >= cols or k.y >= rows or chunks.has(k) or queue.has(k):
				continue
			queue.append(k)
	# najbliższe najpierw, najwyżej dwa na klatkę
	var built := 0
	while built < 2 and not queue.is_empty():
		var best := 0
		for i in queue.size():
			if (queue[i] - pc).length_squared() < (queue[best] - pc).length_squared():
				best = i
		var k2: Vector2i = queue[best]
		queue.remove_at(best)
		if chunks.has(k2):
			continue
		chunks[k2] = _build_chunk(k2)
		built += 1
	for k3 in chunks.keys():
		if absi(k3.x - pc.x) > NEAR_R + 2 or absi(k3.y - pc.y) > NEAR_R + 2:
			(chunks[k3] as Node).queue_free()
			chunks.erase(k3)


func _tile_col(x: int, y: int) -> Color:
	x = clampi(x, 0, world.W - 1)
	y = clampi(y, 0, world.H - 1)
	var t: int = world.tiles[y * world.W + x]
	if t == world.T.TREE:
		t = world.T.GRASS2
	elif world._is_block(t):
		t = world.T.DUST   # pod skałą jest ziemia
	return world.COL[t]


func _corner_col(x: int, y: int) -> Color:
	## Kolor gruntu w narożniku: mieszanka czterech kafli, więc podłoża przechodzą jedno w drugie.
	var a := _tile_col(x - 1, y - 1)
	var b := _tile_col(x, y - 1)
	var c := _tile_col(x - 1, y)
	var d := _tile_col(x, y)
	return Color((a.r + b.r + c.r + d.r) * 0.25, (a.g + b.g + c.g + d.g) * 0.25, (a.b + b.b + c.b + d.b) * 0.25)


func _corner_n(x: int, y: int) -> Vector3:
	return Vector3(_corner(x - 1, y) - _corner(x + 1, y), 2.0, _corner(x, y - 1) - _corner(x, y + 1)).normalized()


func _v(st: SurfaceTool, p: Vector3, n: Vector3, col: Color) -> void:
	st.set_color(col)
	st.set_normal(n)
	st.add_vertex(p)


func _flat(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color) -> void:
	## Czworokąt z jedną normalną (ściana, płaski wierzch).
	var n := (c - a).cross(b - a).normalized()
	for p in [a, b, c, a, c, d]:
		_v(st, p, n, col)


func _box(st: SurfaceTool, lo: Vector3, hi: Vector3, col: Color) -> void:
	_flat(st, Vector3(lo.x, hi.y, lo.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, hi.y, hi.z), Vector3(lo.x, hi.y, hi.z), col)
	_flat(st, Vector3(lo.x, hi.y, hi.z), Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(lo.x, lo.y, hi.z), col)
	_flat(st, Vector3(hi.x, hi.y, lo.z), Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, lo.y, lo.z), Vector3(hi.x, lo.y, lo.z), col)
	_flat(st, Vector3(hi.x, hi.y, hi.z), Vector3(hi.x, hi.y, lo.z), Vector3(hi.x, lo.y, lo.z), Vector3(hi.x, lo.y, hi.z), col)
	_flat(st, Vector3(lo.x, hi.y, lo.z), Vector3(lo.x, hi.y, hi.z), Vector3(lo.x, lo.y, hi.z), Vector3(lo.x, lo.y, lo.z), col)
	_flat(st, Vector3(lo.x, lo.y, hi.z), Vector3(hi.x, lo.y, hi.z), Vector3(hi.x, lo.y, lo.z), Vector3(lo.x, lo.y, lo.z), col.darkened(0.2))


func _blob(st: SurfaceTool, c: Vector3, r: Vector3, col: Color, seed_i: int, wobble: float = 0.28) -> void:
	## Kula o gładkich normalnych; wobble > 0 lekko ją gnie (korona drzewa).
	var seg := 8
	var rings := 5
	var pts: Array = []
	for ri in rings + 1:
		var lat := PI * ri / rings
		var row: Array = []
		for si in seg + 1:
			var lon := TAU * (si % seg) / seg
			var d := Vector3(sin(lat) * cos(lon), cos(lat), sin(lat) * sin(lon))
			var wob := 1.0 + (float(absi((seed_i + ri * 31 + (si % seg) * 17) * 2654435) % 100) / 100.0 - 0.5) * wobble
			row.append([c + d * r * wob, d])
		pts.append(row)
	for ri in rings:
		for si in seg:
			var p00: Array = pts[ri][si]
			var p01: Array = pts[ri][si + 1]
			var p10: Array = pts[ri + 1][si]
			var p11: Array = pts[ri + 1][si + 1]
			var shade := col.darkened(0.22 * float(ri) / rings)
			for q in [p00, p01, p11, p00, p11, p10]:
				_v(st, q[0], q[1], shade)


func _trunk(st: SurfaceTool, base: Vector3, tall: float, r0: float, r1: float, col: Color, seg: int = 6) -> void:
	## Stożek ścięty o gładkich bokach: pień, kończyna, kryształ.
	for si in seg:
		var a0 := TAU * si / seg
		var a1 := TAU * (si + 1) / seg
		var n0 := Vector3(cos(a0), 0.0, sin(a0))
		var n1 := Vector3(cos(a1), 0.0, sin(a1))
		var b0 := base + n0 * r0
		var b1 := base + n1 * r0
		var t0 := base + Vector3(0, tall, 0) + n0 * r1
		var t1 := base + Vector3(0, tall, 0) + n1 * r1
		_v(st, t0, n0, col)
		_v(st, t1, n1, col)
		_v(st, b1, n1, col.darkened(0.15))
		_v(st, t0, n0, col)
		_v(st, b1, n1, col.darkened(0.15))
		_v(st, b0, n0, col.darkened(0.15))


func _build_chunk(k: Vector2i) -> MeshInstance3D:
	var st := SurfaceTool.new()       # grunt i trawa
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rk := SurfaceTool.new()       # skały i mury
	rk.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lf := SurfaceTool.new()       # drzewa
	lf.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wt := SurfaceTool.new()       # woda
	wt.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ac := SurfaceTool.new()       # kwas
	ac.begin(Mesh.PRIMITIVE_TRIANGLES)
	var any := {"rk": false, "lf": false, "wt": false, "ac": false}
	var T: Dictionary = world.T
	for y in range(k.y * CH, mini((k.y + 1) * CH, world.H)):
		for x in range(k.x * CH, mini((k.x + 1) * CH, world.W)):
			var t: int = world.tiles[y * world.W + x]
			var hsh: int = absi((x * 73856093) ^ (y * 19349663))
			var fx := float(x)
			var fy := float(y)
			# grunt: gładka rzeźba, wysokość i kolor z narożników
			var p00 := Vector3(fx, _corner(x, y), fy)
			var p10 := Vector3(fx + 1, _corner(x + 1, y), fy)
			var p11 := Vector3(fx + 1, _corner(x + 1, y + 1), fy + 1)
			var p01 := Vector3(fx, _corner(x, y + 1), fy + 1)
			var c00 := _corner_col(x, y)
			var c10 := _corner_col(x + 1, y)
			var c11 := _corner_col(x + 1, y + 1)
			var c01 := _corner_col(x, y + 1)
			var n00 := _corner_n(x, y)
			var n10 := _corner_n(x + 1, y)
			var n11 := _corner_n(x + 1, y + 1)
			var n01 := _corner_n(x, y + 1)
			_v(st, p00, n00, c00)
			_v(st, p10, n10, c10)
			_v(st, p11, n11, c11)
			_v(st, p00, n00, c00)
			_v(st, p11, n11, c11)
			_v(st, p01, n01, c01)
			var gmid := (p00.y + p10.y + p11.y + p01.y) * 0.25
			if t == T.WATER or t == T.ACID:
				var lvl_y: float = world.lvl(x, y) * world.H_STEP * U - 0.07
				var tool: SurfaceTool = wt if t == T.WATER else ac
				any["wt" if t == T.WATER else "ac"] = true
				_v(tool, Vector3(fx, lvl_y, fy), Vector3.UP, Color.WHITE)
				_v(tool, Vector3(fx + 1, lvl_y, fy), Vector3.UP, Color.WHITE)
				_v(tool, Vector3(fx + 1, lvl_y, fy + 1), Vector3.UP, Color.WHITE)
				_v(tool, Vector3(fx, lvl_y, fy), Vector3.UP, Color.WHITE)
				_v(tool, Vector3(fx + 1, lvl_y, fy + 1), Vector3.UP, Color.WHITE)
				_v(tool, Vector3(fx, lvl_y, fy + 1), Vector3.UP, Color.WHITE)
			elif t == T.TREE:
				any["lf"] = true
				var tall := 1.4 + float((hsh >> 4) & 7) * 0.13
				var ox := 0.5 + (float((hsh >> 7) & 7) / 7.0 - 0.5) * 0.3
				var oz := 0.5 + (float((hsh >> 10) & 7) / 7.0 - 0.5) * 0.3
				var cc := Color(CROWNS[(hsh >> 13) % CROWNS.size()])
				var foot := Vector3(fx + ox, gmid - 0.05, fy + oz)
				_trunk(lf, foot, tall, 0.13, 0.07, Color("#4a3428"))
				_blob(lf, foot + Vector3(0, tall + 0.1, 0), Vector3(0.62, 0.5, 0.62), cc.darkened(0.1), hsh)
				_blob(lf, foot + Vector3(0.18, tall + 0.5, -0.1), Vector3(0.42, 0.38, 0.42), cc, hsh + 7)
				_blob(lf, foot + Vector3(-0.2, tall + 0.35, 0.15), Vector3(0.36, 0.3, 0.36), cc.lightened(0.12), hsh + 13)
			elif _is_rock(x, y):
				any["rk"] = true
				var rc: Color = world.COL[t]
				rc = rc.lightened(float(hsh & 7) * 0.012)
				var r00 := Vector3(fx, _rock_corner(x, y), fy)
				var r10 := Vector3(fx + 1, _rock_corner(x + 1, y), fy)
				var r11 := Vector3(fx + 1, _rock_corner(x + 1, y + 1), fy + 1)
				var r01 := Vector3(fx, _rock_corner(x, y + 1), fy + 1)
				if t != T.ROCK:
					# mur: równy wierzch
					var ft := _rock_top(x, y)
					r00.y = ft
					r10.y = ft
					r11.y = ft
					r01.y = ft
				_flat(rk, r00, r10, r11, r01, rc.lightened(0.08))
				# ściany tylko tam, gdzie obok nie ma skały
				var wall := rc.darkened(0.12)
				if not _is_rock(x, y + 1):
					_flat(rk, r01, r11, Vector3(p11.x, p11.y - 0.1, p11.z), Vector3(p01.x, p01.y - 0.1, p01.z), wall)
				if not _is_rock(x, y - 1):
					_flat(rk, r10, r00, Vector3(p00.x, p00.y - 0.1, p00.z), Vector3(p10.x, p10.y - 0.1, p10.z), wall)
				if not _is_rock(x + 1, y):
					_flat(rk, r11, r10, Vector3(p10.x, p10.y - 0.1, p10.z), Vector3(p11.x, p11.y - 0.1, p11.z), wall.darkened(0.08))
				if not _is_rock(x - 1, y):
					_flat(rk, r00, r01, Vector3(p01.x, p01.y - 0.1, p01.z), Vector3(p00.x, p00.y - 0.1, p00.z), wall.darkened(0.08))
			elif t == T.GRASS or t == T.GRASS2:
				# kępy trawy: po kilka źdźbeł, gęsto, ale nie wszędzie
				var tufts := 1 + (hsh & 3)
				for ti in tufts:
					var h2: int = absi(hsh * (ti + 3) * 2654435)
					var gx := fx + float(h2 % 97) / 97.0
					var gz := fy + float((h2 >> 7) % 89) / 89.0
					var gh := 0.09 + float((h2 >> 14) % 9) * 0.014
					var gy: float = h_at(Vector2(gx, gz) * world.TS)
					var gc: Color = (world.COL[t] as Color).lightened(0.22 + float((h2 >> 3) % 5) * 0.04)
					for bi in 3:
						var ang := float(bi) * 2.1 + float(h2 % 13)
						var dx := cos(ang) * 0.05
						var dz := sin(ang) * 0.05
						var tip := Vector3(gx + dx * 2.2, gy + gh, gz + dz * 2.2)
						_v(st, Vector3(gx - dz, gy, gz + dx), Vector3.UP, gc.darkened(0.08))
						_v(st, Vector3(gx + dz, gy, gz - dx), Vector3.UP, gc.darkened(0.08))
						_v(st, tip, Vector3.UP, gc)
			elif t == T.CRYSTAL and (hsh & 1) == 0:
				any["rk"] = true
				var cb := Vector3(fx + 0.5, gmid, fy + 0.5)
				_trunk(rk, cb, 0.55 + float(hsh % 5) * 0.06, 0.12, 0.02, Color("#7dffd0"))
	var mi := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	mesh.surface_set_material(mesh.get_surface_count() - 1, ground_mat)
	if any["rk"]:
		rk.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, rock_mat)
	if any["lf"]:
		lf.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, leaf_mat)
	if any["wt"]:
		wt.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, water_mat)
	if any["ac"]:
		ac.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, acid_mat)
	mi.mesh = mesh
	add_child(mi)
	return mi


# ---------------------------------------------------------------- postacie

func _part(build: Callable) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	build.call(st)
	var mi := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	mesh.surface_set_material(0, fig_mat)
	mi.mesh = mesh
	return mi


func _humanoid(pal: Dictionary) -> Node3D:
	## Sylwetka o ludzkich proporcjach: głowa, tułów, ręce i nogi jako osobne
	## bryły na przegubach, żeby dało się nimi poruszać przy chodzie.
	## Kolory bierze z palety rysunku 2D (skóra, włosy, strój, akcent).
	var skin: Color = pal.get("e", Color("#e8c9a8"))
	var hair: Color = pal.get("k", Color("#1b1b26"))
	var suit: Color = pal.get("w", Color("#f2f5f7"))
	var dark: Color = pal.get("d", Color("#59616c"))
	var glow_c: Color = pal.get("c", Color("#49e0d0"))
	var boot: Color = pal.get("b", Color("#2f6f9a"))
	var root := Node3D.new()
	# tułów i biodra
	var torso := _part(func(st: SurfaceTool) -> void:
		_trunk(st, Vector3(0, 0.5, 0), 0.34, 0.11, 0.145, suit, 10)
		_trunk(st, Vector3(0, 0.42, 0), 0.1, 0.12, 0.11, dark, 10)
		_blob(st, Vector3(0, 0.84, 0), Vector3(0.145, 0.05, 0.1), suit, 1, 0.0)
		_blob(st, Vector3(0, 0.7, 0.1), Vector3(0.035, 0.035, 0.02), glow_c, 2, 0.0)   # ogniwo na piersi
		_trunk(st, Vector3(0, 0.86, 0), 0.05, 0.04, 0.04, skin, 8))
	root.add_child(torso)
	var head := _part(func(st: SurfaceTool) -> void:
		_blob(st, Vector3(0, 0.1, 0), Vector3(0.095, 0.11, 0.1), skin, 3, 0.0)
		_blob(st, Vector3(0, 0.135, -0.012), Vector3(0.1, 0.095, 0.105), hair, 4, 0.0)
		_box(st, Vector3(-0.055, 0.095, 0.088), Vector3(-0.02, 0.115, 0.1), Color("#1b1b26"))
		_box(st, Vector3(0.02, 0.095, 0.088), Vector3(0.055, 0.115, 0.1), Color("#1b1b26")))
	head.position = Vector3(0, 0.9, 0)
	head.name = "head"
	root.add_child(head)
	for side in [-1.0, 1.0]:
		var arm := _part(func(st: SurfaceTool) -> void:
			_blob(st, Vector3(0, 0, 0), Vector3(0.05, 0.05, 0.05), suit, 5, 0.0)
			_trunk(st, Vector3(0, -0.34, 0), 0.34, 0.03, 0.042, suit, 8)
			_blob(st, Vector3(0, -0.37, 0), Vector3(0.035, 0.04, 0.035), skin, 6, 0.0))
		arm.position = Vector3(side * 0.185, 0.8, 0)
		arm.name = "arm_l" if side < 0.0 else "arm_r"
		root.add_child(arm)
		var leg := _part(func(st: SurfaceTool) -> void:
			_trunk(st, Vector3(0, -0.42, 0), 0.42, 0.04, 0.062, dark, 8)
			_box(st, Vector3(-0.045, -0.47, -0.05), Vector3(0.045, -0.41, 0.1), boot))
		leg.position = Vector3(side * 0.07, 0.47, 0)
		leg.name = "leg_l" if side < 0.0 else "leg_r"
		root.add_child(leg)
	return root


func _pose(fig: Node3D, phase: float, moving: bool) -> void:
	## Chód: ręce i nogi wahają się naprzemiennie; w spoczynku wracają do pionu.
	var sw := sin(phase) * 0.7 if moving else 0.0
	for nm in ["arm_l", "leg_r"]:
		var n := fig.get_node_or_null(nm)
		if n != null:
			(n as Node3D).rotation.x = lerp_angle((n as Node3D).rotation.x, sw * (0.8 if nm.begins_with("arm") else 1.0), 0.35)
	for nm2 in ["arm_r", "leg_l"]:
		var n2 := fig.get_node_or_null(nm2)
		if n2 != null:
			(n2 as Node3D).rotation.x = lerp_angle((n2 as Node3D).rotation.x, -sw * (0.8 if nm2.begins_with("arm") else 1.0), 0.35)


func _voxel(rows: Array, pal: Dictionary, deep: float = 3.0) -> MeshInstance3D:
	## Figurka zwierzęcia wytłoczona z rysunku z boku: każdy piksel to klocek,
	## środek jest grubszy niż brzegi. Przód zwierzęcia wypada w stronę +Z.
	var h: int = rows.size()
	var w: int = (rows[0] as String).length()
	return _part(func(st: SurfaceTool) -> void:
		for ry in h:
			var line: String = rows[ry]
			for rx in line.length():
				var ch := line[rx]
				if ch == "." or not pal.has(ch):
					continue
				var col: Color = pal[ch]
				var inner: bool = rx > 0 and rx < w - 1 and line[rx - 1] != "." and line[rx + 1] != "." and ry > 0 and ry < h - 1
				var d := deep * (1.0 if inner else 0.55) * 0.5
				var x0 := (rx - w * 0.5) * U
				var y0 := (h - 1 - ry) * U
				_box(st, Vector3(-d * U, y0, x0), Vector3(d * U, y0 + U, x0 + U), col))


func _sync_ents(delta: float) -> void:
	var seen: Dictionary = {}
	var list: Array = world.creatures.duplicate()
	if world.companion.visible:
		list.append(world.companion)
	for b in world.bros:
		list.append(b)
	for e in list:
		if not is_instance_valid(e):
			continue
		var id: int = e.get_instance_id()
		seen[id] = true
		if not ents.has(id):
			var node: Node3D
			if e == world.companion:
				node = _voxel(CompanionS.BODY + CompanionS.LEGS_A, CompanionS.PAL, 4.0)
			elif e is CreatureS:
				var sp: Dictionary = CreatureS.SPRITES[e.kind]
				node = _voxel(sp["rows"], sp["pal"], 5.0)
			else:
				node = _humanoid(e.pal if "pal" in e else PlayerS.PAL)
			add_child(node)
			ents[id] = [node, e.position, 0.0]
		var rec: Array = ents[id]
		var n3: Node3D = rec[0]
		var lift := 0.0
		if e is CreatureS and e.kind == "szpon":
			lift = 0.6
		var moved: Vector2 = e.position - (rec[1] as Vector2)
		var going := moved.length() > 0.15
		if going:
			# zwraca się tam, dokąd idzie
			n3.rotation.y = lerp_angle(n3.rotation.y, atan2(moved.x, moved.y), minf(1.0, 10.0 * delta))
			rec[1] = e.position
			rec[2] = float(rec[2]) + delta * 9.0
		if n3.get_child_count() > 0:
			_pose(n3, float(rec[2]), going)
		n3.position = to3(e.position, lift)
		n3.visible = e.visible
	for id2 in ents.keys():
		if not seen.has(id2):
			((ents[id2] as Array)[0] as Node).queue_free()
			ents.erase(id2)


# ---------------------------------------------------------------- przedmioty i budowle

func _sprite(tex: Texture2D) -> Sprite3D:
	var s := Sprite3D.new()
	s.texture = tex
	s.pixel_size = U * 0.8
	s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	s.shaded = true
	s.centered = true
	s.offset = Vector2(0, tex.get_height() * 0.5)
	return s


func _sync_items(pp: Vector2) -> void:
	var night: bool = Game.darkness() >= 0.5
	for it in world.items:
		var idx: int = it["idx"]
		var kind: String = it["kind"]
		var pos: Vector2 = it["pos"]
		var near: bool = pos.distance_to(pp) < 620.0
		if kind == "site" or kind == "monolith" or kind == "vent" or kind == "relay":
			var key := "x"
			if kind == "site":
				var sid: String = it["data"]
				key = "built" if Game.built.has(sid) else ("ruin" if Game.ruins.has(sid) else ("hid" if world.site_hidden(sid) else "flag"))
			if not near:
				continue
			if builds.has(idx) and (builds[idx] as Array)[0] == key:
				continue
			if builds.has(idx):
				((builds[idx] as Array)[1] as Node).queue_free()
			var node := _make_build(kind, it, key)
			node.position = to3(pos)
			add_child(node)
			builds[idx] = [key, node]
			continue
		if not PICKS.has(kind):
			continue
		var show: bool = near and not it["taken"] and (kind != "shroom" or night)
		if not picks.has(idx):
			if not show:
				continue
			var s := _sprite(Icons._bake(PICKS[kind], {}, false))
			add_child(s)
			picks[idx] = s
		var ps: Sprite3D = picks[idx]
		ps.visible = show
		if show:
			ps.position = to3(pos, 0.05 + 0.04 * sin(Time.get_ticks_msec() * 0.003 + idx))
	# kapsuła stoi zawsze
	if not builds.has(-1):
		var cap := _blocks(world.OBJ3D["capsule"], fig_mat)
		cap.position = to3(world.crash)
		add_child(cap)
		builds[-1] = ["capsule", cap]


func _blocks(list: Array, m: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for b in list:
		var lo := Vector3(float(b[0]) * U, float(b[4]) * U, float(b[1]) * U)
		var hi := lo + Vector3(float(b[2]) * U, float(b[5]) * U, float(b[3]) * U)
		_box(st, lo, hi, Color(String(b[6])))
	var mi := MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	st.commit(mesh)
	mesh.surface_set_material(0, m)
	mi.mesh = mesh
	return mi


func _make_build(kind: String, it: Dictionary, key: String) -> Node3D:
	if kind == "vent":
		return _blocks([[-6, -6, 12, 12, 0, 2, "#3a2a2a"], [-3, -3, 6, 6, 2, 2, "#ff8a3a"]], glow_mat)
	if kind == "monolith":
		return _blocks(world.OBJ3D["monolith"], rock_mat)
	if kind == "relay":
		return _blocks([[-2, -2, 4, 4, 0, 26, "#8a94a0"], [-5, -5, 10, 10, 26, 2, "#ffb04a"]], fig_mat)
	var sid: String = it["data"]
	if key == "built":
		if world.OBJ3D.has(sid):
			return _blocks(world.OBJ3D[sid], fig_mat)
		return _blocks([[-9, -7, 18, 14, 0, 12, "#8a8496"], [-7, -5, 14, 10, 12, 4, "#59616c"]], fig_mat)
	if key == "ruin":
		return _blocks([[-9, -7, 8, 6, 0, 3, "#3a3550"], [2, -2, 7, 8, 0, 5, "#4a4560"]], rock_mat)
	if key == "flag":
		return _blocks([[-0.5, -0.5, 1, 1, 0, 14, "#d9e4ea"], [0.5, -0.5, 6, 1, 9, 5, "#ffb04a"]], fig_mat)
	return Node3D.new()
