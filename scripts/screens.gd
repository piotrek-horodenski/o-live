extends Control
## Ekran tytułowy i ekrany zakończeń.
## Logo: napis "evil,0" obrócony o 180 stopni czyta się jako "O`live".

signal picked(id: String)

const Icons = preload("res://scripts/icons.gd")

var mode := "title"
var ending_id := ""
var font: Font
var logo_font: Font
var sel := 0
var t := 0.0
var options: Array = []
var stars: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	var sf := SystemFont.new()
	sf.font_names = PackedStringArray(["Arial Rounded MT Bold", "Nunito", "Verdana", "Arial", "sans-serif"])
	sf.font_weight = 800
	logo_font = sf
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for i in 110:
		stars.append(Vector2(rng.randf(), rng.randf()))
	if mode == "title":
		# [akcja, ikona]: kontynuuj, nowa gra, szybki start (od drugiego etapu), wyjście
		options = [["new", "play"], ["quick", "fast"]]
		if Game.has_save():
			options.insert(0, ["continue", "cont"])
		if not OS.has_feature("web") and not OS.has_feature("mobile"):
			options.append(["quit", "exit"])
		Sfx.music("music_title")
	else:
		Sfx.music("music_ending")


func _process(delta: float) -> void:
	t += delta
	if mode == "title":
		if Input.is_action_just_pressed("mv_d") or Input.is_action_just_pressed("mv_r"):
			sel = posmod(sel + 1, options.size())
			Sfx.play("ui_select")
		elif Input.is_action_just_pressed("mv_u") or Input.is_action_just_pressed("mv_l"):
			sel = posmod(sel - 1, options.size())
			Sfx.play("ui_select")
		elif Input.is_action_just_pressed("accept") and t > 0.3:
			_pick(sel)
	elif t > 2.0 and Input.is_action_just_pressed("accept"):
		picked.emit("title" if mode == "ending" else "continue")
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	if mode == "title":
		for i in options.size():
			if event.position.distance_to(_opt_pos(i)) < 24.0:
				_pick(i)
				return
	elif t > 2.0:
		picked.emit("title" if mode == "ending" else "continue")


func _pick(i: int) -> void:
	Sfx.play("ui_confirm")
	picked.emit(options[i][0])


func _opt_pos(i: int) -> Vector2:
	## Środek ikony opcji; opcje stoją w jednym rzędzie.
	var n := options.size()
	return Vector2(size.x * 0.5 + (i - (n - 1) * 0.5) * 56.0, size.y * 0.5 + 62.0)


func draw_logo(center: Vector2, fs: int, col: Color, flipped: bool) -> void:
	## flipped = false: widać "O`live". flipped = true: napis wraca do "evil,0".
	var s := "evil,0"
	var w := logo_font.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var asc := logo_font.get_ascent(fs)
	var desc := logo_font.get_descent(fs)
	var mid := Vector2(w * 0.5, (desc - asc) * 0.5)
	if flipped:
		draw_set_transform(center - mid, 0.0, Vector2.ONE)
	else:
		draw_set_transform(center + mid, PI, Vector2.ONE)
	draw_string(logo_font, Vector2.ZERO, s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw() -> void:
	var c := size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color("#05060d"))
	for s in stars:
		var st: Vector2 = s
		var tw := 0.4 + 0.3 * sin(t * 1.5 + st.x * 40.0)
		draw_rect(Rect2(st.x * size.x, st.y * size.y, 1, 1), Color(1, 1, 1, tw))
	if mode == "answer":
		# odpowiedź Arki: krótka plansza między rozdziałami
		var av := clampf(t * 0.7, 0.0, 1.0)
		Icons.icon(self, "ark", Vector2(c.x - 24, c.y - 150), 6.0, av)
		draw_string(font, Vector2(0, c.y - 78), "ODPOWIEDŹ" if ending_id != "silence" else "CZWARTY KAMIEŃ", HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color(0.6, 0.66, 0.74, av))
		var atxt: String = Game.ANSWERS[ending_id]
		var ashown := atxt.substr(0, int(maxf(0.0, t - 0.8) * 26.0))
		draw_multiline_string(font, Vector2(c.x - 240, c.y - 46), ashown, HORIZONTAL_ALIGNMENT_LEFT, 480, 13, -1, Color(0.94, 0.96, 1.0))
		draw_string(font, Vector2(0, size.y - 62), "ROZDZIAŁ DRUGI: JEDENAŚCIE LAT", HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(0.29, 0.88, 0.82, clampf(t - 4.0, 0.0, 1.0)))
		if t > 2.0:
			Icons.rich_c(self, font, c.x, size.y - 30, "@ENT #play", 8, 2.0, 0.7)
		return
	if mode == "title":
		var pr := 210.0
		var pc := Vector2(c.x, size.y + 150.0)
		draw_circle(pc, pr + 8.0, Color(0.3, 0.9, 0.8, 0.10))
		draw_circle(pc, pr, Color("#2b5a55"))
		draw_circle(pc + Vector2(-70, -140), 50.0, Color("#3a3550"))
		draw_circle(pc + Vector2(90, -160), 34.0, Color("#2f3f6a"))
		# co kilka sekund logo na mgnienie odwraca się i pokazuje, co kryje
		var ph := fmod(t, 9.0)
		var glitch := ph > 8.55 and ph < 8.85
		var lc := c + Vector2(0, -40)
		if glitch:
			draw_logo(lc + Vector2(randf_range(-2, 2), 0), 72, Color("#ff5a4a"), true)
		else:
			draw_logo(lc + Vector2(2, 2), 72, Color(0.29, 0.88, 0.82, 0.35), false)
			draw_logo(lc, 72, Color("#f2f5f7"), false)
		for i in options.size():
			var op := _opt_pos(i)
			var on := i == sel
			if on:
				draw_rect(Rect2(op.x - 22, op.y - 22, 44, 44), Color(0.29, 0.88, 0.82, 0.18))
				draw_rect(Rect2(op.x - 22, op.y - 22, 44, 44), Color("#49e0d0"), false, 1.0)
			Icons.icon(self, options[i][1], op - Vector2(16, 16), 4.0, 1.0 if on else 0.5)
		var names := {"continue": "Kontynuuj grę", "new": "Nowa gra", "quick": "Szybki start (bez samouczka)", "quit": "Zamknij grę"}
		draw_string(font, Vector2(0, c.y + 100), names.get(options[sel][0], ""), HORIZONTAL_ALIGNMENT_CENTER, size.x, 13, Color(0.94, 0.96, 1.0))
		if DisplayServer.is_touchscreen_available() or OS.has_feature("mobile"):
			draw_string(font, Vector2(0, c.y + 128), "Stuknij ikonę, żeby wybrać.   W grze: przycisk z trzema kropkami otwiera listę akcji, a w niej jest Pauza.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, Color(1, 1, 1, 0.5))
		else:
			Icons.rich_c(self, font, c.x, c.y + 110, "@UD      @ENT #check", 8, 2.0, 0.6)
			draw_string(font, Vector2(0, c.y + 142), "A / D albo strzałki: wybór.   ENTER: zatwierdź.   W grze: ESC to pauza, potem Q to wyjście do menu.", HORIZONTAL_ALIGNMENT_CENTER, size.x, 9, Color(1, 1, 1, 0.5))
		draw_string(font, Vector2(0, size.y - 10), "0.23", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 7, Color(1, 1, 1, 0.3))
	else:
		var e: Dictionary = Game.ENDINGS[ending_id]
		var a := clampf(t * 0.6, 0.0, 1.0)
		Icons.rich_c(self, font, c.x, c.y - 162, Game.ENDING_ICONS[ending_id], 8, 2.0, a)
		draw_string(font, Vector2(0, c.y - 122), e["title"], HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(0.29, 0.88, 0.82, a))
		var full: String = e["text"]
		var epi: String = Game.epilogue(ending_id)
		if epi != "":
			full += "\n\n" + epi
		var shown := full.substr(0, int(maxf(0.0, t - 1.0) * 26.0))
		draw_multiline_string(font, Vector2(c.x - 250, c.y - 90), shown, HORIZONTAL_ALIGNMENT_LEFT, 500, 12, -1, Color(0.92, 0.95, 1.0))
		var stats := "#sun %d    #frag %d/%d    #skull %d    #house %d/3    #face %d    #check %d/4" % [
			Game.day, Game.fragments.size(), Game.FRAGMENT_ORDER.size(), Game.kills, Game.colonies(), Game.brothers_total(), Game.ENDINGS.keys().find(ending_id) + 1]
		Icons.rich_c(self, font, c.x, size.y - 46, stats, 9, 2.0, a)
		if t > 2.0:
			Icons.rich_c(self, font, c.x, size.y - 24, "@ENT #back", 8, 2.0, 0.6)
