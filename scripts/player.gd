extends Node2D
## Android O-LIVE. Pozycja węzła to punkt pod stopami.

const Pix = preload("res://scripts/pix.gd")

const PAL := {
	"h": Color("#2a2233"), "s": Color("#e8c9a8"), "e": Color("#1b1b26"),
	"w": Color("#d9e4ea"), "c": Color("#49e0d0"), "d": Color("#3d5a73"), "b": Color("#22303f"),
	"y": Color("#ffd35a"),
}
const BODY := [
	"...hhhh...",
	"..hhhhhh..",
	"..hsssss..",
	"..sesses..",
	"..ssssss..",
	"...ssss...",
	".wwwccwww.",
	"wwwwccwwww",
	"swwwwwwwws",
	"s.wwwwww.s",
	"..dddddd..",
]
# widok od tyłu: zamiast twarzy włosy, na plecach nie ma świecącego rdzenia
const BODY_BACK := [
	"...hhhh...",
	"..hhhhhh..",
	"..hhhhhh..",
	"..hhhhhh..",
	"..shhhhs..",
	"...ssss...",
	".wwwwwwww.",
	"wwwwddwwww",
	"swwwddwwws",
	"s.wwwwww.s",
	"..dddddd..",
]
const LEGS_A := ["..dd..dd..", "..dd..dd..", "..bb..bb.."]
const LEGS_B := ["..dd..dd..", ".dd....dd.", ".bb....bb."]
const LEGS_C := ["..dd..dd..", "...dddd...", "...bbbb..."]

var world: Node
var facing := Vector2.DOWN
var face_left := false
var screen_dx := 0.0
var moving := false
var walk_t := 0.0
var still_t := 0.0
var dash_t := 0.0
var jumps := 0        # ile odbić w tym skoku (podwójny skok pozwala na dwa)
var djump := false   # trwa drugie odbicie
var flying := false  # silniki odrzutowe trzymają bohatera w powietrzu
var fuel := 0.0      # ile sekund lotu zostało do lądowania
var jump_t := 0.0   # trwający skok (widok izometryczny)
const JUMP_TIME := 0.45
var dash_cd := 0.0
var dash_dir := Vector2.ZERO
var atk_t := 0.0
var atk_cd := 0.0
var frozen := 0.0
var invuln := 0.0
var hurt_flash := 0.0
var charging := false
var hand_out := 0.0
var auto_dir := Vector2.ZERO
var trail: Array = []


func tick(delta: float) -> void:
	dash_cd = maxf(0.0, dash_cd - delta)
	atk_cd = maxf(0.0, atk_cd - delta)
	atk_t = maxf(0.0, atk_t - delta)
	invuln = maxf(0.0, invuln - delta)
	hurt_flash = maxf(0.0, hurt_flash - delta)
	hand_out = maxf(0.0, hand_out - delta)
	jump_t = maxf(0.0, jump_t - delta)
	var dir := Vector2.ZERO
	if frozen > 0.0:
		frozen -= delta
	else:
		dir = Input.get_vector("mv_l", "mv_r", "mv_u", "mv_d")
		if Input.is_key_pressed(KEY_CTRL):
			dir = Vector2.ZERO  # Ctrl ze strzałkami obraca widok, nie rusza bohatera
		if Game.touch_vec.length() > 0.15:
			dir = Game.touch_vec
		# w widoku izometrycznym "w górę ekranu" to ukos w świecie
		screen_dx = dir.x
		dir = Game.to_world(dir)
		if auto_dir != Vector2.ZERO:
			dir = auto_dir
			screen_dx = Game.to_screen(dir).x
	if dash_t > 0.0:
		dash_t -= delta
		position = world.move(position, dash_dir * 260.0 * delta)
		trail.append(position)
		if trail.size() > 5:
			trail.pop_front()
		moving = true
	else:
		if trail.size() > 0:
			trail.pop_front()
		var sp := 72.0
		if Game.oil_t > 0.0:
			sp = 72.0 + 8.0 * Game.ta("oil")
		elif Game.knows("levplate"):
			sp = 72.0 + 7.0 * Game.ta("levplate")  # płyty z lewitu: nic nie spowalnia
		elif world.tile_at(position) == world.T.MUD or world.tile_at(position) == world.T.ACID or world.tile_at(position) == world.T.WATER:
			sp = 48.0 * (Game.ta("resin") if Game.knows("resin") else 1.0)
		if dir.length() > 0.1:
			dir = dir.limit_length(1.0)
			position = world.move(position, dir * sp * delta)
			facing = dir.normalized()
			if absf(screen_dx) > 0.1:
				face_left = screen_dx < 0.0
			moving = true
			still_t = 0.0
			walk_t += delta
		else:
			moving = false
			still_t += delta
		if frozen <= 0.0:
			if Input.is_action_just_pressed("dash") and Game.has("dash") and dash_cd <= 0.0:
				start_dash(facing)
			if Input.is_action_just_pressed("attack") and Game.has("strike") and atk_cd <= 0.0:
				start_attack()
	queue_redraw()


func start_dash(dir: Vector2) -> void:
	if dir == Vector2.ZERO:
		dir = Vector2.DOWN
	dash_dir = dir.normalized()
	dash_t = 0.18
	dash_cd = 0.8
	invuln = maxf(invuln, 0.35)
	if Game.oil_t > 0.0:
		dash_cd = 0.45
	else:
		Game.energy = maxf(0.0, Game.energy - 0.5)
	Sfx.play("dash")


func start_attack() -> void:
	atk_t = 0.22
	world.start_combo()


func body_now() -> Array:
	## W rzucie izometrycznym bohater idący w głąb ekranu pokazuje plecy.
	if Game.iso() and Game.to_screen(facing).y < -0.25:
		return BODY_BACK
	return BODY


func _draw() -> void:
	var hop := sin(PI * (1.0 - clampf(jump_t / JUMP_TIME, 0.0, 1.0))) * 13.0 if jump_t > 0.0 else 0.0
	if djump:
		hop += 5.0
	if flying:
		hop = 20.0 + sin(Time.get_ticks_msec() * 0.012) * 1.5
	if hop > 0.0:
		# cień zostaje na ziemi, bohater jest nad nim
		draw_set_transform(Vector2(0, -world.height_at(position)))
		draw_rect(Rect2(-4, 0, 8, 2), Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2(0, -world.height_at(position) - hop))  # stoi na wysokości terenu
	if flying or (djump and jump_t > JUMP_TIME * 0.6):
		# płomień z dysz pod stopami
		var fl := 3.0 + float(int(Time.get_ticks_msec() * 0.03) % 3)
		draw_rect(Rect2(-4, 13, 2, fl), Color("#ffb04a"))
		draw_rect(Rect2(2, 13, 2, fl), Color("#ffb04a"))
		draw_rect(Rect2(-4, 13, 2, 2), Color("#fff6d0"))
		draw_rect(Rect2(2, 13, 2, 2), Color("#fff6d0"))
	# cień
	draw_rect(Rect2(-5, -1, 10, 3), Color(0, 0, 0, 0.3))
	for i in trail.size():
		var tp: Vector2 = trail[i]
		_sprite(tp - position, Color(0.4, 1.0, 0.95, 0.12 + 0.08 * i))
	var tint := Color.WHITE
	if hurt_flash > 0.0:
		tint = Color(1.0, 0.45, 0.45)
	elif invuln > 0.0 and dash_t <= 0.0 and int(invuln * 20.0) % 2 == 0:
		tint = Color(1, 1, 1, 0.6)
	_sprite(Vector2.ZERO, tint)
	if Game.knows("parasol"):
		var bob := roundf(sin(Time.get_ticks_msec() * 0.003) * 1.5)
		var top := Vector2(0, -27 + bob)
		draw_line(Vector2(-3, -8), top + Vector2(-7, 2), Color(0.9, 0.95, 1.0, 0.55), 1.0)
		draw_line(Vector2(3, -8), top + Vector2(7, 2), Color(0.9, 0.95, 1.0, 0.55), 1.0)
		draw_line(Vector2(0, -13), top + Vector2(0, 2), Color(0.9, 0.95, 1.0, 0.4), 1.0)
		draw_colored_polygon(PackedVector2Array([top + Vector2(-11, 2), top + Vector2(-6, -2), top + Vector2(0, -4), top + Vector2(6, -2), top + Vector2(11, 2), top + Vector2(0, 0)]), Color("#c03a3a"))
		draw_line(top + Vector2(-10, 2), top + Vector2(10, 2), Color("#e0504a"), 1.0)
		draw_line(top + Vector2(0, -4), top + Vector2(0, 1), Color("#7dffd0"), 1.0)
		if Game.darkness() > 0.3:
			draw_circle(top, 13.0, Color(0.8, 0.85, 1.0, 0.07))
	if charging:
		# otwarte panele na barkach
		var pulse := 0.6 + 0.4 * sin(Time.get_ticks_msec() * 0.006)
		draw_rect(Rect2(-8, -9, 3, 2), PAL["y"])
		draw_rect(Rect2(5, -9, 3, 2), PAL["y"])
		draw_circle(Vector2(0, -8), 12.0, Color(1.0, 0.85, 0.35, 0.10 * pulse))
	if hand_out > 0.0:
		var hx := -9.0 if face_left else 6.0
		draw_rect(Rect2(hx, -6, 3, 2), PAL["s"])
	if atk_t > 0.0:
		var a := facing.angle()
		var k := 1.0 - atk_t / 0.22
		draw_arc(Vector2(0, -6), 15.0, a - 1.1 + k * 0.6, a + 0.2 + k * 0.9, 8, Color(1, 1, 1, 0.9 - k * 0.6), 2.5)


func _sprite(off: Vector2, tint: Color) -> void:
	var at := off + Vector2(-5, -14)
	var ol: bool = tint.a > 0.9
	Pix.draw(self, legs_now(), PAL, at + Vector2(0, 11), 1.0, face_left, tint, ol)
	Pix.draw(self, body_now(), PAL, at, 1.0, face_left, tint, ol)
	# mrugnięcie
	if ol and fmod(Time.get_ticks_msec() * 0.001, 3.7) < 0.12:
		draw_rect(Rect2(at.x + 2, at.y + 3, 6, 1), PAL["s"])
	Pix.draw(self, legs_now(), PAL, at + Vector2(0, 11), 1.0, face_left, tint)


func legs_now() -> Array:
	if moving and dash_t <= 0.0:
		return LEGS_B if int(walk_t * 8.0) % 2 == 0 else LEGS_C
	return LEGS_A
