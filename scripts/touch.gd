extends Control
## Sterowanie dotykowe (telefon, tablet). Lewa połowa ekranu to drążek,
## po prawej przyciski akcji. Pojawia się tylko na urządzeniach z dotykiem.

const BTN := [
	# akcja, etykieta, pozycja od prawego dolnego rogu, wymagana umiejętność
	["interact", "hand", Vector2(-44, -44), ""],
	["dash", "dash", Vector2(-100, -36), "dash"],
	["attack", "strike", Vector2(-52, -100), "strike"],
	["crystal", "crystal", Vector2(-108, -92), ""],
	["scan", "scan", Vector2(-160, -40), "scan"],
	["repair", "wrench", Vector2(-160, -96), "repair"],
	["oil", "oil", Vector2(-212, -44), ""],
	["map", "map", Vector2(-92, 34), "map"],
	["journal", "journal", Vector2(-40, 34), ""],
]
const R := 22.0
const Icons = preload("res://scripts/icons.gd")

var font: Font
var stick_id := -1
var stick_origin := Vector2.ZERO
var stick_pos := Vector2.ZERO
var held: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	font = ThemeDB.fallback_font
	visible = DisplayServer.is_touchscreen_available()
	set_process_input(visible)


func _btn_pos(i: int) -> Vector2:
	var off: Vector2 = BTN[i][2]
	if off.y > 0.0:
		return Vector2(size.x + off.x, off.y + 30.0)
	return size + off


func _btn_ok(i: int) -> bool:
	var need: String = BTN[i][3]
	return need == "" or Game.has(need)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e: InputEventScreenTouch = event
		if e.pressed:
			for i in BTN.size():
				if _btn_ok(i) and e.position.distance_to(_btn_pos(i)) < R + 6.0:
					var act: String = BTN[i][0]
					held[e.index] = act
					Input.action_press(act)
					if act == "interact":
						Input.action_press("accept")
					return
			if e.position.x < size.x * 0.5 and stick_id == -1:
				stick_id = e.index
				stick_origin = e.position
				stick_pos = e.position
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


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if stick_id != -1:
		draw_circle(stick_origin, 36.0, Color(1, 1, 1, 0.08))
		draw_arc(stick_origin, 36.0, 0.0, TAU, 32, Color(1, 1, 1, 0.25), 1.5)
		draw_circle(stick_origin + (stick_pos - stick_origin).limit_length(36.0), 14.0, Color(0.29, 0.88, 0.82, 0.45))
	for i in BTN.size():
		if not _btn_ok(i):
			continue
		var p := _btn_pos(i)
		var on := held.values().has(BTN[i][0])
		draw_circle(p, R, Color(0.29, 0.88, 0.82, 0.35 if on else 0.14))
		draw_arc(p, R, 0.0, TAU, 28, Color(1, 1, 1, 0.35), 1.5)
		Icons.icon(self, BTN[i][1], p - Vector2(8, 8), 2.0, 0.9)
