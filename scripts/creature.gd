extends Node2D
## Lokalna fauna. "skoczek": za dnia niegroźny, atakuje tylko sprowokowany
## albo nocą. "cierniak": drapieżnik, pilnuje swojego terenu.

const Pix = preload("res://scripts/pix.gd")

const PAL_S := {"a": Color("#c9a0e0"), "e": Color("#1b1b26"), "f": Color("#8a64a8")}
const SKOCZEK := [
	"..aaaa..",
	".aaaaaa.",
	"aaeaaeaa",
	"aaaaaaaa",
	".aaaaaa.",
	".f....f.",
	"ff....ff",
]
const PAL_C := {"k": Color("#2a1420"), "r": Color("#8a2a3a"), "e": Color("#ffd35a"), "m": Color("#f0e8e0")}
const CIERNIAK := [
	"..k..k..k...",
	".kkkkkkkkk..",
	"rrrrrrrrrrr.",
	"rerrrrrrrrrr",
	"rrrrrrrrrrrr",
	"mmrrrrrrrrr.",
	".rrrrrrrrr..",
	".r..r..r..r.",
	".r..r..r..r.",
]

var world: Node
var kind := "skoczek"
var hp := 2
var speed := 45.0
var dmg := 6.0
var home := Vector2.ZERO
var target := Vector2.ZERO
var timer := 0.0
var atk_cd := 0.0
var kb := Vector2.ZERO
var provoked := false
var flash := 0.0
var face_left := true
var anim := 0.0
var growl_cd := 0.0
var aggro := false
var stun := 0.0


func setup(k: String, at: Vector2) -> void:
	kind = k
	position = at
	home = at
	target = at
	if kind == "cierniak":
		hp = 4
		speed = 60.0
		dmg = 12.0
	anim = randf() * 10.0


func tick(delta: float) -> void:
	anim += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	flash = maxf(0.0, flash - delta)
	growl_cd = maxf(0.0, growl_cd - delta)
	var p: Vector2 = world.player.position
	var d := position.distance_to(p)
	var fear := false
	if kind == "cierniak":
		var nose := 95.0
		if Game.has("herbal") and Game.herbs > 0:
			nose = 55.0
		if Game.knows("incense"):
			nose *= 0.5 * (2.0 - Game.ta("incense"))
		aggro = d < nose and position.distance_to(home) < 230.0
	else:
		aggro = (provoked or Game.is_night()) and d < 60.0
		if Game.bonded and not Game.wary and not provoked:
			aggro = false
		if Game.has("purge") and d < 70.0:
			aggro = false
			fear = true
	if aggro and world.safe_zone():
		aggro = false
	if stun > 0.0:
		stun -= delta
		aggro = false
	if kb.length() > 6.0:
		position = world.move(position, kb * delta)
		kb = kb.lerp(Vector2.ZERO, minf(1.0, 9.0 * delta))
	elif fear:
		_go((position - p).normalized(), speed * 1.3, delta)
	elif aggro:
		if kind == "cierniak" and growl_cd <= 0.0:
			growl_cd = 6.0
			Sfx.play("cierniak_growl", -4.0)
		_go((p - position).normalized(), speed, delta)
		if d < 11.0 and atk_cd <= 0.0:
			atk_cd = 1.2
			world.creature_hits_player(self)
	else:
		timer -= delta
		if timer <= 0.0:
			timer = randf_range(1.5, 4.5)
			target = home + Vector2(randf_range(-40, 40), randf_range(-40, 40))
		if position.distance_to(target) > 3.0:
			_go((target - position).normalized(), speed * 0.45, delta)
	queue_redraw()


func _go(dir: Vector2, sp: float, delta: float) -> void:
	position = world.move(position, dir * sp * delta)
	if absf(dir.x) > 0.2:
		face_left = dir.x < 0.0


func hit(amount: int, from: Vector2) -> void:
	hp -= amount
	provoked = true
	flash = 0.15
	kb = (position - from).normalized() * 230.0
	Sfx.play("hit_creature")


func _draw() -> void:
	var tint := Color(3, 3, 3) if flash > 0.0 else Color.WHITE
	if kind == "skoczek":
		var hop := absf(sin(anim * (7.0 if aggro else 3.0))) * 3.0
		draw_rect(Rect2(-4, -1, 8, 2), Color(0, 0, 0, 0.25))
		Pix.draw(self, SKOCZEK, PAL_S, Vector2(-4, -7 - hop), 1.0, face_left, tint)
	else:
		draw_rect(Rect2(-6, -1, 12, 3), Color(0, 0, 0, 0.3))
		var bob := sin(anim * 9.0) * 0.6 if aggro else 0.0
		Pix.draw(self, CIERNIAK, PAL_C, Vector2(-6, -9 + bob), 1.0, not face_left, tint)
