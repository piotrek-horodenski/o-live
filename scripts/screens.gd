extends Control
## Ekran tytułowy i ekrany zakończeń.
## Logo: napis "evil,0" obrócony o 180 stopni czyta się jako "O`live".

signal picked(id: String)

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
		options = [["new", "Nowa gra"]]
		if Game.has_save():
			options.insert(0, ["continue", "Kontynuuj"])
		if not OS.has_feature("web") and not OS.has_feature("mobile"):
			options.append(["quit", "Wyjście"])
		Sfx.music("music_title")
	else:
		Sfx.music("music_ending")


func _process(delta: float) -> void:
	t += delta
	if mode == "title":
		if Input.is_action_just_pressed("mv_d"):
			sel = posmod(sel + 1, options.size())
			Sfx.play("ui_select")
		elif Input.is_action_just_pressed("mv_u"):
			sel = posmod(sel - 1, options.size())
			Sfx.play("ui_select")
		elif Input.is_action_just_pressed("accept") and t > 0.3:
			_pick(sel)
	elif t > 2.0 and Input.is_action_just_pressed("accept"):
		picked.emit("title")
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not (event is InputEventScreenTouch and event.pressed):
		return
	if mode == "title":
		for i in options.size():
			if absf(event.position.y - _opt_y(i)) < 13.0:
				_pick(i)
				return
	elif t > 2.0:
		picked.emit("title")


func _pick(i: int) -> void:
	Sfx.play("ui_confirm")
	picked.emit(options[i][0])


func _opt_y(i: int) -> float:
	return size.y * 0.5 + 62.0 + i * 24.0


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
		draw_string(font, Vector2(0, c.y + 22), "android bez spisu treści", HORIZONTAL_ALIGNMENT_CENTER, size.x, 10, Color(0.7, 0.78, 0.86))
		for i in options.size():
			var y := _opt_y(i)
			var on := i == sel
			if on:
				draw_rect(Rect2(c.x - 70, y - 13, 140, 18), Color(0.29, 0.88, 0.82, 0.16))
			draw_string(font, Vector2(0, y), options[i][1], HORIZONTAL_ALIGNMENT_CENTER, size.x, 12, Color.WHITE if on else Color(0.6, 0.66, 0.74))
		draw_string(font, Vector2(0, size.y - 10), "wersja 0.2", HORIZONTAL_ALIGNMENT_RIGHT, size.x - 10, 7, Color(1, 1, 1, 0.3))
	else:
		var e: Dictionary = Game.ENDINGS[ending_id]
		var a := clampf(t * 0.6, 0.0, 1.0)
		draw_string(font, Vector2(0, c.y - 150), "ZAKOŃCZENIE", HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(0.6, 0.66, 0.74, a))
		draw_string(font, Vector2(0, c.y - 122), e["title"], HORIZONTAL_ALIGNMENT_CENTER, size.x, 26, Color(0.29, 0.88, 0.82, a))
		var full: String = e["text"]
		var epi: String = Game.epilogue(ending_id)
		if epi != "":
			full += "\n\n" + epi
		var shown := full.substr(0, int(maxf(0.0, t - 1.0) * 38.0))
		draw_multiline_string(font, Vector2(c.x - 210, c.y - 92), shown, HORIZONTAL_ALIGNMENT_LEFT, 420, 10, -1, Color(0.92, 0.95, 1.0))
		var stats := "dni: %d    fragmenty pamięci: %d/%d    zabite stworzenia: %d    zakończenie %d z 4" % [
			Game.day, Game.fragments.size(), Game.FRAGMENT_ORDER.size(), Game.kills, Game.ENDINGS.keys().find(ending_id) + 1]
		draw_string(font, Vector2(0, size.y - 30), stats, HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(0.6, 0.66, 0.74, a))
		if t > 2.0:
			draw_string(font, Vector2(0, size.y - 12), "ENTER: ekran tytułowy", HORIZONTAL_ALIGNMENT_CENTER, size.x, 8, Color(1, 1, 1, 0.5))
