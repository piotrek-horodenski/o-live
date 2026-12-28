extends Control
## Interfejs w trakcie gry: paski, komunikaty Łóżka, baner odblokowanej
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
var tree_free := false          # drzewo przeciągnięte ręcznie: nie wraca samo do zaznaczonego węzła
var press_pos := Vector2.INF
var press_moved := 0.0
var tune_sel := 0
var trsel := 0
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
	Game.why_t = maxf(0.0, Game.why_t - rd)
	if Input.is_action_just_pressed("tips") and not Game.journal_open and not Game.lab_open and not Game.forge_open:
		Game.tips_on = not Game.tips_on
		Sfx.play("ui_select")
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
			# czas na przeczytanie także dla młodszych graczy
			msg_dur = 3.6 + txt.length() * 0.09
			if Game.msg_queue.size() > 2:
				msg_dur *= 0.9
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
	elif Game.travel_open:
		_travel_input()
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
	if Game.tap != Vector2.INF and _compass_tap(Game.tap):
		Game.tap = Vector2.INF
	_pause_tap()
	Game.tap = Vector2.INF  # nieodebrane stuknięcie nie przechodzi na następną klatkę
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
		tree_free = false
		tsel = _lab_default()
	if w.choice_delay > 0.0:
		w.choice_delay -= get_process_delta_time()
		return
	# stuknięcie w węzeł: zaznacza go; drugie stuknięcie w ten sam (albo w opis) zatwierdza
	var tapped_ok := false
	var tp := _take_tap()
	if tp != Vector2.INF:
		for zi in 2:
			if _zoom_btn(size, zi).grow(3.0).has_point(tp):
				Game.zoom_tree(1.25 if zi == 0 else 0.8)
				Sfx.play("ui_select")
				return
		var lc := _lab_center(size)
		var hit := ""
		var hd := maxf(16.0, 27.0 * Game.tree_zoom)
		for vid in _tree_visible():
			var np: Vector2 = lc + (Game.TREE_POS[vid] - tcam) * _tcell()
			if np.distance_to(tp) < hd:
				hd = np.distance_to(tp)
				hit = vid
		var panel_y: float = 0.0 if Game.touch_ui else size.y - 100.0
		if hit != "" and hit != tsel:
			tsel = hit
			Sfx.play("ui_select")
			return  # drzewo zostaje tam, gdzie je przesunięto: zaznaczony węzeł jest przecież w kadrze
		elif hit == tsel and hit != "":
			tapped_ok = true
		elif tp.y >= panel_y and tp.y <= panel_y + 100.0:
			tapped_ok = true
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
			tree_free = false   # strzałki: drzewo znów podąża za zaznaczeniem
			Sfx.play("ui_select")
	elif Input.is_action_just_pressed("pause"):
		w.lab_pick("close")
	elif Input.is_action_just_pressed("accept") or tapped_ok:
		if tsel == "origin":
			tsel = _lab_default()
			Sfx.play("ui_select")
			return
		var st := Game.node_state(tsel)
		if st == "open" and (Game.research_id == "" or not Game.research_done) and (Game.research_paused.has(tsel) or Game.can_pay(Game.RESEARCH[tsel]["cost"])):
			Sfx.play("ui_confirm")
			w.lab_pick(tsel)
		elif st == "known" and tsel == "oil":
			w.lab_pick("craft_oil")   # tylko przypomina, że oliwę robi się w młynie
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
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.95))
	var c := vs * 0.5
	Icons.icon(self, "forge", Vector2(c.x - 150, c.y - 172), 3.0)
	txt(Vector2(c.x - 118, c.y - 156), "ZBROJOWNIA", 15, Color("#ffb04a"))
	txt(Vector2(c.x - 150, c.y - 136), "Ułóż własny sposób ataku: do czterech ruchów. Wykonają się po kolei, gdy naciśniesz X.", 9, Color(0.85, 0.9, 0.95))
	txt(Vector2(c.x - 150, c.y - 123), "Kolejność ma znaczenie: niektóre ruchy wzmacniają następne.", 9, Color(0.6, 0.66, 0.74))
	# ułożona sekwencja: cztery miejsca
	for i in Game.COMBO_MAX:
		var bx := c.x - 122.0 + i * 64.0
		var box := Rect2(bx, c.y - 112, 50, 50)
		var filled: bool = i < Game.combo.size()
		draw_rect(box, Color(0.05, 0.07, 0.11))
		draw_rect(box, Color(1.0, 0.7, 0.3, 0.9) if filled else Color(0.3, 0.34, 0.42, 0.8), false, 1.0)
		if filled:
			var mid: String = Game.combo[i]
			Icons.icon(self, Game.MOVES[mid]["icon"], box.position + Vector2(9, 9), 4.0)
			txt(Vector2(bx - 6, c.y - 51), "%d. %s" % [i + 1, Game.MOVES[mid]["name"]], 8, Color.WHITE, HORIZONTAL_ALIGNMENT_CENTER, 62)
			var bonus := _combo_bonus(i)
			if bonus != "":
				var bw := "podwójnie" if bonus == "#x2" else "+1 do obrażeń"
				txt(Vector2(bx - 6, c.y - 40), bw, 7, Color("#6fd06a"), HORIZONTAL_ALIGNMENT_CENTER, 62)
		else:
			txt(Vector2(bx, c.y - 82), str(i + 1), 12, Color(0.3, 0.34, 0.42), HORIZONTAL_ALIGNMENT_CENTER, 50)
		if i < Game.COMBO_MAX - 1:
			Icons.icon(self, "arrow", Vector2(bx + 51, c.y - 93), 1.5, 0.9 if i < Game.combo.size() - 1 else 0.25)
	# dostępne ruchy
	txt(Vector2(c.x - 180, c.y - 18), "Dostępne ruchy:", 8, Color(0.6, 0.66, 0.74))
	var n: int = Game.MOVE_ORDER.size()
	for i in n:
		var id: String = Game.MOVE_ORDER[i]
		var mx := c.x - (n * 46.0) * 0.5 + i * 46.0
		var mbox := Rect2(mx, c.y - 10, 38, 38)
		var ok: bool = Game.move_ok(id)
		draw_rect(mbox, Color(0.05, 0.07, 0.11))
		if i == fsel:
			draw_rect(mbox.grow(2.0), Color.WHITE, false, 1.0)
			draw_rect(mbox, Color(0.49, 1.0, 0.82, 0.16))
		Icons.icon(self, Game.MOVES[id]["icon"], mbox.position + Vector2(7, 7), 3.0, 1.0 if ok else 0.22)
		if not ok:
			Icons.icon(self, "lock", mbox.position + Vector2(11, 11), 2.0)
		txt(Vector2(mx - 4, c.y + 39), Game.MOVES[id]["name"], 7, Color.WHITE if ok else Color(0.4, 0.44, 0.52), HORIZONTAL_ALIGNMENT_CENTER, 46)
		var use: String = Game.MOVES[id]["use"]
		if use != "" and ok:
			txt(Vector2(mx - 4, c.y + 49), "%s: %d" % [Game.RES_NAMES[use], Game.res_get(use)], 6, Color("#ffd35a"), HORIZONTAL_ALIGNMENT_CENTER, 46)
	# opis wybranego ruchu
	var ph := 84.0
	var py := vs.y - ph
	draw_rect(Rect2(0, py, vs.x, ph), Color(0.02, 0.03, 0.07, 0.94))
	draw_rect(Rect2(0, py, vs.x, 1), Color(1.0, 0.7, 0.3, 0.6))
	if deny_t > 0.0 and int(deny_t * 12.0) % 2 == 0:
		draw_rect(Rect2(0, py, vs.x, ph), Color(1.0, 0.3, 0.25, 0.22))
	var sid: String = Game.MOVE_ORDER[fsel]
	var mv: Dictionary = Game.MOVES[sid]
	txt(Vector2(20, py + 20), (mv["name"] as String).to_upper(), 14, Color("#ffb04a"))
	if Game.move_ok(sid):
		para(Vector2(20, py + 40), mv["info"], vs.x - 40.0, 11, Color(0.9, 0.93, 1.0))
		if Game.combo.size() >= Game.COMBO_MAX:
			txt(Vector2(20, py + 70), "Sekwencja pełna. R cofa ostatni ruch.", 9, Color("#ff9a3a"))
	else:
		var need: String = mv["need"]
		var why := "Jeszcze niedostępne."
		match need.get_slice(":", 0):
			"s":
				why = "Niedostępne. Wymaga umiejętności: %s." % Game.SKILLS[need.get_slice(":", 1)]["name"]
			"k":
				why = "Niedostępne. Wymaga odkrycia w pracowni: %s." % Game.RESEARCH[need.get_slice(":", 1)]["name"]
			"r":
				why = "Niedostępne. Potrzebna trucizna: zerwij blade ziele (sennik) albo zdobądź jad cierniaka lub bagnika."
		para(Vector2(20, py + 40), why, vs.x - 40.0, 11, Color("#ff9a3a"))
	txt(Vector2(0, vs.y - 5), "A / D: wybór ruchu      ENTER: dodaj do sekwencji      R: cofnij ostatni      ESC: zamknij", 7, Color(0.55, 0.62, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, vs.x - 10)


func _input(event: InputEvent) -> void:
	## Wskaźnik w menu: krótkie stuknięcie albo kliknięcie wybiera, a przeciągnięcie
	## w pracowni przesuwa drzewo rozwoju w dowolną stronę.
	var menu: bool = Game.paused or Game.choice_open or Game.lab_open or Game.travel_open or Game.tune_open
	if Game.lab_open and event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_WHEEL_UP or event.button_index == MOUSE_BUTTON_WHEEL_DOWN):
		Game.zoom_tree(1.1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.1)
		get_viewport().set_input_as_handled()
		return
	if Game.lab_open and event is InputEventKey and event.pressed:
		var kc: int = (event as InputEventKey).keycode
		if kc == KEY_PLUS or kc == KEY_EQUAL or kc == KEY_KP_ADD:
			Game.zoom_tree(1.25)
		elif kc == KEY_MINUS or kc == KEY_KP_SUBTRACT:
			Game.zoom_tree(0.8)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not menu and _compass_tap(event.position):
			get_viewport().set_input_as_handled()
			return
		if event.pressed:
			press_pos = event.position if menu else Vector2.INF
			press_moved = 0.0
		elif press_pos != Vector2.INF:
			if press_moved < 8.0 and menu:
				Game.tap = event.position
			press_pos = Vector2.INF
	elif event is InputEventMouseMotion and press_pos != Vector2.INF and Game.lab_open:
		_tree_drag(event.relative)
	elif event is InputEventScreenTouch and not Game.touch_ui:
		pass
	elif event is InputEventScreenDrag and Game.lab_open and Game.tree_drag_ok:
		_tree_drag(event.relative)


func _tcell() -> Vector2:
	## Odstęp między węzłami drzewa przy obecnym przybliżeniu.
	return Vector2(86, 60) * Game.tree_zoom


func _zoom_btn(vs: Vector2, i: int) -> Rect2:
	## Przyciski przybliżenia w pracowni: 0 to plus, 1 to minus.
	var x := vs.x - (62.0 + Game.touch_right if Game.touch_ui else 52.0) + i * 24.0
	return Rect2(x, 126.0 if Game.touch_ui else 30.0, 20.0, 20.0)


func _tree_drag(rel: Vector2) -> void:
	press_moved += rel.length()
	Game.tap_moved += rel.length()
	if press_moved < 4.0 and Game.tap_moved < 4.0:
		return
	tcam -= rel / _tcell()
	# drzewo zostaje tam, gdzie je przeciągnięto, dopóki gracz czegoś nie zaznaczy
	tree_free = true
	var lo := Vector2(-9, -7)
	var hi := Vector2(10, 11)
	tcam = Vector2(clampf(tcam.x, lo.x, hi.x), clampf(tcam.y, lo.y, hi.y))


func _take_tap() -> Vector2:
	var p: Vector2 = Game.tap
	Game.tap = Vector2.INF
	return p


func _menu_tap(rows: int) -> int:
	## Który wiersz wspólnego menu stuknięto (-1: żaden). Geometria jak w _draw_menu.
	var p := _take_tap()
	if p == Vector2.INF:
		return -1
	var vs := size
	var c := vs * 0.5
	var y0 := c.y - 150.0 + 78.0
	var rh := minf(30.0, (vs.y - y0 - 34.0) / maxf(1.0, rows))
	if absf(p.x - c.x) > 258.0:
		return -1
	var i := int(floor((p.y - (y0 - 3.0)) / rh))
	return i if i >= 0 and i < rows else -1


func _lab_center(vs: Vector2) -> Vector2:
	## Środek drzewa w pracowni. Na telefonie opis jest u góry, więc drzewo schodzi niżej.
	if Game.touch_ui:
		return Vector2(vs.x * 0.5, vs.y * 0.5 + 34.0)
	return Vector2(vs.x * 0.5, vs.y * 0.5 - 18.0)


func _pause_tap() -> void:
	## Stuknięcie w wiersz na ekranie pauzy.
	if not Game.paused or Game.journal_open:
		return
	var p := _take_tap()
	if p == Vector2.INF:
		return
	var vs := size
	var pcx := vs.x * 0.5
	var pcy := vs.y * 0.5
	var acts: Array = ["resume", "quit"] if Game.touch_ui else ["resume", "journal", "quit"]
	for pi in acts.size():
		if Rect2(pcx - 150, pcy - 19.0 + pi * 26.0, 300, 24).has_point(p):
			match acts[pi]:
				"resume":
					Game.paused = false
				"journal":
					Game.paused = false
					Game.journal_open = true
				"quit":
					Game.paused = false
					Game.save_game()
					Game.world.quit_to_menu.emit()
			Sfx.play("ui_confirm")
			return


func _tune_input() -> void:
	var w: Node = Game.world
	if w.choice_delay > 0.0:
		w.choice_delay -= get_process_delta_time()
		return
	var tp := _take_tap()
	if tp != Vector2.INF:
		# stuknięcie w jedno z dwóch pól wybiera kierunek od razu
		var bc := size * 0.5
		var bpos := Vector2(bc.x - 210.0, bc.y - 95.0)
		for ti in 2:
			if Rect2(bpos.x + 14.0 + ti * 200.0, bpos.y + 56, 192, 98).has_point(tp):
				tune_sel = ti
				w.tune_pick(tune_sel)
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
	var ti := _menu_tap(opts.size())
	if ti >= 0:
		csel = ti
	if Input.is_action_just_pressed("mv_d"):
		csel = posmod(csel + 1, opts.size())
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("mv_u"):
		csel = posmod(csel - 1, opts.size())
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("pause"):
		Game.world.choose_ending("back")
	elif (Input.is_action_just_pressed("accept") or ti >= 0) and Game.world.choice_delay <= 0.0:
		var o: Dictionary = opts[csel]
		if o["ok"]:
			Sfx.play("ui_confirm")
			csel = 0
			Game.world.choose_ending(o["id"])
	# po wyborze zakończenia świat już nie istnieje
	if Game.world != null and is_instance_valid(Game.world) and Game.world.choice_delay > 0.0:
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
	Icons.rich(self, font, p, s, fs, maxf(px, 2.0), a)


func ric(cx: float, y: float, s: String, fs: int = 8, px: float = 1.0, a: float = 1.0) -> void:
	Icons.rich_c(self, font, cx, y, s, fs, maxf(px, 2.0), a)


func rir(rx: float, y: float, s: String, fs: int = 8, px: float = 1.0, a: float = 1.0) -> void:
	Icons.rich_r(self, font, rx, y, s, fs, maxf(px, 2.0), a)


func bar(p: Vector2, w: float, v: float, col: Color, icon_id: String, warn: bool = true) -> void:
	Icons.icon(self, icon_id, p + Vector2(0, -4), 2.0)
	var bx := p.x + 21.0
	draw_rect(Rect2(bx - 1, p.y - 1, w + 2, 10), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(bx, p.y, w, 8), Color(0.12, 0.13, 0.18))
	var c := col
	if warn and v < 25.0 and int(t * 4.0) % 2 == 0:
		c = Color("#ff5a4a")
	draw_rect(Rect2(bx, p.y, w * clampf(v / 100.0, 0.0, 1.0), 8), c)
	draw_rect(Rect2(bx, p.y, w * clampf(v / 100.0, 0.0, 1.0), 2), c.lightened(0.3))


func who_markup(who: String) -> String:
	if who == "ŁÓŻKO":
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
	Icons.hot.clear()
	Icons.track = true
	_draw_all(vs, w)
	Icons.track = false
	_draw_icon_hint(vs)


func _draw_icon_hint(vs: Vector2) -> void:
	## Podpis ikony pod kursorem (na komputerze). Ostatnio narysowana wygrywa.
	var mp := get_local_mouse_position()
	if Game.touch_point != Vector2.INF:
		mp = Game.touch_point
	for i in range(Icons.hot.size() - 1, -1, -1):
		var r: Rect2 = Icons.hot[i][0]
		if not r.grow(2.0).has_point(mp):
			continue
		var name_: String = Game.icon_name(Icons.hot[i][1])
		if name_ == "":
			return
		var tw := minf(240.0, font.get_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x + 4.0)
		var th: float = font.get_multiline_string_size(name_, HORIZONTAL_ALIGNMENT_LEFT, tw, 10).y
		var bx := clampf(mp.x + 12.0, 4.0, vs.x - tw - 16.0)
		var by := clampf(mp.y + 16.0, 4.0, vs.y - th - 14.0)
		draw_rect(Rect2(bx, by, tw + 12, th + 8), Color(0.02, 0.03, 0.07, 0.95))
		draw_rect(Rect2(bx, by, tw + 12, th + 8), Color(0.49, 1.0, 0.82, 0.7), false, 1.0)
		draw_multiline_string(font, Vector2(bx + 6, by + 13), name_, HORIZONTAL_ALIGNMENT_LEFT, tw, 10, -1, Color(0.94, 0.96, 1.0))
		return


func _anchor(vs: Vector2, w: Node) -> Vector2:
	## Miejsce bohatera na ekranie. Kamera wyprzedza go w stronę marszu, więc
	## podpowiedzi przy bohaterze nie mogą zakładać, że stoi na środku.
	if w == null or not is_instance_valid(w) or w.player == null:
		return vs * 0.5
	if Game.view3d():
		return vs * Vector2(0.5, 0.56)   # w 3D bohater jest pośrodku kadru
	var sp: Vector2 = w.screen_xf() * w.player.position + Vector2(0, -6 - w.height_at(w.player.position)) * w.get_viewport().get_canvas_transform().get_scale().y
	var full: Vector2 = w.get_viewport_rect().size
	return Vector2(sp.x / full.x * vs.x, sp.y / full.y * vs.y)


func _draw_home_arrow(vs: Vector2, w: Node) -> void:
	## Wczesna forma mapy: strzałka w stronę kapsuły. Tylko osiem kierunków,
	## bo bohater pamięta drogę "mniej więcej". Znika, gdy pojawia się mapa.
	if not Game.flags.has("homing") or Game.has("map") or Game.journal_open or Game.choice_open or Game.lab_open or Game.forge_open:
		return
	var to: Vector2 = w.crash - w.player.position
	var dist := to.length()
	to = Game.to_screen(to)
	if dist < 110.0:
		return
	var ang := snappedf(to.angle(), PI / 4.0)
	var dir := Vector2.from_angle(ang)
	var side := dir.orthogonal()
	var c := _anchor(vs, w) + dir * 70.0
	var a := clampf((dist - 110.0) / 60.0, 0.0, 1.0) * (0.8 + 0.2 * sin(Time.get_ticks_msec() * 0.004))
	var col := Color(0.49, 1.0, 0.82, a)
	draw_colored_polygon(PackedVector2Array([c + dir * 14.0, c - dir * 7.0 + side * 10.0, c - dir * 2.0, c - dir * 7.0 - side * 10.0]), col)
	Icons.icon(self, "capsule", c - dir * 18.0 - Vector2(8, 8), 2.0, a)


func _draw_all(vs: Vector2, w: Node) -> void:
	_draw_scan(vs, w)
	_draw_home_arrow(vs, w)
	# paski
	var ecap: float = Game.energy_cap()
	bar(Vector2(8, 9), 86.0 * ecap / 100.0, Game.energy / ecap * 100.0, Color("#ffd35a"), "energy")
	bar(Vector2(8, 28), 86, Game.integrity, Color("#49e0d0"), "shield")
	# w widoku izometrycznym zasoby i skróty klawiszy są mniejsze, żeby mniej zasłaniać
	var small: bool = Game.iso()
	# bank energii (bateria z paneli): trzeci pasek, bezpośrednio nad rzędem umiejętności;
	# złom, kryształy i części stoją niżej, razem z resztą zasobów
	var oy := -19.0
	if Game.knows("panels"):
		bar(Vector2(8, 47), 86, Game.bank, Color("#6fb4dc"), "bank", false)
		oy = 0.0
	# puste sloty: widać, że coś jeszcze śpi
	var known := Game.skills.size()
	for i in Game.SKILL_ORDER.size() - 1:
		var filled := i < known
		draw_rect(Rect2(8 + i * 8, 64 + oy, 6, 6), Color("#49e0d0") if filled else Color(0.2, 0.24, 0.3, 0.8))
		if not filled:
			draw_rect(Rect2(10 + i * 8, 66 + oy, 2, 2), Color(0.05, 0.06, 0.1))
	var sy := 75.0 + oy
	# zasoby w wąskiej kolumnie: trzy w rzędzie, w stałej siatce, żeby nie
	# zasłaniały świata szerokim paskiem
	var cells: Array = [["scrap", Game.scrap], ["crystal", Game.crystals], ["part", Game.parts.size(), "%d/3" % Game.parts.size()]]
	if Game.water + Game.herbs + Game.stone + Game.silk + Game.shroom > 0 or Game.built.size() > 0:
		cells.append(["water", Game.water])
		cells.append(["herb", Game.herbs])
		cells.append(["stone", Game.stone])
	for pair in [["silk", Game.silk], ["shroom", Game.shroom], ["fruit", Game.fruit]]:
		if int(pair[1]) > 0:
			cells.append(pair)
	if Game.spirit > 0 or Game.knows("alembic"):
		cells.append(["spirit", Game.spirit])
	if Game.pickle > 0 or Game.knows("pickle"):
		cells.append(["pickle", Game.pickle])
	if Game.milk > 0 or Game.knows("milking"):
		cells.append(["milk", Game.milk])
	if Game.knows("oil"):
		cells.append(["oil", Game.oil])
	if Game.dirt > 0 or Game.knows("dig"):
		cells.append(["dirt", Game.dirt])
	if Game.wood > 0 or Game.knows("axe"):
		cells.append(["wood", Game.wood])
	for pair in [["thorn", Game.thorn], ["sample", Game.sample], ["ore", Game.ore], ["uranite", Game.uranite], ["levit", Game.levit], ["ruby", Game.ruby]]:
		if int(pair[1]) > 0:
			cells.append(pair)
	for pair in [["meat", Game.meat], ["hide", Game.hide], ["jerky", Game.jerky], ["smoked", Game.smoked], ["leather", Game.leather], ["toxin", Game.toxin]]:
		if int(pair[1]) > 0:
			cells.append(pair)
	if small:
		for ci2 in cells.size():
			Icons.rich(self, font, Vector2(8 + (ci2 % 4) * 29.0, sy + (ci2 / 4) * 12.0), "#%s %s" % [cells[ci2][0], cells[ci2][2] if cells[ci2].size() > 2 else str(int(cells[ci2][1]))], 6, 1.25)
		if not cells.is_empty():
			sy += ((cells.size() + 3) / 4) * 12.0 + 3.0
	else:
		for ci2 in cells.size():
			ri(Vector2(8 + (ci2 % 3) * 40.0, sy + (ci2 / 3) * 18.0), "#%s %s" % [cells[ci2][0], cells[ci2][2] if cells[ci2].size() > 2 else str(int(cells[ci2][1]))])
		if not cells.is_empty():
			sy += ((cells.size() + 2) / 3) * 18.0 + 1.0
	if Game.bonded and not Game.wary:
		ri(Vector2(8, sy), "#pestka %d/5  #%s" % [Game.pet_level(), Game.PET_MODES[Game.pet_mode]["icon"]])
		var pw2 := Icons.rich_w(font, "#pestka %d/5  #%s" % [Game.pet_level(), Game.PET_MODES[Game.pet_mode]["icon"]], 8, 2.0)
		txt(Vector2(8 + pw2 + 6, sy + 11), Game.PET_MODES[Game.pet_mode]["name"], 8, Color(0.94, 0.63, 0.29))
		sy += 19.0
	if Game.oil_t > 0.0:
		ri(Vector2(8, sy), "#oil #clock %d" % int(Game.oil_t))
		sy += 19.0
	if not Game.remote.is_empty():
		# trwa łącze z bratem: ile sekund do powrotu
		ri(Vector2(8, sy), "#signal #face #clock %d" % int(maxf(0.0, float(Game.remote["t"]) - Game.play_time)), 8, 1.0, 0.6 + 0.4 * absf(sin(t * 3.0)))
		sy += 19.0
	if Game.research_id != "":
		if Game.research_done:
			# gotowe: wyniki czekają w pracowni
			ri(Vector2(8, sy), "#flask #%s #check  #arrow #flask" % Game.research_id, 8, 1.0, 0.55 + 0.45 * absf(sin(t * 3.0)))
		else:
			ri(Vector2(8, sy), "#flask #%s #clock %d" % [Game.research_id, int(ceil(Game.research_t))])
		sy += 19.0
	if Game.broken.size() > 0:
		var bs := "#wrench"
		for bid in Game.broken:
			bs += " #%s" % bid
		ri(Vector2(8, sy), bs, 8, 1.0, 0.6 + 0.4 * absf(sin(t * 3.0)))
		sy += 19.0
	_draw_minimap(vs, w)
	_draw_compass(vs)
	# pora dnia i numer dnia
	rir(vs.x - 8, 5, "%s%d #%s" % ["#rain  " if Game.raining else "", Game.day, "moon" if Game.is_night() else "sun"], 9)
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
	if Game.flags.has("answered"):
		# rozdział drugi: kolonie, bracia, poziom rozwoju
		goal = "#house %d/3  #face %d" % [Game.colonies(), Game.brothers_total()]
		rir(vs.x - 8, 25, goal)
		txt(Vector2(vs.x - 208, 59), "%s  ·  poziom rozwoju %d" % [Game.region_name(Game.region), Game.dev_level()], 9, Color(0.44, 0.88, 1.0), HORIZONTAL_ALIGNMENT_RIGHT, 200)
	else:
		rir(vs.x - 8, 25, goal)
		if Game.message != "" or Game.built.size() > 0:
			rir(vs.x - 8, 45, "#signal %d%%  #house %d%%" % [Game.signal_pct(), Game.readiness()])
	# podpowiedzi klawiszy dla odkrytych umiejętności
	var hints: Array = []
	if Game.play_time < 45.0:
		hints.append("@WASD #walk")
	if Game.has("dash"):
		hints.append("@SPC #dash")
	if Game.has("strike"):
		var ch := "@X"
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
	if Game.knows("mist"):
		hints.append("@V #mist")
	if Game.knows("visor"):
		hints.append("@B #scan")
	if Game.knows("remote"):
		hints.append("@N #face")
	if Game.iso():
		hints.append("@J #dash  @, @. #planet")
	if Game.knows("dig"):
		hints.append("@K #build  @L #dirt")
	if Game.knows("net") and Game.silk > 0:
		hints.append("@Z #net")
	elif Game.knows("sling") and Game.stone > 0:
		hints.append("@Z #ruby" if Game.knows("laser") else "@Z #sling")
	if Game.bonded and not Game.wary and Game.pet_level() >= 2:
		hints.append("@C #pestka")
	if Game.has("map"):
		hints.append("@M #map")
	hints.append("@T #scan  @TAB #journal  @ESC #pause")
	if Game.touch_ui:
		hints = []  # na ekranie dotykowym klawiszy nie ma: akcje są pod przyciskami
	for i in hints.size():
		var hs: String = hints[hints.size() - 1 - i]
		if small:
			Icons.rich_r(self, font, vs.x - 6, vs.y - 16 - i * 12.5, hs, 6, 1.25, 0.85)
		else:
			rir(vs.x - 8, vs.y - 24 - i * 19, hs, 8, 1.0, 0.85)
	# podpowiedź akcji
	if Game.prompt != "" and not Game.journal_open and not Game.choice_open and not Game.lab_open:
		var pw := Icons.rich_w(font, Game.prompt, 9, 2.0)
		# wciśnięcie klawisza widać: podpowiedź opada, rozbłyska i ma jasną ramkę
		var fx: float = clampf(w.press_fx / 0.3, 0.0, 1.0)
		var dy := 3.0 * fx
		var pbox := Rect2(_anchor(vs, w).x - pw * 0.5 - 6, _anchor(vs, w).y + 25 + dy, pw + 12, 24)
		draw_rect(pbox, Color(0.02, 0.03, 0.07, 0.7))
		if fx > 0.0:
			draw_rect(pbox, Color(1, 1, 1, 0.35 * fx))
			draw_rect(pbox.grow(2.0 * fx), Color(1, 1, 1, fx), false, 1.5)
		ric(_anchor(vs, w).x, _anchor(vs, w).y + 29 + dy, Game.prompt, 9)
	if w.press_fx > 0.0 and not Game.view3d():
		# krąg wokół androida: "dotknąłem"
		var pc: Vector2 = w.screen_xf() * w.player.position + Vector2(0, -7 - w.height_at(w.player.position)) * w.get_viewport().get_canvas_transform().get_scale().y
		var k: float = 1.0 - w.press_fx / 0.3
		draw_arc(pc, 10.0 + k * 22.0, 0.0, TAU, 28, Color(1, 1, 1, 0.7 * (1.0 - k)), 1.5)
	if Game.why_t > 0.0 and not Game.journal_open and not Game.choice_open and not Game.lab_open and not Game.forge_open and not Game.map_open and not Game.travel_open:
		# dlaczego się nie udało i co zrobić: jedno zdanie, od razu
		var wa := clampf(Game.why_t, 0.0, 1.0)
		var shake := sin(t * 60.0) * 3.0 * clampf(Game.why_t - 3.6, 0.0, 0.4) / 0.4
		var ww := minf(vs.x - 60.0, 460.0)
		var wh: float = font.get_multiline_string_size(Game.why, HORIZONTAL_ALIGNMENT_CENTER, ww - 20.0, 11).y + 12.0
		var wx := _anchor(vs, w).x - ww * 0.5 + shake
		var wy := _anchor(vs, w).y + 56.0
		if Game.why_ok:
			draw_rect(Rect2(wx - shake, wy, ww, wh), Color(0.03, 0.1, 0.1, 0.88 * wa))
			draw_rect(Rect2(wx - shake, wy, ww, 2), Color(0.29, 0.88, 0.82, wa))
			draw_multiline_string(font, Vector2(wx - shake + 10, wy + 16), Game.why, HORIZONTAL_ALIGNMENT_CENTER, ww - 20.0, 11, -1, Color(0.8, 1.0, 0.96, wa))
		else:
			draw_rect(Rect2(wx, wy, ww, wh), Color(0.12, 0.05, 0.03, 0.88 * wa))
			draw_rect(Rect2(wx, wy, ww, 2), Color(1.0, 0.6, 0.23, wa))
			draw_multiline_string(font, Vector2(wx + 10, wy + 16), Game.why, HORIZONTAL_ALIGNMENT_CENTER, ww - 20.0, 11, -1, Color(1.0, 0.86, 0.7, wa))
	if w.player.charging and int(t * 3.0) % 2 == 0:
		Icons.icon(self, "spark", Vector2(_anchor(vs, w).x - 8, _anchor(vs, w).y - 62), 2.0)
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
	if Game.travel_open:
		_draw_travel(vs)
	if Game.map_open:
		_draw_map(vs, w)
	if Game.paused and not Game.journal_open:
		draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.8))
		# pauza z instrukcją słowami: co nacisnąć, żeby wrócić, a co, żeby wyjść
		var pcx := vs.x * 0.5
		var pcy := vs.y * 0.5
		Icons.icon(self, "pause", Vector2(pcx - 16, pcy - 96), 4.0)
		draw_string(font, Vector2(0, pcy - 44), "PAUZA", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 20, Color("#49e0d0"))
		var prow := [
			["@ESC #play", "Wróć do gry"],
			["@TAB #journal", "Otwórz dziennik"],
			["@Q #exit", "Zapisz i wyjdź do menu głównego"],
		]
		if Game.touch_ui:
			# na ekranie dotykowym zamiast klawiszy są przyciski w prawym dolnym rogu
			prow = [
				["#back", "Wróć do gry (lewy przycisk)"],
				["#exit", "Zapisz i wyjdź do menu głównego (prawy przycisk)"],
			]
		for pi in prow.size():
			var py := pcy - 14.0 + pi * 26.0
			draw_rect(Rect2(pcx - 150, py - 5, 300, 22), Color(0.29, 0.88, 0.82, 0.08))
			ri(Vector2(pcx - 140, py), prow[pi][0], 9)
			draw_string(font, Vector2(pcx - 62, py + 11), prow[pi][1], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(0.94, 0.96, 1.0))
		draw_string(font, Vector2(0, pcy + 82), "Gra zapisuje się sama. Z menu głównego wybierz ikonę drzwi, żeby zamknąć grę.", HORIZONTAL_ALIGNMENT_CENTER, vs.x, 10, Color(1, 1, 1, 0.6))


func _draw_tip(vs: Vector2) -> void:
	## Panel wiedzy o tym, przy czym stoi android. Wpisy odsłaniają się
	## stopniowo: znane czytelnie, następny jako szum z licznikiem postępu.
	if tip_a <= 0.01 or tip_shown == "" or not Game.LORE.has(tip_shown):
		return
	if not Game.tips_on and not Game.tip_hover:
		return  # schowany, dopóki gracz nie najedzie kursorem albo nie przypnie go klawiszem T
	if Game.journal_open or Game.choice_open or Game.lab_open or Game.map_open or Game.tune_open or Game.forge_open:
		return
	var lore: Dictionary = Game.LORE[tip_shown]
	var facts: Array = lore["facts"]
	var bw := 204.0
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
	var hgt := 28.0
	var heights: Array = []
	for ln in lines:
		var lh: float = font.get_multiline_string_size(ln, HORIZONTAL_ALIGNMENT_LEFT, bw - 20.0, 10).y
		heights.append(lh)
		hgt += lh + 3.0
	if hidden > 0:
		hgt += 24.0
	var x := vs.x - bw - 8.0
	var y := 66.0
	var a := tip_a
	draw_rect(Rect2(x, y, bw, hgt), Color(0.03, 0.05, 0.09, 0.8 * a))
	draw_rect(Rect2(x, y, bw, 1), Color(0.29, 0.88, 0.82, 0.7 * a))
	Icons.icon(self, lore["icon"], Vector2(x + 5, y + 5), 2.0, a)
	txt(Vector2(x + 27, y + 17), "%d/%d" % [lines.size(), facts.size()], 9, Color(0.7, 0.78, 0.86, a))
	if Game.tips_on:
		rir(x + bw - 5, y + 5, "@T #x", 7, 1.0, a * 0.7)
	else:
		rir(x + bw - 5, y + 5, "@T #lock", 7, 1.0, a * 0.7)
	var cy := y + 27.0
	for i in lines.size():
		draw_rect(Rect2(x + 6, cy + 3, 2, 2), Color(0.29, 0.88, 0.82, a))
		draw_multiline_string(font, Vector2(x + 13, cy + 10), lines[i], HORIZONTAL_ALIGNMENT_LEFT, bw - 20.0, 10, -1, Color(0.92, 0.95, 1.0, a))
		cy += float(heights[i]) + 3.0
	if hidden > 0:
		var noise := ""
		for c in 22:
			noise += "#%&?$"[(c * 3 + int(t * 5.0)) % 5]
		draw_string(font, Vector2(x + 13, cy + 8), noise, HORIZONTAL_ALIGNMENT_LEFT, bw - 20.0, 8, Color(0.3, 0.34, 0.42, a))
		ri(Vector2(x + 13, cy + 12), Game.lore_progress(locked_req), 7, 1.0, a * 0.9)


var msg_side := 0.0
var msg_lines: Array = []      # [początek wiersza w tekście, tekst wiersza]
var msg_lines_key := ""
const MSG_MAX_LINES := 3


func _msg_layout(full: String, tw: float, fs: int) -> void:
	## Dzieli tekst na wiersze raz, a nie co klatkę.
	var key := "%s|%d|%d" % [full, int(tw), fs]
	if key == msg_lines_key:
		return
	msg_lines_key = key
	msg_lines = []
	var tp := TextParagraph.new()
	tp.width = tw
	tp.add_string(full, font, fs)
	for li in tp.get_line_count():
		var r: Vector2i = tp.get_line_range(li)
		msg_lines.append([r.x, full.substr(r.x, r.y - r.x).strip_edges(false, true)])


func _draw_message(vs: Vector2) -> void:
	if cur.is_empty():
		return
	var who: String = cur["who"]
	var full: String = cur["text"]
	# Okno ma zasłaniać jak najmniej: ma najwyżej trzy wiersze, ikona mówiącego
	# stoi obok tekstu. Tekst wypisuje się od góry; gdy jest dłuższy, powoli
	# przewija się w górę w tempie do czytania.
	var fs := 13 if full.length() <= 110 else 11
	msg_side = move_toward(msg_side, 1.0 if Game.msg_top else 0.0, 0.07)
	var top := msg_side > 0.5
	var bx := 150.0 if top else (296.0 + Game.touch_left if Game.touch_ui else 100.0)
	var bw := vs.x - bx - (140.0 if top else (170.0 + Game.touch_right if Game.touch_ui else 128.0))
	var tw := bw - 40.0
	_msg_layout(full, tw, fs)
	var total := msg_lines.size()
	var lh := fs + 4.0
	var vis := mini(total, MSG_MAX_LINES)
	var bh := maxf(28.0, vis * lh + 11.0)
	var by := 6.0 if top else vs.y - 10.0 - bh
	var a := clampf((msg_dur - msg_t) * 3.0, 0.0, 1.0) * clampf(absf(msg_side - 0.5) * 4.0, 0.0, 1.0)
	draw_rect(Rect2(bx, by, bw, bh), Color(0.03, 0.05, 0.09, (0.78 if top else 0.86) * a))
	var wc := Color("#49e0d0") if who == "ŁÓŻKO" else Color("#ffd9a0")
	draw_rect(Rect2(bx, by, 3, bh), Color(wc.r, wc.g, wc.b, a))
	ri(Vector2(bx + 9, by + 6), who_markup(who), 9, 1.0, a)
	# przewijanie: chwila na pierwsze wiersze, potem równo do końca, chwila na ostatnie
	var scroll := 0.0
	if total > MSG_MAX_LINES:
		scroll = clampf((msg_t - 2.5) / maxf(0.5, msg_dur - 5.0), 0.0, 1.0) * float(total - MSG_MAX_LINES)
	var typed := int(msg_t * 45.0)
	# to, co już przewinięte poza okno, nie wstrzymuje wypisywania reszty
	if total > MSG_MAX_LINES:
		typed = maxi(typed, int(msg_lines[mini(total - 1, int(scroll) + MSG_MAX_LINES - 1)][0]))
	for li in range(int(floor(scroll)), mini(total, int(floor(scroll)) + MSG_MAX_LINES + 1)):
		var off := float(li) - scroll
		var la := 1.0
		if off < 0.0:
			la = clampf(1.0 + off * 1.8, 0.0, 1.0)
		elif off > float(MSG_MAX_LINES - 1):
			la = clampf(float(MSG_MAX_LINES) - off, 0.0, 1.0)
		if la <= 0.01:
			continue
		var st: int = msg_lines[li][0]
		var ls: String = msg_lines[li][1]
		var show_n := clampi(typed - st, 0, ls.length())
		if show_n <= 0:
			continue
		var lp := Vector2(bx + 32, by + 5.0 + fs + off * lh)
		draw_string(font, lp + Vector2(1, 1), ls.substr(0, show_n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0, 0, 0, 0.75 * a * la))
		draw_string(font, lp, ls.substr(0, show_n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.94, 0.96, 1.0, a * la))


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
	if Game.view3d():
		return   # znaczniki skanu są liczone dla widoków płaskich
	var ct: Transform2D = w.screen_xf()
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
			var dir: Vector2 = Game.to_screen(pp - w.companion.position).normalized()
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
		para(o + Vector2(392, 94), fr["text"], 228, 11, Color(0.92, 0.93, 1.0))
	ric(o.x + 320, o.y + 344, "@UD #frag      @TAB #x", 8)


func _draw_menu(vs: Vector2, opts: Array, sel: int, icon_id: String, title: String, sub: String) -> void:
	## Wspólny wygląd menu wyboru: ikona, nazwa słowami, lista opcji z opisem.
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.92))
	var c := vs * 0.5
	var rows := opts.size()
	var top := c.y - 150.0
	Icons.icon(self, icon_id, Vector2(c.x - 250, top), 3.0)
	txt(Vector2(c.x - 216, top + 17), title, 15, Color("#49e0d0"))
	para(Vector2(c.x - 250, top + 42), sub, 500, 10, Color(0.8, 0.85, 0.92))
	var y0 := top + 78.0
	var rh := minf(30.0, (vs.y - y0 - 34.0) / maxf(1.0, rows))
	for i in rows:
		var op: Dictionary = opts[i]
		var y := y0 + i * rh
		var ok: bool = op["ok"]
		if i == sel:
			draw_rect(Rect2(c.x - 254, y - 3, 508, rh - 4), Color(0.29, 0.88, 0.82, 0.18))
			draw_rect(Rect2(c.x - 254, y - 3, 3, rh - 4), Color("#49e0d0"))
		if op.get("cur", false):
			draw_rect(Rect2(c.x - 262, y + 5, 5, 5), Color("#ffd35a"))
		ri(Vector2(c.x - 244, y), op["label"], 9, 2.0, 1.0 if ok else 0.35)
		var lw := Icons.rich_w(font, op["label"], 9, 2.0)
		txt(Vector2(c.x - 244 + maxf(lw, 96.0) + 12, y + 13), op.get("text", ""), 11, Color.WHITE if ok else Color(0.5, 0.54, 0.62))
	txt(Vector2(0, vs.y - 8), "Stuknij opcję, żeby ją wybrać." if Game.touch_ui else "W / S: wybór      ENTER albo kliknięcie: zatwierdź      ESC: wróć", 8, Color(0.55, 0.62, 0.7), HORIZONTAL_ALIGNMENT_CENTER, vs.x)


func _draw_choice(vs: Vector2) -> void:
	if Game.flags.has("answered"):
		_draw_menu(vs, Game.ending_options(), csel, "capsule", "KAPSUŁA",
			"Rozdział drugi. Poziom rozwoju: %d. Kolonie: %d z 3. Bracia: %d." % [Game.dev_level(), Game.colonies(), Game.brothers_total()])
		return
	var sub := "Co ma usłyszeć Arka Siódma? Czterdzieści tysięcy ludzi czeka na jedno słowo."
	if not Game.flags.has("first_sent"):
		sub += " Pierwsze nadanie skruszy zawały w przełęczach i otworzy drogę poza kotlinę. Wiadomość możesz potem zmienić."
	if Game.signal_pct() >= 100:
		sub = "Sygnał się przebił i Arka odpowiada. Wiadomość możesz jeszcze zmienić."
	elif Game.message != "" and Game.message != "silence":
		sub = "Moc sygnału: %d%%. Nikt nie potwierdził odbioru. Postaw maszty na wzgórzach. Wiadomość możesz zmienić." % Game.signal_pct()
	_draw_menu(vs, Game.ending_options(), csel, "signal", "NADAJNIK", sub)


func _draw_travel(vs: Vector2) -> void:
	if Game.travel_mode == "mind":
		if Game.mind_perm and Game.knows("transfer"):
			_draw_menu(vs, Game.travel_options(), trsel, "face", "TRANSFER JAŹNI",
				"Wybierz brata. Obudzisz się w jego ciele i w jego miejscu, a twoje dawne ciało przejmie jego zajęcie. Zasoby i odkrycia zostają z tobą.")
		else:
			_draw_menu(vs, Game.travel_options(), trsel, "signal", "ŁĄCZE Z BRATEM",
				"Wybierz brata. Przez półtorej minuty sterujesz nim jak sobą, potem wracasz do własnego ciała. Klawisz N wraca wcześniej.")
		return
	_draw_menu(vs, Game.travel_options(), trsel, "planet", "OKOLICE PLANETY",
		"Lot kosztuje %s. W nowej okolicy możesz założyć kolonię: własną osadę i własnych braci. Plecak, odkrycia i Reksio lecą z tobą." % Game.cost_text(Game.travel_cost()))


func _travel_input() -> void:
	var w: Node = Game.world
	if w.choice_delay > 0.0:
		w.choice_delay -= get_process_delta_time()
		return
	var opts: Array = Game.travel_options()
	trsel = clampi(trsel, 0, opts.size() - 1)
	var ti := _menu_tap(opts.size())
	if ti >= 0:
		trsel = ti
	if Input.is_action_just_pressed("mv_d"):
		trsel = posmod(trsel + 1, opts.size())
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("mv_u"):
		trsel = posmod(trsel - 1, opts.size())
		Sfx.play("ui_select")
	elif Input.is_action_just_pressed("pause"):
		w.travel_pick("back")
	elif Input.is_action_just_pressed("accept") or ti >= 0:
		var o: Dictionary = opts[trsel]
		if o["ok"]:
			Sfx.play("ui_confirm")
			trsel = 0
			w.travel_pick(o["id"])
		else:
			deny_t = 0.6
			Sfx.play("deny")


func _draw_lab(vs: Vector2) -> void:
	## Drzewo rozwoju: panel, po którym chodzi się w każdą stronę. Widać tylko
	## to, co zbadane, i najbliższe osiągalne kroki; dalsze to ledwie ślad.
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.94))
	var cell := _tcell()
	var z: float = Game.tree_zoom
	if not tree_free:
		tcam = tcam.lerp(Game.TREE_POS[tsel], 0.14)
	var c := _lab_center(vs)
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
		for rk in ["req2", "req3"]:
			if not r.has(rk):
				continue
			# kolejna gałąź prowadząca do tego samego odkrycia
			var a2: Vector2 = c + (Game.TREE_POS[r[rk]] - tcam) * cell
			var pc2: Color = Game.PATH_COL[Game.RESEARCH[r[rk]]["path"]]
			if st == "hint":
				for k in 4:
					var p1 := a2.lerp(b, 0.25 + k * 0.1)
					draw_rect(Rect2(p1.x - 1, p1.y - 1, 2, 2), Color(pc2.r, pc2.g, pc2.b, 0.5 - k * 0.11))
			else:
				pc2.a = 0.9 if st == "known" else 0.4
				draw_line(a2, b, pc2, 2.0 if st == "known" else 1.0)
	# węzły
	for id in _tree_visible():
		var st2 := Game.node_state(id)
		var p: Vector2 = c + (Game.TREE_POS[id] - tcam) * cell
		var col := Color("#7dffd0")
		if id != "origin":
			col = Game.PATH_COL[Game.RESEARCH[id]["path"]]
		var box := Rect2(p.x - 15 * z, p.y - 15 * z, 30 * z, 30 * z)
		draw_rect(box, Color(0.05, 0.07, 0.11))
		if st2 == "known":
			draw_rect(box, Color(col.r, col.g, col.b, 0.22))
			draw_rect(box, col, false, 1.5)
		elif st2 == "running":
			draw_rect(box, col, false, 1.0)
			var total: float = Game.RESEARCH[id]["time"]
			var k2 := 1.0 - Game.research_t / total
			draw_rect(Rect2(box.position.x, box.end.y + 2, box.size.x * k2, 3), col)
		else:
			var pulse := 0.35 + 0.3 * absf(sin(t * 2.5))
			draw_rect(box, Color(col.r, col.g, col.b, pulse), false, 1.0)
		Icons.icon(self, "flask" if id == "origin" else id, p - Vector2(8, 8) * z, 2.0 * z, 1.0 if st2 != "open" else 0.75)
		if st2 == "known" and id != "origin":
			Icons.icon(self, "check", Vector2(box.end.x - 6, box.position.y - 3))
		elif st2 == "running":
			Icons.icon(self, "hourglass", Vector2(box.end.x - 6, box.position.y - 3))
		elif st2 == "open":
			var afford: bool = Game.can_pay(Game.RESEARCH[id]["cost"])
			draw_rect(Rect2(box.end.x - 3, box.position.y - 2, 5, 5), Color("#6fd06a") if afford else Color("#ff6a5a"))
		if id == tsel:
			draw_rect(box.grow(3.0), Color.WHITE, false, 1.0)
		var nm: String = "pracownia" if id == "origin" else Game.RESEARCH[id]["name"]
		if z >= 0.75 or id == tsel:   # z daleka podpisy by się zlewały: zostaje tylko zaznaczony
			var fs := clampi(int(round(7.0 * z)), 7, 11)
			var lw := 92.0 * maxf(1.0, z)
			txt(Vector2(p.x - lw * 0.5, box.end.y + 8.0 + fs), nm, fs, Color(col.r, col.g, col.b, 1.0 if id == tsel else 0.75), HORIZONTAL_ALIGNMENT_CENTER, lw)
	# przyciski przybliżenia
	for zi in 2:
		var zb := _zoom_btn(vs, zi)
		draw_rect(zb, Color(0.05, 0.07, 0.11, 0.9))
		draw_rect(zb, Color(0.49, 1.0, 0.82, 0.6), false, 1.0)
		var zc := zb.get_center()
		draw_rect(Rect2(zc.x - 5, zc.y - 1, 10, 2), Color("#7dffd0"))
		if zi == 0:
			draw_rect(Rect2(zc.x - 1, zc.y - 5, 2, 10), Color("#7dffd0"))
	# górny pasek: zasoby
	draw_rect(Rect2(0, 0, vs.x, 22), Color(0.02, 0.03, 0.07, 0.85))
	ri(Vector2(10, 7), "#flask")
	rir(vs.x - 10, (106.0 if Game.touch_ui else 7.0), "#scrap %d  #crystal %d  #water %d  #herb %d  #stone %d  #silk %d" % [Game.scrap, Game.crystals, Game.water, Game.herbs, Game.stone, Game.silk])
	# dolny panel: nazwa, stan słowami, koszt, opis
	var ph := 100.0
	var py := 0.0 if Game.touch_ui else vs.y - ph  # na telefonie opis jest u góry: dół zajmują przyciski
	draw_rect(Rect2(0, py, vs.x, ph), Color(0.02, 0.03, 0.07, 0.94))
	draw_rect(Rect2(0, py, vs.x, 1), Color(0.49, 1.0, 0.82, 0.5))
	if deny_t > 0.0 and int(deny_t * 12.0) % 2 == 0:
		draw_rect(Rect2(0, py, vs.x, ph), Color(1.0, 0.3, 0.25, 0.22))
		draw_rect(Rect2(0, py, vs.x, 2), Color("#ff6a5a"))
	var lx := 20.0
	if tsel == "origin":
		txt(Vector2(lx, py + 20), "PRACOWNIA", 14, Color("#7dffd0"))
		para(Vector2(lx, py + 42), "Wybierz temat strzałkami albo WASD i zatwierdź ENTER-em. Badanie toczy się samo: ramię robota pracuje bez ciebie, więc możesz odejść. Po wyniki trzeba wrócić tutaj.", vs.x - 40.0, 10, Color(0.9, 0.93, 1.0))
	else:
		var sr: Dictionary = Game.RESEARCH[tsel]
		var ss := Game.node_state(tsel)
		var pcol: Color = Game.PATH_COL[sr["path"]]
		var title: String = (sr["name"] as String).to_upper()
		txt(Vector2(lx, py + 20), title, 14, pcol)
		var tw := font.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
		txt(Vector2(lx + tw + 12, py + 20), "ścieżka: %s" % (sr["path"] as String).to_lower(), 9, Color(0.6, 0.66, 0.74))
		var words := ""
		var marks := ""
		if ss == "known":
			words = "Zbadane."
			marks = Game.tune_markup(tsel)
			if tsel == "oil":
				words = "Zbadane. Oliwę wyciskasz w młynie oliwnym przy osadzie (2 ziela na porcję)."
		elif ss == "running":
			words = "Badanie trwa: jeszcze %d s. Możesz odejść, wyniki odbierzesz tutaj." % int(ceil(Game.research_t))
		elif Game.research_id != "":
			if Game.research_done:
				words = "Najpierw odbierz gotowe badanie „%s”: zamknij to okno (ESC) i naciśnij E przy stole." % Game.RESEARCH[Game.research_id]["name"]
				marks = Game.cost_icons(sr["cost"])
			elif ss == "hint":
				words = "Jeszcze niedostępne: najpierw poprzednie odkrycia na tej gałęzi."
			elif Game.research_paused.has(tsel):
				words = ("Odłożone, zostało %d s. Stuknij ponownie: wróć do tego badania. „%s” poczeka z postępem." if Game.touch_ui else "Odłożone, zostało %d s. ENTER: wróć do tego badania. „%s” poczeka z postępem.") % [int(ceil(float(Game.research_paused[tsel]))), Game.RESEARCH[Game.research_id]["name"]]
			else:
				words = ("Trwa „%s” (jeszcze %d s). Stuknij ponownie: zbadaj najpierw to, tamto poczeka z postępem. Koszt:" if Game.touch_ui else "Trwa „%s” (jeszcze %d s). ENTER: zbadaj najpierw to, tamto poczeka z postępem. Koszt:") % [Game.RESEARCH[Game.research_id]["name"], int(ceil(Game.research_t))]
				marks = Game.cost_icons(sr["cost"])
		elif ss == "hint":
			words = "Jeszcze niedostępne: najpierw poprzednie odkrycia na tej gałęzi."
		elif Game.research_paused.has(tsel):
			words = ("Odłożone, zostało %d s. Stuknij ponownie: wróć do tego badania." if Game.touch_ui else "Odłożone, zostało %d s. ENTER: wróć do tego badania.") % int(ceil(float(Game.research_paused[tsel])))
		elif Game.can_pay(sr["cost"]):
			words = ("Stuknij ponownie: rozpocznij badanie (%d s). Koszt:" if Game.touch_ui else "ENTER: rozpocznij badanie (%d s). Koszt:") % int(sr["time"])
			marks = Game.cost_icons(sr["cost"])
		else:
			words = "Brakuje surowców (czerwone). Koszt:"
			marks = Game.cost_icons(sr["cost"])
		txt(Vector2(lx, py + 40), words, 10, Color("#fff0c0"))
		if marks != "":
			var ww := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 10).x
			ri(Vector2(lx + ww + 10, py + 28), marks, 9, 2.0)
		para(Vector2(lx, py + 60), sr["info"], vs.x - 40.0, 10, Color(0.9, 0.93, 1.0))
	if Game.touch_ui:
		txt(Vector2(0, vs.y - 6), "Przeciągnij palcem, żeby przesunąć drzewo. Stuknij odkrycie, żeby je zaznaczyć; drugi raz albo opis u góry, żeby zacząć badanie.", 8, Color(0.6, 0.67, 0.75), HORIZONTAL_ALIGNMENT_CENTER, vs.x)
	else:
		txt(Vector2(0, vs.y - 5), "WASD / strzałki: poruszanie      przeciągnij myszką: przesuń drzewo      kółko myszy albo + / −: przybliżenie      ENTER albo kliknięcie: wybór      ESC: zamknij", 7, Color(0.55, 0.62, 0.7), HORIZONTAL_ALIGNMENT_RIGHT, vs.x - 10)


func _draw_tune(vs: Vector2) -> void:
	## Wybór przy odbiorze wyników: dwie strony, każda przesuwa wynik o kilka
	## procent. Każda opcja ma ikonę, procent i opis słowami.
	if Game.research_id == "":
		return
	draw_rect(Rect2(Vector2.ZERO, vs), Color(0.02, 0.03, 0.07, 0.6))
	var c := vs * 0.5
	var pw := 420.0
	var ph := 190.0
	var box := Rect2(c.x - pw * 0.5, c.y - ph * 0.5, pw, ph)
	draw_rect(box, Color(0.03, 0.05, 0.09, 0.97))
	draw_rect(box, Color(0.49, 1.0, 0.82, 0.6), false, 1.0)
	var r: Dictionary = Game.RESEARCH[Game.research_id]
	Icons.icon(self, Game.research_id, box.position + Vector2(14, 12), 3.0)
	txt(box.position + Vector2(46, 26), (r["name"] as String).to_upper(), 13, Game.PATH_COL[r["path"]])
	txt(box.position + Vector2(46, 42), "Dostrój odkrycie: wybierz kierunek (%d z 2)" % (Game.research_dec + 1), 10, Color("#fff0c0"))
	var ax: Array = Game.TUNE_AXES[Game.research_id]
	var words: Array = Game.TUNE_WORDS[Game.research_id]
	var step := int(round(Game.TUNE_STEP * 100.0))
	for i in 2:
		var bx := box.position.x + 14.0 + i * 200.0
		var on := i == tune_sel
		var ob := Rect2(bx, box.position.y + 56, 192, 98)
		draw_rect(ob, Color(0.49, 1.0, 0.82, 0.2 if on else 0.05))
		draw_rect(ob, Color(1, 1, 1, 0.9 if on else 0.25), false, 1.0)
		ric(bx + 96, ob.position.y + 10, "%s ++%d%%" % [ax[i], step], 10, 2.0, 1.0 if on else 0.6)
		var wc := Color(0.94, 0.96, 1.0) if on else Color(0.62, 0.68, 0.76)
		draw_multiline_string(font, Vector2(bx + 8, ob.position.y + 48), words[i], HORIZONTAL_ALIGNMENT_CENTER, 176, 11, -1, wc)
	txt(Vector2(box.position.x, box.end.y - 10), "Stuknij jedno z dwóch pól." if Game.touch_ui else "A / D: zmiana kierunku      ENTER albo kliknięcie: wybierz", 8, Color(0.55, 0.62, 0.7), HORIZONTAL_ALIGNMENT_CENTER, pw)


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
		draw_rect(Rect2(mp.x - 10, mp.y - 10, 20, 20), Color(0, 0, 0, 0.55))
		Icons.icon(self, m[2], mp - Vector2(8, 8), 2.0)
	if Game.bonded and w.companion.visible:
		var cp: Vector2 = o + w.companion.position * k
		draw_rect(Rect2(cp.x - 1, cp.y - 1, 3, 3), Color("#f0a04a"))
	var pp: Vector2 = o + w.player.position * k
	var pulse := 3.0 + 2.0 * absf(sin(t * 4.0))
	draw_arc(pp, pulse + 2.0, 0.0, TAU, 16, Color(1, 1, 1, 0.8), 1.0)
	draw_rect(Rect2(pp.x - 1, pp.y - 1, 3, 3), Color("#49e0d0"))
	Icons.icon(self, "map", Vector2(o.x - 26, o.y), 2.0)
	ri(Vector2(o.x - 26, o.y + msize.y - 12), "@M")


func _compass_c(vs: Vector2) -> Vector2:
	return Vector2(266.0 + Game.touch_left if Game.touch_ui else 30.0, vs.y - (40.0 if Game.touch_ui else 100.0))


func _compass_on() -> bool:
	return Game.iso() and not (Game.map_open or Game.journal_open or Game.lab_open or Game.choice_open or Game.paused or Game.travel_open or Game.tune_open)


func _compass_tap(p: Vector2) -> bool:
	## Kliknięcie albo stuknięcie w kompas przełącza go w globus i z powrotem.
	if not _compass_on() or p.distance_to(_compass_c(size)) > 24.0:
		return false
	Game.compass_globe = not Game.compass_globe
	Sfx.play("ui_select")
	return true


func _draw_compass(vs: Vector2) -> void:
	## Kompas nad minimapą (widok izometryczny): pokazuje, gdzie na ekranie
	## jest północ po obróceniu widoku. Mapa i minimapa mają północ zawsze u góry.
	## Po kliknięciu zamienia się w obracający się globus o tej samej osi.
	if not _compass_on():
		return
	var c := _compass_c(vs)
	var r := 17.0
	draw_circle(c, r + 3.0, Color(0.02, 0.03, 0.07, 0.75))
	draw_arc(c, r + 3.0, 0.0, TAU, 28, Color(0.29, 0.88, 0.82, 0.6), 1.0)
	# Tarcza jest okrągła, jak kompas trzymany przed sobą: liczy się sam kąt
	# obrotu widoku (razem z trwającą animacją), bez spłaszczenia rzutu. Dzięki
	# temu litery leżą co 90 stopni i suną płynnie, gdy widok się obraca.
	var ang := Game.view_angle()
	var nd := Vector2(0, -1).rotated(ang)
	var ed := Vector2(1, 0).rotated(ang)
	if Game.compass_globe:
		_draw_globe(c, r - 3.0, nd, ed)
		return
	var names := ["N", "E", "S", "W"]
	for i in 4:
		var d := nd.rotated(i * PI * 0.5)
		var col := Color("#ff5a4a") if i == 0 else Color(0.8, 0.86, 0.92, 0.75)
		var ssz := font.get_string_size(names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 7)
		draw_string(font, c + d * (r - 4.0) + Vector2(-ssz.x * 0.5, 2.5), names[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 7, col)
		# kreski pośrednie (NE, SE, SW, NW)
		var dm := nd.rotated(i * PI * 0.5 + PI * 0.25)
		draw_line(c + dm * (r - 1.0), c + dm * (r + 2.0), Color(0.8, 0.86, 0.92, 0.45), 1.0)
	# igła: czerwona połowa wskazuje północ, szara południe
	var side := nd.orthogonal() * 2.0
	draw_colored_polygon(PackedVector2Array([c + nd * 7.5, c + side, c - side]), Color("#ff5a4a"))
	draw_colored_polygon(PackedVector2Array([c - nd * 7.5, c + side, c - side]), Color(0.8, 0.86, 0.92, 0.7))
	draw_circle(c, 1.0, Color(0.02, 0.03, 0.07))


func _draw_globe(c: Vector2, r: float, nd: Vector2, ed: Vector2) -> void:
	## Globus: oś biegnie tam, gdzie na ekranie jest północ i południe, a
	## powierzchnia obraca się z zachodu na wschód, czyli w stronę, w którą
	## na ekranie leży wschód.
	var perp := nd.orthogonal()
	if perp.dot(ed) < 0.0:
		perp = -perp   # "w bok" globusa to kierunek wschodni na ekranie
	var spin := t * 0.9
	draw_circle(c, r, Color("#1d4a6a"))
	draw_circle(c - nd * r * 0.25 - perp * r * 0.25, r * 0.55, Color(0.44, 0.7, 0.86, 0.18))
	# lądy: plamy na sferze, widoczne tylko po stronie zwróconej do widza
	var lands := [[0.3, 0.4, 3.2], [1.4, -0.3, 2.6], [2.6, 0.7, 2.2], [3.5, -0.6, 3.0], [4.4, 0.1, 3.4], [5.4, 0.5, 2.4], [0.9, -0.9, 2.0]]
	for ld in lands:
		var lon: float = float(ld[0]) + spin
		var lat: float = ld[1]
		var depth := cos(lon) * cos(lat)
		if depth <= 0.05:
			continue
		var p := c + perp * sin(lon) * cos(lat) * r + nd * sin(lat) * r
		draw_circle(p, float(ld[2]) * (0.5 + 0.5 * depth), Color(0.36, 0.78, 0.5, 0.55 + 0.4 * depth))
	# południki obracają się razem z powierzchnią, równik stoi
	for k in 3:
		var ph := spin + k * PI / 3.0
		var wdt := sin(ph)
		var pts := PackedVector2Array()
		for s in 13:
			var a := -PI * 0.5 + PI * s / 12.0
			pts.append(c + nd * sin(a) * r + perp * cos(a) * r * wdt)
		draw_polyline(pts, Color(0.75, 0.9, 1.0, 0.3), 1.0)
	draw_line(c - perp * r, c + perp * r, Color(0.75, 0.9, 1.0, 0.35), 1.0)
	draw_arc(c, r, 0.0, TAU, 28, Color(0.6, 0.85, 1.0, 0.8), 1.0)
	# oś: północ na czerwono, z literą
	draw_line(c + nd * r, c + nd * (r + 4.0), Color("#ff5a4a"), 1.5)
	draw_line(c - nd * r, c - nd * (r + 4.0), Color(0.8, 0.86, 0.92, 0.8), 1.5)
	draw_string(font, c + nd * (r + 1.0) + perp * 3.0 + Vector2(-2.0, 3.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 6, Color("#ff5a4a"))


func _draw_minimap(vs: Vector2, w: Node) -> void:
	if not Game.has("map") or map_tex == null or Game.map_open or Game.journal_open:
		return
	var cells := Vector2(40, 30)
	var px := 2.0
	var o := Vector2(160.0 + Game.touch_left if Game.touch_ui else 10.0, vs.y - cells.y * px - 12.0)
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
