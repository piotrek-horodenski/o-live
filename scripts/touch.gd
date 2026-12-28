extends Control
## Sterowanie dotykowe (telefon, tablet). Zawsze widoczne, mocno przezroczyste:
## w lewym dolnym rogu krzyżak kierunków, w prawym dolnym cztery przyciski
## w takim samym układzie. Trzy z nich to najważniejsze akcje, czwarty otwiera
## listę pozostałych (wybiera się z niej drugim stuknięciem). W menu i pauzie
## krzyżak przesuwa wybór, a przyciski po prawej zatwierdzają i cofają.
## Stuknięcie w wolne miejsce działa jak najechanie myszką.

const PAD_OFF := Vector2(74, -70)      # środek krzyżaka od lewego dolnego rogu
const ACT_OFF := Vector2(-74, -70)     # środek przycisków od prawego dolnego rogu
const ARM := 40.0                      # odległość przycisku od środka układu
const R := 21.0
const Icons = preload("res://scripts/icons.gd")
const DIRS := [Vector2(0, -1), Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)]
const MV := ["mv_u", "mv_l", "mv_r", "mv_d"]

# lista "więcej": akcja, ikona, podpis, warunek
const MORE := [
	["scan", "scan", "Skan", "s:scan"],
	["repair", "wrench", "Naprawa", "s:repair"],
	["crystal", "crystal", "Kryształ", ""],
	["oil", "oil", "Oliwa", "k:oil"],
	["throw", "sling", "Rzut", "throw"],
	["dash", "dash", "Zryw", "isodash"],
	["dig", "build", "Kop", "k:dig"],
	["dirt", "dirt", "Połóż ziemię", "k:dig"],
	["mist", "spirit", "Mgiełka", "k:mist"],
	["pet", "pestka", "Reksio", "pet"],
	["view", "planet", "Widok", "k:visor"],
	["rot_r", "arrow", "Obróć widok", "iso"],
	["mind", "face", "Łącze", "k:remote"],
	["map", "map", "Mapa", "s:map"],
	["journal", "journal", "Dziennik", ""],
	["tips", "scan", "Wiedza", ""],
	["pause", "pause", "Pauza", ""],
]

var font: Font
var stick_id := -1
var stick_pos := Vector2.ZERO
var held: Dictionary = {}
var pulses: Dictionary = {}
var point_t := 0.0
var more_open := false
var free_id := -1
var free_pos := Vector2.ZERO
# gest obrotu: dwa palce w wolnym miejscu kręcą się wokół siebie jak śruba
var free_touches: Dictionary = {}   # numer palca -> pozycja
var twist_last := 0.0
var pinch_last := 0.0             # odstęp dwóch palców: w pracowni przybliża i oddala drzewo
var twist_acc := 0.0
var twisted := false
const TWIST_STEP := 0.38            # ile radianów skrętu palców daje jeden krok obrotu widoku (około 22 stopni)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	var forced: bool = OS.get_cmdline_user_args().has("--touch")
	visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile") or forced
	Game.touch_ui = visible
	more_open = OS.get_cmdline_user_args().has("--touchmore")
	set_process_input(visible)


func menu_mode() -> bool:
	if Game.world == null or not is_instance_valid(Game.world):
		return true
	return Game.paused or Game.choice_open or Game.lab_open or Game.forge_open or Game.travel_open or Game.tune_open or Game.journal_open or Game.map_open


func _insets() -> Vector3:
	## Ile odsunąć sterowanie od krawędzi: (z lewej, z prawej, od dołu). Przy
	## krawędzi ekranu leżą przyciski systemowe telefonu (wstecz, ekran główny,
	## ostatnie aplikacje) i wycięcie na aparat; palec nie może o nie zahaczać.
	var base := Vector3(34.0, 34.0, 10.0)
	var ws: Vector2 = DisplayServer.window_get_size()
	if ws.x <= 0.0 or size.x <= 0.0:
		return base
	var sa: Rect2 = DisplayServer.get_display_safe_area()
	var k := size.x / ws.x
	# obszar bezpieczny podaje system; do tego stały zapas, bo pasek przycisków
	# potrafi się wysunąć także w trybie pełnoekranowym
	var l := maxf(0.0, sa.position.x) * k
	var r := maxf(0.0, ws.x - sa.end.x) * k
	var b := maxf(0.0, ws.y - sa.end.y) * k
	if l > size.x * 0.25 or r > size.x * 0.25 or b > size.y * 0.25:
		return base  # system podał coś bez sensu: zostaje sam stały zapas
	return Vector3(base.x + l, base.y + r, base.z + b)


func pad_c() -> Vector2:
	var ins := _insets()
	return Vector2(PAD_OFF.x + ins.x, size.y + PAD_OFF.y - ins.z)


func act_c() -> Vector2:
	var ins := _insets()
	return Vector2(size.x + ACT_OFF.x - ins.y, size.y + ACT_OFF.y - ins.z)


func _ok(cond: String) -> bool:
	if cond == "":
		return true
	if cond.begins_with("s:"):
		return Game.has(cond.substr(2))
	if cond.begins_with("k:"):
		return Game.knows(cond.substr(2))
	match cond:
		"throw":
			return Game.knows("net") or Game.knows("sling") or Game.knows("stinkjar") or Game.knows("laser")
		"iso":
			return Game.iso()
		"isodash":
			return Game.iso() and Game.has("dash")
		"pet":
			return Game.bonded
	return true


func _right() -> Array:
	## Cztery przyciski po prawej: [akcja, ikona, pozycja]. Układ jak krzyżak.
	var c := act_c()
	var out: Array = []
	if menu_mode():
		out.append(["accept", "check", c + DIRS[3] * ARM])
		out.append(["pause", "back", c + DIRS[1] * ARM])
		if Game.paused:
			out.append(["scan", "exit", c + DIRS[2] * ARM])
	else:
		out.append(["interact", "hand", c + DIRS[3] * ARM])
		if Game.has("strike"):
			out.append(["attack", "strike", c + DIRS[1] * ARM])
		if Game.iso():
			# w widoku izometrycznym pod palcem jest skok (da się go przytrzymać do lotu)
			out.append(["jump", "dash", c + DIRS[2] * ARM])
		elif Game.has("dash"):
			out.append(["dash", "dash", c + DIRS[2] * ARM])
		out.append(["more", "", c + DIRS[0] * ARM])
	return out


func _more_items() -> Array:
	var out: Array = []
	for m in MORE:
		if _ok(m[3]):
			out.append(m)
	return out


func _more_rect(i: int, n: int) -> Rect2:
	## Kafle listy "więcej": cztery w rzędzie, nad przyciskami po prawej.
	var cw := 92.0
	var chh := 30.0
	var cols := 4
	var rows := int(ceil(n / float(cols)))
	var ox := size.x - 12.0 - _insets().y - cols * (cw + 4.0)
	var oy := size.y - 150.0 - rows * (chh + 4.0)
	return Rect2(ox + (i % cols) * (cw + 4.0), oy + (i / cols) * (chh + 4.0), cw, chh)


func _pulse(act: String) -> void:
	## Krótkie naciśnięcie akcji (dla przycisków z listy).
	Input.action_press(act)
	pulses[act] = 0.12


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed:
			if more_open:
				var its := _more_items()
				for i in its.size():
					if _more_rect(i, its.size()).has_point(e.position):
						_pulse(its[i][0])
						break
				more_open = false
				return
			for b in _right():
				if e.position.distance_to(b[2]) < R + 8.0:
					var act: String = b[0]
					if act == "more":
						more_open = true
						return
					held[e.index] = act
					Input.action_press(act)
					if act == "interact":
						Input.action_press("accept")
					return
			var pc := pad_c()
			if e.position.distance_to(pc) < ARM + R + 22.0:
				if menu_mode():
					# w menu krzyżak przesuwa wybór: jedno stuknięcie, jeden krok
					var rel: Vector2 = e.position - pc
					var k := 0
					var best := -2.0
					for i in 4:
						var dd: float = rel.normalized().dot(DIRS[i])
						if dd > best:
							best = dd
							k = i
					_pulse(MV[k])
				elif stick_id == -1:
					stick_id = e.index
					stick_pos = e.position
					Game.touch_vec = ((stick_pos - pc) / ARM).limit_length(1.0)
				return
			# wolne miejsce: w grze działa jak najechanie kursorem; w menu wybór
			# zapada dopiero przy puszczeniu palca, żeby dało się też przeciągać
			free_touches[e.index] = e.position
			if free_touches.size() == 2:
				# drugi palec: zaczyna się gest obrotu, to już nie jest stuknięcie
				var ks: Array = free_touches.keys()
				twist_last = (free_touches[ks[1]] - free_touches[ks[0]]).angle()
				pinch_last = (free_touches[ks[1]] - free_touches[ks[0]]).length()
				twist_acc = 0.0
				twisted = true
				Game.tree_drag_ok = false
				return
			twisted = false
			free_id = e.index
			free_pos = e.position
			Game.tap_moved = 0.0
			Game.tree_drag_ok = true
			Game.touch_point = e.position
			point_t = 3.5
		else:
			if held.has(e.index):
				var act2: String = held[e.index]
				Input.action_release(act2)
				if act2 == "interact":
					Input.action_release("accept")
				held.erase(e.index)
			if e.index == stick_id:
				stick_id = -1
				Game.touch_vec = Vector2.ZERO
			free_touches.erase(e.index)
			if e.index == free_id:
				free_id = -1
				Game.tree_drag_ok = false
				if Game.tap_moved < 10.0 and not twisted:
					Game.tap = e.position   # krótkie stuknięcie, nie przeciągnięcie ani gest
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if free_touches.has(d.index):
			free_touches[d.index] = d.position
			if free_touches.size() == 2 and Game.lab_open:
				var kp: Array = free_touches.keys()
				var dist: float = (free_touches[kp[1]] - free_touches[kp[0]]).length()
				if pinch_last > 12.0 and dist > 12.0:
					Game.zoom_tree(dist / pinch_last)
				pinch_last = dist
			if free_touches.size() == 2 and Game.iso() and not menu_mode():
				# skręt dwóch palców: zgodnie z zegarem obraca widok w prawo, przeciwnie w lewo
				var ks2: Array = free_touches.keys()
				var v: Vector2 = free_touches[ks2[1]] - free_touches[ks2[0]]
				if v.length() > 24.0:
					var ang := v.angle()
					twist_acc += wrapf(ang - twist_last, -PI, PI)
					twist_last = ang
					if absf(twist_acc) >= TWIST_STEP and Game.iso_turn == 0.0:
						_pulse("rot_r" if twist_acc > 0.0 else "rot_l")
						twist_acc = 0.0
		if d.index == stick_id:
			stick_pos = d.position
			Game.touch_vec = ((stick_pos - pad_c()) / ARM).limit_length(1.0)


func _process(delta: float) -> void:
	for act in pulses.keys():
		pulses[act] = float(pulses[act]) - delta
		if float(pulses[act]) <= 0.0:
			Input.action_release(act)
			pulses.erase(act)
	if point_t > 0.0:
		point_t -= delta
		if point_t <= 0.0:
			Game.touch_point = Vector2.INF
	if visible:
		Game.touch_left = _insets().x
		Game.touch_right = _insets().y
		if menu_mode() and stick_id != -1:
			stick_id = -1
			Game.touch_vec = Vector2.ZERO
		queue_redraw()


func _btn(p: Vector2, on: bool) -> void:
	draw_circle(p, R, Color(0.29, 0.88, 0.82, 0.38 if on else 0.13))
	draw_arc(p, R, 0.0, TAU, 28, Color(1, 1, 1, 0.55 if on else 0.3), 1.5)


func _draw() -> void:
	# lewy dolny róg: krzyżak kierunków, zawsze widoczny
	var pc := pad_c()
	draw_circle(pc, ARM + R + 6.0, Color(0.02, 0.03, 0.07, 0.18))
	for i in 4:
		var p: Vector2 = pc + DIRS[i] * ARM
		var on := pulses.has(MV[i]) or (stick_id != -1 and Game.touch_vec.dot(DIRS[i]) > 0.45)
		_btn(p, on)
		var dir: Vector2 = DIRS[i]
		var side := dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([p + dir * 9.0, p - dir * 5.0 + side * 8.0, p - dir * 5.0 - side * 8.0]), Color(1, 1, 1, 0.8 if on else 0.5))
	if stick_id != -1:
		draw_circle(pc + Game.touch_vec * ARM, 10.0, Color(0.29, 0.88, 0.82, 0.5))
	# prawy dolny róg: cztery przyciski w tym samym układzie
	draw_circle(act_c(), ARM + R + 6.0, Color(0.02, 0.03, 0.07, 0.18))
	for b in _right():
		var bp: Vector2 = b[2]
		var on2: bool = held.values().has(b[0]) or (b[0] == "more" and more_open)
		_btn(bp, on2)
		if b[0] == "more":
			for k in 3:
				draw_circle(bp + Vector2(-7.0 + k * 7.0, 0), 2.2, Color(1, 1, 1, 0.85))
		else:
			Icons.icon(self, b[1], bp - Vector2(8, 8), 2.0, 0.9 if on2 else 0.7)
	# lista "więcej": drugi krok, wybór z listy
	if more_open:
		var its := _more_items()
		var first := _more_rect(0, its.size())
		var last := _more_rect(its.size() - 1, its.size())
		var box := Rect2(first.position - Vector2(8, 8), Vector2(4 * 96.0 + 12.0, last.end.y - first.position.y + 16.0))
		draw_rect(box, Color(0.02, 0.03, 0.07, 0.9))
		draw_rect(box, Color(0.29, 0.88, 0.82, 0.6), false, 1.0)
		for i in its.size():
			var r := _more_rect(i, its.size())
			draw_rect(r, Color(0.29, 0.88, 0.82, 0.12))
			draw_rect(r, Color(1, 1, 1, 0.25), false, 1.0)
			Icons.icon(self, its[i][1], r.position + Vector2(5, 7), 2.0, 0.95)
			draw_string(font, r.position + Vector2(26, 20), its[i][2], HORIZONTAL_ALIGNMENT_LEFT, r.size.x - 28.0, 10, Color(0.94, 0.96, 1.0))
