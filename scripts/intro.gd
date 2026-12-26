extends Control
## Intro: lot, kapsuła, kolizja, decyzja Łóżka, lądowanie. Około 42 sekund,
## do pominięcia klawiszem ENTER / SPACJA / dotknięciem.

signal finished

const Pix = preload("res://scripts/pix.gd")
const PlayerS = preload("res://scripts/player.gd")
const Icons = preload("res://scripts/icons.gd")
const END := 42.0

const NOA_LINES := [
	[18.6, "ŁÓŻKO: Kolizja. Obiekt o masie 4 gramów."],
	[20.4, "ŁÓŻKO: Uszkodzenie kapsuły. Uszkodzenie... jednostki."],
	[22.4, "ŁÓŻKO: Zasoby: 4%. Szukam rozwiązania optymalnego."],
	[24.4, "ŁÓŻKO: Najbliższe ciało zdatne do lądowania: znaleziono."],
	[25.8, "ŁÓŻKO: Zmiana kursu."],
]

var t := 0.0
var font: Font
var stars: Array = []
var done := false
var played: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	font = ThemeDB.fallback_font
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 140:
		stars.append([rng.randf() * 900.0, rng.randf() * 500.0, rng.randi_range(1, 3)])
	Sfx.music("music_intro")


func _process(delta: float) -> void:
	t += delta
	_cue(16.0, "intro_impact")
	_cue(18.2, "intro_alarm")
	_cue(20.2, "intro_alarm")
	_cue(22.2, "intro_alarm")
	_cue(38.0, "crash")
	if t > 1.0 and Input.is_action_just_pressed("accept"):
		_finish()
	if t >= END:
		_finish()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed and t > 1.0:
		_finish()


func _cue(at: float, id: String) -> void:
	var key := "%s%.1f" % [id, at]
	if t >= at and not played.has(key):
		played[key] = true
		Sfx.play(id)


func _finish() -> void:
	if done:
		return
	done = true
	finished.emit()


func cap(s: String, a: float = 1.0) -> void:
	draw_string(font, Vector2(0, size.y - 34), s, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(0.9, 0.94, 1.0, a))


func fade_in_out(t0: float, t1: float) -> float:
	return clampf(minf(t - t0, t1 - t) * 1.5, 0.0, 1.0)


func _stars(speed: float, a: float = 1.0) -> void:
	for s in stars:
		var layer: int = s[2]
		var x := fposmod(float(s[0]) - t * speed * layer, size.x + 20.0) - 10.0
		var y := fposmod(float(s[1]), size.y)
		draw_rect(Rect2(x, y, layer if speed > 60.0 else 1, 1), Color(1, 1, 1, (0.25 + 0.25 * layer) * a))


func _ship(p: Vector2, s: float, burning: bool = false) -> void:
	var fl := 6.0 + sin(t * 40.0) * 2.0
	draw_rect(Rect2(p.x - (14 + fl) * s, p.y - 1 * s, fl * s, 3 * s), Color("#ffb04a") if burning else Color("#6fd0f0"))
	draw_rect(Rect2(p.x - 14 * s, p.y - 4 * s, 22 * s, 9 * s), Color("#b8c2cc"))
	draw_rect(Rect2(p.x - 14 * s, p.y + 2 * s, 22 * s, 3 * s), Color("#7d8794"))
	draw_rect(Rect2(p.x + 8 * s, p.y - 2 * s, 5 * s, 5 * s), Color("#d9e4ea"))
	draw_rect(Rect2(p.x + 2 * s, p.y - 2 * s, 4 * s, 3 * s), Color("#49e0d0"))
	draw_rect(Rect2(p.x - 10 * s, p.y - 7 * s, 6 * s, 3 * s), Color("#7d8794"))
	if burning:
		for i in 7:
			var k := fmod(t * 3.0 + i * 0.37, 1.0)
			draw_circle(p + Vector2(-16 - k * 50.0, sin(i * 9.0 + t * 20.0) * 5.0) * s, (4.0 - k * 3.0) * s, Color(1.0, 0.55 + k * 0.3, 0.2, 0.7 * (1.0 - k)))


func _pod(c: Vector2, alarm: bool) -> void:
	var red := alarm and int(t * 3.0) % 2 == 0
	draw_rect(Rect2(Vector2.ZERO, size), Color("#1a0a0c") if red else Color("#0a1018"))
	# ściana kabiny
	for i in 6:
		draw_rect(Rect2(c.x - 300 + i * 110, 0, 2, size.y), Color(1, 1, 1, 0.04))
	# kapsuła
	var glow := 0.5 + 0.5 * sin(t * 2.0)
	var gc := Color("#ff5a4a") if red else Color("#49e0d0")
	draw_rect(Rect2(c.x - 58, c.y - 112, 116, 224), Color("#59616c"))
	draw_rect(Rect2(c.x - 50, c.y - 104, 100, 208), Color(gc.r * 0.25, gc.g * 0.25, gc.b * 0.3 + 0.05))
	draw_rect(Rect2(c.x - 50, c.y - 104, 100, 208), Color(gc.r, gc.g, gc.b, 0.08 + 0.07 * glow))
	# sylwetka w środku
	var pal: Dictionary = PlayerS.PAL
	Pix.draw(self, PlayerS.BODY, pal, c + Vector2(-40, -84), 8.0)
	Pix.draw(self, PlayerS.LEGS_A, pal, c + Vector2(-40, 4), 8.0)
	draw_rect(Rect2(c.x - 50, c.y - 104, 100, 208), Color(gc.r, gc.g, gc.b, 0.16))
	draw_rect(Rect2(c.x - 42, c.y - 98, 6, 190), Color(1, 1, 1, 0.07))
	if alarm:
		# pęknięcia
		var k := Color(1, 1, 1, 0.8)
		draw_line(c + Vector2(20, -104), c + Vector2(2, -60), k, 2.0)
		draw_line(c + Vector2(2, -60), c + Vector2(26, -30), k, 2.0)
		draw_line(c + Vector2(2, -60), c + Vector2(-24, -44), k, 2.0)
		draw_line(c + Vector2(26, -30), c + Vector2(14, 10), k, 1.0)
		for i in 5:
			var sp := fmod(t * 2.0 + i * 0.21, 1.0)
			draw_rect(Rect2(c.x + 20 + sp * (30 + i * 9), c.y - 104 + sp * sp * 160.0, 2, 2), Color(1.0, 0.85, 0.4, 1.0 - sp))
	# monitor: zbyt regularny "puls"
	var mx := c.x + 90.0
	draw_rect(Rect2(mx, c.y - 40, 120, 50), Color(0.02, 0.05, 0.07))
	var prev := Vector2(mx + 4, c.y - 10)
	for i in 28:
		var ph := fmod(i * 0.25 + t * 1.5, 2.0)
		var yy := c.y - 10.0 - (14.0 if ph < 0.25 else 0.0)
		if alarm:
			yy += sin(i * 1.7 + t * 30.0) * 8.0
		var nx := Vector2(mx + 4 + i * 4, yy)
		draw_line(prev, nx, gc, 1.0)
		prev = nx


func _draw() -> void:
	var c := size * 0.5
	draw_rect(Rect2(Vector2.ZERO, size), Color("#05060d"))
	if t < 7.0:
		_stars(8.0)
		_ship(c + Vector2(-60 + t * 8.0, sin(t * 1.3) * 4.0), 2.0)
		cap("Sonda zwiadowcza GAŁĄZKA-7. Dwieście dwunasty rok lotu.", fade_in_out(0.5, 7.0))
	elif t < 13.0:
		_pod(c, false)
		cap("Ładunek: jedna jednostka. Stan: uśpienie.", fade_in_out(7.0, 13.0))
	elif t < 18.0:
		var shake := Vector2.ZERO
		if t > 16.0 and t < 17.2:
			shake = Vector2(randf_range(-6, 6), randf_range(-6, 6)) * (17.2 - t)
		_stars(8.0)
		var sp := c + Vector2(-4, 0) + shake
		_ship(sp, 2.0)
		if t < 16.0:
			var k := (t - 13.0) / 3.0
			var fp := sp + Vector2(6 + (1.0 - k) * 420.0, -4 - (1.0 - k) * 160.0)
			draw_rect(Rect2(fp.x, fp.y, 3, 3), Color("#c9a37a"))
			draw_line(fp, fp + Vector2(14, -5), Color(1, 1, 1, 0.3), 1.0)
		else:
			for i in 10:
				var a := i * 0.63
				var r := (t - 16.0) * (40.0 + i * 12.0)
				draw_rect(Rect2(sp.x + 6 + cos(a) * r, sp.y - 4 + sin(a) * r, 2, 2), Color(1.0, 0.8, 0.4, clampf(1.6 - (t - 16.0), 0.0, 1.0)))
			var fl := clampf(1.0 - (t - 16.0) * 3.0, 0.0, 1.0)
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, fl))
	elif t < 27.0:
		_pod(c + Vector2(-110, 0) + Vector2(randf_range(-1, 1), randf_range(-1, 1)), true)
		var y := c.y - 70.0
		for ln in NOA_LINES:
			var at: float = ln[0]
			if t >= at:
				var s: String = ln[1]
				var shown := s.substr(0, int((t - at) * 40.0))
				draw_string(font, Vector2(c.x + 30, y), shown, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#49e0d0"))
				y += 22.0
	elif t < 35.0:
		var k2 := (t - 27.0) / 8.0
		_stars(20.0)
		var pr := 40.0 + k2 * k2 * 260.0
		var pc := Vector2(c.x + 150 - k2 * 60.0, c.y + 30 + k2 * 120.0)
		draw_circle(pc, pr + 6.0, Color(0.3, 0.9, 0.8, 0.12))
		draw_circle(pc, pr, Color("#2b5a55"))
		draw_circle(pc + Vector2(-pr * 0.25, -pr * 0.2), pr * 0.45, Color("#3a3550"))
		draw_circle(pc + Vector2(pr * 0.35, pr * 0.1), pr * 0.3, Color("#6b5a4a"))
		draw_circle(pc + Vector2(pr * 0.05, pr * 0.5), pr * 0.28, Color("#2f3f6a"))
		draw_circle(pc + Vector2(pr * 0.3, pr * 0.3), pr * 1.0, Color(0, 0, 0, 0.25))
		_ship(Vector2(c.x - 200 + k2 * 220.0, c.y - 90 + k2 * 110.0), 2.0 - k2, true)
		cap("Planeta bez nazwy. Jedyna w zasięgu.", fade_in_out(27.5, 35.0))
	else:
		var k3 := t - 35.0
		if k3 < 3.0:
			draw_rect(Rect2(Vector2.ZERO, size), Color("#27504f").lerp(Color("#ffd9a0"), k3 / 3.0))
			for i in 30:
				var ly := fposmod(i * 37.0 + t * 900.0, size.y)
				draw_rect(Rect2(fposmod(i * 71.0, size.x), ly, 2, 40), Color(1, 1, 1, 0.5))
			_ship(c + Vector2(randf_range(-4, 4), randf_range(-4, 4)), 3.0, true)
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1, clampf((k3 - 2.2) * 1.4, 0.0, 1.0)))
		else:
			draw_rect(Rect2(Vector2.ZERO, size), Color(1, 1, 1).lerp(Color.BLACK, clampf((k3 - 3.0) * 1.2, 0.0, 1.0)))
			if k3 > 4.2:
				cap("ŁÓŻKO: Lądowanie zakończone. Jednostko, odezwij się.", clampf((k3 - 4.2) * 2.0, 0.0, 1.0))
	Icons.rich_r(self, font, size.x - 10, size.y - 24, "@ENT #fast", 8, 2.0, 0.45)
