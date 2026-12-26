extends Control
## Interfejs w trakcie gry: paski, komunikaty NOA, baner odblokowanej
## umiejętności, wskaźniki skanu, dziennik i wybór zakończenia.

const Icons = preload("res://scripts/icons.gd")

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
var tsel := "origin"
var tcam := Vector2.ZERO
var tune_sel := 0
var fsel := 0
var lab_was_open := false
var deny_t := 0.0
var lore_icon := ""
var lore_t := 0.0
var tip_shown := ""
var tip_a := 0.0
var map_tex: ImageTexture = null
var map_timer := 0.0
var glitch: ColorRect
var glitch_cd := 3.0
var glitch_t := 0.0
var glitch_len := 0.4
var glitch_seq: Array = []
var glitch_in_journal := false
var glitch_cd_play := 40.0
var t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	Game.banner.connect(_on_banner)
	Game.fragment_found.connect(_on_fragment)
	Game.lore_learned.connect(_on_lore)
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


func _on_lore(icon_id: String) -> void:
	lore_icon = icon_id
	lore_t = 4.0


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
	lore_t = maxf(0.0, lore_t - rd)
	deny_t = maxf(0.0, deny_t - rd)
	if not Game.lab_open:
		lab_was_open = false
	if Game.tip != "":
		tip_shown = Game.tip
		tip_a = minf(1.0, tip_a + rd * 5.0)
	else:
		tip_a = maxf(0.0, tip_a - rd * 3.0)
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
	elif Game.tune_open:
		_tune_input()
	elif Game.forge_open:
		_forge_input()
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


func _tree_visible() -> Array:
	var out: Array = ["origin"]
	for id in Game.RESEARCH_ORDER:
		var st := Game.node_state(id)
		if st == "known" or st == "running" or st == "open":
			out.append(id)
	return out


func _lab_default() -> String:
	## Po otwarciu pracowni zaznacz to, co ma sens: trwające badanie,
	## potem pierwszy temat, na który stać, potem pierwszy dostępny.
	if Game.research_id != "":
		return Game.research_id
	var first_open := ""
	for id in Game.RESEARCH_ORDER:
		if Game.node_state(id) == "open":
			if Game.can_pay(Game.RESEARCH[id]["cost"]):
				return id
			if first_open == "":
				first_open = id
	return first_open if first_open != "" else "origin"


func _lab_input() -> void:
	var w: Node = Game.world
	if not lab_was_open:
		lab_was_open = true
		tsel = _lab_default()
	if w.choice_delay > 0.0:
		w.choice_delay -= get_process_delta_time()
		return
	var dir := Vector2.ZERO
	if Input.is_action_just_pressed("mv_d"):
		dir = Vector2.DOWN
	elif Input.is_action_just_pressed("mv_u"):
		dir = Vector2.UP
	elif Input.is_action_just_pressed("mv_l"):
		dir = Vector2.LEFT
	elif Input.is_action_just_pressed("mv_r"):
		dir = Vector2.RIGHT
	if dir != Vector2.ZERO:
		# najbliższy widoczny węzeł w wybranym kierunku
		var here: Vector2 = Game.TREE_POS[tsel]
		var best := ""
		var best_score := 1e9
		for id in _tree_visible():
			if id == tsel:
				continue
			var d: Vector2 = Game.TREE_POS[id] - here
			var along := d.normalized().dot(dir)
			if along < 0.35:
				continue
			var score := d.length() * (2.0 - along)
			if score < best_score:
				best_score = score
				best = id
		if best != "":
			tsel = best
			Sfx.play("ui_select")
	elif Input.is_action_just_pressed("pause"):
		w.lab_pick("close")
	elif Input.is_action_just_pressed("accept"):
		if tsel == "origin":
			tsel = _lab_default()
			Sfx.play("ui_select")
			return
		var st := Game.node_state(tsel)
		if st == "open" and Game.research_id == "" and Game.can_pay(Game.RESEARCH[tsel]["cost"]):
			Sfx.play("ui_confirm")
			w.lab_pick(tsel)
		elif st == "known" and tsel == "oil" and Game.herbs >= 2:
			Sfx.play("ui_confirm")
			w.lab_pick("craft_oil")
		else:
			# nie da się: brak surowców, inne badanie trwa albo nic tu do zrobienia
			deny_t = 0.6
			Sfx.play("hurt", -8.0)


func _forge_input() -> void:
	## Zbrojownia: układanie własnej sekwencji ataku z dostępnych ruchów.
	var w: Node = Game.world
	if w.choice_delay > 0.0:
		w.choice_delay -= get_process_delta_time()
		return
	var n: int = Game.MOVE_ORDER.size()
	if Input.is_action_just_pressed("mv_r"):
		fsel = posmod(fsel + 1, n)
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("mv_l"):
		fsel = posmod(fsel - 1, n)
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("repair"):
		if Game.combo.size() > 0:
			Game.combo.pop_back()
			Sfx.play("ui_select")
	elif Input.is_action_just_pressed("accept"):
		var id: String = Game.MOVE_ORDER[fsel]
		if Game.move_ok(id) and Game.combo.size() < Game.COMBO_MAX:
			Game.combo.append(id)
			Sfx.play("ui_confirm")
		else:
			deny_t = 0.6
			Sfx.play("hurt", -8.0)


func _combo_bonus(i: int) -> String:
	## Zapis obrazkowy tego, co dany ruch zyskuje dzięki wcześniejszym.
	var id: String = Game.combo[i]
	var prev: String = Game.combo[i - 1] if i > 0 else ""
	if (id == "toxin" or id == "fire") and Game.combo.slice(0, i).has("cut"):
		return "#x2"
	if (id == "hit" or id == "cut") and prev == "leap":
		return "++1"
	if id == "hit" and (prev == "spark" or prev == "net"):
		return "++1"
	return ""


func _draw_forge(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.94))
	var c := vs * 0.5
	Icons.icon(self, "forge", Vector2(c.x - 12, c.y - 160), 3.0)
	ric(c.x, c.y - 128, "@J  #arrow", 9)
	# ułożona sekwencja: cztery miejsca
	for i in Game.COMBO_MAX:
		var bx := c.x - 118.0 + i * 62.0
		var box := Rect2(bx, c.y - 104, 50, 50)
		var filled: bool = i < Game.combo.size()
		draw_rect(box, Color(0.05, 0.07, 0.11))
		draw_rect(box, Color(1.0, 0.7, 0.3, 0.9) if filled else Color(0.3, 0.34, 0.42, 0.8), false, 1.0)
		if filled:
			Icons.icon(self, Game.MOVES[Game.combo[i]]["icon"], box.position + Vector2(9, 9), 4.0)
			var bonus := _combo_bonus(i)
			if bonus != "":
				ric(bx + 25, c.y - 50, bonus, 9, 1.5)
		else:
			txt(Vector2(bx, c.y - 74), str(i + 1), 12, Color(0.3, 0.34, 0.42), HORIZONTAL_ALIGNMENT_CENTER, 50)
		if i < Game.COMBO_MAX - 1:
			Icons.icon(self, "arrow", Vector2(bx + 52, c.y - 83), 1.0, 0.9 if i < Game.combo.size() - 1 else 0.25)
	# dostępne ruchy
	var n: int = Game.MOVE_ORDER.size()
	for i in n:
		var id: String = Game.MOVE_ORDER[i]
		var mx := c.x - (n * 40.0) * 0.5 + i * 40.0
		var mbox := Rect2(mx, c.y - 6, 34, 34)
		var ok: bool = Game.move_ok(id)
		draw_rect(mbox, Color(0.05, 0.07, 0.11))
		if i == fsel:
			draw_rect(mbox.grow(2.0), Color.WHITE, false, 1.0)
			draw_rect(mbox, Color(0.49, 1.0, 0.82, 0.16))
		Icons.icon(self, Game.MOVES[id]["icon"], mbox.position + Vector2(5, 5), 3.0, 1.0 if ok else 0.22)
		if not ok:
			Icons.icon(self, "lock", mbox.position + Vector2(13, 13), 1.0)
		var use: String = Game.MOVES[id]["use"]
		if use != "" and ok:
			ric(mx + 17, c.y + 31, "#%s %d" % [use, Game.res_get(use)], 7)
	# opis wybranego ruchu
	var py := vs.y - 70.0
	draw_rect(Rect2(0, py, vs.x, 70), Color(0.02, 0.03, 0.07, 0.9))
	draw_rect(Rect2(0, py, vs.x, 1), Color(1.0, 0.7, 0.3, 0.6))
	if deny_t > 0.0 and int(deny_t * 12.0) % 2 == 0:
		draw_rect(Rect2(0, py, vs.x, 70), Color(1.0, 0.3, 0.25, 0.22))
	var sid: String = Game.MOVE_ORDER[fsel]
	if Game.move_ok(sid):
		para(Vector2(c.x - 276, py + 22), Game.MOVES[sid]["info"], 552, 8, Color(0.9, 0.93, 1.0))
	else:
		var need: String = Game.MOVES[sid]["need"]
		var nm := "#lock"
		match need.get_slice(":", 0):
			"s":
				nm += " #%s" % Game.SKILL_ICON[need.get_slice(":", 1)]
			"k":
				nm += " #flask #%s" % need.get_slice(":", 1)
			"r":
				nm += " #%s 0" % need.get_slice(":", 1)
		ric(c.x, py + 12, nm, 9, 1.5)
	ric(c.x, vs.y - 16, "@A @D      @ENT #check      @R #back      @ESC #x", 7, 1.0, 0.7)


func _tune_input() -> void:
	var w: Node = Game.world
	if w.choice_delay > 0.0:
		w.choice_delay -= get_process_delta_time()
		return
	if Input.is_action_just_pressed("mv_l") or Input.is_action_just_pressed("mv_r"):
		tune_sel = 1 - tune_sel
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("accept"):
		w.tune_pick(tune_sel)


func _glitch_start(length: float) -> void:
	glitch_len = length
	glitch_t = length
	(glitch.material as ShaderMaterial).set_shader_parameter("seed", randf() * 10.0)
	Sfx.play("glitch", -8.0 if Game.journal_open else -14.0)


func _glitch_tick(rd: float) -> void:
	## Zakłócenia obrazu: uszkodzona pamięć co jakiś czas "spagetyzuje" ekran.
	## W dzienniku często i mocno, w trakcie gry rzadko i słabiej. Zwykle
	## pojedynczy trzask, czasem rytm "dom, do-dom": jeden, pauza, dwa szybko.
	var in_journal: bool = Game.journal_open
	if Game.paused or Game.lab_open or Game.map_open or Game.choice_open or Game.tune_open or Game.forge_open:
		glitch.visible = false
		glitch_t = 0.0
		glitch_seq = []
		return
	if in_journal != glitch_in_journal:
		# zmiana trybu: przerwij trwające zakłócenie
		glitch_in_journal = in_journal
		glitch.visible = false
		glitch_t = 0.0
		glitch_seq = []
		if in_journal:
			glitch_cd = minf(glitch_cd, 2.5)
	if glitch_t > 0.0:
		glitch_t -= rd
		var k := clampf(glitch_t / glitch_len, 0.0, 1.0)
		var mat: ShaderMaterial = glitch.material
		mat.set_shader_parameter("amt", sin(k * PI) * (1.0 if in_journal else 0.6))
		if int(glitch_t * 30.0) % 3 == 0:
			mat.set_shader_parameter("seed", randf() * 10.0)
		glitch.visible = glitch_t > 0.0
		return
	glitch.visible = false
	if glitch_seq.size() > 0:
		# ciąg dalszy rytmu: odczekaj przerwę, potem kolejny trzask
		glitch_seq[0] = float(glitch_seq[0]) - rd
		if float(glitch_seq[0]) <= 0.0:
			glitch_seq.pop_front()
			_glitch_start(0.16)
		return
	var hurt := 1.0 - clampf(Game.integrity / 100.0, 0.0, 1.0)
	if in_journal:
		glitch_cd -= rd
		if glitch_cd > 0.0:
			return
		glitch_cd = randf_range(4.0, 9.0) * (1.0 - 0.6 * hurt)
	else:
		glitch_cd_play -= rd
		if glitch_cd_play > 0.0:
			return
		# w grze rzadko: co 30-70 s, częściej, gdy android jest uszkodzony
		glitch_cd_play = randf_range(30.0, 70.0) * (1.0 - 0.65 * hurt)
	if randf() < 0.35:
		glitch_seq = [0.5, 0.11]
		_glitch_start(0.18)
	elif in_journal:
		_glitch_start(randf_range(0.25, 0.55) + 0.4 * hurt)
	else:
		_glitch_start(randf_range(0.15, 0.3) + 0.25 * hurt)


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


func ri(p: Vector2, s: String, fs: int = 8, px: float = 1.0, a: float = 1.0) -> void:
	Icons.rich(self, font, p, s, fs, px, a)


func ric(cx: float, y: float, s: String, fs: int = 8, px: float = 1.0, a: float = 1.0) -> void:
	Icons.rich_c(self, font, cx, y, s, fs, px, a)


func rir(rx: float, y: float, s: String, fs: int = 8, px: float = 1.0, a: float = 1.0) -> void:
	Icons.rich_r(self, font, rx, y, s, fs, px, a)


func bar(p: Vector2, w: float, v: float, col: Color, icon_id: String) -> void:
	Icons.icon(self, icon_id, p + Vector2(0, -1))
	var bx := p.x + 12.0
	draw_rect(Rect2(bx - 1, p.y - 1, w + 2, 8), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bx, p.y, w, 6), Color(0.12, 0.13, 0.18))
	var c := col
	if v < 25.0 and int(t * 4.0) % 2 == 0:
		c = Color("#ff5a4a")
	draw_rect(Rect2(bx, p.y, w * clampf(v / 100.0, 0.0, 1.0), 6), c)


func who_markup(who: String) -> String:
	if who == "NOA":
		return "#noa"
	if who == "O-LIVE":
		return "#face"
	# sąsiednie gałązki: antena i numer
	return "#signal %s" % who.get_slice("-", 1)


func _draw() -> void:
	var vs := size
	var w: Node = Game.world
	if w == null or not is_instance_valid(w):
		return
	_draw_scan(vs, w)
	# paski
	var ecap: float = Game.energy_cap()
	bar(Vector2(8, 9), 86.0 * ecap / 100.0, Game.energy / ecap * 100.0, Color("#ffd35a"), "energy")
	bar(Vector2(8, 21), 86, Game.integrity, Color("#49e0d0"), "shield")
	ri(Vector2(8, 33), "#scrap %d  #crystal %d  #part %d/3" % [Game.scrap, Game.crystals, Game.parts.size()])
	# puste sloty: widać, że coś jeszcze śpi
	var known := Game.skills.size()
	for i in Game.SKILL_ORDER.size() - 1:
		var filled := i < known
		draw_rect(Rect2(8 + i * 8, 46, 6, 6), Color("#49e0d0") if filled else Color(0.2, 0.24, 0.3, 0.8))
		if not filled:
			draw_rect(Rect2(10 + i * 8, 48, 2, 2), Color(0.05, 0.06, 0.1))
	var sy := 57.0
	if Game.water + Game.herbs + Game.stone + Game.silk + Game.shroom > 0 or Game.built.size() > 0:
		var res := "#water %d  #herb %d  #stone %d" % [Game.water, Game.herbs, Game.stone]
		if Game.silk > 0:
			res += "  #silk %d" % Game.silk
		if Game.shroom > 0:
			res += "  #shroom %d" % Game.shroom
		if Game.knows("oil"):
			res += "  #oil %d" % Game.oil
		ri(Vector2(8, sy), res)
		sy += 12.0
	if Game.meat + Game.hide + Game.jerky + Game.leather + Game.toxin > 0:
		var hunt := ""
		for pair in [["meat", Game.meat], ["hide", Game.hide], ["jerky", Game.jerky], ["leather", Game.leather], ["toxin", Game.toxin]]:
			if int(pair[1]) > 0:
				hunt += "#%s %d  " % [pair[0], int(pair[1])]
		ri(Vector2(8, sy), hunt)
		sy += 12.0
	if Game.oil_t > 0.0:
		ri(Vector2(8, sy), "#oil #clock %d" % int(Game.oil_t))
		sy += 12.0
	if Game.research_id != "":
		if Game.research_done:
			# gotowe: wyniki czekają w pracowni
			ri(Vector2(8, sy), "#flask #%s #check  #arrow #flask" % Game.research_id, 8, 1.0, 0.55 + 0.45 * absf(sin(t * 3.0)))
		else:
			ri(Vector2(8, sy), "#flask #%s #clock %d" % [Game.research_id, int(ceil(Game.research_t))])
		sy += 12.0
	if Game.broken.size() > 0:
		var bs := "#wrench"
		for bid in Game.broken:
			bs += " #%s" % bid
		ri(Vector2(8, sy), bs, 8, 1.0, 0.6 + 0.4 * absf(sin(t * 3.0)))
		sy += 12.0
	if Game.knows("panels"):
		ri(Vector2(8, sy), "#bank %d%%" % int(Game.bank))
	_draw_minimap(vs, w)
	# pora dnia i numer dnia
	rir(vs.x - 8, 7, "%s%d #%s" % ["#rain  " if Game.raining else "", Game.day, "moon" if Game.is_night() else "sun"], 9)
	# cel
	var goal := "#part %d/3" % Game.parts.size()
	if Game.message == "silence":
		goal = "#signal #off"
	elif Game.signal_pct() >= 100:
		goal = "#arrow #capsule #ark"
	elif Game.message != "":
		goal = "#hill #arrow #mast %d/3" % Game.relays.size()
	elif Game.parts.size() >= 3:
		goal = "#part #arrow #capsule"
	rir(vs.x - 8, 21, goal)
	if Game.message != "" or Game.built.size() > 0:
		rir(vs.x - 8, 34, "#signal %d%%  #house %d%%" % [Game.signal_pct(), Game.readiness()])
	# podpowiedzi klawiszy dla odkrytych umiejętności
	var hints: Array = []
	if Game.play_time < 45.0:
		hints.append("@WASD #walk")
	if Game.has("dash"):
		hints.append("@SPC #dash")
	if Game.has("strike"):
		var ch := "@J"
		for mv in Game.combo:
			ch += " #%s" % Game.MOVES[mv]["icon"]
		hints.append(ch)
	if Game.has("scan"):
		hints.append("@Q #scan")
	if Game.has("repair"):
		hints.append("@R #scrap #arrow #shield")
	if Game.crystals > 0:
		hints.append("@F #crystal #arrow #energy")
	if Game.oil > 0:
		hints.append("@G #oil")
	if Game.knows("net") and Game.silk > 0:
		hints.append("@H #net")
	elif Game.knows("sling") and Game.stone > 0:
		hints.append("@H #sling")
	if Game.has("map"):
		hints.append("@M #map")
	hints.append("@TAB #journal  @ESC #pause")
	for i in hints.size():
		var hs: String = hints[hints.size() - 1 - i]
		rir(vs.x - 8, vs.y - 18 - i * 13, hs, 8, 1.0, 0.85)
	# podpowiedź akcji
	if Game.prompt != "" and not Game.journal_open and not Game.choice_open and not Game.lab_open:
		var pw := Icons.rich_w(font, Game.prompt, 9, 1.0)
		draw_rect(Rect2(vs.x * 0.5 - pw * 0.5 - 5, vs.y * 0.5 + 25, pw + 10, 16), Color(0.02, 0.03, 0.07, 0.6))
		ric(vs.x * 0.5, vs.y * 0.5 + 29, Game.prompt, 9)
	if w.player.charging and int(t * 3.0) % 2 == 0:
		Icons.icon(self, "spark", Vector2(vs.x * 0.5 - 4, vs.y * 0.5 - 52))
	_draw_tip(vs)
	if lore_t > 0.0 and banner_t <= 0.0 and frag_t <= 0.0:
		ric(vs.x * 0.5, 60, "#scan #%s #check" % lore_icon, 8, 1.0, minf(1.0, lore_t))
	_draw_message(vs)
	_draw_banner(vs)
	if frag_t > 0.0 and banner_t <= 0.0:
		ric(vs.x * 0.5, 60, "#frag @TAB", 8, 1.0, minf(1.0, frag_t))
	if Game.raining:
		# ukośne strugi deszczu
		for i in 46:
			var rx := fposmod(i * 71.3 - t * 90.0, vs.x + 60.0) - 30.0
			var ry := fposmod(i * 37.9 + t * (520.0 + (i % 5) * 60.0), vs.y + 40.0) - 20.0
			draw_line(Vector2(rx, ry), Vector2(rx - 4, ry + 13), Color(0.7, 0.85, 1.0, 0.3), 1.0)
	if w.fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0, 0, 0, w.fade))
	if Game.journal_open:
		_draw_journal(vs)
	if Game.choice_open:
		_draw_choice(vs)
	if Game.lab_open:
		_draw_lab(vs)
	if Game.tune_open:
		_draw_tune(vs)
	if Game.forge_open:
		_draw_forge(vs)
	if Game.map_open:
		_draw_map(vs, w)
	if Game.paused and not Game.journal_open:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.8))
		Icons.icon(self, "pause", Vector2(vs.x * 0.5 - 22, vs.y * 0.5 - 40), 6.0)
		ric(vs.x * 0.5, vs.y * 0.5 + 22, "@ESC #play    @TAB #journal    @Q #exit", 9)


func _draw_tip(vs: Vector2) -> void:
	## Panel wiedzy o tym, przy czym stoi android. Wpisy odsłaniają się
	## stopniowo: znane czytelnie, następny jako szum z licznikiem postępu.
	if tip_a <= 0.01 or tip_shown == "" or not Game.LORE.has(tip_shown):
		return
	if Game.journal_open or Game.choice_open or Game.lab_open or Game.map_open or Game.tune_open or Game.forge_open:
		return
	var lore: Dictionary = Game.LORE[tip_shown]
	var facts: Array = lore["facts"]
	var bw := 168.0
	var lines: Array = []
	var locked_req := ""
	var hidden := 0
	for f in facts:
		var req: String = f[0]
		if Game.lore_ok(req):
			var text: String = f[1]
			if text == "{maint}":
				text = Game.maint_line(tip_shown)
			lines.append(text)
		else:
			hidden += 1
			if locked_req == "":
				locked_req = req
	var hgt := 18.0
	var heights: Array = []
	for ln in lines:
		var lh: float = font.get_multiline_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, bw - 20.0, 8).y
		heights.append(lh)
		hgt += lh + 3.0
	if hidden > 0:
		hgt += 24.0
	var x := vs.x - bw - 8.0
	var y := 52.0
	var a := tip_a
	draw_rect(Rect2(x, y, bw, hgt), Color(0.03, 0.05, 0.09, 0.8 * a))
	draw_rect(Rect2(x, y, bw, 1), Color(0.29, 0.88, 0.82, 0.7 * a))
	Icons.icon(self, lore["icon"], Vector2(x + 5, y + 4), 1.0, a)
	ri(Vector2(x + 17, y + 4), "#scan %d/%d" % [lines.size(), facts.size()], 7, 1.0, a * 0.8)
	var cy := y + 17.0
	for i in lines.size():
		draw_rect(Rect2(x + 6, cy + 3, 2, 2), Color(0.29, 0.88, 0.82, a))
		draw_multiline_string(font, Vector2(x + 13, cy + 8), lines[i], HORIZONTAL_ALIGNMENT_LEFT, bw - 20.0, 8, -1, Color(0.92, 0.95, 1.0, a))
		cy += float(heights[i]) + 3.0
	if hidden > 0:
		var noise := ""
		for c in 22:
			noise += "#%&?$"[(c * 3 + int(t * 5.0)) % 5]
		draw_string(font, Vector2(x + 13, cy + 8), noise, HORIZONTAL_ALIGNMENT_LEFT, bw - 20.0, 8, Color(0.3, 0.34, 0.42, a))
		ri(Vector2(x + 13, cy + 12), Game.lore_progress(locked_req), 7, 1.0, a * 0.9)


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
	ri(Vector2(bx + 8, by + 5), who_markup(who), 8, 1.0, a)
	para(Vector2(bx + 8, by + 26), shown, bw - 16, 9, Color(0.92, 0.95, 1.0, a))


func _draw_banner(vs: Vector2) -> void:
	if banner_t <= 0.0:
		return
	var a := minf(1.0, banner_t) * minf(1.0, (4.0 - banner_t) * 5.0)
	var y := vs.y * 0.2
	draw_rect(Rect2(0, y - 20, vs.x, 66), Color(0.02, 0.03, 0.07, 0.78 * a))
	draw_rect(Rect2(0, y - 20, vs.x, 1), Color(0.29, 0.88, 0.82, a))
	draw_rect(Rect2(0, y + 45, vs.x, 1), Color(0.29, 0.88, 0.82, a))
	# ikona "odszyfrowuje się": najpierw szum, potem obraz
	var k := clampf((4.0 - banner_t) / 0.7, 0.0, 1.0)
	var ip := Vector2(vs.x * 0.5 - 16, y - 14)
	if k < 1.0:
		for i in 12:
			var nx := float((i * 7 + int(t * 30.0) * 3) % 8)
			var ny := float((i * 5 + int(t * 30.0)) % 8)
			draw_rect(Rect2(ip.x + nx * 4.0, ip.y + ny * 4.0, 4, 4), Color(0.29, 0.88, 0.82, a * (1.0 - k)))
	Icons.icon(self, banner_title, ip, 4.0, a * k)
	ric(vs.x * 0.5, y + 26, banner_sub, 9, 1.0, a)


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


func _pointer(vs: Vector2, center: Vector2, sp: Vector2, dist: float, col: Color, icon_id: String) -> void:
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
	var lp := p - dir * 18.0
	ric(lp.x, lp.y - 4, "#%s %d" % [icon_id, int(dist / 8.0)], 7, 1.0, col.a)


func _draw_journal(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.93))
	var o := Vector2((vs.x - 640.0) * 0.5, (vs.y - 360.0) * 0.5)
	Icons.icon(self, "journal", o + Vector2(24, 12), 3.0)
	ri(o + Vector2(54, 20), "#face")
	rir(o.x + 616, o.y + 20, "#sun %d   #skull %d" % [Game.day, Game.kills])
	# umiejętności
	for i in Game.SKILL_ORDER.size():
		var id: String = Game.SKILL_ORDER[i]
		var y := 56.0 + i * 20.5
		if id == "purge" and not Game.has(id):
			continue
		if Game.has(id):
			Icons.icon(self, Game.SKILL_ICON[id], o + Vector2(24, y), 2.0)
			ri(o + Vector2(46, y + 4), Game.SKILL_KEYS[id])
		else:
			Icons.icon(self, "question", o + Vector2(24, y), 2.0, 0.6)
			var noise := ""
			for c in 9:
				noise += "#%&?$"[(c * 3 + i + int(t * 6.0)) % 5]
			txt(o + Vector2(46, y + 11), noise, 9, Color(0.3, 0.34, 0.42))
	# fragmenty
	ri(o + Vector2(226, 44), "#frag %d/%d" % [Game.fragments.size(), Game.FRAGMENT_ORDER.size()])
	# lista jest dłuższa niż ekran: okno przesuwa się za zaznaczeniem
	var rows := 26
	var total_f: int = Game.FRAGMENT_ORDER.size()
	var first := clampi(jsel - rows / 2, 0, maxi(0, total_f - rows))
	if first > 0:
		txt(o + Vector2(360, 62), "^", 8, Color(0.6, 0.66, 0.74))
	if first + rows < total_f:
		txt(o + Vector2(360, 68.0 + rows * 10.4), "v", 7, Color(0.6, 0.66, 0.74))
	for i in range(first, mini(total_f, first + rows)):
		var fid: String = Game.FRAGMENT_ORDER[i]
		var fy := 68.0 + (i - first) * 10.4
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
	ric(o.x + 320, o.y + 344, "@UD #frag      @TAB #x", 8)


func _draw_choice(vs: Vector2) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.88))
	var o := Vector2((vs.x - 640.0) * 0.5, (vs.y - 360.0) * 0.5)
	Icons.icon(self, "signal", o + Vector2(308, 30), 3.0)
	var sub := "#capsule #signal #arrow #ark #question"
	if Game.signal_pct() >= 100:
		sub = "#signal 100%  #ark #check"
	elif Game.message != "" and Game.message != "silence":
		sub = "#signal %d%%  #ark #question" % Game.signal_pct()
	ric(o.x + 320, o.y + 66, sub, 9)
	var opts: Array = Game.ending_options()
	for i in opts.size():
		var op: Dictionary = opts[i]
		var y := 100.0 + i * 34.0
		var ok: bool = op["ok"]
		if i == csel:
			draw_rect(Rect2(o.x + 200, o.y + y - 5, 240, 26), Color(0.29, 0.88, 0.82, 0.18))
			draw_rect(Rect2(o.x + 200, o.y + y - 5, 2, 26), Color("#49e0d0"))
		if op.get("cur", false):
			draw_rect(Rect2(o.x + 208, o.y + y + 5, 5, 5), Color("#ffd35a"))
		ric(o.x + 320, o.y + y, op["label"], 10, 2.0, 1.0 if ok else 0.4)
	ric(o.x + 320, o.y + 338, "@UD      @ENT #check      @ESC #back", 8)


func _draw_lab(vs: Vector2) -> void:
	## Drzewo rozwoju: panel, po którym chodzi się w każdą stronę. Widać tylko
	## to, co zbadane, i najbliższe osiągalne kroki; dalsze to ledwie ślad.
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.94))
	var cell := Vector2(86, 60)
	tcam = tcam.lerp(Game.TREE_POS[tsel], 0.14)
	var c := Vector2(vs.x * 0.5, vs.y * 0.5 - 18.0)
	# siatka tła przesuwa się razem z drzewem
	var gofs := Vector2(fposmod(-tcam.x * cell.x, 43.0), fposmod(-tcam.y * cell.y, 30.0))
	for gx in int(vs.x / 43.0) + 2:
		for gy in int(vs.y / 30.0) + 2:
			draw_rect(Rect2(gx * 43.0 + gofs.x - 43.0, gy * 30.0 + gofs.y - 30.0, 1, 1), Color(0.3, 0.5, 0.55, 0.25))
	# gałęzie
	for id in Game.RESEARCH_ORDER:
		var st := Game.node_state(id)
		if st == "hidden":
			continue
		var r: Dictionary = Game.RESEARCH[id]
		var parent: String = r["req"] if r["req"] != "" else "origin"
		var a: Vector2 = c + (Game.TREE_POS[parent] - tcam) * cell
		var b: Vector2 = c + (Game.TREE_POS[id] - tcam) * cell
		var pc: Color = Game.PATH_COL[r["path"]]
		if st == "hint":
			# ślad: gałąź urywa się w połowie
			for k in 4:
				var p0 := a.lerp(b, 0.25 + k * 0.1)
				draw_rect(Rect2(p0.x - 1, p0.y - 1, 2, 2), Color(pc.r, pc.g, pc.b, 0.5 - k * 0.11))
		else:
			pc.a = 0.9 if st == "known" else 0.4
			draw_line(a, b, pc, 2.0 if st == "known" else 1.0)
	# węzły
	for id in _tree_visible():
		var st2 := Game.node_state(id)
		var p: Vector2 = c + (Game.TREE_POS[id] - tcam) * cell
		var col := Color("#7dffd0")
		if id != "origin":
			col = Game.PATH_COL[Game.RESEARCH[id]["path"]]
		var box := Rect2(p.x - 15, p.y - 15, 30, 30)
		draw_rect(box, Color(0.05, 0.07, 0.11))
		if st2 == "known":
			draw_rect(box, Color(col.r, col.g, col.b, 0.22))
			draw_rect(box, col, false, 1.5)
		elif st2 == "running":
			draw_rect(box, col, false, 1.0)
			var total: float = Game.RESEARCH[id]["time"]
			var k2 := 1.0 - Game.research_t / total
			draw_rect(Rect2(box.position.x, box.end.y + 2, 30.0 * k2, 3), col)
		else:
			var pulse := 0.35 + 0.3 * absf(sin(t * 2.5))
			draw_rect(box, Color(col.r, col.g, col.b, pulse), false, 1.0)
		Icons.icon(self, "flask" if id == "origin" else id, p - Vector2(8, 8), 2.0, 1.0 if st2 != "open" else 0.75)
		if st2 == "known" and id != "origin":
			Icons.icon(self, "check", Vector2(box.end.x - 6, box.position.y - 3))
		elif st2 == "running":
			Icons.icon(self, "hourglass", Vector2(box.end.x - 6, box.position.y - 3))
		elif st2 == "open":
			var afford: bool = Game.can_pay(Game.RESEARCH[id]["cost"])
			draw_rect(Rect2(box.end.x - 3, box.position.y - 2, 5, 5), Color("#6fd06a") if afford else Color("#ff6a5a"))
		if id == tsel:
			draw_rect(box.grow(3.0), Color.WHITE, false, 1.0)
	# górny pasek: zasoby
	draw_rect(Rect2(0, 0, vs.x, 22), Color(0.02, 0.03, 0.07, 0.85))
	ri(Vector2(10, 7), "#flask")
	rir(vs.x - 10, 7, "#scrap %d  #crystal %d  #water %d  #herb %d  #stone %d  #silk %d" % [Game.scrap, Game.crystals, Game.water, Game.herbs, Game.stone, Game.silk])
	# dolny panel: wybrany węzeł
	var py := vs.y - 74.0
	draw_rect(Rect2(0, py, vs.x, 74), Color(0.02, 0.03, 0.07, 0.9))
	draw_rect(Rect2(0, py, vs.x, 1), Color(0.49, 1.0, 0.82, 0.5))
	if deny_t > 0.0 and int(deny_t * 12.0) % 2 == 0:
		draw_rect(Rect2(0, py, vs.x, 74), Color(1.0, 0.3, 0.25, 0.22))
		draw_rect(Rect2(0, py, vs.x, 2), Color("#ff6a5a"))
	if tsel == "origin":
		ric(vs.x * 0.5, py + 12, "#face #arrow #flask #clock     @WASD", 9)
	else:
		var sr: Dictionary = Game.RESEARCH[tsel]
		var ss := Game.node_state(tsel)
		var line := "#%s   " % tsel
		if ss == "known":
			line += "#check   %s" % Game.tune_markup(tsel)
			if tsel == "oil":
				line += "   @ENT %s #arrow #oil %d" % [Game.cost_icons({"herbs": 2}), Game.oil]
		elif ss == "running":
			line += "#hourglass %d   %s" % [int(ceil(Game.research_t)), Game.tune_markup(tsel)]
		else:
			line += "%s   #clock %d" % [Game.cost_icons(sr["cost"]), int(sr["time"])]
			if Game.research_id != "":
				line += "   #%s #hourglass #lock" % Game.research_id
			elif Game.can_pay(sr["cost"]):
				line += "   @ENT #check"
			else:
				line += "   @ENT #x"
		ric(vs.x * 0.5, py + 8, line, 9, 1.5)
		para(Vector2(vs.x * 0.5 - 276, py + 36), sr["info"], 552, 8, Color(0.9, 0.93, 1.0))
	rir(vs.x - 10, vs.y - 14, "@WASD #walk   @ESC #x", 7, 1.0, 0.6)


func _draw_tune(vs: Vector2) -> void:
	## Wybór w trakcie badania: dwie strony, każda przesuwa wynik o kilka procent.
	if Game.research_id == "":
		return
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.6))
	var c := vs * 0.5
	draw_rect(Rect2(c.x - 150, c.y - 62, 300, 124), Color(0.03, 0.05, 0.09, 0.96))
	draw_rect(Rect2(c.x - 150, c.y - 62, 300, 124), Color(0.49, 1.0, 0.82, 0.6), false, 1.0)
	Icons.icon(self, Game.research_id, Vector2(c.x - 12, c.y - 54), 3.0)
	ric(c.x, c.y - 24, "#flask #question   %d/2" % (Game.research_dec + 1), 8)
	var ax: Array = Game.TUNE_AXES[Game.research_id]
	var step := int(round(Game.TUNE_STEP * 100.0))
	for i in 2:
		var bx := c.x - 135.0 + i * 140.0
		var on := i == tune_sel
		draw_rect(Rect2(bx, c.y - 6, 130, 44), Color(0.49, 1.0, 0.82, 0.2 if on else 0.05))
		draw_rect(Rect2(bx, c.y - 6, 130, 44), Color(1, 1, 1, 0.9 if on else 0.25), false, 1.0)
		ric(bx + 65, c.y + 4, "%s ++%d%%" % [ax[i], step], 10, 2.0, 1.0 if on else 0.6)
	ric(c.x, c.y + 46, "@A @D      @ENT #check", 8)


func _map_marks(w: Node) -> Array:
	## Punkty nawigacyjne: [pozycja w świecie, kolor, ikona]
	var out: Array = [[w.crash, Color("#ffffff"), "capsule"]]
	for it in w.items:
		var kind: String = it["kind"]
		var pos: Vector2 = it["pos"]
		var seen: bool = w.explored[int(pos.y / w.TS) * w.W + int(pos.x / w.TS)] == 1
		if kind == "relay":
			if Game.relays.has(it["data"]):
				out.append([pos, Color("#6fe0ff"), "mast"])
			elif Game.message != "" and Game.message != "silence":
				out.append([pos, Color("#ffb04a"), "hill"])
		elif not seen or it["taken"]:
			continue
		elif kind == "monolith":
			out.append([pos, Color("#b08aff"), "monolith"])
		elif kind == "vent":
			out.append([pos, Color("#ff7a4a"), "vent"])
		elif kind == "part":
			out.append([pos, Color("#ffd35a"), "part"])
		elif kind == "wreck":
			out.append([pos, Color("#8a94a0"), "capsule"])
		elif kind == "camp":
			out.append([pos, Color("#b8c2cc"), "camp"])
	return out


func _draw_map(vs: Vector2, w: Node) -> void:
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.94))
	if map_tex == null:
		return
	var sc := minf((vs.x - 60.0) / w.W, (vs.y - 24.0) / w.H)
	var msize := Vector2(w.W, w.H) * sc
	var o := Vector2((vs.x - msize.x) * 0.5, (vs.y - msize.y) * 0.5)
	draw_rect(Rect2(o - Vector2(2, 2), msize + Vector2(4, 4)), Color(0.29, 0.88, 0.82, 0.5), false, 1.0)
	draw_texture_rect(map_tex, Rect2(o, msize), false)
	var k: float = sc / w.TS
	for m in _map_marks(w):
		var mp: Vector2 = o + (m[0] as Vector2) * k
		draw_rect(Rect2(mp.x - 6, mp.y - 6, 12, 12), Color(0, 0, 0, 0.55))
		Icons.icon(self, m[2], mp - Vector2(4, 4))
	if Game.bonded and w.companion.visible:
		var cp: Vector2 = o + w.companion.position * k
		draw_rect(Rect2(cp.x - 1, cp.y - 1, 3, 3), Color("#f0a04a"))
	var pp: Vector2 = o + w.player.position * k
	var pulse := 3.0 + 2.0 * absf(sin(t * 4.0))
	draw_arc(pp, pulse + 2.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.0)
	draw_rect(Rect2(pp.x - 1, pp.y - 1, 3, 3), Color("#49e0d0"))
	Icons.icon(self, "map", Vector2(o.x - 26, o.y), 2.0)
	ri(Vector2(o.x - 26, o.y + msize.y - 12), "@M")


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
