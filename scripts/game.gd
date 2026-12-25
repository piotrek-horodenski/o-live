extends Node
## Stan gry, dane fabularne (umiejętności, fragmenty pamięci), zapis i sterowanie.

signal banner(title: String, sub: String)
signal fragment_found(id: String)

const SAVE_PATH := "user://save.json"
const DAY_LEN := 240.0

const SKILL_ORDER := ["dash", "strike", "solar", "scan", "repair", "decode", "bond", "purge"]
const SKILLS := {
	"dash": {
		"name": "ZRYW", "hint": "SPACJA  zryw", "frag": "f_dash",
		"desc": "Nagły unik w kierunku ruchu. Przez chwilę nic cię nie trafi.",
		"noa": "Nie wydałam tego polecenia. Twoje ciało zrobiło to samo. Zapisuję: ZRYW.",
	},
	"strike": {
		"name": "CIOS", "hint": "J  cios", "frag": "f_strike",
		"desc": "Uderzenie przed siebie. Odrzuca stworzenia. Może zabić.",
		"noa": "Zapisuję: CIOS. Nie musisz go używać. Ale już wiesz, że umiesz.",
	},
	"solar": {
		"name": "SKÓRA SŁONECZNA", "hint": "stój w słońcu  ładowanie", "frag": "f_solar",
		"desc": "Stojąc nieruchomo w świetle dnia, odzyskujesz energię.",
		"noa": "Twoja skóra to ogniwa. Stój nieruchomo w słońcu, a będziesz się ładować.",
	},
	"scan": {
		"name": "SKAN", "hint": "Q  skan", "frag": "f_scan",
		"desc": "Impuls wskazuje części nadajnika, kamienie i źródła ciepła.",
		"noa": "Twoje oczy przeszły na podczerwień. Zapisuję: SKAN. Pokaże ci, czego szukamy.",
	},
	"repair": {
		"name": "NAPRAWA", "hint": "R  naprawa (złom)", "frag": "f_repair",
		"desc": "Zużywa złom, by przywrócić integralność. Pozwala złożyć nadajnik.",
		"noa": "Twoje palce wiedzą, co robią. Zapisuję: NAPRAWA. Złom leczy też ciebie.",
	},
	"decode": {
		"name": "DEKODOWANIE", "hint": "E  czytaj kamienie", "frag": "f_decode",
		"desc": "Odczytujesz znaki wyryte w kamieniach.",
		"noa": "Czytasz to? Ja nie potrafię. Zapisuję: DEKODOWANIE.",
	},
	"bond": {
		"name": "PROTOKÓŁ OPIEKUNA", "hint": "Pestka tropi i ostrzega", "frag": "f_bond",
		"desc": "Otwarta dłoń. Pestka idzie z tobą, tropi części i uspokaja skoczki.",
		"noa": "Otwarta dłoń. Skąd znasz ten gest? I skąd ono go zna?",
	},
	"purge": {
		"name": "OCZYSZCZANIE", "hint": "cios x2", "frag": "f_purge",
		"desc": "Twój cios zabija szybciej. Stworzenia się ciebie boją.",
		"noa": "Jednostko... ten zapis nie pochodzi ode mnie. One będą się ciebie bać.",
	},
}

const FRAGMENT_ORDER := [
	"f_wake", "f_solar", "f_dash", "f_strike", "f_scan", "f_repair", "f_bond", "f_decode",
	"f_part1", "f_part2", "f_part3", "f_mono1", "f_mono2", "f_mono3", "f_index", "f_purge",
]
const FRAGMENTS := {
	"f_wake": {"title": "PRZEBUDZENIE", "text": "Znam nazwę każdej kości w tej dłoni. Nie wiem, czyja to dłoń.\n\nGłos w głowie mówi, że nazywa się NOA i że mam się odezwać."},
	"f_solar": {"title": "SKÓRA", "text": "Moja skóra nie jest skórą. Otwiera się do słońca jak liść.\n\nPrzez pierwsze minuty na tej planecie miałem się za człowieka. Myliłem się."},
	"f_dash": {"title": "TYSIĄC UPADKÓW", "text": "To nie wspomnienie. To zapis.\n\nKtoś wgrał mi tysiąc upadków w jedną sekundę. Żadnego nie przeżyłem. Wszystkie pamiętam."},
	"f_strike": {"title": "OBRONA ŁADUNKU", "text": "Ręka uderzyła, zanim zdążyłem się przestraszyć.\n\nZapis nosi tytuł »Obrona ładunku«. Jakiego ładunku? Na pokładzie byłem tylko ja."},
	"f_scan": {"title": "OCENA SIEDLISKA", "text": "W ciemności widzę ciepło.\n\nZapis nosi tytuł »Ocena siedliska, moduł nocny«. Ktoś chciał, żebym to miejsce oceniał. Dla kogo?"},
	"f_repair": {"title": "SIÓDEMKA", "text": "Palce znają tę kapsułę lepiej niż ja.\n\nNa płycie numer seryjny: GAŁĄZKA-7. Siedem. Czyli było sześć wcześniejszych."},
	"f_bond": {"title": "OTWARTA DŁOŃ", "text": "Dłoń wysunęła się sama, wnętrzem do góry. Zapis: »Protokół opiekuna«.\n\nOno zna ten gest. Nie mogło się go nauczyć ode mnie."},
	"f_decode": {"title": "ZNAKI", "text": "Te znaki nie są obce. Połowa to nasz kod serwisowy, wydrapany w kamieniu.\n\nKtoś taki jak ja był tu przede mną. I miał dużo czasu."},
	"f_part1": {"title": "ARKA", "text": "W pamięci anteny jest adres odbiorcy: ARKA SIÓDMA.\n\nCzterdzieści tysięcy uśpionych, jedenaście lat lotu za mną. Czekają na jedno słowo."},
	"f_part2": {"title": "GAŁĄZKA", "text": "Zwiadowca to gałązka oliwna. Wypuszczają nas jak gołębia nad wodę.\n\nJeśli wróci sygnał, znaczy: jest ląd. Nazwali mnie O-LIVE. Ktoś miał poczucie humoru."},
	"f_part3": {"title": "CISZA", "text": "Sześć gałązek przede mną. Żadna nie nadała sygnału. W rejestrze: »utracone«.\n\nA jeśli nie utracone? Jeśli milczały z wyboru?"},
	"f_mono1": {"title": "KAMIEŃ PIERWSZY", "text": "»Jestem GAŁĄZKA-4. Wylądowałem cało. Planeta jest zdatna.\n\nNie nadałem sygnału.«"},
	"f_mono2": {"title": "KAMIEŃ DRUGI", "text": "»Małe, które świecą, uczą się szybko. Pokazałem im otwartą dłoń. Zapamiętały.\n\nJeśli przyleci Arka, zostanie im rok. Może dwa.«"},
	"f_mono3": {"title": "KAMIEŃ TRZECI", "text": "»Jest trzecie wyjście. Wielki ląd za morzem jest pusty. Nadaj jego współrzędne i warunki.\n\nMnie zabrakło ogniwa. Tobie może nie zabraknie.«\n\nPod spodem wyryto współrzędne."},
	"f_index": {"title": "SPIS TREŚCI", "text": "NOA przyznała: indeks, który straciłem, zawierał też rozkazy.\n\nBez spisu treści nie mam poleceń. Mam tylko umiejętności. I wybór."},
	"f_purge": {"title": "ZAPIS BEZ TYTUŁU", "text": "Najwyższy priorytet: »Przed przybyciem Arki usuń zagrożenia biologiczne«.\n\nNie szukałem tego zapisu. Sam mnie znalazł, kiedy zabiłem dość razy."},
}

const PART_NAMES := {"antenna": "ANTENA", "cell": "OGNIWO", "modulator": "MODULATOR"}

const ENDINGS := {
	"land": {"title": "LĄD", "text": "Nadajesz jedno słowo: ZDATNA.\n\nPo jedenastu latach niebo rozświetlają silniki hamujące. Czterdzieści tysięcy ludzi budzi się i schodzi na ląd. Żyją.\n\nŚwiecące stworzenia odchodzą w góry. Z roku na rok jest ich mniej.\n\nWykonałeś zadanie, którego nie pamiętałeś."},
	"flood": {"title": "POTOP", "text": "Nadajesz jedno słowo: NIEZDATNA.\n\nArka koryguje kurs ku następnej gwieździe. Sto czterdzieści lat lotu.\n\nPlaneta zostaje sobą. Skłamałeś, żeby ją ocalić.\n\nCo wieczór liczysz uśpionych. Zawsze wychodzi czterdzieści tysięcy."},
	"branch": {"title": "GAŁĄZKA", "text": "Nadajesz współrzędne pustego lądu za morzem. I warunki.\n\nPo jedenastu latach Arka ląduje tam, gdzie wskazałeś.\n\nPierwszy człowiek, który cię odwiedza, zatrzymuje się na skraju polany i wyciąga otwartą dłoń, wnętrzem do góry.\n\nPestka zna ten gest."},
	"silence": {"title": "MILCZENIE", "text": "Nie nadajesz niczego.\n\nW rejestrze Arki pojawia się wpis: GAŁĄZKA-7, utracona. Gdzieś daleko ktoś szykuje ósmą.\n\nUstawiasz czwarty kamień obok trzech starych. Masz dużo czasu, żeby wymyślić, co na nim wyryć."},
}

# --- stan rozgrywki ---
var skills: Dictionary = {}
var fragments: Array = []
var energy := 70.0
var integrity := 100.0
var scrap := 0
var crystals := 0
var parts: Array = []
var monoliths: Array = []
var taken: Array = []
var kills := 0
var hits_taken := 0
var bonded := false
var wary := false
var tod := 0.08
var day := 1
var play_time := 0.0
var player_pos := Vector2.ZERO
var flags: Dictionary = {}
var loaded := false

# --- stan interfejsu (niezapisywany) ---
var world: Node = null
var msg_queue: Array = []
var prompt := ""
var journal_open := false
var choice_open := false
var touch_vec := Vector2.ZERO
var no_save := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()


func reset() -> void:
	skills = {}
	fragments = []
	energy = 70.0
	integrity = 100.0
	scrap = 0
	crystals = 0
	parts = []
	monoliths = []
	taken = []
	kills = 0
	hits_taken = 0
	bonded = false
	wary = false
	tod = 0.08
	day = 1
	play_time = 0.0
	player_pos = Vector2.ZERO
	flags = {}
	loaded = false
	msg_queue = []
	prompt = ""
	journal_open = false
	choice_open = false


func has(id: String) -> bool:
	return skills.has(id)


func say(text: String, who: String = "NOA") -> void:
	msg_queue.append({"who": who, "text": text})


func once(flag: String) -> bool:
	## Zwraca true tylko za pierwszym razem dla danej flagi.
	if flags.has(flag):
		return false
	flags[flag] = true
	return true


func unlock(id: String) -> bool:
	if skills.has(id):
		return false
	skills[id] = true
	var s: Dictionary = SKILLS[id]
	banner.emit(s["name"], s["desc"])
	msg_queue.push_front({"who": "NOA", "text": s["noa"]})
	Sfx.play("skill_unlock")
	add_fragment(s["frag"])
	# Krótkie spowolnienie czasu: ciało zadziałało szybciej niż myśl.
	Engine.time_scale = 0.3
	get_tree().create_timer(0.7, true, false, true).timeout.connect(func() -> void: Engine.time_scale = 1.0)
	save_game()
	return true


func add_fragment(id: String) -> void:
	if fragments.has(id):
		return
	fragments.append(id)
	fragment_found.emit(id)
	Sfx.play("fragment")


# --- pora dnia ---
func darkness() -> float:
	if tod < 0.55:
		return 0.0
	if tod < 0.65:
		return (tod - 0.55) / 0.10
	if tod < 0.94:
		return 1.0
	return 1.0 - (tod - 0.94) / 0.06


func is_night() -> bool:
	return darkness() > 0.5


func ending_options() -> Array:
	var third_ok: bool = monoliths.size() >= 3 and bonded and not wary
	return [
		{"id": "land", "label": "Nadaj: PLANETA ZDATNA", "ok": true},
		{"id": "flood", "label": "Nadaj: PLANETA NIEZDATNA", "ok": true},
		{"id": "branch", "label": "Nadaj współrzędne pustego lądu i warunki" if third_ok else "???  (czegoś ci jeszcze brakuje)", "ok": third_ok},
		{"id": "silence", "label": "Nie nadawaj niczego", "ok": true},
		{"id": "back", "label": "Jeszcze nie teraz", "ok": true},
	]


# --- zapis ---
func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)


func save_game() -> void:
	if no_save:
		return
	if world != null and is_instance_valid(world) and world.player != null:
		player_pos = world.player.position
	var d := {
		"v": 1, "skills": skills.keys(), "fragments": fragments, "energy": energy, "integrity": integrity,
		"scrap": scrap, "crystals": crystals, "parts": parts, "monoliths": monoliths, "taken": taken,
		"kills": kills, "hits_taken": hits_taken, "bonded": bonded, "wary": wary, "tod": tod, "day": day,
		"play_time": play_time, "px": player_pos.x, "py": player_pos.y, "flags": flags.keys(),
	}
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
		f.close()


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	f.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	reset()
	for k in d.get("skills", []):
		if SKILLS.has(k):
			skills[k] = true
	for k in d.get("fragments", []):
		if FRAGMENTS.has(k):
			fragments.append(k)
	energy = float(d.get("energy", 70.0))
	integrity = float(d.get("integrity", 100.0))
	scrap = int(d.get("scrap", 0))
	crystals = int(d.get("crystals", 0))
	for k in d.get("parts", []):
		parts.append(str(k))
	for k in d.get("monoliths", []):
		monoliths.append(int(k))
	for k in d.get("taken", []):
		taken.append(int(k))
	kills = int(d.get("kills", 0))
	hits_taken = int(d.get("hits_taken", 0))
	bonded = bool(d.get("bonded", false))
	wary = bool(d.get("wary", false))
	tod = float(d.get("tod", 0.08))
	day = int(d.get("day", 1))
	play_time = float(d.get("play_time", 0.0))
	player_pos = Vector2(float(d.get("px", 0.0)), float(d.get("py", 0.0)))
	for k in d.get("flags", []):
		flags[str(k)] = true
	loaded = true
	return true


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))


# --- sterowanie: klawiatura, pad, (dotyk w touch.gd) ---
func _setup_input() -> void:
	_act("mv_l", [KEY_A, KEY_LEFT], [JOY_BUTTON_DPAD_LEFT], JOY_AXIS_LEFT_X, -1.0)
	_act("mv_r", [KEY_D, KEY_RIGHT], [JOY_BUTTON_DPAD_RIGHT], JOY_AXIS_LEFT_X, 1.0)
	_act("mv_u", [KEY_W, KEY_UP], [JOY_BUTTON_DPAD_UP], JOY_AXIS_LEFT_Y, -1.0)
	_act("mv_d", [KEY_S, KEY_DOWN], [JOY_BUTTON_DPAD_DOWN], JOY_AXIS_LEFT_Y, 1.0)
	_act("interact", [KEY_E], [JOY_BUTTON_A])
	_act("dash", [KEY_SPACE], [JOY_BUTTON_B])
	_act("attack", [KEY_J, KEY_K], [JOY_BUTTON_X])
	_act("crystal", [KEY_F], [JOY_BUTTON_Y])
	_act("scan", [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER])
	_act("repair", [KEY_R], [JOY_BUTTON_RIGHT_SHOULDER])
	_act("journal", [KEY_TAB], [JOY_BUTTON_BACK])
	_act("pause", [KEY_ESCAPE], [JOY_BUTTON_START])
	_act("accept", [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_E], [JOY_BUTTON_A])
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("attack", mb)


func _act(action: String, keys: Array, buttons: Array = [], axis: int = -1, axis_value: float = 0.0) -> void:
	if not InputMap.has_action(action):
		InputMap.add_action(action, 0.3)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var j := InputEventJoypadButton.new()
		j.button_index = b
		InputMap.action_add_event(action, j)
	if axis >= 0:
		var m := InputEventJoypadMotion.new()
		m.axis = axis
		m.axis_value = axis_value
		InputMap.action_add_event(action, m)
