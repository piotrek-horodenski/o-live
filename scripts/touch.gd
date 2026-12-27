extends Control
## Sterowanie dotykowe (telefon, tablet). W grze: lewa połowa ekranu to
## drążek, po prawej przyciski akcji. W menu, pauzie i na planszach: krzyżak
## po lewej oraz "zatwierdź" i "wróć" po prawej. Stuknięcie w wolne miejsce
## działa jak najechanie myszką: pokazuje podpis ikony albo wiedzę o rzeczy.
## Pojawia się tylko na urządzeniach z dotykiem.

const BTN := [
	# akcja, ikona, pozycja od prawego dolnego rogu (y > 0: od górnego), wymagana umiejętność albo odkrycie
	["interact", "hand", Vector2(-44, -44), ""],
	["dash", "dash", Vector2(-100, -36), "dash"],
	["attack", "strike", Vector2(-52, -100), "strike"],
	["crystal", "crystal", Vector2(-108, -92), ""],
	["scan", "scan", Vector2(-160, -40), "scan"],
	["repair", "wrench", Vector2(-160, -96), "repair"],
	["oil", "oil", Vector2(-212, -44), "?oil"],
	["throw", "sling", Vector2(-212, -100), "?throw"],
	["pet", "pestka", Vector2(-264, -44), "?pet"],
	["mist", "spirit", Vector2(-264, -100), "?mist"],
	["map", "map", Vector2(-92, 34), "map"],
	["journal", "journal", Vector2(-40, 34), ""],
	["tips", "scan", Vector2(-144, 34), ""],
	["pause", "pause", Vector2(-196, 34), ""],
	["view", "planet", Vector2(-248, 34), "?view"],
	["dig", "build", Vector2(-300, 34), "?dig"],
	["dirt", "dirt", Vector2(-352, 34), "?dig"],
	["jump", "dash", Vector2(-316, -44), "?jump"],
	["rot_r", "planet", Vector2(-316, -100), "?jump"],
]
const MENU := [
	# akcja, ikona, pozycja: x < 0 od prawej, x > 0 od lewej; zawsze od dołu
	["mv_u", "", Vector2(74, -118), -PI * 0.5],
	["mv_d", "", Vector2(74, -30), PI * 0.5],
	["mv_l", "", Vector2(30, -74), PI],
	["mv_r", "", Vector2(118, -74), 0.0],
	["accept", "check", Vector2(-50, -50), 0.0],
	["pause", "back", Vector2(-116, -40), 0.0],
	["scan", "exit", Vector2(-50, -116), 0.0],
]
const R := 22.0
const Icons = preload("res://scripts/icons.gd")

var font: Font
var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var held: Dictionary = {}
var point_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	visible = DisplayServer.is_touchscreen_available() or OS.has_feature("mobile")
	set_process_input(visible)


func menu_mode() -> bool:
	if Game.world == null or not is_instance_valid(Game.world):
		return true
	return Game.paused or Game.choice_open or Game.lab_open or Game.forge_open or Game.travel_open or Game.tune_open or Game.journal_open or Game.map_open


func _buttons() -> Array:
	## [akcja, ikona, pozycja na ekranie, obrót strzałki]
	var out: Array = []
	if menu_mode():
		for m in MENU:
			if m[0] == "scan" and not Game.paused:
				continue  # wyjście do menu głównego jest tylko w pauzie
			var off: Vector2 = m[2]
			out.append([m[0], m[1], Vector2((size.x if off.x < 0.0 else 0.0) + off.x, size.y + off.y), m[3]])
	else:
		for b in BTN:
			var need: String = b[3]
			if need == "?oil" and not Game.knows("oil"):
				continue
			if need == "?throw" and not (Game.knows("net") or Game.knows("sling") or Game.knows("stinkjar") or Game.knows("laser")):
				continue
			if need == "?pet" and not Game.bonded:
				continue
			if need == "?mist" and not Game.knows("mist"):
				continue
			if need == "?view" and not Game.knows("visor"):
				continue
			if need == "?dig" and not Game.knows("dig"):
				continue
			if need == "?jump" and not Game.iso():
				continue
			if need != "" and not need.begins_with("?") and not Game.has(need):
				continue
			var off2: Vector2 = b[2]
			out.append([b[0], b[1], Vector2(size.x + off2.x, off2.y + 30.0) if off2.y > 0.0 else size + off2, 0.0])
	return out


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed:
			for b in _buttons():
				if e.position.distance_to(b[2]) < R + 6.0:
					var act: String = b[0]
					held[e.index] = act
					Input.action_press(act)
					if act == "interact":
						Input.action_press("accept")
					return
			if e.position.x < size.x * 0.5 and stick_id == -1 and not menu_mode():
				stick_id = e.index
				stick_origin = e.position
				stick_pos = e.position
			else:
				# stuknięcie w wolne miejsce: jak najechanie kursorem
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
	elif event is InputEventScreenDrag:
		var d: InputEventScreenDrag = event
		if d.index == stick_id:
			stick_pos = d.position
			Game.touch_vec = ((stick_pos - stick_origin) / 36.0).limit_length(1.0)


func _process(delta: float) -> void:
	if point_t > 0.0:
		point_t -= delta
		if point_t <= 0.0:
			Game.touch_point = Vector2.INF
	if visible:
		if menu_mode() and stick_id != -1:
			stick_id = -1
			Game.touch_vec = Vector2.ZERO
		queue_redraw()


func _draw() -> void:
	if stick_id != -1:
		draw_circle(stick_origin, 36.0, Color(1, 1, 1, 0.08))
		draw_arc(stick_origin, 36.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 1.5)
		draw_circle(stick_origin + (stick_pos - stick_origin).limit_length(36.0), 14.0, Color(0.29, 0.88, 0.82, 0.45))
	for b in _buttons():
		var p: Vector2 = b[2]
		var on := held.values().has(b[0])
		draw_circle(p, R, Color(0.29, 0.88, 0.82, 0.4 if on else 0.2))
		draw_arc(p, R, 0.0, TAU, 28, Color(1, 1, 1, 0.45), 1.5)
		if b[1] == "":
			var dir := Vector2.from_angle(b[3])
			var side := dir.orthogonal()
			draw_colored_polygon(PackedVector2Array([p + dir * 10.0, p - dir * 6.0 + side * 9.0, p - dir * 6.0 - side * 9.0]), Color(1, 1, 1, 0.85))
		else:
			Icons.icon(self, b[1], p - Vector2(8, 8), 2.0, 0.9)
