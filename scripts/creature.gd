extends Node2D
## Fauna planety. Każdy gatunek ma własny charakter (tryb), siłę i łup.
##
## Tryby:
##   hunter    drapieżnik pilnujący terenu (cierniak)
##   night     groźny tylko nocą albo sprowokowany (skoczek, kąsacz)
##   swoop     uderza w dzień i odlatuje (szpon)
##   ambush    czeka w błocie i wodzie, nie wychodzi na suche (bagnik)
##   passive   nigdy nie atakuje, uderzony ucieka (ślimak, rogacz)
##   skittish  ucieka, gdy się podejdzie (pierzak)

const Pix = preload("res://scripts/pix.gd")

const KINDS := {
	"skoczek": {"hp": 2, "speed": 45.0, "dmg": 6.0, "mode": "night", "drops": {"meat": 1}},
	"cierniak": {"hp": 4, "speed": 60.0, "dmg": 12.0, "mode": "hunter", "drops": {"meat": 2, "hide": 1, "toxin": 1}},
	"slimak": {"hp": 2, "speed": 20.0, "dmg": 0.0, "mode": "passive", "drops": {"crystals": 2}},
	"szpon": {"hp": 2, "speed": 96.0, "dmg": 7.0, "mode": "swoop", "drops": {"meat": 1}},
	"bagnik": {"hp": 6, "speed": 40.0, "dmg": 15.0, "mode": "ambush", "drops": {"meat": 2, "hide": 2, "toxin": 1}},
	"kasacz": {"hp": 1, "speed": 80.0, "dmg": 4.0, "mode": "night", "drops": {"meat": 1}},
	"rogacz": {"hp": 8, "speed": 54.0, "dmg": 0.0, "mode": "passive", "drops": {"meat": 4, "hide": 2}},
	"pierzak": {"hp": 1, "speed": 112.0, "dmg": 0.0, "mode": "skittish", "drops": {"meat": 1}},
}

const SPRITES := {
	"skoczek": {"pal": {"a": Color("#c9a0e0"), "e": Color("#1b1b26"), "f": Color("#8a64a8")}, "rows": [
		"..aaaa..",
		".aaaaaa.",
		"aaeaaeaa",
		"aaaaaaaa",
		".aaaaaa.",
		".f....f.",
		"ff....ff",
	]},
	"cierniak": {"pal": {"k": Color("#2a1420"), "r": Color("#8a2a3a"), "e": Color("#ffd35a"), "m": Color("#f0e8e0")}, "rows": [
		"..k..k..k...",
		".kkkkkkkkk..",
		"rrrrrrrrrrr.",
		"rerrrrrrrrrr",
		"rrrrrrrrrrrr",
		"mmrrrrrrrrr.",
		".rrrrrrrrr..",
		".r..r..r..r.",
		".r..r..r..r.",
	]},
	"slimak": {"pal": {"l": Color("#6fb4dc"), "c": Color("#c8f4ff"), "e": Color("#d8c0a0"), "k": Color("#1b1b26")}, "rows": [
		"....ll.c..",
		"...lcll...",
		"..llllc...",
		"eeeeeee..k",
		"eeeeeeeeee",
		".eeeeeee..",
	]},
	"szpon": {"pal": {"k": Color("#3a2a5a"), "y": Color("#ffd35a"), "r": Color("#e0504a")}, "rows": [
		"kk......kk",
		".kkk..kkk.",
		"..kkyykk..",
		"...kkkk...",
		"....rr....",
		"...r..r...",
	]},
	"bagnik": {"pal": {"g": Color("#4a5a2e"), "y": Color("#ffd35a"), "m": Color("#f0e8e0")}, "rows": [
		"..gggggggg..",
		".ggygggggyg.",
		"gggggggggggg",
		"gmgmgmgmgggg",
		".gggggggggg.",
	]},
	"kasacz": {"pal": {"k": Color("#5a2a4a"), "e": Color("#ff5a4a")}, "rows": [
		".k...k.",
		"kkkkkkk",
		"kekkkek",
		".kkkkk.",
		".k.k.k.",
	]},
	"rogacz": {"pal": {"n": Color("#a07850"), "w": Color("#f0e0c0"), "k": Color("#1b1b26")}, "rows": [
		"w..........w..",
		".w........w...",
		".ww......ww...",
		"..nnnnnnnn....",
		".nnnnnnnnnnn..",
		"nknnnnnnnnnnn.",
		"nnnnnnnnnnnnn.",
		".nnnnnnnnnnn..",
		".n..n...n..n..",
		".n..n...n..n..",
	]},
	"pierzak": {"pal": {"l": Color("#9ad0e0"), "y": Color("#1b1b26"), "o": Color("#ffb04a")}, "rows": [
		"..ll....",
		".llly...",
		"llllll..",
		".llllll.",
		"..l..l..",
		"..o..o..",
	]},
}

var world: Node
var kind := "skoczek"
var mode := "night"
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
var netted := 0.0
# skutki ruchów ze zbrojowni
var wound := 0.0      # otwarta rana: trucizna i ogień działają podwójnie
var dot_quiet := false   # trucizna nie od bohatera (żywopłot): śmierć nie liczy się do Oczyszczania
var dot_n := 0        # pozostałe tyknięcia obrażeń w czasie
var dot_t := 0.0
var dot_dmg := 1
var burning := 0.0
var fear_t := 0.0     # ucieka (ogień, uderzony roślinożerca)
var retreat_t := 0.0  # szpon po ataku odlatuje
var sample_day := -1   # dzień ostatnio pobranej próbki
var tame := false     # oswojone: mieszka w zagrodzie, nie ucieka


func setup(k: String, at: Vector2) -> void:
	kind = k
	position = at
	home = at
	target = at
	var d: Dictionary = KINDS[k]
	hp = int(d["hp"])
	speed = float(d["speed"])
	dmg = float(d["dmg"])
	mode = d["mode"]
	anim = randf() * 10.0


func poison(ticks: int, per_tick: int) -> void:
	dot_quiet = false   # domyślnie truje bohater; żywopłot zaznacza swoje sam
	dot_n = maxi(dot_n, ticks)
	dot_dmg = maxi(dot_dmg, per_tick)
	dot_t = 0.8


func tick(delta: float) -> void:
	anim += delta
	atk_cd = maxf(0.0, atk_cd - delta)
	flash = maxf(0.0, flash - delta)
	growl_cd = maxf(0.0, growl_cd - delta)
	netted = maxf(0.0, netted - delta)
	wound = maxf(0.0, wound - delta)
	burning = maxf(0.0, burning - delta)
	fear_t = maxf(0.0, fear_t - delta)
	retreat_t = maxf(0.0, retreat_t - delta)
	if dot_n > 0:
		dot_t -= delta
		if dot_t <= 0.0:
			dot_t = 1.2
			dot_n -= 1
			hp -= dot_dmg
			flash = 0.12
			provoked = true
			if hp <= 0:
				if dot_quiet:
					world.pending_quiet.append(self)
				else:
					world.pending_kills.append(self)
				return
	var p: Vector2 = world.player.position
	var d := position.distance_to(p)
	var flee := fear_t > 0.0
	aggro = false
	match mode:
		"hunter":
			var nose := 95.0
			if Game.has("herbal") and Game.herbs > 0:
				nose = 55.0
			if Game.knows("incense"):
				nose *= 0.5 * (2.0 - Game.ta("incense"))
			if Game.knows("lamp") and Game.oil > 0 and Game.is_night():
				nose *= 0.75 * (2.0 - Game.tb("lamp"))
			if Game.meat > 0:
				nose *= 1.4  # świeże mięso czuć z daleka
			aggro = d < nose and position.distance_to(home) < 230.0
		"night":
			if kind == "kasacz":
				aggro = Game.is_night() and d < 92.0
				if Game.knows("lamp") and Game.oil > 0 and d < 70.0:
					aggro = false
					flee = true
			else:
				aggro = (provoked or Game.is_night()) and d < 60.0
				if Game.bonded and not Game.wary and not provoked:
					aggro = false
				if Game.knows("herd") and not provoked:
					aggro = false
				if Game.has("purge") and d < 70.0:
					aggro = false
					flee = true
		"swoop":
			if retreat_t > 0.0:
				flee = true
			else:
				aggro = (not Game.is_night() or provoked) and d < 120.0
		"ambush":
			aggro = d < 48.0 and world.is_wet(p)
		"skittish":
			if d < 56.0:
				flee = true
	if Game.knows("scent") and Game.pickle > 0 and not provoked:
		# zapach zalewy: drapieżnik musi podejść bardzo blisko, roślinożerca nie ucieka
		if aggro and d > 34.0 / Game.ta("scent"):
			aggro = false
		if (mode == "passive" or mode == "skittish") and fear_t <= 0.0:
			flee = false
	var calm: bool = Game.mist_t > 0.0 and d < Game.mist_r()
	if calm and flash > 0.0:
		calm = false  # uderzone budzi się ze spokoju
	if calm:
		# mgiełka: nie atakuje, nie ucieka, nie rusza się bez potrzeby
		aggro = false
		flee = false
		provoked = false
		fear_t = 0.0
		target = position
		timer = maxf(timer, 1.0)
	if tame:
		aggro = false
		flee = false
	if fear_t > 0.0:
		aggro = false
	if aggro and world.safe_zone():
		aggro = false
	if stun > 0.0:
		stun -= delta
		aggro = false
		if netted > 0.0:
			if world.on_screen(position):
				queue_redraw()
			return
	if kb.length() > 6.0:
		var before := position
		position = world.move(position, kb * delta)
		if position.distance_to(before) < kb.length() * delta * 0.4 and kb.length() > 120.0:
			# odrzucony o skałę: ogłuszenie
			stun = maxf(stun, 1.6)
			kb = Vector2.ZERO
		kb = kb.lerp(Vector2.ZERO, minf(1.0, 9.0 * delta))
	elif stun > 0.0:
		pass
	elif flee:
		_go((position - p).normalized(), speed * 1.25, delta)
	elif aggro:
		if kind == "cierniak" and growl_cd <= 0.0:
			growl_cd = 6.0
			Sfx.play("cierniak_growl", -4.0)
		_go((p - position).normalized(), speed, delta)
		if d < (13.0 if kind == "bagnik" else 11.0) and atk_cd <= 0.0:
			atk_cd = 1.2
			world.creature_hits_player(self)
			if mode == "swoop":
				retreat_t = 2.6
	elif kind == "kasacz" and not Game.is_night():
		pass  # za dnia śpi
	elif mode == "ambush":
		pass  # leży i czeka
	else:
		timer -= delta
		if timer <= 0.0:
			timer = randf_range(1.5, 4.5)
			target = home + Vector2(randf_range(-40, 40), randf_range(-40, 40))
		if position.distance_to(target) > 3.0:
			_go((target - position).normalized(), speed * 0.45, delta)
	if world.on_screen(position):
		queue_redraw()


func _go(dir: Vector2, sp: float, delta: float) -> void:
	var np: Vector2 = world.move(position, dir * sp * delta)
	if mode == "ambush" and not world.is_wet(np):
		return
	position = np
	if absf(dir.x) > 0.2:
		face_left = Game.to_screen(dir).x < 0.0


func hit(amount: int, from: Vector2) -> void:
	hp -= amount
	provoked = true
	flash = 0.15
	kb = (position - from).normalized() * 230.0
	if mode == "passive" or mode == "skittish":
		fear_t = 7.0
	Sfx.play("hit_creature")


func _draw() -> void:
	draw_set_transform(Vector2(0, -world.height_at(position)))  # stoi na wysokości terenu
	var tint := Color(3, 3, 3) if flash > 0.0 else Color.WHITE
	var sp: Dictionary = SPRITES[kind]
	var rows: Array = sp["rows"]
	var w: int = (rows[0] as String).length()
	var h: int = rows.size()
	var lift := 0.0
	match kind:
		"skoczek":
			lift = absf(sin(anim * (7.0 if aggro else 3.0))) * 3.0
		"szpon":
			lift = 9.0 + sin(anim * 6.0) * 2.0
		"pierzak":
			lift = 6.0 + absf(sin(anim * 9.0)) * 3.0 if fear_t > 0.0 or position.distance_to(world.player.position) < 56.0 else 0.0
		"kasacz":
			lift = absf(sin(anim * 11.0)) * 1.5 if aggro else 0.0
		"cierniak":
			lift = -sin(anim * 9.0) * 0.6 if aggro else 0.0
	world.shade(self, Rect2(-w * 0.5 + 1, -1, w - 2, 2), 0.28)
	if kind == "bagnik" and not aggro and stun <= 0.0 and wound <= 0.0:
		# udaje kłodę: widać tylko grzbiet
		draw_rect(Rect2(-6, -3, 12, 3), Color("#3d4a2e"))
		draw_rect(Rect2(-5, -4, 10, 1), Color("#52623c"))
		draw_rect(Rect2(-3, -3, 1, 1), Color(0.9, 0.8, 0.3, 0.5 + 0.5 * sin(anim * 0.7)))
	else:
		var flip := face_left
		if kind == "cierniak" or kind == "slimak" or kind == "bagnik" or kind == "rogacz" or kind == "pierzak":
			flip = not face_left
		Pix.draw(self, rows, sp["pal"], Vector2(-w * 0.5, -h - lift), 1.0, flip, tint, true)
	if kind == "slimak":
		draw_circle(Vector2(0, -5), 7.0, Color(0.4, 0.9, 1.0, 0.07 + 0.04 * sin(anim * 2.0)))
	if kind == "kasacz" and not Game.is_night() and not aggro:
		draw_rect(Rect2(2, -h - 4, 2, 1), Color(1, 1, 1, 0.6))
		draw_rect(Rect2(4, -h - 6, 3, 1), Color(1, 1, 1, 0.4))
	# skutki ruchów
	if wound > 0.0:
		draw_rect(Rect2(-2, -h * 0.6, 4, 1), Color("#ff3a3a"))
		draw_rect(Rect2(-1, -h * 0.6 + 1, 1, 2), Color("#c02020"))
	if dot_n > 0:
		for i in 3:
			var k := fmod(anim * 0.9 + i * 0.33, 1.0)
			draw_rect(Rect2(-4 + i * 4, -h - 2 - k * 8.0, 2, 2), Color(0.44, 0.82, 0.42, 1.0 - k))
	if burning > 0.0:
		for i in 4:
			var k2 := fmod(anim * 2.0 + i * 0.25, 1.0)
			draw_circle(Vector2(-4 + i * 3, -h * 0.5 - k2 * 9.0), 3.0 - k2 * 2.0, Color(1.0, 0.5 + k2 * 0.4, 0.15, 0.85 * (1.0 - k2)))
	if netted > 0.0:
		for i in 4:
			draw_line(Vector2(-8 + i * 5, -h - 2), Vector2(-8 + i * 5, 2), Color(0.9, 0.95, 1.0, 0.7), 1.0)
			draw_line(Vector2(-w * 0.5 - 1, -h + i * 4 - 1), Vector2(w * 0.5 + 1, -h + i * 4 - 1), Color(0.9, 0.95, 1.0, 0.7), 1.0)
	elif stun > 0.0:
		for i in 3:
			var sa := anim * 5.0 + i * 2.1
			draw_rect(Rect2(cos(sa) * 6.0 - 1, -h - 4 + sin(sa) * 2.0, 2, 2), Color("#ffd35a"))
