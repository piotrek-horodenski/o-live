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
	if out == "":
		await get_tree().process_frame
		return
	await RenderingServer.frame_post_draw
	if out != "":
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [out, name_])
	print("shot ", name_)


func _run() -> void:
	if args.has("--shots"):
		# krótki przegląd wyglądu (kilka sekund): ekran gry, pracownia, zbrojownia
		Game.quick_start()
		Game.planet_seed = 4242
		main.start_game()
		await wait(1.0)
		var sw: Node = main.world
		var hud: Node = main.ui.get_child(0)
		Game.msg_queue.clear()
		Game.say("Planeta bez nazwy. Tyle widziałom, spadając. Na razie umiesz chodzić. Reszta sama się znajdzie.")
		Game.built = ["still", "garden", "shelter", "dryer", "lab", "forge"]
		Game.meat = 2
		Game.hide = 1
		Game.toxin = 3
		Game.flags["had_toxin"] = true
		Game.pet_xp = 20
		Game.known = ["oil", "cooler"]
		Game.oil = 2
		await wait(2.5)
		await shot("s1_hud")
		sw.player.position = sw.crash + sw.SITE_OFFS["lab"] + Vector2(0, 12)
		sw.cam.position = sw.player.position
		Game.lab_open = true
		hud.tsel = "leaf"
		await wait(1.2)
		await shot("s2_lab")
		Game.lab_open = false
		Game.combo = ["leap", "cut", "toxin"]
		Game.forge_open = true
		hud.fsel = 4
		await wait(0.6)
		await shot("s3_forge")
		Game.forge_open = false
		var skills_keep: Dictionary = Game.skills.duplicate()
		Game.skills.erase("map")
		Game.flags["homing"] = true
		var keep_pos: Vector2 = sw.player.position
		sw.player.position = sw.crash + Vector2(260, -170)
		sw.cam.position = sw.player.position
		await wait(0.6)
		await shot("s5b_home_arrow")
		sw.player.position = keep_pos
		sw.cam.position = keep_pos
		Game.skills = skills_keep
		var kn: Array = Game.known.duplicate()
		if not Game.known.has("parasol"):
			Game.known.append("parasol")
		for fl in [false, true]:
			sw.player.facing = Vector2(-1, 0) if fl else Vector2(1, 0)
			if "face_left" in sw.player:
				sw.player.face_left = fl
			sw.player.queue_redraw()
			await wait(0.3)
			await shot("s5d_flip_%d" % int(fl))
		Game.known = kn
		Game.say("Próba komunikatu u góry ekranu. Idziesz w dół, więc tekst nie zasłania drogi przed tobą.")
		Game.msg_top = true
		await wait(1.6)
		await shot("s5e_msg_top")
		Game.msg_top = false
		Game.paused = true
		await wait(0.4)
		await shot("s5c_pause")
		Game.paused = false
		Game.research_id = "oil"
		Game.tune_open = true
		await wait(0.5)
		await shot("s6_tune")
		Game.tune_open = false
		Game.research_id = ""
		Game.flags["answered"] = true
		Game.brothers = ["gather", "guard"]
		sw._spawn_brother(0)
		sw._spawn_brother(1)
		Game.built.append("cradle")
		Game.choice_open = true
		await wait(0.5)
		await shot("s7_capsule_menu")
		Game.choice_open = false
		Game.travel_open = true
		await wait(0.5)
		await shot("s8_travel")
		Game.travel_open = false
		sw.player.position = sw.crash + sw.SITE_OFFS["cradle"] + Vector2(-10, 34)
		sw.cam.position = sw.player.position
		Game.silk = 104
		Game.shroom = 34
		Game.fruit = 2
		Game.spirit = 20
		Game.pickle = 75
		Game.oil = 112
		Game.jerky = 55
		Game.smoked = 149
		Game.leather = 96
		Game.toxin = 51
		Game.stone = 95
		for kid2 in ["oil", "alembic", "pickle", "panels"]:
			if not Game.known.has(kid2):
				Game.known.append(kid2)
		await wait(1.0)
		await shot("s9_brothers")
		for tn in main.ui.get_children():
			if "more_open" in tn and tn.visible:
				tn.more_open = true
				await wait(0.3)
				await shot("s9b_touch_more")
				tn.more_open = false
				Game.paused = true
				await wait(0.3)
				await shot("s9c_touch_pause")
				Game.paused = false
		sw.look_to = Vector2.ZERO
		sw.look = Vector2.ZERO
		Game.known.append("visor")
		Game.iso_pref = true
		Game.msg_queue.clear()
		main.ui.get_child(0).cur = {}
		await wait(0.8)
		await shot("s11_iso")
		# osada z widoczną automatyzacją i dronami zbieraczami
		for kid9 in ["autocollect", "autocraft", "autoqueue", "drone", "dronefab", "harvestdrone", "warp"]:
			if not Game.known.has(kid9):
				Game.known.append(kid9)
		var keep_sp: Vector2 = sw.player.position
		sw.player.position = sw.crash + Vector2(-30, 40)
		sw.cam.position = sw.player.position
		await wait(1.2)
		await shot("s11b_auto_iso")
		Game.iso_pref = false
		await wait(0.8)
		await shot("s11c_auto_top")
		Game.iso_pref = true
		# widok 3D: oczami androida i z drona
		Game.known.append("eyes")
		Game.msg_queue.clear()
		main.ui.get_child(0).cur = {}
		Game.cam3d = 2
		Game.yaw3d = 0.6
		sw.v3.yaw_to = 0.6
		await wait(2.5)
		await shot("s16_eyes")
		sw.v3.yaw_to = 2.4
		Game.yaw3d = 2.4
		await wait(1.0)
		await shot("s16b_eyes2")
		Game.cam3d = 1
		await wait(1.5)
		await shot("s16c_drone")
		sw.v3.yaw_to = -0.9
		await wait(1.5)
		await shot("s16d_drone2")
		Game.cam3d = 0
		Game.known.erase("eyes")
		await wait(0.4)
		Game.known.erase("harvestdrone")
		Game.known.erase("warp")
		sw.player.position = keep_sp
		await wait(0.5)
		Game.say("Skoro pamięć da się wgrać, da się też patrzeć cudzymi oczami. Bracia są zbudowani tak samo jak ty. Klawisz N: wybierasz brata z listy i przez półtorej minuty sterujesz nim jak sobą: możesz coś zebrać, zbudować albo zbadać. Potem wracasz do własnego ciała.", "O-LIVE")
		for rk3 in [2, 3, 5]:
			Game.iso_rot = rk3
			sw.player.facing = Vector2(-1, -1).normalized() if rk3 == 2 else Vector2(1, 0)
			await wait(1.3)
			await shot("s11_r%d" % rk3)
		Game.iso_rot = 0
		Game.msg_queue.clear()
		main.ui.get_child(0).cur = {}
		sw.player.position = sw.crash + Vector2(150, -120)
		sw.cam.position = sw.player.position
		await wait(0.8)
		Game.msg_queue.clear()
		main.ui.get_child(0).cur = {}
		await wait(0.2)
		await shot("s12_iso_rocks")
		Game.compass_globe = true
		await wait(0.4)
		await shot("s12b_globe")
		Game.compass_globe = false
		Game.iso_turn = -PI / 8.0   # w połowie obrotu: litery mają być w położeniu pośrednim
		await wait(0.2)
		await shot("s12c_compass_mid")
		Game.iso_turn = 0.0
		var pc2 := Vector2i(int(sw.player.position.x / sw.TS), int(sw.player.position.y / sw.TS))
		for dv2 in [Vector2i(0, 0), Vector2i(0, 0), Vector2i(1, 0), Vector2i(0, 1)]:
			if sw.diggable(pc2 + dv2):
				sw._shift_level(pc2 + dv2, -1)
		for dv3 in [Vector2i(-1, 0), Vector2i(-1, 0), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(-2, 0)]:
			if sw.diggable(pc2 + dv3):
				sw._shift_level(pc2 + dv3, 1)
		Game.dirt = 2
		Game.known.append("dig")
		sw.player.jump_t = 0.22
		await wait(0.05)
		await shot("s13_dig_jump")
		for rk2 in [1, 2, 3]:
			Game.iso_rot = rk2
			await wait(0.5)
			await shot("s14_rot%d" % rk2)
		Game.iso_rot = 0
		# bohater za skałą i za drzewem: zasłaniają go i robią się półprzezroczyste
		await wait(0.3)
		for want in [sw.T.ROCK, sw.T.TREE]:
			var found_c := Vector2i(-1, -1)
			for ty3 in range(sw.CRASH_T.y - 30, sw.CRASH_T.y + 30):
				for tx3 in range(sw.CRASH_T.x - 40, sw.CRASH_T.x + 40):
					if found_c.x < 0 and sw.tiles[ty3 * sw.W + tx3] == want and not sw._is_block(sw.tiles[(ty3 - 1) * sw.W + tx3 - 1]) and not sw._is_block(sw.tiles[(ty3 - 1) * sw.W + tx3]) and not sw._is_block(sw.tiles[ty3 * sw.W + tx3 - 1]):
						found_c = Vector2i(tx3, ty3)
			if found_c.x >= 0:
				sw.player.position = sw.tpos(found_c + Vector2i(-1, -1)) + Vector2(3, 3)
				sw.cam.position = sw.player.position
				await wait(0.9)
				await shot("s15_behind_%d" % want)
		Game.dug.clear()
		Game.known.erase("dig")
		Game.known.erase("visor")
		await wait(0.3)
		for cr in sw.creatures:
			if ["szpon", "bagnik", "kasacz", "rogacz", "pierzak"].has(cr.kind):
				cr.position = sw.player.position + Vector2(randf_range(-110, 110), randf_range(-60, 70))
		await wait(0.5)
		await shot("s4_creatures")
		# podziemia z dronami
		for kid in ["shaft", "drone", "dronefab", "strikedrone"]:
			if not Game.known.has(kid):
				Game.known.append(kid)
		Game.no_save = true
		sw.travel_pick("go:%d" % Game.REGION_UNDER)
		await wait(1.4)
		Game.msg_queue.clear()
		main.ui.get_child(0).cur = {}
		main.world.player.position = main.world.crash + Vector2(40, 30)
		main.world.cam.position = main.world.player.position
		await wait(0.6)
		await shot("s10_underground")
		# nowy gracz: klawisz E przy kapsule bez złomu
		Game.reset()
		Game.planet_seed = 4242
		main.start_game()
		await wait(1.2)
		Game.msg_queue.clear()
		main.ui.get_child(0).cur = {}
		main.world.player.position = main.world.crash + Vector2(0, 22)
		await wait(0.4)
		main.world.force_press = true
		await wait(0.12)
		await shot("s5_deny")
		get_tree().quit()
		return
	if args.has("--dump"):
		# zrzut danych gry do pliku: z niego powstaje dokumentacja drzewa rozwoju
		var Icons = load("res://scripts/icons.gd")
		var pal := {}
		for k in Icons.PAL:
			pal[k] = "#" + (Icons.PAL[k] as Color).to_html(false)
		var paths := {}
		for k in Game.PATH_COL:
			paths[k] = "#" + (Game.PATH_COL[k] as Color).to_html(false)
		var pos := {}
		for k in Game.TREE_POS:
			pos[k] = [Game.TREE_POS[k].x, Game.TREE_POS[k].y]
		# klawisze wprost z mapy sterowania gry
		var keys := {}
		for an in InputMap.get_actions():
			if str(an).begins_with("ui_"):
				continue
			var ks: Array = []
			for ev in InputMap.action_get_events(an):
				if ev is InputEventKey:
					ks.append(OS.get_keycode_string((ev as InputEventKey).physical_keycode))
			keys[str(an)] = ks
		var data := {
			"icon_names": Game.ICON_NAMES, "fragments": Game.FRAGMENTS, "fragment_order": Game.FRAGMENT_ORDER,
			"endings": Game.ENDINGS, "lore": Game.LORE, "kinds": load("res://scripts/creature.gd").KINDS,
			"livestock_gives": Game.LIVESTOCK_GIVES, "keys": keys, "touch_more": load("res://scripts/touch.gd").MORE,
			"idle": Game.IDLE, "doubts": Game.DOUBTS, "disaster_lines": Game.DISASTER_LINES,
			"consts": {"day_len": Game.DAY_LEN, "water_cap": Game.WATER_CAP, "dirt_max": Game.DIRT_MAX, "livestock_max": Game.LIVESTOCK_MAX,
				"maint_min": Game.MAINT_MIN_DAYS, "maint_max": Game.MAINT_MAX_DAYS, "oil_time": Game.OIL_TIME, "mist_time": Game.MIST_TIME, "combo_max": Game.COMBO_MAX},
			"research": Game.RESEARCH, "order": Game.RESEARCH_ORDER, "pos": pos, "paths": paths, "axes": Game.TUNE_AXES,
			"moves": Game.MOVES, "move_order": Game.MOVE_ORDER, "skills": Game.SKILLS, "skill_order": Game.SKILL_ORDER,
			"skill_icon": Game.SKILL_ICON, "pet_perks": Game.PET_PERKS, "pet_levels": Game.PET_LEVELS, "pet_modes": Game.PET_MODES,
			"structs": Game.STRUCTS, "maint": Game.MAINT, "res": Game.RES_NAMES, "herbs": Game.HERBS,
			"tune_words": Game.TUNE_WORDS, "jobs": Game.JOB_INFO, "job_order": Game.JOBS, "brother_cost": Game.BROTHER_COST, "brother_max": Game.BROTHER_MAX,
			"colony_cost": Game.COLONY_COST, "travel_cost": Game.TRAVEL_COST, "region_count": Game.REGION_COUNT, "biome_names": Game.BIOME_NAMES,
			"art": Icons.ART, "art16": Icons.ART16, "pal": pal, "alias": Icons.ALIAS, "tune_step": Game.TUNE_STEP,
		}
		var f := FileAccess.open(out + "/game_data.json", FileAccess.WRITE)
		f.store_string(JSON.stringify(data))
		f.close()
		print("dumped")
		get_tree().quit()
		return
	if args.has("--maps"):
		# podgląd generatora: pełne mapy kilku planet zapisane jako obrazki
		for sd in [11, 222, 3333, 44444, 555555, 808]:
			Game.reset()
			Game.planet_seed = sd
			main.start_game()
			await wait(0.3)
			var mw: Node = main.world
			mw.explored.fill(1)
			var img: Image = mw.map_image()
			img.resize(mw.W * 4, mw.H * 4, Image.INTERPOLATE_NEAREST)
			img.save_png("%s/map_%d.png" % [out, sd])
			print("map ", sd, " ", Game.biomes)
		get_tree().quit()
		return
	main.show_title()
	await wait(0.8)
	await shot("01_title")
	# szybki start: od razu drugi etap
	Game.quick_start()
	main.start_game()
	await wait(1.5)
	assert(Game.has("map") and Game.parts.size() == 3 and main.world.tile_at(main.world.tpos(Vector2i(80, 24))) == main.world.T.DUST)
	await shot("01b_quickstart")
	# wyjście z gry do menu
	main.world.quit_to_menu.emit()
	await wait(0.4)
	assert(main.world == null)
	# generator: różne ziarna dają różne planety, a wszystko jest osiągalne
	var seen_biomes: Dictionary = {}
	for sd in [11, 222, 3333, 44444, 555555, 6, 77, 808]:
		Game.reset()
		Game.planet_seed = sd
		main.start_game()
		await wait(0.35)
		var bad: Array = main.world.unreachable()
		if bad.size() > 0:
			print("UNREACHABLE seed ", sd, " ", bad)
		assert(bad.is_empty())
		seen_biomes[str(Game.biomes)] = true
		assert(main.world.creatures.size() > 40)
	print("planets: ", seen_biomes.size(), " different biome layouts of 8")
	assert(seen_biomes.size() >= 6)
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
	# klawisz, który jeszcze nic nie da: widać wciśnięcie i powód
	await go(w, w.crash + Vector2(0, 22))
	await press("interact")
	assert(Game.why_t > 3.0 and Game.why.contains("złomu"))
	await shot("08b_deny")
	Game.why_t = 0.0
	await go(w, w.crash + Vector2(0, 140))
	await press("interact")
	assert(Game.why != "")
	w.asleep("Zryw")
	assert(Game.why.contains("Zryw"))
	Game.why_t = 0.0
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
	# Reksio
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
	Game.integrity = 30.0
	main.ui.get_child(0).glitch_cd = 0.0
	await wait(0.22)
	await shot("16b_glitch")
	Game.integrity = 100.0
	Game.journal_open = false
	# części i nadajnik
	for it in w.items:
		if it["kind"] == "part":
			w.player.position = it["pos"]
			await wait(0.3)
	assert(Game.parts.size() == 3)
	await go(w, w.crash + Vector2(0, 22))
	w._use_capsule()
	await wait(0.6)
	await shot("17_choice")
	w.choose_ending("land")
	assert(Game.message == "land" and Game.signal_pct() == 10)
	await wait(1.0)
	assert(Game.has("map") and w.tile_at(w.tpos(Vector2i(80, 24))) == w.T.DUST)
	Game.map_open = true
	await wait(1.2)
	await shot("17b_map")
	Game.map_open = false
	# woda
	await go(w, w.tpos(w.POND_SPOTS[0]))
	await press("interact")
	await wait(2.0)
	assert(Game.has("filter") and Game.water == 1)
	for i in 3:
		await press("interact")
	assert(Game.water == 4)
	await shot("18_water")
	# ziele
	Game.herbs = 2
	for it in w.items:
		if it["kind"] == "herb" and not it["taken"]:
			await go(w, it["pos"])
			break
	await wait(2.0)
	assert(Game.has("herbal"))
	# wiedza: ziele odsłania wpisy stopniowo
	assert(Game.tip == "herb" or Game.tip == "" or Game.LORE.has(Game.tip))
	assert(not Game.lore_ok("x:herb:3"))
	Game.gain("herb", 2)
	assert(Game.lore_ok("x:herb:3") and not Game.lore_ok("x:herb:8"))
	Game.gain("herb", 6)
	assert(Game.lore_ok("x:herb:8") and Game.lore_progress("x:herb:14").begins_with("#herb"))
	for it in w.items:
		if it["kind"] == "herb" and not it["taken"]:
			await go(w, it["pos"] + Vector2(14, 0))
			break
	await wait(0.6)
	assert(Game.tip != "" and Game.LORE.has(Game.tip))
	assert(Game.icon_name("energy") != "" and Game.icon_name("oil").begins_with("Oliwa") and Game.icon_name("cut").begins_with("Ruch"))
	assert(not Game.tips_on)
	await shot("18b_tooltip")
	# budowa osady
	Game.scrap = 20
	Game.crystals = 20
	Game.stone = 20
	Game.herbs = 10
	Game.water = 6
	await wait(4.5)
	assert(Game.has("method"))
	for sid in Game.STRUCT_ORDER:
		await go(w, w.crash + w.SITE_OFFS[sid] + Vector2(0, 12))
		await wait(2.2)
		assert(Game.has("build"))
		await press("interact")
		await wait(1.8)
		assert(Game.built.has(sid))
	assert(Game.readiness() == 100 and Game.fragments.has("f_ready"))
	await go(w, w.crash + Vector2(-10, 40))
	await wait(1.0)
	await shot("19_settlement")
	# pracownia i badania
	assert(Game.has("method"))
	await go(w, w.crash + w.SITE_OFFS["lab"] + Vector2(0, 12))
	await wait(0.5)
	await press("interact")
	await wait(1.8)
	assert(Game.built.has("lab") and Game.readiness() == 100)
	w._use_struct("lab")
	await wait(0.5)
	assert(Game.node_state("oil") == "open" and Game.node_state("leaf") == "hint" and Game.node_state("parasol") == "hidden")
	assert(Game.node_state("enriched") == "hidden")
	main.ui.get_child(0).tsel = "oil"
	await wait(0.8)
	await shot("19b_lab")
	for rid in Game.RESEARCH_ORDER:
		Game.scrap = 20
		Game.crystals = 20
		Game.stone = 20
		Game.herbs = 10
		Game.water = 6
		Game.silk = 5
		Game.shroom = 5
		Game.meat = 5
		Game.hide = 5
		Game.jerky = 5
		Game.smoked = 5
		Game.toxin = 5
		Game.fruit = 5
		Game.spirit = 5
		Game.pickle = 5
		Game.ore = 5
		Game.sample = 5
		Game.wood = 8
		Game.quartz = 8
		Game.tunelit = 5
		Game.uranite = 5
		Game.levit = 5
		Game.ruby = 5
		Game.milk = 0
		if rid == "enriched":
			assert(Game.node_state("enriched") == "open" and Game.node_state("toxblade") == "open")
		# kolejka badań mogła sama coś zacząć, a linia przetwórcza zrobić oliwę: test idzie po kolei
		Game.research_id = ""
		Game.research_done = false
		w.auto_day = Game.day
		w.lab_pick(rid)
		assert(Game.research_id == rid and not Game.lab_open)
		if rid == "oil":
			# badanie toczy się w tle: android odchodzi daleko od pracowni
			await go(w, w.crash + Vector2(0, 200))
		Game.research_t = 0.2
		await wait(0.6)
		assert(Game.research_done and not Game.knows(rid))
		if rid == "oil":
			await go(w, w.crash + w.SITE_OFFS["lab"] + Vector2(0, 12))
			await wait(0.3)
		# odbiór wyników: dwa wybory strojenia, potem odkrycie
		w._use_struct("lab")
		assert(Game.tune_open)
		if rid == "oil":
			await wait(0.5)
			await shot("19b2_tune")
		w.tune_pick(1)
		assert(Game.tune_open)
		w.tune_pick(0)
		assert(not Game.tune_open and Game.knows(rid) and Game.tb(rid) > 1.05)
		await wait(0.1)
	assert(Game.oil == 1 and Game.fragments.has("f_oil"))
	# oliwę wyciska się w młynie: znacznik pojawia się po odkryciu oliwy, trzeba go zbudować
	assert(not w.site_hidden("mill") and not Game.built.has("mill"))
	Game.herbs = 4
	w.lab_pick("craft_oil")
	assert(Game.oil == 1 and Game.herbs == 4)
	Game.built.append("mill")
	w._use_struct("mill")
	assert(Game.oil == 2 and Game.herbs == 2)
	Game.built.erase("mill")   # dalsze próby liczą konstrukcje osady bez młyna
	# zmiana zdania w pracowni: trwające badanie idzie na półkę z postępem, powrót nic nie kosztuje
	# (dwa zbadane już odkrycia wracają na chwilę do stanu "do zbadania")
	var sw_ids: Array = ["leaf", "resin"]
	var keep_rid: String = Game.research_id
	var keep_rt: float = Game.research_t
	var keep_rdone: bool = Game.research_done
	var keep_res := {}
	for rk5 in Game.RES_NAMES:
		keep_res[rk5] = Game.res_get(rk5)
		Game.res_add(rk5, 30)
	assert(Game.knows("leaf") and Game.knows("resin"))
	Game.known.erase("leaf")
	Game.known.erase("resin")
	Game.research_id = ""
	Game.research_done = false
	assert(Game.node_state("leaf") == "open" and Game.node_state("resin") == "open")
	w.lab_pick(sw_ids[0])
	assert(Game.research_id == sw_ids[0])
	Game.research_t = 33.0
	var st5: int = Game.stone + Game.scrap + Game.crystals + Game.herbs + Game.silk + Game.water
	w.lab_pick(sw_ids[1])
	assert(Game.research_id == sw_ids[1] and is_equal_approx(float(Game.research_paused[sw_ids[0]]), 33.0))
	var st6: int = Game.stone + Game.scrap + Game.crystals + Game.herbs + Game.silk + Game.water
	assert(st6 < st5)   # nowe badanie kosztuje
	w.lab_pick(sw_ids[0])
	assert(Game.research_id == sw_ids[0] and is_equal_approx(Game.research_t, 33.0) and Game.research_paused.has(sw_ids[1]) and not Game.research_paused.has(sw_ids[0]))
	assert(Game.stone + Game.scrap + Game.crystals + Game.herbs + Game.silk + Game.water == st6)   # powrót jest darmowy
	# gotowego wyniku nie da się odłożyć
	Game.research_done = true
	w.lab_pick(sw_ids[1])
	assert(Game.research_id == sw_ids[0])
	print("switch test ok")
	# sprzątanie
	Game.research_paused = {}
	Game.known.append("leaf")
	Game.known.append("resin")
	Game.research_id = keep_rid
	Game.research_t = keep_rt
	Game.research_done = keep_rdone
	for rk6 in Game.RES_NAMES:
		Game.res_add(rk6, int(keep_res[rk6]) - Game.res_get(rk6))
	Game.lab_open = false
	# zaufanie Reksia wraca po dwóch dniach bez zabijania, a cztery zabójstwa z rzędu znów je odbierają
	var keep_w: bool = Game.wary
	var keep_lk: int = Game.last_kill_day
	var keep_rk: int = Game.recent_kills
	Game.wary = true
	Game.last_kill_day = Game.day - 1
	w._trust_tick()
	assert(Game.wary)
	Game.last_kill_day = Game.day - 2
	Game.recent_kills = 3
	w._trust_tick()
	assert(not Game.wary and Game.recent_kills == 0)
	Game.wary = keep_w
	Game.last_kill_day = keep_lk
	Game.recent_kills = keep_rk
	# szukanie drogi: Reksio obchodzi ścianę, zamiast w nią wbiegać
	var pf_ok := false
	for ty8 in range(6, w.H - 6):
		for tx8 in range(6, w.W - 6):
			if pf_ok:
				continue
			# skała z wolnym kaflem po lewej i po prawej: prosta droga jest zamknięta
			var mid := Vector2i(tx8, ty8)
			var lf8 := mid + Vector2i(-1, 0)
			var rt8 := mid + Vector2i(1, 0)
			if w.tiles[ty8 * w.W + tx8] == w.T.ROCK and not w._is_block(w.tiles[lf8.y * w.W + lf8.x]) and not w._is_block(w.tiles[rt8.y * w.W + rt8.x]) and not w.can_step(lf8, mid):
				var pth: Array = w.find_path(lf8, rt8)
				if pth.size() >= 3:
					pf_ok = true
					assert(pth[pth.size() - 1] == rt8 and not pth.has(mid))
					var prev8: Vector2i = lf8
					for stp in pth:
						assert(absi(stp.x - prev8.x) + absi(stp.y - prev8.y) == 1 and w.can_step(prev8, stp))
						prev8 = stp
					# i naprawdę tam dochodzi
					var cmp8: Node2D = w.companion
					var keep_cp: Vector2 = cmp8.position
					cmp8.position = w.tpos(lf8)
					cmp8.path = []
					for k8 in 400:
						cmp8._go_to(w.tpos(rt8), 110.0, 0.02)
						if cmp8.position.distance_to(w.tpos(rt8)) < 6.0:
							break
					assert(cmp8.position.distance_to(w.tpos(rt8)) < 6.0)
					cmp8.position = keep_cp
					cmp8.path = []
	assert(pf_ok)
	print("path test ok")
	# długi objazd: do bohatera idzie, po znalezisko nie
	var cmpd: Node2D = w.companion
	var far_a := Vector2i(w.CRASH_T.x, w.CRASH_T.y + 2)
	var far_b := Vector2i(w.CRASH_T.x + 12, w.CRASH_T.y + 2)
	var full: Array = w.find_path(far_a, far_b, true)
	assert(not full.is_empty() and cmpd._route(far_a, far_b, 0.0).size() == full.size())
	assert(cmpd._route(far_a, far_b, 2.0).size() == (full.size() if full.size() <= 28 else 0))
	assert(cmpd._route(far_a, far_b, 0.1).is_empty())   # przy takim progu każda droga jest za długa
	# drzewa nie zatrzymują Reksia, a bohatera tak
	var tr_ok := false
	for ty9 in range(6, w.H - 6):
		for tx9 in range(6, w.W - 6):
			var tc9 := Vector2i(tx9, ty9)
			var lf9 := tc9 + Vector2i(-1, 0)
			if not tr_ok and w.tiles[ty9 * w.W + tx9] == w.T.TREE and not w._is_block(w.tiles[lf9.y * w.W + lf9.x]) and w.lvl(tx9, ty9) == w.lvl(lf9.x, lf9.y):
				tr_ok = true
				assert(not w.can_step(lf9, tc9) and w.can_step(lf9, tc9, true))
				var from9: Vector2 = w.tpos(lf9)
				assert(w.move(from9, Vector2(10, 0)).x < w.tpos(tc9).x - 7.0)   # bohater staje przed pniem
				var cmp9: Node2D = w.companion
				var keep9: Vector2 = cmp9.position
				cmp9.position = from9
				cmp9.path = []
				for k9 in 60:
					cmp9._go(Vector2(1, 0), 100.0, 0.02)
				assert(cmp9.position.x > w.tpos(tc9).x - 2.0)   # Reksio wchodzi między pnie
				cmp9.position = keep9
	assert(tr_ok)
	# drony zbieracze: należą do osady, zbierają same i nikogo nie ruszają
	assert(Game.knows("harvestdrone") and Game.knows("harvestswarm") and Game.knows("warp") and Game.knows("glass") and Game.knows("visor2"))
	assert(w.settled() and w.sand_map.size() == w.W * w.H)
	var taken0: int = Game.taken.size()
	var alive0: int = w.creatures.size()
	var far_p: Vector2 = w.player.position
	w.player.position = w.crash + Vector2(900, 0)   # bohater daleko: drony i tak pracują przy osadzie
	for k10 in 400:
		w._harvest_tick(0.1)
	w.player.position = far_p
	assert(w.harv.size() == 4 and Game.taken.size() > taken0 and w.creatures.size() == alive0)
	Game.known.erase("harvestswarm")
	w._harvest_tick(0.1)
	assert(w.harv.size() == 2)
	Game.known.erase("harvestdrone")
	w._harvest_tick(0.1)
	assert(w.harv.is_empty())
	# brama tunelowa: katastrofa uderza, ale konstrukcja zostaje; bez bramy przepada
	var dsid9: String = Game.built[0]
	var built9: Array = Game.built.duplicate()
	assert(Game.drones() > 0)
	w.disaster = {"sid": dsid9, "kind": "fire", "t": 1.45, "done": false}
	w._disaster_tick(0.1)
	assert(Game.built.has(dsid9) and w.disaster.get("saved", false))
	w.disaster = {}
	w.cam.offset = Vector2.ZERO
	Game.known.erase("warp")
	Game.known.erase("visor2")   # dalsze próby liczą kadr i katastrofy po staremu
	assert(Game.built == built9)
	print("settlement test ok")
	# widok 3D (Optyka): świat 2D znika, teren 3D się buduje, sterowanie idzie względem kamery
	assert(Game.knows("eyes") and Game.cam3d == 0 and not Game.view3d())
	var iso_keep: bool = Game.iso_pref
	Game.cam3d = 2
	Game.yaw3d = PI * 0.5
	w.v3.yaw_to = PI * 0.5
	await wait(0.6)
	assert(Game.view3d() and Game.iso() and w.v3.active and not w.visible and w.v3.chunks.size() > 0)
	# oczami: przód to kierunek patrzenia (tu wschód), a lewo i prawo nie przesuwają, tylko skręcają
	assert(Game.to_world(Vector2(0, -1)).distance_to(Vector2(1, 0)) < 0.01 and Game.to_world(Vector2(1, 0)).length() < 0.01)
	assert(absf(w.v3.h_at(w.player.position) - w.height_at(w.player.position) / 16.0) < 0.45)
	Game.cam3d = 1
	await wait(0.3)
	# z drona: ruch względem kamery, także w bok
	assert(Game.to_world(Vector2(1, 0)).distance_to(Vector2(0, 1)) < 0.01 and w.v3.hero.visible)
	Game.cam3d = 0
	Game.yaw3d = 0.0
	Game.iso_pref = iso_keep
	await wait(0.3)
	assert(not Game.view3d() and w.visible and not w.v3.active)
	print("view3d test ok")
	# pajęczyny i grzyby odrastają tak jak ziele
	for kind7 in ["web", "shroom"]:
		var it7: Dictionary = {}
		for cand in w.items:
			if it7.is_empty() and cand["kind"] == kind7 and not cand["taken"] and (cand["pos"] as Vector2).distance_to(w.player.position) > 80.0:
				it7 = cand
		assert(not it7.is_empty())
		var n7: int = Game.res_get("silk" if kind7 == "web" else "shroom")
		w.take_item(it7)
		assert(it7["taken"] and w.herb_regrow.has(it7["idx"]) and Game.res_get("silk" if kind7 == "web" else "shroom") == n7 + 1)
		assert(float(w.herb_regrow[it7["idx"]]) > Game.play_time + 20.0)   # czas skracają odkrycia przyspieszające wzrost
		w.herb_regrow[it7["idx"]] = 0.0
		w.regrow_t = 0.0
		w._regrow(0.1)
		assert(not it7["taken"] and not Game.taken.has(it7["idx"]))
		Game.res_add("silk" if kind7 == "web" else "shroom", -1)
	# drewno: siekiera ścina drzewo trzema ciosami, pniak odrasta po 3 dniach
	var tree_c := Vector2i(-1, -1)
	var stand_c := Vector2i(-1, -1)
	for ty in range(2, w.H - 2):
		for tx in range(2, w.W - 2):
			if tree_c.x < 0 and w.tiles[ty * w.W + tx] == w.T.TREE and not w._is_block(w.tiles[ty * w.W + tx - 1]) and w.tiles[ty * w.W + tx - 1] != w.T.WATER:
				tree_c = Vector2i(tx, ty)
				stand_c = Vector2i(tx - 1, ty)
	assert(tree_c.x >= 0)
	var back_p: Vector2 = w.player.position
	var e_keep: float = Game.energy
	Game.energy = 50.0
	w.player.position = w.tpos(stand_c)
	w.player.facing = Vector2(1, 0)
	assert(Game.knows("axe") and Game.knows("carpentry"))   # zbadane wyżej, w pętli badań
	# drabina: na stałe o poziom wyżej; dalsze próby wysokości liczą bez niej
	assert(Game.knows("ladder"))
	await wait(0.1)
	assert(w.step_up == 3)
	Game.known.erase("ladder")
	await wait(0.1)
	assert(w.step_up == 2)
	Game.wood = 0
	var ti: int = tree_c.y * w.W + tree_c.x
	assert(w.chop(false) and w.chop(false) and w.tiles[ti] == w.T.TREE and Game.wood == 0)
	assert(w.chop(false) and w.tiles[ti] == w.T.GRASS and Game.wood >= 2 and Game.felled.has(str(ti)))
	assert(not w.chop(false))   # pniaka już się nie rąbie
	w.tree_day = Game.day
	Game.felled[str(ti)] = Game.day   # czas minął, ale bohater stoi obok: drzewo czeka
	w.tree_day = -1
	w._trees_day()
	assert(w.tiles[ti] == w.T.GRASS)
	w.player.position = back_p
	w.tree_day = -1
	w._trees_day()
	assert(w.tiles[ti] == w.T.TREE and not Game.felled.has(str(ti)))
	# ciesielstwo: drewno zastępuje brakujący kamień; bez odkrycia nie
	Game.wood = 5
	var st_keep: int = Game.stone
	Game.stone = 1
	Game.known.erase("carpentry")
	assert(Game.build_cost({"stone": 4, "scrap": 2}) == {"stone": 4, "scrap": 2})
	Game.known.append("carpentry")
	assert(Game.build_cost({"stone": 4, "scrap": 2}) == {"stone": 1, "scrap": 2, "wood": 3})
	Game.stone = 0
	assert(Game.build_cost({"stone": 4}) == {"wood": 4})
	Game.wood = 2
	assert(Game.build_cost({"stone": 4}) == {"stone": 4})
	Game.stone = st_keep
	Game.wood = 0
	Game.energy = e_keep
	await press_action("oil")
	Game.lab_open = false
	await wait(2.0)
	await shot("19c_panels")
	# kiszenie przy ogrodzie i zagroda
	assert(Game.knows("pickle") and Game.knows("pen") and Game.knows("stinkjar"))
	Game.fruit = 4
	Game.water = 3
	var pk0: int = Game.pickle
	Game.stock["garden"] = 0.0   # bez zbioru: krzyżówka dałaby przy nim owoce
	w._use_struct("garden")
	assert(Game.pickle >= pk0 + 2 and Game.fruit == 0)
	var beast: Node2D = null
	for cr0 in w.creatures:
		if cr0.kind == "rogacz":
			beast = cr0
			break
	assert(beast != null)
	Game.livestock.append("rogacz")
	w._settle(beast, 0)
	assert(beast.tame and beast.home.distance_to(w.crash) < 160.0)
	var silk0: int = Game.silk
	w.herd_day = Game.day - 1
	Game.milk = 0
	assert(Game.knows("sampling") and Game.knows("breeding") and Game.knows("symbiont") and Game.livestock_max() == 6)
	assert(Game.genes() == 9 and Game.knows("silkworm") and Game.knows("packbeast") and Game.dirt_max() == 6)
	var sm0: int = Game.sample
	w.player.position = beast.position + Vector2(6, 0)
	w.player.frozen = 0.0
	w.force_press = true
	w._interaction()
	assert(Game.sample > sm0 and beast.sample_day == Game.day)
	w.player.frozen = 0.0
	w._livestock_day()
	assert(Game.silk > silk0 and Game.knows("milking") and Game.knows("shaft") and Game.knows("rope") and Game.water_cap() >= 8)
	# szyb: w menu kapsuły jest zejście do podziemi
	var has_shaft := false
	for op in Game.travel_options():
		if op["id"] == "go:%d" % Game.REGION_UNDER:
			has_shaft = true
	assert(has_shaft and not Game.underground() and Game.region_name(Game.REGION_UNDER) == "Podziemia")
	# cel zabity w trakcie sekwencji ataku (np. przez drona) nie psuje sekwencji
	var gone: Node2D = null
	for cr3 in w.creatures:
		if cr3.kind == "skoczek":
			gone = cr3
			break
	if gone != null:
		w.combo_run = {"i": 0, "t": 0.0, "target": gone, "behind": false}
		w.creatures.erase(gone)
		gone.free()
		w._combo_tick(0.05)
		assert(w.combo_run.is_empty() or w.combo_run["target"] == null)
		w.combo_run = {}
	# wizor: widok izometryczny włącza się i wyłącza, sterowanie idzie po ekranie
	assert(Game.knows("visor"))
	Game.iso_pref = true
	await wait(0.2)
	assert(w.view_iso and w.transform != Transform2D.IDENTITY and absf(w.player.rotation) > 0.1)
	assert(w.cam.limit_left < -100000 and w.cam.limit_bottom > 100000)
	assert(not w.tall_slices.is_empty() and not w.item_slices.is_empty())
	assert(Game.to_world(Vector2.UP).x < -0.5 and Game.to_world(Vector2.UP).y < -0.5)
	assert(absf(Game.to_screen(Game.to_world(Vector2.RIGHT)).y) < 0.01)
	assert((w.screen_xf().affine_inverse() * (w.screen_xf() * w.player.position)).distance_to(w.player.position) < 0.5)
	# obrót widoku co 45 stopni: osiem ustawień, sterowanie nadal po ekranie
	for rk in 8:
		Game.iso_rot = rk
		Game.iso_turn = 0.0
		await wait(0.15)
		assert(w.view_rot == rk and absf(Game.to_screen(Game.to_world(Vector2.RIGHT)).y) < 0.01 and Game.to_screen(Game.to_world(Vector2.RIGHT)).x > 0.5)
		assert(Game.to_screen(Vector2(w.near_x, 0)).y > -0.001 and Game.to_screen(Vector2(0, w.near_y)).y > -0.001)
		assert((w.face_x or w.face_y) and not w.tall_slices.is_empty())
	Game.iso_rot = 0
	Game.iso_pref = false
	await wait(0.2)
	assert(not w.view_iso and w.transform == Transform2D.IDENTITY and absf(w.player.rotation) < 0.001)
	assert(w.cam.limit_left == 0 and w.cam.limit_right == w.W * w.TS and w.tall_slices.is_empty() and w.item_slices.is_empty())
	# kopanie: dół pod sobą, hałda obok, za stromy stopień zatrzymuje, kopanie w bok robi wyjście
	assert(Game.knows("dig"))
	var dspot := Vector2i(-1, -1)
	for ty in range(w.CRASH_T.y + 10, w.CRASH_T.y + 20):
		for tx in range(w.CRASH_T.x - 8, w.CRASH_T.x + 8):
			var okk := true
			for oy in range(-1, 2):
				for ox in range(-1, 2):
					if not w.diggable(Vector2i(tx + ox, ty + oy)) or w.lvl(tx + ox, ty + oy) != w.lvl(tx, ty):
						okk = false
			if okk and dspot.x < 0:
				dspot = Vector2i(tx, ty)
	if dspot.x >= 0:
		var keep_p: Vector2 = w.player.position
		w.player.position = w.tpos(dspot)
		w.player.facing = Vector2.RIGHT
		w.player.frozen = 0.0
		Game.energy = 90.0
		var l0: int = w.lvl(dspot.x, dspot.y)
		Game.dirt = 0
		w._dig()
		w._dig()
		assert(w.lvl(dspot.x, dspot.y) == l0 - 2 and Game.dug.size() == 1 and Game.dirt == 2)
		var east := dspot + Vector2i(1, 0)
		assert(w.too_steep(w.tpos(dspot), w.tpos(east)))
		assert(w.move(w.tpos(dspot), Vector2(12, 0)).x < w.tpos(east).x - 7.0)
		# w skoku stopień o dwa poziomy da się pokonać
		w.step_up = 3
		assert(not w.too_steep(w.tpos(dspot), w.tpos(east)))
		w.step_up = 2
		# wyjście awaryjne: napieranie na stromą ścianę przez chwilę kończy się wdrapaniem
		Game.touch_vec = Game.to_screen(Vector2.RIGHT).normalized()
		w.player.frozen = 0.0
		w.climb_t = 0.0
		for ck2 in 30:
			w._climb_tick(0.05, w.player.position)
		Game.touch_vec = Vector2.ZERO
		assert(w.tile_at(w.player.position) != w.T.ROCK and int(w.player.position.x / w.TS) == east.x)
		w.player.position = w.tpos(dspot)
		w.player.frozen = 0.0
		w.player.jump_t = 0.0
		w._dig(true)   # kopanie w bok: warstwa schodzi z kafla przed bohaterem
		assert(w.lvl(east.x, east.y) == l0 - 1 and not w.too_steep(w.tpos(dspot), w.tpos(east)) and Game.dirt == 3)
		Game.dirt = Game.dirt_max()
		w.player.frozen = 0.0
		w._dig()       # pełne ręce: kolejnej porcji nie weźmie
		assert(Game.dirt == Game.dirt_max() and w.lvl(dspot.x, dspot.y) == l0 - 2)
		Game.dirt = 3
		w.player.frozen = 0.0
		w._place_dirt(true)   # ziemia wraca na kafel przed bohaterem
		assert(Game.dirt == 2 and w.lvl(east.x, east.y) == l0)
		w.player.frozen = 0.0
		w._place_dirt()       # i pod siebie
		assert(Game.dirt == 1 and w.lvl(dspot.x, dspot.y) == l0 - 1)
		Game.dirt = 0
		w.player.position = keep_p
	# automatyzacja i własne AI
	assert(Game.knows("autocollect") and Game.knows("autocraft") and Game.knows("autoqueue") and Game.knows("rewrite"))
	assert(Game.fragments.has("f_doubt") and Game.fragments.has("f_core"))
	Game.stock["garden"] = 3.0
	var hb0: int = Game.herbs
	w.auto_t = 100.0
	w.player.position = w.crash + Vector2(0, 40)
	w._automation(0.1)
	assert(Game.herbs >= hb0 + 3 and int(Game.stock["garden"]) == 0)
	Game.herbs = 40
	var oil0: int = Game.oil
	# bez młyna linia przetwórcza oliwy nie zrobi; z młynem tak
	w.auto_day = Game.day - 1
	w._automation(0.1)
	assert(Game.oil == oil0)
	Game.built.append("mill")
	Game.herbs = 40
	w.auto_day = Game.day - 1
	w._automation(0.1)
	assert(Game.oil > oil0)
	Game.built.erase("mill")
	Game.oil = oil0
	var xp0: int = int(Game.xp.get("stone", 0))
	Game.gain("stone")
	assert(int(Game.xp.get("stone", 0)) >= xp0 + 2)
	# wejście na skałę: z ziemi się nie da, z podsypanej ziemi w skoku tak
	var rk_c := Vector2i(-1, -1)
	for ty2 in range(w.CRASH_T.y + 9, w.H - 4):
		for tx2 in range(4, w.W - 4):
			if rk_c.x < 0 and w.tiles[ty2 * w.W + tx2] == w.T.ROCK and w.block_extra(w.T.ROCK, Vector2i(tx2, ty2)) == 3 and w.diggable(Vector2i(tx2 - 1, ty2)) and w.lvl(tx2, ty2) == w.lvl(tx2 - 1, ty2):
				rk_c = Vector2i(tx2, ty2)
	var heights: Dictionary = {}
	for xi in w.xmap.size():
		if w.tiles[xi] == w.T.ROCK:
			heights[int(w.xmap[xi])] = true
	assert(heights.size() >= 3)   # skały mają różne wysokości
	if rk_c.x >= 0:
		var gc := rk_c + Vector2i(-1, 0)
		var from: Vector2 = w.tpos(gc)
		assert(w.move(from, Vector2(10, 0)).x < from.x + 5.0)
		w.step_up = 3
		assert(w.move(from, Vector2(10, 0)).x < from.x + 5.0)
		w._shift_level(gc, 1)
		assert(w.tile_at(w.move(from, Vector2(10, 0))) == w.T.ROCK)
		w.step_up = 2
		assert(w.move(from, Vector2(10, 0)).x < from.x + 5.0)
		var on_rock: Vector2 = w.tpos(rk_c)
		assert(w.move(on_rock, Vector2(-10, 0)).x < on_rock.x - 5.0)
		w._shift_level(gc, -1)
	# minerały: laser trafia w linii, pryzmat na wylot; plecak z lewitu niesie pięć porcji
	assert(Game.knows("minerals") and Game.knows("laser") and Game.knows("prism") and Game.knows("antigrav") and Game.dirt_max() >= 5)
	var row: Array = []
	for cr4 in w.creatures:
		if cr4.kind == "skoczek" and row.size() < 2:
			row.append(cr4)
	if row.size() == 2:
		w.player.facing = Vector2.RIGHT
		row[0].position = w.player.position + Vector2(40, 0)
		row[1].position = w.player.position + Vector2(80, 0)
		var h0: int = row[0].hp + row[1].hp
		Game.energy = 80.0
		var kills0: int = Game.kills
		var wary0: bool = Game.wary
		var purge0: bool = Game.has("purge")
		w._laser()
		await wait(0.1)
		Game.kills = kills0   # ta próba nie ma zmieniać stosunku Reksia do bohatera
		Game.wary = wary0
		if not purge0:
			Game.skills.erase("purge")
			Game.msg_queue.clear()
		var left := 0
		for rr3 in row:
			if is_instance_valid(rr3) and w.creatures.has(rr3):
				left += rr3.hp
		assert(left < h0 - 2 and Game.energy < 80.0)
	# lot na silnikach: przytrzymany skok trzyma w powietrzu i zjada energię; po puszczeniu koniec
	assert(Game.knows("doublejump") and Game.knows("jetpack"))
	w.player.jump_t = w.player.JUMP_TIME * 0.4
	w.player.jumps = 1
	w.player.fuel = 3.0
	Game.energy = 80.0
	Input.action_press("jump")
	w._air_tick(0.1)
	assert(w.player.flying and absf(w.player.jump_t - w.player.JUMP_TIME * 0.5) < 0.001 and Game.energy < 80.0 and w.player.fuel < 3.0)
	Input.action_release("jump")
	w._air_tick(0.1)
	assert(not w.player.flying)
	w.player.jump_t = 0.0
	w._air_tick(0.1)
	assert(w.player.jumps == 0 and not w.player.djump)
	# samorosnący ogród: trzy poprzedniki naraz; plony przybywają same
	assert(Game.knows("biosphere") and Game.RESEARCH["biosphere"].has("req3"))
	var kn3: Array = Game.known.duplicate()
	Game.known.erase("biosphere")
	Game.known.erase("autocraft")
	assert(Game.node_state("biosphere") == "hint")
	Game.known = kn3
	var hb3: int = Game.herbs
	w.grow_t = 100.0
	w._automation(0.1)
	assert(Game.herbs > hb3)
	# żywopłot: drapieżnik na pierścieniu zostaje pokłuty i odrzucony; raz na dobę kolce i trucizna
	assert(w.hedge_up())
	var hog: Node2D = null
	for cr5 in w.creatures:
		if cr5.kind == "cierniak" and not cr5.tame:
			hog = cr5
			break
	if hog != null:
		hog.position = w.crash + Vector2(w.HEDGE_R, 0)
		hog.stun = 0.0
		hog.hp = maxi(hog.hp, 4)
		hog.dot_n = 0
		var hp5: int = hog.hp
		w._hedge_tick()
		assert(hog.hp < hp5 and hog.stun > 0.0)
	var th0: int = Game.thorn
	w.hedge_day = Game.day - 1
	w._automation(0.1)
	assert(Game.thorn == th0 + 3)
	if hog != null and is_instance_valid(hog):
		hog.dot_n = 0   # trucizna z żywopłotu nie ma dobić zwierzęcia w dalszych próbach
		hog.position = w.crash + Vector2(w.HEDGE_R + 60.0, 0)
	# gałąź geotermalna: przy źródle raz dziennie próbka
	assert(Game.knows("thermophile") and Game.knows("geoheat"))
	var vent_it: Dictionary = {}
	for it5 in w.items:
		if it5["kind"] == "vent":
			vent_it = it5
			break
	if not vent_it.is_empty():
		var keep5: Vector2 = w.player.position
		w.player.position = vent_it["pos"]
		var sm5: int = Game.sample
		w._survival(0.05)
		assert(Game.sample > sm5)
		var sm6: int = Game.sample
		w._survival(0.05)
		assert(Game.sample == sm6)
		w.player.position = keep5
	# zwątpienie: wpisy mają swoje warunki i fragmenty dziennika istnieją
	for dd2 in Game.DOUBTS:
		assert((dd2["need"] as String).begins_with("f:") or Game.RESEARCH.has((dd2["need"] as String).substr(2)))
		assert(not dd2.has("frag") or Game.FRAGMENTS.has(dd2["frag"]))
	# mgiełka: stworzenie w zasięgu nie atakuje i stoi
	assert(Game.knows("mist"))
	var calm_c: Node2D = null
	for cr2 in w.creatures:
		if cr2.kind == "cierniak":
			calm_c = cr2
			break
	assert(calm_c != null)
	calm_c.position = w.player.position + Vector2(40, 0)
	calm_c.provoked = true
	calm_c.flash = 0.0
	calm_c.stun = 0.0
	calm_c.kb = Vector2.ZERO   # wcześniejsza próba żywopłotu mogła go odrzucić i zatruć
	calm_c.dot_n = 0
	calm_c.fear_t = 0.0
	calm_c.hp = maxi(calm_c.hp, 2)
	Game.mist_t = 10.0
	var cp0: Vector2 = calm_c.position
	for k3 in 20:
		calm_c.tick(0.05)
	assert(not calm_c.aggro and calm_c.position.distance_to(cp0) < 2.0)
	Game.mist_t = 0.0
	# obrona na odległość: odruchowy rzut w to, co rusza do ataku
	assert(Game.knows("bow") and Game.knows("volley") and Game.knows("reflex") and Game.knows("sentry"))
	assert(Game.drones() == 3 and Game.knows("guarddrone") and Game.knows("strikedrone"))
	var foe2: Node2D = null
	for cr1 in w.creatures:
		if cr1.kind == "cierniak":
			foe2 = cr1
			break
	assert(foe2 != null)
	foe2.position = w.player.position + Vector2(50, 0)
	foe2.aggro = true
	foe2.stun = 0.0
	Game.stone = 3
	w.reflex_cd = 0.0
	w.player.frozen = 0.0
	var hp1: int = foe2.hp
	w._reflex(0.016)
	if is_instance_valid(foe2) and w.creatures.has(foe2):
		foe2.aggro = true
		w.drone_cd = 0.0
		var hp2: int = foe2.hp
		w._drones(0.016)
		assert(not w.creatures.has(foe2) or foe2.hp < hp2)
	assert(Game.stone == 2 and (not is_instance_valid(foe2) or foe2.hp < hp1 or not w.creatures.has(foe2)))
	# zablokowana pracownia: "gotowe" bez wybranego badania samo się czyści
	Game.research_id = ""
	Game.research_done = true
	w._research_tick(0.016)
	assert(not Game.research_done)
	# konserwacja: ze spirytusem w zapasie przegląd robi się sam
	assert(Game.knows("preserve") and Game.knows("scope") and Game.fragments.has("f_sky3") and w.explored[0] == 1)
	Game.spirit = 1
	Game.maint["dryer"] = Game.day
	w.maint_day = -1
	await wait(0.5)
	assert(not Game.broken.has("dryer") and Game.spirit <= 1 and int(Game.maint["dryer"]) > Game.day)
	Game.spirit = 0
	# przegląd konstrukcji
	Game.maint["dryer"] = Game.day
	w.maint_day = -1
	await wait(0.5)
	assert(Game.broken.has("dryer") and not Game.works("dryer"))
	await go(w, w.crash + w.SITE_OFFS["dryer"] + Vector2(0, 12))
	await wait(0.4)
	await shot("19d_maintenance")
	await press("interact")
	await wait(1.6)
	assert(not Game.broken.has("dryer"))
	w.muse_t = 0.0
	Game.msg_queue.clear()
	await wait(0.4)
	assert(Game.msg_queue.size() > 0 or main.ui.get_child(0).cur.size() > 0)
	# nowe odkrycia działają: pojemność, rzut siecią, maść
	assert(Game.energy_cap() > 125.0 and Game.signal_pct() >= 40)
	var sk: Node2D = w.creatures[0]
	sk.position = w.player.position + Vector2(40, 0)
	w.player.facing = Vector2.RIGHT
	Game.silk = 3
	w._throw()
	assert(sk.netted > 0.0 and Game.silk == 2)
	# naprawa bez złomu: najpierw kamień (łata), potem ziele (maść), potem kryształ (spoina)
	Game.scrap = 0
	Game.stone = 4
	Game.herbs = 5
	Game.integrity = 30.0
	w._repair_self()
	assert(Game.integrity > 45.0 and Game.stone == 4 - Game.patch_cost() and Game.herbs == 5)
	Game.stone = 0
	var i1: float = Game.integrity
	w._repair_self()
	assert(Game.integrity > i1 + 15.0 and Game.herbs == 5 - Game.balm_cost())
	Game.herbs = 0
	Game.crystals = 2
	Game.integrity = 20.0
	w._repair_self()
	assert(Game.integrity > 50.0 and Game.crystals == 1)
	# kamień ze skały: odnawialne źródło
	var rock_at := Vector2.ZERO
	for ty in range(w.CRASH_T.y - 20, w.CRASH_T.y + 20):
		for tx in range(w.CRASH_T.x - 20, w.CRASH_T.x + 20):
			if w.tiles[ty * w.W + tx] == w.T.ROCK and not w.blocked(w.tpos(Vector2i(tx, ty + 1)) + Vector2(0, -1)) and rock_at == Vector2.ZERO:
				rock_at = w.tpos(Vector2i(tx, ty + 1)) + Vector2(0, -1)
	assert(rock_at != Vector2.ZERO)
	await go(w, rock_at)
	var st1: int = Game.stone
	Game.energy = 80.0
	await wait(0.2)
	if Game.prompt.contains("#stone"):
		await press("interact")
		assert(Game.stone == st1 + (2 if Game.knows("dig") else 1))
	await wait(1.0)
	# zbrojownia: własna sekwencja ataku
	await go(w, w.crash + w.SITE_OFFS["forge"] + Vector2(0, 12))
	await wait(0.4)
	Game.scrap = 10
	Game.stone = 10
	await press("interact")
	await wait(1.8)
	assert(Game.built.has("forge"))
	w._use_struct("forge")
	await wait(0.3)
	Game.toxin = 2
	Game.flags["had_toxin"] = true
	Game.combo = ["leap", "cut", "toxin"]
	await shot("19h_forge")
	w.forge_close()
	var foe: Node2D = null
	for cr in w.creatures:
		if cr.kind == "rogacz":
			foe = cr
	assert(foe != null)
	await go(w, w.crash + Vector2(0, 60))
	foe.position = w.player.position + Vector2(36, 0)
	foe.fear_t = 0.0
	w.player.facing = Vector2.RIGHT
	var hp0: int = foe.hp
	w.start_combo()
	await wait(0.9)
	assert(foe.hp < hp0 and foe.wound > 0.0 and foe.dot_n > 0 and foe.dot_dmg == 2 and Game.toxin == 1)
	assert(w.player.position.x > foe.position.x - 40.0)
	# łup i suszarnia
	var m0: int = Game.meat
	w._kill(foe)
	assert(Game.meat >= m0 + 4 and Game.meat <= m0 + 6 and Game.hide >= 2)
	w._use_struct("dryer")
	assert(int(Game.rack["meat"]) >= m0 + 4 and Game.meat == 0)
	Game.rack["t"] = 0.05
	await wait(0.4)
	w._use_struct("dryer")
	# z kadzidłem suszarnia wędzi: mięso wychodzi jako trwały zapas
	assert(Game.knows("incense") and Game.smoked >= m0 + 4 and Game.leather >= 2)
	# ziele odrasta w tym samym miejscu
	var hi := -1
	for it in w.items:
		if it["kind"] == "herb" and not it["taken"]:
			hi = it["idx"]
			await go(w, it["pos"])
			break
	await wait(0.3)
	assert(w.items[hi]["taken"] and w.herb_regrow.has(hi))
	w.herb_regrow[hi] = 0.0
	await go(w, w.crash + Vector2(0, 30))
	w.regrow_t = 0.0
	await wait(0.4)
	assert(not w.items[hi]["taken"])
	# Reksio: poziomy, aport, tryby, odwracanie uwagi
	# scenariusz zabił wcześniej kilka stworzeń pod rząd, więc Reksio zdążyła się spłoszyć (nowa reguła czterech zabójstw)
	assert(Game.wary and Game.recent_kills >= 4)
	Game.wary = false
	Game.recent_kills = -100000   # dalsze próby Reksia nie mają zależeć od liczby zabójstw w scenariuszu
	assert(Game.bonded and Game.pet_level() >= 1)
	Game.pet_xp = 15
	Game.pet_gain(1)
	assert(Game.pet_level() == 3 and Game.lore_ok("p:3") and not Game.lore_ok("p:5"))
	var tgt: Dictionary = {}
	for it in w.items:
		if it["kind"] == "stone" and not it["taken"]:
			tgt = it
			break
	await go(w, (tgt["pos"] as Vector2) + Vector2(40, 0))
	w.companion.position = w.player.position
	w.companion.fetch_cd = 0.0
	w.companion.fetch = {}
	var tk0: int = Game.taken.size()
	await wait(3.0)
	# przyniosła cokolwiek z okolicy (niekoniecznie ten kamień: bierze to, co najbliżej)
	assert(Game.taken.size() > tk0)
	Game.pet_mode = "stay"
	w.companion.stay_pos = w.crash + Vector2(10, 30)
	w.companion.position = w.companion.stay_pos
	await go(w, w.crash + Vector2(0, 40))
	await wait(0.3)
	assert(w.companion.guarding() and w.safe_zone())
	Game.pet_mode = "follow"
	Game.pet_xp = 60
	assert(Game.pet_level() == 5)
	# na chwilę bez odkryć: z nimi android ładuje się nawet w ruchu i nie gaśnie
	var kn: Array = Game.known.duplicate()
	Game.known = []
	Game.raining = false
	Game.energy = 0.3
	Game.pet_rescue_day = 0
	w.player.auto_dir = Vector2(1, 0)
	await wait(2.6)
	w.player.auto_dir = Vector2.ZERO
	Game.known = kn
	assert(Game.fragments.has("f_rescue") and Game.energy > 5.0)
	await shot("19i_pestka")
	# deszcz
	w.rain_next = 0.0
	await wait(0.6)
	assert(Game.raining and Game.fragments.has("f_rain"))
	await shot("19e_rain")
	w.rain_t = 0.0
	await wait(0.3)
	# wrak i obóz
	await go(w, w.tpos(w.WRECK_SPOTS[3]) + Vector2(0, 16))
	await press("interact")
	await wait(2.0)
	assert(Game.fragments.has("f_wreck3"))
	await shot("19f_wreck")
	await go(w, w.tpos(w.CAMP_SPOT) + Vector2(0, 18))
	await press("interact")
	await wait(2.2)
	assert(Game.flags.has("camp_seen"))
	await shot("19g_camp")
	await press("interact")
	await wait(2.0)
	assert(Game.flags.has("g4_left") and Game.fragments.has("f_rest"))
	# pauza
	Game.paused = true
	await wait(0.3)
	await shot("20_pause")
	Game.paused = false
	# maszty
	Game.scrap = 20
	Game.crystals = 20
	for i in w.RELAY_SPOTS.size():
		await go(w, w.tpos(w.RELAY_SPOTS[i]) + Vector2(0, 10))
		await wait(2.2)
		assert(Game.has("relay"))
		await press("interact")
		await wait(1.8)
		assert(Game.relays.has(i))
	assert(Game.signal_pct() == 100 and Game.fragments.has("f_neighbors"))
	await wait(1.5)
	await shot("21_relay")
	# zapis i odczyt
	Game.no_save = false
	Game.save_game()
	var e0: float = Game.energy
	assert(Game.load_game())
	assert(Game.parts.size() == 3 and absf(Game.energy - e0) < 0.01)
	assert(Game.built.size() == 6 and Game.relays.size() == 3 and Game.message == "land" and Game.knows("parasol") and Game.explored_b64 != "" and Game.planet_seed == 777 and Game.combo.size() == 3 and Game.smoked > 0)
	Game.no_save = true
	print("save ok")
	# katastrofa: jedna konstrukcja znika i zostają gruzy
	var before: int = Game.built.size()
	# dron strażniczy przepędza zagrożenie, zanim cokolwiek zniszczy
	assert(Game.knows("guarddrone"))
	Game.next_disaster = Game.day
	await wait(0.4)
	assert(Game.built.size() == before and Game.next_disaster > Game.day)
	Game.known.erase("guarddrone")
	Game.pickle = 0
	Game.next_disaster = Game.day
	await go(w, w.crash + Vector2(0, 40))
	await wait(1.2)
	await shot("21b_disaster")
	await wait(1.5)
	assert(Game.built.size() == before - 1 and Game.ruins.size() == 1)
	await wait(2.5)
	assert(w.disaster.is_empty())
	await go(w, w.crash + Vector2(0, 22))
	w._use_capsule()
	await wait(0.6)
	await shot("22_answer_menu")
	assert(Game.ending_options()[0]["id"] == "await")
	# odpowiedź Arki nie kończy gry: otwiera drugi rozdział
	w.choose_ending("await")
	await wait(0.5)
	assert(Game.cutscene and main.world == w)
	await shot("23_answer")
	main.ui.get_child(main.ui.get_child_count() - 1).picked.emit("continue")
	await wait(0.5)
	assert(not Game.cutscene and Game.flags.has("answered") and Game.fragments.has("f_eleven"))
	assert(Game.dev_level() >= 3 and Game.ending_options()[0]["id"] == "travel" and Game.ending_options()[0]["ok"])
	# Kolebka i bracia
	Game.scrap = 30
	Game.crystals = 30
	Game.stone = 30
	Game.silk = 10
	Game.water = 6
	await go(w, w.crash + w.SITE_OFFS["cradle"] + Vector2(0, 12))
	await wait(0.4)
	await press("interact")
	await wait(1.8)
	assert(Game.built.has("cradle"))
	w._use_struct("cradle")
	await wait(2.4)
	assert(Game.brothers == ["gather"] and w.bros.size() == 1 and Game.fragments.has("f_brother"))
	w._use_struct("cradle")
	await wait(2.4)
	Game.brothers[1] = "research"
	assert(Game.job_count("research") == 1 and Game.job_count("gather", true) == 1 and Game.brothers_total() == 2)
	w.gather_t = 49.9
	await wait(0.6)
	assert(Game.flags.has("gather_first") and w.gather_t < 5.0)
	w.bros[0].position = w.crash + Vector2(10, 130)
	w.bros[0].target = w.bros[0].position
	w.bros[0].timer = 30.0
	await go(w, w.bros[0].position)
	await press("interact")
	assert(Game.brothers[0] == "guard" and w.safe_zone())
	# brat dziedziczy wzorzec bohatera i walczy jego sekwencją
	assert(Game.blueprint.get("combo", []) == Game.combo and Game.blueprint_text() != "")
	var prey: Node2D = null
	for cr in w.creatures:
		if cr.kind == "cierniak":
			prey = cr
	assert(prey != null)
	prey.position = w.bros[0].position + Vector2(10, 0)
	var k0: int = Game.kills
	var ph: int = prey.hp
	w.brother_attack(w.bros[0], prey)
	assert((not w.creatures.has(prey) or prey.hp < ph) and Game.kills == k0)
	await shot("24_brothers")
	# podróż do innej okolicy i założenie kolonii
	var home_built: int = Game.built.size()
	var home_biomes: String = str(Game.region_biomes(0))
	w.travel_pick("go:1")
	await wait(1.0)
	var w2: Node = main.world
	assert(w2 != w and Game.region == 1 and not Game.founded and Game.built.is_empty() and Game.brothers.is_empty())
	# badanie zaczęte w domu idzie dalej w okolicy bez pracowni
	# (wcześniejsza próba katastrofy niszczy losową konstrukcję: jeśli padło na pracownię, tej próby nie ma)
	var home_lab: bool = (Game.regions["0"].get("built", []) as Array).has("lab") and not (Game.regions["0"].get("broken", []) as Array).has("lab")
	assert(Game.lab_anywhere() == home_lab and not Game.works("lab"))
	var free_id := ""
	for rid2 in Game.RESEARCH_ORDER:
		if not Game.knows(rid2):
			free_id = rid2
			break
	if free_id != "" and home_lab:
		Game.research_id = free_id
		Game.research_done = false
		Game.research_t = 50.0
		w2._research_tick(1.0)
		assert(Game.research_t < 50.0)
		Game.research_id = ""
		Game.research_t = 0.0
	assert(str(Game.biomes) != home_biomes and w2.unreachable().is_empty())
	assert(w2.tile_at(w2.tpos(Vector2i(80, 24))) != w2.T.GATE and Game.brothers_total() == 2)
	assert(w2.site_hidden("still"))
	await shot("25_new_region")
	Game.travel_open = true
	await wait(0.4)
	await shot("26_travel_menu")
	assert(Game.travel_options()[0]["id"] == "found")
	w2.travel_pick("found")
	await wait(2.0)
	assert(Game.founded and Game.colonies() == 1 and Game.fragments.has("f_colony") and not w2.site_hidden("still"))
	await go(w2, w2.crash + w2.SITE_OFFS["still"] + Vector2(0, 12))
	await wait(0.4)
	await press("interact")
	await wait(1.8)
	assert(Game.built == ["still"])
	# zapis w kolonii i powrót do domu: każda okolica pamięta swój stan
	Game.no_save = false
	Game.save_game()
	assert(Game.load_game() and Game.region == 1 and Game.founded and Game.built == ["still"] and Game.regions.has("0"))
	Game.no_save = true
	w2.travel_pick("go:0")
	await wait(1.0)
	var w3: Node = main.world
	assert(Game.region == 0 and Game.built.size() == home_built and Game.brothers.size() == 2 and w3.bros.size() == 2 and Game.colonies() == 1)
	assert(Game.built_total() == home_built + 1 and w3.tile_at(w3.tpos(Vector2i(80, 24))) == w3.T.DUST)
	# przeniesienie jaźni: w tej samej okolicy zamiana miejsc od razu
	for kid3 in ["remote", "transfer"]:
		if not Game.known.has(kid3):
			Game.known.append(kid3)
	assert(w3.bros.size() == 2 and Game.mind_options().size() >= 4)
	var p_old: Vector2 = w3.player.position
	var b_old: Vector2 = w3.bros[0].position
	# łącze: na chwilę, potem powrót do własnego ciała
	w3.mind_pick("mind:0:0", false)
	assert(w3.player.position.distance_to(b_old) < 1.0 and not Game.remote.is_empty())
	Game.remote["t"] = Game.play_time
	w3._arrival_tick()
	assert(Game.remote.is_empty() and w3.player.position.distance_to(p_old) < 1.0 and w3.bros[0].position.distance_to(b_old) < 1.0)
	w3.player.frozen = 0.0
	# transfer: na stałe
	w3.mind_pick("mind:0:0", true)
	assert(w3.player.position.distance_to(b_old) < 1.0 and w3.bros[0].position.distance_to(p_old) < 1.0 and Game.brothers.size() == 2)
	w3.player.frozen = 0.0
	# do brata w kolonii: budzisz się tam od razu, dawne ciało dociera po czasie
	var col_b: Array = Game.regions["1"].get("brothers", [])
	col_b.append("research")
	Game.regions["1"]["brothers"] = col_b
	w3.mind_pick("mind:1:%d" % (col_b.size() - 1), true)
	await wait(1.0)
	var wm: Node = main.world
	assert(wm != w3 and Game.region == 1 and not Game.brothers.has("research") and Game.arrival["job"] == "research")
	Game.arrival["t"] = Game.play_time
	wm._arrival_tick()
	assert(Game.arrival.is_empty() and Game.brothers.has("research") and wm.bros.size() == Game.brothers.size())
	Game.brothers.erase("research")
	wm.travel_pick("go:0")
	await wait(1.0)
	w3 = main.world
	assert(Game.region == 0 and Game.brothers.size() == 2)
	# podziemia: zejście szybem i powrót, bez kosztu
	if not Game.known.has("shaft"):
		Game.known.append("shaft")
	var cr0: int = Game.crystals
	w3.travel_pick("go:%d" % Game.REGION_UNDER)
	await wait(1.0)
	var wu: Node = main.world
	assert(wu != w3 and Game.underground() and Game.darkness() == 1.0 and Game.crystals == cr0)
	assert(wu.site_hidden("still") and wu.unreachable().is_empty())
	var grass := 0
	for tv in wu.tiles:
		if tv == wu.T.GRASS or tv == wu.T.GRASS2 or tv == wu.T.TREE:
			grass += 1
	assert(grass == 0)
	await wait(0.6)
	await shot("26b_underground")
	wu.travel_pick("go:0")
	await wait(1.0)
	w3 = main.world
	assert(Game.region == 0 and not Game.underground() and Game.built.size() == home_built)
	# finał: przeczekanie jedenastu lat
	await go(w3, w3.crash + Vector2(0, 22))
	w3.choose_ending("finish")
	await wait(3.0)
	await shot("27_ending")
	Game.delete_save()
	print("AUTOTEST OK")
	get_tree().quit()


func go(w: Node, p: Vector2) -> void:
	w.player.position = p
	w.cam.position = p
	await wait(0.3)


func press_action(_a: String) -> void:
	# bezpośrednio: użycie oliwy
	Game.oil -= 1
	Game.oil_t = Game.OIL_TIME
	await get_tree().process_frame


func press(_action: String) -> void:
	main.world.force_press = true
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
