extends Node2D
## Pestka: lokalne stworzenie, które zainteresowało się dziwnym, chodzącym
## osobnikiem. Najpierw obserwuje z daleka. Podejdzie, gdy gracz stanie
## spokojnie w pobliżu. Wtedy ciało androida samo wyciąga otwartą dłoń.

const Pix = preload("res://scripts/pix.gd")

const PAL := {
	"o": Color("#f0a04a"), "e": Color("#ffd9a0"), "y": Color("#1b1b26"),
	"t": Color("#fff0c0"), "g": Color("#7dffd0"), "l": Color("#b06a2a"),
}
const BODY := [
	".e.e........",
	".ooo......t.",
	"oyooooooo.tt",
	"ooooooooooot",
	".ogoogoogoo.",
	".oooooooooo.",
]
const LEGS_A := [".l..l..l....", ".l..l..l...."]
const LEGS_B := ["..l.l...l...", ".l...l.l...."]

enum S { HIDDEN, CURIOUS, APPROACH, FOLLOW }

var world: Node
var state: int = S.HIDDEN
var face_left := true
var moving := false
var anim := 0.0
var near_still := 0.0
var warn_cd := 0.0
var gift_t := 0.0
var chirp_cd := 0.0


func tick(delta: float) -> void:
	anim += delta
	warn_cd = maxf(0.0, warn_cd - delta)
	chirp_cd = maxf(0.0, chirp_cd - delta)
	var pl: Node2D = world.player
	var p: Vector2 = pl.position
	var d := position.distance_to(p)
	moving = false
	match state:
		S.HIDDEN:
			visible = false
			if Game.bonded:
				position = p + Vector2(20, 6)
				state = S.FOLLOW
			elif Game.play_time > 35.0 and not Game.has("purge"):
				position = world.free_spot_near(p, 150.0)
				state = S.CURIOUS
				visible = true
				if Game.once("pestka_seen"):
					Game.say("Coś cię obserwuje. Małe, ciepłe, czworonożne... nie, sześcionożne. Nie wygląda groźnie.")
		S.CURIOUS:
			visible = true
			if Game.has("purge"):
				_go((position - p).normalized(), 95.0, delta)
				if d > 400.0:
					state = S.HIDDEN
				return
			var need := 5.5 if Game.kills >= 2 else 3.0
			if d < 50.0 and pl.moving:
				_go((position - p).normalized(), 85.0, delta)
				near_still = 0.0
			elif d > 100.0:
				_go((p - position).normalized(), 70.0 if d < 240.0 else 110.0, delta)
			if d < 125.0 and not pl.moving:
				near_still += delta
				if near_still > need:
					state = S.APPROACH
			else:
				near_still = maxf(0.0, near_still - delta * 2.0)
			if d < 125.0 and Game.once("pestka_hint"):
				Game.say("Ucieka, kiedy podchodzisz. Może po prostu... stój spokojnie.")
		S.APPROACH:
			if pl.moving and d > 20.0:
				state = S.CURIOUS
				near_still = 0.0
			elif d > 15.0:
				_go((p - position).normalized(), 32.0, delta)
			else:
				_bond(pl)
		S.FOLLOW:
			visible = true
			var keep := 62.0 if Game.wary else 22.0
			if d > 420.0:
				position = world.free_spot_near(p, 40.0)
			elif d > keep:
				_go((p - position).normalized(), 110.0 if d > 70.0 else 68.0, delta)
			elif Game.wary and d < 40.0:
				_go((position - p).normalized(), 70.0, delta)
			if not Game.wary:
				_warn()
				gift_t += delta
				var every := 35.0 / Game.ta("whistle") if Game.knows("whistle") else 75.0
				if gift_t > every:
					gift_t = 0.0
					Sfx.play("pestka_chirp")
					var n := 2 if (Game.knows("whistle") and randf() < 0.25 * Game.tb("whistle")) else 1
					if Game.jerky > 0:
						# poczęstowana suszonym mięsem przynosi więcej
						Game.jerky -= 1
						n += 1
					var roll := randi() % 4 if Game.knows("whistle") else 0
					if roll == 1:
						Game.herbs += n
					elif roll == 2:
						Game.silk += n
					elif roll == 3 and Game.is_night():
						Game.shroom += n
					else:
						Game.crystals += n
					if Game.once("pestka_gift"):
						Game.say("Pestka położyła ci coś pod nogami. Skąd wiedziała, czego szukasz?")
	queue_redraw()


func _bond(pl: Node2D) -> void:
	pl.frozen = 1.6
	pl.hand_out = 2.5
	pl.face_left = position.x < pl.position.x
	state = S.FOLLOW
	Game.bonded = true
	Sfx.play("pestka_chirp")
	Game.unlock("bond")
	Game.say("Nadaję mu oznaczenie F-1. Chyba że wolisz inaczej.")
	Game.say("Pestka. Niech będzie Pestka.", "O-LIVE")


func _warn() -> void:
	if warn_cd > 0.0:
		return
	for c in world.creatures:
		if c.kind == "cierniak" and c.position.distance_to(position) < 135.0:
			warn_cd = 14.0
			Sfx.play("pestka_warn")
			Game.say("Pestka jeży grzbiet i patrzy w jedną stronę. Coś tam jest.")
			return


func _go(dir: Vector2, sp: float, delta: float) -> void:
	position = world.move(position, dir * sp * delta)
	moving = true
	if absf(dir.x) > 0.2:
		face_left = dir.x < 0.0


func _draw() -> void:
	var night := Game.darkness()
	if night > 0.05:
		draw_circle(Vector2(0, -4), 16.0, Color(0.5, 1.0, 0.8, 0.10 * night))
		draw_circle(Vector2(0, -4), 9.0, Color(0.5, 1.0, 0.8, 0.12 * night))
	draw_rect(Rect2(-5, -1, 10, 2), Color(0, 0, 0, 0.25))
	var bob := 0.0
	if not moving:
		bob = roundf(sin(anim * 3.0) * 0.6)
	var at := Vector2(-6, -8 + bob)
	Pix.draw(self, BODY, PAL, at, 1.0, not face_left, Color.WHITE, true)
	var legs: Array = LEGS_A
	if moving and int(anim * 10.0) % 2 == 0:
		legs = LEGS_B
	Pix.draw(self, legs, PAL, at + Vector2(0, 6 - bob), 1.0, not face_left)
	if state == S.CURIOUS and near_still > 0.5:
		# znak zaciekawienia
		draw_rect(Rect2(-1, -15, 2, 3), Color("#7dffd0"))
		draw_rect(Rect2(-1, -11, 2, 1), Color("#7dffd0"))
