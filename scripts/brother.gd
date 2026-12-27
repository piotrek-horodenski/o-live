extends Node2D
## Brat: duplikat androida złożony w Kolebce. Ma twarz bohatera, własne
## zajęcie i kombinezon w kolorze tego zajęcia. Krąży po osadzie.

const Pix = preload("res://scripts/pix.gd")
const PlayerS = preload("res://scripts/player.gd")
const Icons = preload("res://scripts/icons.gd")

var world: Node
var idx := 0
var home := Vector2.ZERO
var target := Vector2.ZERO
var timer := 0.0
var face_left := false
var moving := false
var anim := 0.0
var atk_cd := 0.0
var atk_fx := 0.0


func job() -> String:
	return Game.brothers[idx] if idx < Game.brothers.size() else "gather"


func tick(delta: float) -> void:
	anim += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	atk_fx = maxf(0.0, atk_fx - delta)
	if job() == "guard":
		# strażnik: rusza na napastnika w pobliżu osady i walczy wzorcem bohatera
		var foe: Node2D = null
		var fd := 130.0
		for c in world.creatures:
			if c.aggro or c.provoked:
				var dd: float = c.position.distance_to(home)
				if dd < fd and c.mode != "passive" and c.mode != "skittish":
					fd = dd
					foe = c
		if foe != null:
			var to: Vector2 = foe.position - position
			moving = true
			if to.length() > 13.0:
				position = world.move(position, to.normalized() * 86.0 * delta)
				face_left = Game.to_screen(to).x < 0.0
			elif atk_cd <= 0.0:
				atk_cd = 2.2
				atk_fx = 0.25
				world.brother_attack(self, foe)
			if world.on_screen(position):
				queue_redraw()
			return
	timer -= delta
	if timer <= 0.0:
		timer = randf_range(2.0, 5.0)
		target = home + Vector2(randf_range(-46, 46), randf_range(-34, 34))
	moving = position.distance_to(target) > 3.0
	if moving:
		var d := (target - position).normalized()
		position = world.move(position, d * 34.0 * delta)
		if absf(d.x) > 0.2:
			face_left = Game.to_screen(d).x < 0.0
	if world.on_screen(position):
		queue_redraw()


func _draw() -> void:
	draw_set_transform(Vector2(0, -world.height_at(position)))  # stoi na wysokości terenu
	var info: Dictionary = Game.JOB_INFO[job()]
	var suit := Color(info["col"] as String)
	var pal: Dictionary = PlayerS.PAL.duplicate()
	pal["w"] = suit.lightened(0.35)
	pal["c"] = suit
	pal["d"] = suit.darkened(0.45)
	draw_rect(Rect2(-5, -1, 10, 3), Color(0, 0, 0, 0.3))
	var at := Vector2(-5, -14)
	var legs: Array = PlayerS.LEGS_A
	if moving:
		legs = PlayerS.LEGS_B if int(anim * 7.0) % 2 == 0 else PlayerS.LEGS_C
	Pix.draw(self, legs, pal, at + Vector2(0, 11), 1.0, face_left, Color.WHITE, true)
	Pix.draw(self, PlayerS.BODY, pal, at, 1.0, face_left, Color.WHITE, true)
	if atk_fx > 0.0:
		draw_arc(Vector2(0, -6), 14.0, -1.0 if not face_left else 2.1, 1.0 if not face_left else 4.1, 8, Color(1, 1, 1, atk_fx * 3.5), 2.0)
	# znak zajęcia nad głową
	Icons.icon(self, info["icon"], Vector2(-4, -25 + roundf(sin(anim * 2.0) * 1.0)), 1.0, 0.9)
