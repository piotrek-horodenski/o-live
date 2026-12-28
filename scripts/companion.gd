extends Node2D
## Reksio: lokalne stworzenie, które zainteresowało się dziwnym, chodzącym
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
var xp_t := 0.0
var fetch: Dictionary = {}
var fetch_cd := 3.0
var fetch_t := 0.0
var distract_cd := 0.0
var stay_pos := Vector2.ZERO
var carry := 0.0
# szukanie drogi: gdy prosta droga jest zamknięta, Reksio idzie kafel po kaflu dookoła przeszkody
var path: Array = []             # kolejne kafle do przejścia
var path_goal := Vector2i(-999, -999)
var path_age := 0.0
var stuck_t := 0.0
var no_path_t := 0.0             # jak długo nie ma żadnej drogi do celu
var skip_items: Dictionary = {}  # rzeczy, do których nie ma dojścia: numer -> do kiedy je omijać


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
			elif Game.play_time > 35.0 and not Game.wary:
				position = world.free_spot_near(p, 150.0)
				state = S.CURIOUS
				visible = true
				if Game.once("pestka_seen"):
					Game.say("Coś cię obserwuje. Małe, ciepłe, czworonożne... nie, sześcionożne. Nie wygląda groźnie.")
		S.CURIOUS:
			visible = true
			if Game.wary:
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
				_go_to(p, 32.0, delta)
			else:
				_bond(pl)
		S.FOLLOW:
			visible = true
			var lvl: int = Game.pet_level()
			var mode: String = "follow" if Game.wary else Game.pet_mode
			fetch_cd = maxf(0.0, fetch_cd - delta)
			distract_cd = maxf(0.0, distract_cd - delta)
			carry = maxf(0.0, carry - delta)
			xp_t += delta
			if xp_t > 20.0:
				xp_t = 0.0
				Game.pet_gain(1)
			if not fetch.is_empty():
				# aport: biegnie po upatrzoną rzecz
				fetch_t += delta
				var fp: Vector2 = fetch["pos"]
				if fetch["taken"] or fetch_t > 16.0 or no_path_t > 0.6:
					if not fetch["taken"]:
						skip_items[fetch["idx"]] = Game.play_time + 90.0   # nie ma dojścia: przez chwilę jej nie próbuje
					fetch = {}
					fetch_cd = 2.0
					no_path_t = 0.0
				elif position.distance_to(fp) < 8.0:
					world.take_item(fetch)
					fetch = {}
					fetch_cd = 1.2 if mode == "gather" else 3.0
					if Game.knows("collar"):
						fetch_cd *= 0.5 / Game.tb("collar")
					if Game.knows("pestka2"):
						fetch_cd *= 0.67 / Game.tb("pestka2")
					carry = 0.8
					if chirp_cd <= 0.0:
						chirp_cd = 6.0
						Sfx.play("pestka_chirp", -8.0)
				else:
					_go_to(fp, 128.0, delta, 2.0)   # po znalezisko nie idzie długim objazdem
			elif mode == "stay":
				if position.distance_to(stay_pos) > 6.0:
					_go_to(stay_pos, 70.0, delta)
			else:
				var keep := 62.0 if Game.wary else (46.0 if mode == "gather" else 22.0)
				if d > 420.0:
					position = world.free_spot_near(p, 40.0)
				elif d > keep:
					_go_to(p, 110.0 if d > 70.0 else 68.0, delta)
					if no_path_t > 1.5:
						# żadnej drogi (bohater na skale, w wykopie, za wodą): Reksio i tak do niego dociera
						position = world.free_spot_near(p, 18.0)
						no_path_t = 0.0
						path = []
				elif Game.wary and d < 40.0:
					_go((position - p).normalized(), 70.0, delta)
			if not Game.wary:
				_warn()
				if lvl >= 2 and fetch.is_empty() and fetch_cd <= 0.0 and mode != "stay":
					var reach := 190.0 if mode == "gather" else 78.0
					if Game.knows("collar"):
						reach *= 2.0 * Game.ta("collar")
					var found: Dictionary = world.fetchable_near(position if mode == "gather" else p, reach)
					if not found.is_empty() and float(skip_items.get(found["idx"], 0.0)) > Game.play_time:
						found = {}
						fetch_cd = 1.5
					if not found.is_empty():
						fetch = found
						fetch_t = 0.0
				if lvl >= 3 and distract_cd <= 0.0 and mode != "stay":
					for cr in world.creatures:
						if cr.aggro and cr.position.distance_to(p) < 92.0:
							# rzuca się na napastnika i ogłusza go na chwilę
							cr.stun = maxf(cr.stun, 1.6 + 0.3 * lvl)
							cr.flash = 0.25
							position = cr.position + Vector2(randf_range(-6, 6), 4)
							distract_cd = 11.0 - lvl
							fetch = {}
							Sfx.play("pestka_warn")
							if Game.once("pestka_distract"):
								Game.say("Reksio skoczył mu na łeb. Ma tupet odwrotnie proporcjonalny do masy.")
							break
				gift_t += delta
				var every := 35.0 / Game.ta("whistle") if Game.knows("whistle") else 75.0
				if gift_t > every:
					gift_t = 0.0
					Sfx.play("pestka_chirp")
					var n := 2 if (Game.knows("whistle") and randf() < 0.25 * Game.tb("whistle")) else 1
					if Game.jerky + Game.smoked > 0:
						# poczęstowana suszonym albo wędzonym mięsem przynosi więcej i szybciej się przywiązuje
						if Game.jerky > 0:
							Game.jerky -= 1
						else:
							Game.smoked -= 1
						n += 1
						Game.pet_gain(3)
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
						Game.say("Reksio położył ci coś pod nogami. Skąd wiedział, czego szukasz?")
	queue_redraw()


func guarding() -> bool:
	## Reksio pilnuje osady: stoi w trybie "pilnuje" niedaleko kapsuły.
	return state == S.FOLLOW and Game.bonded and not Game.wary and Game.pet_mode == "stay" and Game.pet_level() >= 2 and position.distance_to(world.crash) < 150.0


func _bond(pl: Node2D) -> void:
	pl.frozen = 1.6
	pl.hand_out = 2.5
	pl.face_left = Game.to_screen(position - pl.position).x < 0.0
	state = S.FOLLOW
	Game.bonded = true
	Sfx.play("pestka_chirp")
	Game.unlock("bond")
	Game.say("Nadaję mu oznaczenie F-1. Chyba że wolisz inaczej.")
	Game.say("Reksio. Niech będzie Reksio.", "O-LIVE")


func _warn() -> void:
	if warn_cd > 0.0:
		return
	for c in world.creatures:
		if c.kind == "cierniak" and c.position.distance_to(position) < 135.0:
			warn_cd = 14.0
			Sfx.play("pestka_warn")
			Game.say("Reksio jeży grzbiet i patrzy w jedną stronę. Coś tam jest.")
			return


func _route(here: Vector2i, goal: Vector2i, detour: float) -> Array:
	## Droga do celu. detour > 0: gdy objazd jest dużo dłuższy niż prosta droga
	## (ponad detour razy plus cztery kafle, albo ponad 30 kafli), Reksio uznaje,
	## że nie warto, i drogi "nie ma".
	var out: Array = world.find_path(here, goal, true)
	if detour > 0.0 and not out.is_empty():
		var straight := absi(goal.x - here.x) + absi(goal.y - here.y)
		if out.size() > 30 or float(out.size()) > straight * detour + 4.0:
			return []
	return out


func _go_to(target: Vector2, sp: float, delta: float, detour: float = 0.0) -> void:
	## Idzie do celu. Najpierw prosto; gdy coś zagradza drogę, szuka przejścia
	## dookoła i idzie nim kafel po kaflu. no_path_t rośnie, gdy przejścia nie ma.
	var ts: float = world.TS
	var here := Vector2i(int(floor(position.x / ts)), int(floor(position.y / ts)))
	var goal := Vector2i(int(floor(target.x / ts)), int(floor(target.y / ts)))
	path_age += delta
	if not path.is_empty():
		# cel się przesunął albo droga jest stara: policz od nowa
		if absi(goal.x - path_goal.x) + absi(goal.y - path_goal.y) > 2 or path_age > 3.0:
			path = _route(here, goal, detour)
			path_goal = goal
			path_age = 0.0
			if path.is_empty():
				no_path_t += 1.0   # objazd zrobił się za długi albo droga znikła
		while not path.is_empty() and (world.tpos(path[0]) as Vector2).distance_to(position) < 5.0:
			path.pop_front()
		if not path.is_empty():
			var before: Vector2 = position
			_go(((world.tpos(path[0]) as Vector2) - position).normalized(), sp, delta)
			if position.distance_to(before) < sp * delta * 0.2:
				stuck_t += delta
				if stuck_t > 0.5:
					path = []   # coś się zmieniło po drodze
					stuck_t = 0.0
			else:
				stuck_t = 0.0
			return
	var was: Vector2 = position
	_go((target - position).normalized(), sp, delta)
	if position.distance_to(was) >= sp * delta * 0.45:
		stuck_t = 0.0
		no_path_t = 0.0
		return
	stuck_t += delta
	if stuck_t < 0.25:
		return
	stuck_t = 0.0
	path = _route(here, goal, detour)
	path_goal = goal
	path_age = 0.0
	if path.is_empty():
		no_path_t += 0.25
	else:
		no_path_t = 0.0


func _go(dir: Vector2, sp: float, delta: float) -> void:
	world.pass_trees = true   # drzewa nie zatrzymują Reksia
	position = world.move(position, dir * sp * delta)
	world.pass_trees = false
	moving = true
	if absf(dir.x) > 0.2:
		face_left = Game.to_screen(dir).x < 0.0


func _draw() -> void:
	draw_set_transform(Vector2(0, -world.height_at(position)))  # stoi na wysokości terenu
	var night := Game.darkness()
	if night > 0.05:
		draw_circle(Vector2(0, -4), 16.0, Color(0.5, 1.0, 0.8, 0.10 * night))
		draw_circle(Vector2(0, -4), 9.0, Color(0.5, 1.0, 0.8, 0.12 * night))
	world.shade(self, Rect2(-5, -1, 10, 2), 0.25)
	var bob := 0.0
	if not moving:
		bob = roundf(sin(anim * 3.0) * 0.6)
	var at := Vector2(-6, -8 + bob)
	Pix.draw(self, BODY, PAL, at, 1.0, not face_left, Color.WHITE, true)
	var legs: Array = LEGS_A
	if moving and int(anim * 10.0) % 2 == 0:
		legs = LEGS_B
	Pix.draw(self, legs, PAL, at + Vector2(0, 6 - bob), 1.0, not face_left)
	if carry > 0.0:
		draw_rect(Rect2(-1, -14 - (0.8 - carry) * 8.0, 3, 3), Color(1.0, 0.9, 0.5, carry / 0.8))
	if state == S.FOLLOW and Game.pet_mode == "stay" and not Game.wary:
		draw_rect(Rect2(-7, 3, 14, 1), Color(0.49, 1.0, 0.82, 0.5))
	if state == S.CURIOUS and near_still > 0.5:
		# znak zaciekawienia
		draw_rect(Rect2(-1, -15, 2, 3), Color("#7dffd0"))
		draw_rect(Rect2(-1, -11, 2, 1), Color("#7dffd0"))
