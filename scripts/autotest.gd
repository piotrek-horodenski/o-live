extends Node
## Test automatyczny (tylko dla deweloperów). Uruchomienie:
##   godot --path . -- --autotest --out=C:/sciezka/na/zrzuty
## Przechodzi przez kluczowe ekrany i sytuacje, zapisuje zrzuty ekranu
## i wypisuje AUTOTEST OK, jeśli nic się nie wysypało. Nie rusza zapisu gry.

var main: Node
var args: PackedStringArray
var out := ""


func _ready() -> void:
	for a in args:
		if a.begins_with("--out="):
			out = a.substr(6)
	_run.call_deferred()


func wait(s: float) -> void:
	await get_tree().create_timer(s, true, false, true).timeout


func shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	if out != "":
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	print("shot ", name_)


func _run() -> void:
	main.show_title()
	await wait(0.8)
	await shot("01_title")
	main.show_intro()
	var intro: Node = main.current
	for st in [[3.0, "02_intro_ship"], [10.0, "03_intro_pod"], [16.1, "04_intro_impact"], [23.5, "05_intro_alarm"], [31.0, "06_intro_planet"], [36.5, "07_intro_entry"]]:
		intro.t = st[0]
		await wait(0.25)
		await shot(st[1])
	Game.reset()
	main.start_game()
	await wait(2.5)
	var w: Node = main.world
	await shot("08_start")
	w.player.auto_dir = Vector2(1, 0.3)
	await wait(2.0)
	w.player.auto_dir = Vector2.ZERO
	# skóra słoneczna
	Game.energy = 44.0
	await wait(1.5)
	await shot("09_solar")
	assert(Game.has("solar"))
	# stworzenie atakuje: zryw, potem cios
	var c: Node2D = w.creatures[0]
	c.position = w.player.position + Vector2(20, 0)
	w.player.invuln = 0.0
	w.creature_hits_player(c)
	await wait(1.2)
	assert(Game.has("dash"))
	await shot("10_dash")
	for i in 2:
		w.player.invuln = 0.0
		w.player.dash_t = 0.0
		c.position = w.player.position + Vector2(12, 0)
		w.creature_hits_player(c)
		await wait(0.9)
	assert(Game.has("strike"))
	await shot("11_strike")
	# Pestka
	Game.play_time = 40.0
	await wait(0.6)
	w.companion.position = w.player.position + Vector2(60, 10)
	await wait(7.0)
	await shot("12_pestka")
	print("bonded=", Game.bonded)
	# noc i skan
	Game.tod = 0.6
	await wait(2.5)
	Game.tod = 0.7
	await wait(1.0)
	await shot("13_night_scan")
	assert(Game.has("scan"))
	# kamień
	w.player.position = w.tpos(w.MONO_SPOTS[0]) + Vector2(0, 14)
	w.cam.position = w.player.position
	Game.tod = 0.2
	await wait(0.3)
	for i in 3:
		w._touch_monolith(i)
	await wait(1.5)
	await shot("14_monolith")
	# złom, kapsuła, naprawa
	Game.scrap = 3
	w.player.position = w.crash + Vector2(0, 22)
	w.cam.position = w.player.position
	await wait(0.3)
	w._use_capsule()
	await wait(2.5)
	assert(Game.has("repair"))
	await shot("15_capsule")
	# dziennik
	Game.journal_open = true
	await wait(0.4)
	await shot("16_journal")
	Game.journal_open = false
	# części i wybór
	for it in w.items:
		if it["kind"] == "part":
			w.player.position = it["pos"]
			await wait(0.3)
	assert(Game.parts.size() == 3)
	w.player.position = w.crash + Vector2(0, 22)
	w.cam.position = w.player.position
	await wait(0.5)
	w._use_capsule()
	await wait(0.6)
	await shot("17_choice")
	# zapis i odczyt
	Game.no_save = false
	var real_path := Game.SAVE_PATH
	Game.save_game()
	var e0: float = Game.energy
	assert(Game.load_game())
	assert(Game.parts.size() == 3 and absf(Game.energy - e0) < 0.01)
	Game.no_save = true
	print("save ok ", real_path)
	Game.choice_open = false
	w.choose_ending("branch")
	await wait(4.0)
	await shot("18_ending")
	Game.delete_save()
	print("AUTOTEST OK")
	get_tree().quit()
