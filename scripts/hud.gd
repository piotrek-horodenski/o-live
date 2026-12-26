extends Control
## Interfejs w trakcie gry: paski, komunikaty NOA, baner odblokowanej
## umiejętności, wskaźniki skanu, dziennik i wybór zakończenia.

var font: Font
var cur: Dictionary = {}
var msg_t := 0.0
var msg_dur := 0.0
var blip_n := 0
var banner_t := 0.0
var banner_title := ""
var banner_sub := ""
var frag_t := 0.0
var frag_title := ""
var jsel := 0
var csel := 0
var lsel := 0
var map_tex: ImageTexture = null
var map_timer := 0.0
var glitch: ColorRect
var glitch_cd := 3.0
var glitch_t := 0.0
var glitch_len := 0.4
var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	Game.banner.connect(_on_banner)
	Game.fragment_found.connect(_on_fragment)
	# Zakłócenie obrazu w dzienniku: uszkodzona pamięć co jakiś czas
	# "spagetyzuje" ekran. Im niższa integralność, tym częściej.
	glitch = ColorRect.new()
	glitch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	glitch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	glitch.visible = false
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_nearest;
uniform float amt = 0.0;
uniform float seed = 0.0;
float h(float x) { return fract(sin(x * 127.1 + seed * 311.7) * 43758.5453); }
void fragment() {
	vec2 uv = SCREEN_UV;
	// poziome pasy przesunięte w bok
	float row = floor(uv.y * 46.0);
	float on = step(1.0 - amt * 0.55, h(row));
	uv.x += on * (h(row + 7.0) - 0.5) * 0.3 * amt;
	// spaghetti: wybrane kolumny rozciągnięte w pionie
	float col = floor(uv.x * 110.0);
	float son = step(1.0 - amt * 0.4, h(col + 50.0));
	float top = h(col + 3.0) * 0.7;
	float len = 0.08 + h(col + 9.0) * 0.3;
	float inside = step(top, uv.y) * step(uv.y, top + len);
	uv.y = mix(uv.y, top, son * inside);
	vec3 c = texture(screen, uv).rgb;
	float s = 0.008 * amt;
	c.r = texture(screen, uv + vec2(s, 0.0)).r;
	c.b = texture(screen, uv - vec2(s, 0.0)).b;
	c += vec3(0.08, 0.3, 0.28) * son * inside * 0.25;
	COLOR = vec4(c, 1.0);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	glitch.material = mat
	add_child(glitch)


func _on_banner(title: String, sub: String) -> void:
	banner_title = title
	banner_sub = sub
	banner_t = 4.0


func _on_fragment(id: String) -> void:
	frag_title = Game.FRAGMENTS[id]["title"]
	frag_t = 5.0
	jsel = Game.FRAGMENT_ORDER.find(id)


func _process(delta: float) -> void:
	# czas rzeczywisty, niezależny od spowolnienia gry
	var rd := delta / maxf(0.05, Engine.time_scale)
	t += rd
	banner_t = maxf(0.0, banner_t - rd)
	frag_t = maxf(0.0, frag_t - rd)
	if cur.is_empty():
		if Game.msg_queue.size() > 0 and not Game.journal_open and not Game.paused:
			cur = Game.msg_queue.pop_front()
			msg_t = 0.0
			blip_n = 0
			var txt: String = cur["text"]
			msg_dur = 2.2 + txt.length() * 0.055
			if Game.msg_queue.size() > 2:
				msg_dur *= 0.75
	else:
		msg_t += rd
		var shown := int(msg_t * 45.0)
		var total: int = (cur["text"] as String).length()
		if shown < total and shown / 3 > blip_n:
			blip_n = shown / 3
			Sfx.play("noa_blip", -6.0)
		if msg_t > msg_dur:
			cur = {}
	_glitch_tick(rd)
	if Game.journal_open:
		_journal_input()
	elif Game.choice_open:
		_choice_input()
	elif Game.lab_open:
		_lab_input()
	if Game.has("map") and Game.world != null and is_instance_valid(Game.world):
		map_timer -= rd
		if map_tex == null or (map_timer <= 0.0 and Game.world.map_dirty):
			map_timer = 0.8
			var img: Image = Game.world.map_image()
			if map_tex == null:
				map_tex = ImageTexture.create_from_image(img)
			else:
				map_tex.update(img)
	queue_redraw()


func _lab_input() -> void:
	var opts: Array = Game.lab_options()
	lsel = clampi(lsel, 0, opts.size() - 1)
	var w: Node = Game.world
	if w.choice_delay > 0.0:
		w.choice_delay -= get_process_delta_time()
		return
	if Input.is_action_just_pressed("mv_d"):
		lsel = posmod(lsel + 1, opts.size())
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("mv_u"):
		lsel = posmod(lsel - 1, opts.size())
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("pause"):
		w.lab_pick("close")
	elif Input.is_action_just_pressed("accept"):
		var o: Dictionary = opts[lsel]
		if o["ok"]:
			Sfx.play("ui_confirm")
			w.lab_pick(o["id"])


func _glitch_tick(rd: float) -> void:
	if not Game.journal_open:
		glitch.visible = false
		glitch_t = 0.0
		glitch_cd = minf(glitch_cd, 2.5)
		return
	if glitch_t > 0.0:
		glitch_t -= rd
		var k := clampf(glitch_t / glitch_len, 0.0, 1.0)
		var mat: ShaderMaterial = glitch.material
		mat.set_shader_parameter("amt", sin(k * PI))
		if int(glitch_t * 30.0) % 3 == 0:
			mat.set_shader_parameter("seed", randf() * 10.0)
		glitch.visible = glitch_t > 0.0
		return
	glitch_cd -= rd
	if glitch_cd <= 0.0:
		var hurt := 1.0 - clampf(Game.integrity / 100.0, 0.0, 1.0)
		glitch_cd = randf_range(4.0, 9.0) * (1.0 - 0.6 * hurt)
		glitch_len = randf_range(0.25, 0.55) + 0.4 * hurt
		glitch_t = glitch_len
		Sfx.play("glitch", -8.0)


func _journal_input() -> void:
	var n: int = Game.FRAGMENT_ORDER.size()
	var step := 0
	if Input.is_action_just_pressed("mv_d"):
		step = 1
	elif Input.is_action_just_pressed("mv_u"):
		step = -1
	if step != 0:
		for i in n:
			jsel = posmod(jsel + step, n)
			if Game.fragments.has(Game.FRAGMENT_ORDER[jsel]):
				break
		Sfx.play("ui_select")


func _choice_input() -> void:
	var opts: Array = Game.ending_options()
	if Input.is_action_just_pressed("mv_d"):
		csel = posmod(csel + 1, opts.size())
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("mv_u"):
		csel = posmod(csel - 1, opts.size())
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("pause"):
		Game.world.choose_ending("back")
	elif Input.is_action_just_pressed("accept") and Game.world.choice_delay <= 0.0:
		var o: Dictionary = opts[csel]
		if o["ok"]:
			Sfx.play("ui_confirm")
			csel = 0
			Game.world.choose_ending(o["id"])
	if Game.world.choice_delay > 0.0:
		Game.world.choice_delay -= get_process_delta_time()


func choice_touch(index: int) -> void:
	csel = index


# ---------------------------------------------------------------- rysowanie

func txt(p: Vector2, s: String, fs: int = 10, col: Color = Color.WHITE, align: int = HORIZONTAL_ALIGNMENT_LEFT, w: float = -1.0) -> void:
	draw_string(font, p + Vector2(1, 1), s, align, w, fs, Color(0, 0, 0, 0.75 * col.a))
	draw_string(font, p, s, align, w, fs, col)


func para(p: Vector2, s: String, w: float, fs: int = 10, col: Color = Color.WHITE, align: int = HORIZONTAL_ALIGNMENT_LEFT) -> void:
	draw_multiline_string(font, p + Vector2(1, 1), s, align, w, fs, -1, Color(0, 0, 0, 0.75 * col.a))
	draw_multiline_string(font, p, s, align, w, fs, -1, col)


func bar(p: Vector2, w: float, v: float, col: Color, label: String) -> void:
	draw_rect(Rect2(p.x - 1, p.y - 1, w + 2, 8), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(p.x, p.y, w, 6), Color(0.12, 0.13, 0.18))
	var c := col
	if v < 25.0 and int(t * 4.0) % 2 == 0:
		c = Color("#ff5a4a")
	draw_rect(Rect2(p.x, p.y, w * clampf(v / 100.0, 0.0, 1.0), 6), c)
	txt(Vector2(p.x + w + 5, p.y + 7), label, 8, Color(0.85, 0.9, 0.95))


func _draw() -> void:
	var vs := size
	var w: Node = Game.world
	if w == null or not is_instance_valid(w):
		return
	_draw_scan(vs, w)
	# paski
	bar(Vector2(10, 10), 90, Game.energy, Color("#ffd35a"), "ENERGIA")
	bar(Vector2(10, 22), 90, Game.integrity, Color("#49e0d0"), "INTEGRALNOŚĆ")
	var inv := "złom %d    kryształy %d    części %d/3" % [Game.scrap, Game.crystals, Game.parts.size()]
	txt(Vector2(10, 44), inv, 8, Color(0.8, 0.85, 0.9))
	if Game.water + Game.herbs + Game.stone > 0 or Game.built.size() > 0:
		var res := "woda %d    ziele %d    kamień %d" % [Game.water, Game.herbs, Game.stone]
		if Game.silk > 0:
			res += "    nić %d" % Game.silk
		if Game.knows("oil"):
			res += "    oliwa %d" % Game.oil
		txt(Vector2(10, 70), res, 8, Color(0.8, 0.85, 0.9))
	var sy := 82.0
	if Game.oil_t > 0.0:
		txt(Vector2(10, sy), "stawy nasmarowane: %d s" % int(Game.oil_t), 8, Color("#ffd35a"))
		sy += 11.0
	if Game.research_id != "":
		var rs := "badanie: %s, %d s" % [Game.RESEARCH[Game.research_id]["name"], int(ceil(Game.research_t))]
		if not w.at_lab:
			rs += "   (wstrzymane: wróć do pracowni)"
		txt(Vector2(10, sy), rs, 8, Color("#7dffd0") if w.at_lab else Color("#ff9a3a"))
		sy += 11.0
	if Game.broken.size() > 0:
		var names: Array = []
		for bid in Game.broken:
			names.append(Game.STRUCTS[bid]["name"])
		txt(Vector2(10, sy), "do przeglądu: %s" % ", ".join(names), 8, Color("#ff9a3a"))
		sy += 11.0
	if Game.knows("panels"):
		txt(Vector2(10, sy), "bank energii: %d%%" % int(Game.bank), 8, Color("#6fb4dc"))
	_draw_minimap(vs, w)
	# pora dnia
	var night := Game.is_night()
	var cx := vs.x - 22.0
	if night:
		draw_circle(Vector2(cx, 16), 6.0, Color("#c8d4ff"))
		draw_circle(Vector2(cx + 3, 14), 5.0, Color(0.05, 0.06, 0.14))
		draw_circle(Vector2(cx - 11, 11), 2.5, Color("#e8c9a8"))
		draw_circle(Vector2(cx - 7, 22), 1.5, Color("#9ad0c0"))
	else:
		draw_circle(Vector2(cx, 16), 6.0, Color("#ffd35a"))
	txt(Vector2(vs.x - 130, 19), "DZIEŃ %d" % Game.day, 8, Color(0.85, 0.9, 0.95), HORIZONTAL_ALIGNMENT_RIGHT, 96)
	# cel
	var goal := "Znajdź części nadajnika"
	if Game.message == "silence":
		goal = "Nadajnik milczy. Co dalej, zależy od ciebie"
	elif Game.signal_pct() >= 100:
		goal = "Arka odpowiada. Kapsuła czeka"
	elif Game.message != "":
		goal = "Przebij sygnał: maszty na wzgórzach %d/3" % Game.relays.size()
	elif Game.parts.size() >= 3:
		goal = "Wróć do kapsuły"
	if Game.message != "" or Game.built.size() > 0:
		txt(Vector2(vs.x - 230, 45), "sygnał %d%%     osada %d%%" % [Game.signal_pct(), Game.readiness()], 8, Color(0.44, 0.88, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, 220)
	txt(Vector2(vs.x - 230, 32), goal, 8, Color(0.7, 0.78, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, 220)
	# podpowiedzi klawiszy dla odkrytych umiejętności
	var hy := vs.y - 12.0
	var hints: Array = []
	for id in Game.SKILL_ORDER:
		if Game.has(id) and (id == "dash" or id == "strike" or id == "scan" or id == "repair"):
			hints.append(Game.SKILLS[id]["hint"])
	if Game.crystals > 0:
		hints.append("F  kryształ")
	if Game.oil > 0:
		hints.append("G  oliwa")
	if Game.has("map"):
		hints.append("M  mapa")
	if Game.play_time < 45.0:
		hints.append("WASD / strzałki  ruch")
	hints.append("TAB  dziennik    ESC  pauza")
	for i in hints.size():
		var hs: String = hints[hints.size() - 1 - i]
		txt(Vector2(vs.x - 170, hy - i * 11), hs, 8, Color(0.75, 0.82, 0.9, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, 160)
	# puste sloty: gracz widzi, że coś jeszcze śpi
	var known := Game.skills.size()
	for i in Game.SKILL_ORDER.size() - 1:
		var filled := i < known
		draw_rect(Rect2(10 + i * 9, 52, 7, 7), Color("#49e0d0") if filled else Color(0.2, 0.24, 0.3, 0.8))
		if not filled:
			draw_rect(Rect2(12 + i * 9, 54, 3, 3), Color(0.05, 0.06, 0.1))
	# prompt
	if Game.prompt != "" and not Game.journal_open and not Game.choice_open:
		txt(Vector2(0, vs.y * 0.5 + 34), Game.prompt, 9, Color("#fff0c0"), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if w.player.charging:
		txt(Vector2(0, vs.y * 0.5 - 40), "ładowanie", 8, Color("#ffd35a"), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	_draw_message(vs)
	_draw_banner(vs)
	if frag_t > 0.0 and banner_t <= 0.0:
		var a := minf(1.0, frag_t)
		txt(Vector2(0, 64), "FRAGMENT PAMIĘCI: %s   (TAB)" % frag_title, 8, Color(0.69, 0.54, 1.0, a), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	if w.fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, w.fade))
	if Game.journal_open:
		_draw_journal(vs)
	if Game.choice_open:
		_draw_choice(vs)
	if Game.lab_open:
		_draw_lab(vs)
	if Game.map_open:
		_draw_map(vs, w)
	if Game.paused and not Game.journal_open:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.8))
		txt(Vector2(0, vs.y * 0.5 - 6), "PAUZA", 26, Color("#49e0d0"), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
		txt(Vector2(0, vs.y * 0.5 + 16), "ESC: wróć do gry      TAB: dziennik", 9, Color(0.75, 0.82, 0.9), HORIZONTAL_ALIGNMENT_CENTER, vs.x)


func _draw_message(vs: Vector2) -> void:
	if cur.is_empty():
		return
	var who: String = cur["who"]
	var full: String = cur["text"]
	var shown := full.substr(0, int(msg_t * 45.0))
	var bw := minf(440.0, vs.x - 40.0)
	var bx := (vs.x - bw) * 0.5
	var by := vs.y - 66.0
	var a := clampf((msg_dur - msg_t) * 3.0, 0.0, 1.0)
	draw_rect(Rect2(bx, by, bw, 44), Color(0.03, 0.05, 0.09, 0.82 * a))
	var wc := Color("#49e0d0") if who == "NOA" else Color("#ffd9a0")
	draw_rect(Rect2(bx, by, 2, 44), Color(wc.r, wc.g, wc.b, a))
	txt(Vector2(bx + 8, by + 12), who, 8, Color(wc.r, wc.g, wc.b, a))
	para(Vector2(bx + 8, by + 24), shown, bw - 16, 9, Color(0.92, 0.95, 1.0, a))


func _draw_banner(vs: Vector2) -> void:
	if banner_t <= 0.0:
		return
	var a := minf(1.0, banner_t) * minf(1.0, (4.0 - banner_t) * 5.0)
	var y := vs.y * 0.22
	draw_rect(Rect2(0, y - 22, vs.x, 62), Color(0.02, 0.03, 0.07, 0.78 * a))
	draw_rect(Rect2(0, y - 22, vs.x, 1), Color(0.29, 0.88, 0.82, a))
	draw_rect(Rect2(0, y + 39, vs.x, 1), Color(0.29, 0.88, 0.82, a))
	txt(Vector2(0, y - 8), "PAMIĘĆ MIĘŚNIOWA", 8, Color(0.29, 0.88, 0.82, a), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	# efekt "odszyfrowywania" nazwy
	var title := banner_title
	var k := clampf((4.0 - banner_t) / 0.8, 0.0, 1.0)
	var out := ""
	for i in title.length():
		if float(i) / float(maxi(1, title.length())) < k or title[i] == " ":
			out += title[i]
		else:
			out += "#%&?$"[(i + int(t * 30.0)) % 5]
	txt(Vector2(0, y + 16), out, 22, Color(1, 1, 1, a), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	txt(Vector2(0, y + 32), banner_sub, 9, Color(0.85, 0.9, 0.95, a), HORIZONTAL_ALIGNMENT_CENTER, vs.x)


func _draw_scan(vs: Vector2, w: Node) -> void:
	var ct: Transform2D = w.get_viewport().get_canvas_transform()
	var center := vs * 0.5
	if w.scan_t > 0.0:
		var a := minf(1.0, w.scan_t)
		var k: float = 1.0 - w.scan_t / 7.0
		if k < 0.25:
			draw_arc(ct * w.player.position, k * 4.0 * 300.0, 0.0, TAU, 48, Color(0.3, 0.9, 0.85, 0.5 * (1.0 - k * 4.0)), 2.0)
		for tg in w.scan_targets():
			var pos: Vector2 = tg["pos"]
			var col: Color = tg["col"]
			col.a = a
			_pointer(vs, center, ct * pos, pos.distance_to(w.player.position), col, tg["label"])
	elif Game.bonded and not Game.wary and w.companion.visible:
		var pt: Variant = w.pestka_target()
		if pt != null:
			var pp: Vector2 = pt
			var cpos: Vector2 = ct * (w.companion.position + Vector2(0, -6))
			var dir: Vector2 = (pp - w.companion.position).normalized()
			var pulse := 0.5 + 0.5 * sin(t * 4.0)
			var tip: Vector2 = cpos + dir * (14.0 + pulse * 3.0)
			var side: Vector2 = Vector2(-dir.y, dir.x) * 3.0
			draw_colored_polygon(PackedVector2Array([tip + dir * 5.0, tip + side, tip - side]), Color(0.49, 1.0, 0.82, 0.8))


func _pointer(vs: Vector2, center: Vector2, sp: Vector2, dist: float, col: Color, label: String) -> void:
	var m := 26.0
	var inside := sp.x > m and sp.y > m and sp.x < vs.x - m and sp.y < vs.y - m
	if inside:
		draw_arc(sp + Vector2(0, -10), 12.0 + sin(t * 6.0) * 2.0, 0.0, TAU, 20, col, 1.5)
		return
	var dir := (sp - center).normalized()
	var kx := (vs.x * 0.5 - m) / maxf(0.001, absf(dir.x))
	var ky := (vs.y * 0.5 - m) / maxf(0.001, absf(dir.y))
	var p := center + dir * minf(kx, ky)
	var side := Vector2(-dir.y, dir.x) * 4.0
	draw_colored_polygon(PackedVector2Array([p + dir * 7.0, p + side, p - side]), col)
	var lp := p - dir * 16.0
	txt(Vector2(lp.x - 30, lp.y + 3), "%s %dm" % [label, int(dist / 8.0)], 7, col, HORIZONTAL_ALIGNMENT_CENTER, 60)


func _draw_journal(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.93))
	var o := Vector2((vs.x - 640.0) * 0.5, (vs.y - 360.0) * 0.5)
	txt(o + Vector2(24, 28), "DZIENNIK JEDNOSTKI O-LIVE", 12, Color("#49e0d0"))
	txt(o + Vector2(0, 28), "dzień %d   stworzenia zabite: %d" % [Game.day, Game.kills], 8, Color(0.6, 0.66, 0.74), HORIZONTAL_ALIGNMENT_RIGHT, 616)
	# umiejętności
	txt(o + Vector2(24, 54), "PAMIĘĆ MIĘŚNIOWA", 8, Color(0.6, 0.66, 0.74))
	for i in Game.SKILL_ORDER.size():
		var id: String = Game.SKILL_ORDER[i]
		var y := 68.0 + i * 20.0
		if id == "purge" and not Game.has(id):
			continue
		if Game.has(id):
			var s: Dictionary = Game.SKILLS[id]
			txt(o + Vector2(24, y), s["name"], 9, Color("#ff7a6a") if id == "purge" else Color.WHITE)
			txt(o + Vector2(24, y + 9), s["hint"], 7, Color(0.7, 0.76, 0.84))
		else:
			var noise := ""
			for c in 9:
				noise += "#%&?$"[(c * 3 + i + int(t * 6.0)) % 5]
			txt(o + Vector2(24, y), noise, 9, Color(0.3, 0.34, 0.42))
			txt(o + Vector2(24, y + 9), "zapis istnieje, brak indeksu", 7, Color(0.3, 0.34, 0.42))
	# fragmenty
	txt(o + Vector2(226, 54), "FRAGMENTY PAMIĘCI  %d/%d" % [Game.fragments.size(), Game.FRAGMENT_ORDER.size()], 8, Color(0.6, 0.66, 0.74))
	for i in Game.FRAGMENT_ORDER.size():
		var fid: String = Game.FRAGMENT_ORDER[i]
		var fy := 68.0 + i * 10.4
		var found: bool = Game.fragments.has(fid)
		if i == jsel and found:
			draw_rect(Rect2(o.x + 222, o.y + fy - 7, 150, 10), Color(0.69, 0.54, 1.0, 0.22))
		var title: String = Game.FRAGMENTS[fid]["title"] if found else "- - -"
		txt(o + Vector2(226, fy), title, 7, Color(0.9, 0.86, 1.0) if found else Color(0.3, 0.34, 0.42))
	var sid: String = Game.FRAGMENT_ORDER[clampi(jsel, 0, Game.FRAGMENT_ORDER.size() - 1)]
	if Game.fragments.has(sid):
		var fr: Dictionary = Game.FRAGMENTS[sid]
		txt(o + Vector2(392, 72), fr["title"], 11, Color("#b08aff"))
		para(o + Vector2(392, 92), fr["text"], 224, 9, Color(0.92, 0.93, 1.0))
	txt(o + Vector2(0, 346), "góra / dół: wybierz fragment      TAB: zamknij", 8, Color(0.6, 0.66, 0.74), HORIZONTAL_ALIGNMENT_CENTER, 640)


func _draw_choice(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.88))
	var o := Vector2((vs.x - 640.0) * 0.5, (vs.y - 360.0) * 0.5)
	txt(o + Vector2(0, 62), "NADAJNIK", 16, Color("#49e0d0"), HORIZONTAL_ALIGNMENT_CENTER, 640)
	var sub := "Co ma usłyszeć Arka Siódma? Czterdzieści tysięcy ludzi czeka na jedno słowo."
	if Game.signal_pct() >= 100:
		sub = "Sygnał się przebił. Arka odpowiada. Wiadomość możesz jeszcze zmienić."
	elif Game.message != "" and Game.message != "silence":
		sub = "Moc sygnału: %d%%. Nikt nie potwierdził odbioru. Wiadomość możesz zmienić." % Game.signal_pct()
	txt(o + Vector2(0, 84), sub, 9, Color(0.8, 0.85, 0.92), HORIZONTAL_ALIGNMENT_CENTER, 640)
	var opts: Array = Game.ending_options()
	for i in opts.size():
		var op: Dictionary = opts[i]
		var y := 122.0 + i * 30.0
		var ok: bool = op["ok"]
		if i == csel:
			draw_rect(Rect2(o.x + 150, o.y + y - 15, 340, 22), Color(0.29, 0.88, 0.82, 0.18))
			draw_rect(Rect2(o.x + 150, o.y + y - 15, 2, 22), Color("#49e0d0"))
		txt(o + Vector2(0, y), op["label"], 11, (Color.WHITE if ok else Color(0.4, 0.44, 0.52)), HORIZONTAL_ALIGNMENT_CENTER, 640)
	txt(o + Vector2(0, 320), "góra / dół: wybór      ENTER: potwierdź", 8, Color(0.6, 0.66, 0.74), HORIZONTAL_ALIGNMENT_CENTER, 640)


func _draw_lab(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.92))
	var o := Vector2((vs.x - 640.0) * 0.5, (vs.y - 360.0) * 0.5)
	txt(o + Vector2(40, 34), "PRACOWNIA", 16, Color("#7dffd0"))
	txt(o + Vector2(40, 52), "To nie zapis. Tego uczysz się sam. Jedno badanie naraz; czas płynie, gdy robisz co innego.", 8, Color(0.75, 0.82, 0.9))
	var inv := "złom %d   kryształy %d   woda %d   ziele %d   kamień %d   nić %d" % [Game.scrap, Game.crystals, Game.water, Game.herbs, Game.stone, Game.silk]
	txt(o + Vector2(0, 34), inv, 8, Color(0.6, 0.66, 0.74), HORIZONTAL_ALIGNMENT_RIGHT, 600)
	var opts: Array = Game.lab_options()
	var cols := {"CIAŁO": Color("#ffd35a"), "OSŁONA": Color("#6fb4dc"), "OSTRZE": Color("#ff7a6a"), "PREPARAT": Color("#7dffd0"), "": Color.WHITE}
	for i in opts.size():
		var op: Dictionary = opts[i]
		var y := 80.0 + i * 20.0
		var ok: bool = op["ok"]
		if i == lsel:
			draw_rect(Rect2(o.x + 36, o.y + y - 13, 568, 18), Color(0.49, 1.0, 0.82, 0.14))
			draw_rect(Rect2(o.x + 36, o.y + y - 13, 2, 18), Color("#7dffd0"))
		var tag: String = op["tag"]
		txt(o + Vector2(44, y), tag, 7, cols.get(tag, Color.WHITE))
		txt(o + Vector2(104, y), op["label"], 10, (Color.WHITE if ok else Color(0.5, 0.54, 0.62)))
	var sel: Dictionary = opts[clampi(lsel, 0, opts.size() - 1)]
	var info: String = sel["info"]
	if info != "":
		para(o + Vector2(44, 322), info, 552, 8, Color(0.9, 0.93, 1.0))
	txt(o + Vector2(0, 352), "góra / dół: wybór      ENTER: zacznij      ESC: zamknij", 7, Color(0.6, 0.66, 0.74), HORIZONTAL_ALIGNMENT_CENTER, 640)


func _map_marks(w: Node) -> Array:
	## Punkty nawigacyjne: [pozycja w świecie, kolor, etykieta]
	var out: Array = [[w.crash, Color("#ffffff"), "kapsuła"]]
	for it in w.items:
		var kind: String = it["kind"]
		var pos: Vector2 = it["pos"]
		var seen: bool = w.explored[int(pos.y / w.TS) * w.W + int(pos.x / w.TS)] == 1
		if kind == "relay":
			if Game.relays.has(it["data"]):
				out.append([pos, Color("#6fe0ff"), "maszt"])
			elif Game.message != "" and Game.message != "silence":
				out.append([pos, Color("#ffb04a"), "wzgórze"])
		elif not seen or it["taken"]:
			continue
		elif kind == "monolith":
			out.append([pos, Color("#b08aff"), "kamień"])
		elif kind == "vent":
			out.append([pos, Color("#ff7a4a"), "ciepło"])
		elif kind == "part":
			out.append([pos, Color("#ffd35a"), "część"])
	return out


func _draw_map(vs: Vector2, w: Node) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.94))
	if map_tex == null:
		return
	var sc := minf((vs.x - 150.0) / w.W, (vs.y - 24.0) / w.H)
	var msize := Vector2(w.W, w.H) * sc
	var o := Vector2((vs.x - msize.x) * 0.5 + 50.0, (vs.y - msize.y) * 0.5)
	draw_rect(Rect2(o - Vector2(2, 2), msize + Vector2(4, 4)), Color(0.29, 0.88, 0.82, 0.5), false, 1.0)
	draw_texture_rect(map_tex, Rect2(o, msize), false)
	var k: float = sc / w.TS
	for m in _map_marks(w):
		var mp: Vector2 = o + (m[0] as Vector2) * k
		var mc: Color = m[1]
		draw_rect(Rect2(mp.x - 2, mp.y - 2, 5, 5), Color(0, 0, 0, 0.7))
		draw_rect(Rect2(mp.x - 1, mp.y - 1, 3, 3), mc)
		draw_string(font, mp + Vector2(5, 3), m[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, mc)
	if Game.bonded and w.companion.visible:
		var cp: Vector2 = o + w.companion.position * k
		draw_rect(Rect2(cp.x - 1, cp.y - 1, 3, 3), Color("#f0a04a"))
	var pp: Vector2 = o + w.player.position * k
	var pulse := 3.0 + 2.0 * absf(sin(t * 4.0))
	draw_arc(pp, pulse + 2.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.0)
	draw_rect(Rect2(pp.x - 1, pp.y - 1, 3, 3), Color("#49e0d0"))
	var lx := o.x - 118.0
	txt(Vector2(lx, o.y + 14), "MAPA", 14, Color("#49e0d0"))
	txt(Vector2(lx, o.y + 30), "echo twojego sygnału", 7, Color(0.6, 0.66, 0.74))
	var ly := o.y + 54.0
	for row in [["ty", Color("#49e0d0")], ["kapsuła", Color.WHITE], ["wzgórze pod maszt", Color("#ffb04a")], ["maszt", Color("#6fe0ff")], ["kamień", Color("#b08aff")], ["źródło ciepła", Color("#ff7a4a")], ["Pestka", Color("#f0a04a")]]:
		draw_rect(Rect2(lx, ly - 5, 4, 4), row[1])
		txt(Vector2(lx + 9, ly), row[0], 7, Color(0.85, 0.9, 0.95))
		ly += 12.0
	para(Vector2(lx, ly + 10), "Ciemne pola: teren, którego jeszcze nie widziałeś.", 104, 7, Color(0.6, 0.66, 0.74))
	txt(Vector2(lx, o.y + msize.y - 4), "M / ESC: zamknij", 7, Color(0.6, 0.66, 0.74))


func _draw_minimap(vs: Vector2, w: Node) -> void:
	if not Game.has("map") or map_tex == null or Game.map_open or Game.journal_open:
		return
	var cells := Vector2(40, 30)
	var px := 2.0
	var o := Vector2(10, vs.y - cells.y * px - 12.0)
	var pc := Vector2(w.player.position.x / w.TS, w.player.position.y / w.TS)
	var src := Rect2(pc - cells * 0.5, cells)
	src.position.x = clampf(src.position.x, 0.0, w.W - cells.x)
	src.position.y = clampf(src.position.y, 0.0, w.H - cells.y)
	draw_rect(Rect2(o - Vector2(1, 1), cells * px + Vector2(2, 2)), Color(0, 0, 0, 0.6))
	draw_texture_rect_region(map_tex, Rect2(o, cells * px), src, Color(1, 1, 1, 0.9))
	draw_rect(Rect2(o - Vector2(1, 1), cells * px + Vector2(2, 2)), Color(0.29, 0.88, 0.82, 0.45), false, 1.0)
	for m in _map_marks(w):
		var cp: Vector2 = (m[0] as Vector2) / w.TS - src.position
		var mc: Color = m[1]
		if cp.x >= 0.0 and cp.y >= 0.0 and cp.x < cells.x and cp.y < cells.y:
			draw_rect(Rect2(o.x + cp.x * px - 1, o.y + cp.y * px - 1, 3, 3), mc)
		else:
			# cel poza minimapą: znacznik na krawędzi wskazuje kierunek
			var e := Vector2(clampf(cp.x, 0.0, cells.x - 1.0), clampf(cp.y, 0.0, cells.y - 1.0))
			draw_rect(Rect2(o.x + e.x * px - 1, o.y + e.y * px - 1, 2, 2), Color(mc.r, mc.g, mc.b, 0.75))
	var me: Vector2 = o + (pc - src.position) * px
	if int(t * 3.0) % 2 == 0:
		draw_rect(Rect2(me.x - 1, me.y - 1, 3, 3), Color.WHITE)
	else:
		draw_rect(Rect2(me.x - 1, me.y - 1, 3, 3), Color("#49e0d0"))
