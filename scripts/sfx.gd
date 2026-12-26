extends Node
## Dźwięk. Każdy efekt ma identyfikator. Jeśli w res://audio/sfx/ leży plik
## <id>.mp3 (albo .ogg/.wav), gra użyje go. Jeśli pliku jeszcze nie ma, zagra
## prosty zastępczy "bip" generowany w kodzie. Dzięki temu pliki z ElevenLabs
## można dokładać stopniowo, bez zmian w kodzie. Lista: docs/DZWIEKI.md

const EXTS := ["mp3", "ogg", "wav"]

# id: [częstotliwość start, częstotliwość koniec, czas (s), udział szumu, głośność]
const FALLBACK := {
	"ui_select": [520.0, 520.0, 0.05, 0.0, 0.25],
	"ui_confirm": [520.0, 880.0, 0.12, 0.0, 0.3],
	"noa_blip": [900.0, 860.0, 0.025, 0.0, 0.12],
	"dash": [300.0, 900.0, 0.16, 0.5, 0.35],
	"strike": [240.0, 80.0, 0.14, 0.6, 0.45],
	"hit_creature": [180.0, 90.0, 0.1, 0.4, 0.4],
	"creature_die": [300.0, 40.0, 0.35, 0.5, 0.4],
	"hurt": [160.0, 60.0, 0.22, 0.7, 0.5],
	"pickup_scrap": [400.0, 600.0, 0.08, 0.2, 0.3],
	"pickup_crystal": [900.0, 1500.0, 0.14, 0.0, 0.3],
	"pickup_part": [440.0, 1320.0, 0.5, 0.0, 0.4],
	"use_crystal": [600.0, 1200.0, 0.3, 0.1, 0.35],
	"repair": [200.0, 400.0, 0.3, 0.5, 0.35],
	"solar_open": [220.0, 660.0, 0.8, 0.05, 0.3],
	"scan_ping": [1400.0, 500.0, 0.5, 0.0, 0.3],
	"skill_unlock": [220.0, 1760.0, 0.7, 0.1, 0.45],
	"fragment": [660.0, 990.0, 0.4, 0.0, 0.25],
	"monolith": [110.0, 220.0, 0.9, 0.1, 0.4],
	"pestka_chirp": [1200.0, 1800.0, 0.12, 0.0, 0.25],
	"pestka_warn": [900.0, 500.0, 0.25, 0.2, 0.3],
	"cierniak_growl": [90.0, 60.0, 0.5, 0.6, 0.4],
	"acid_sizzle": [2000.0, 1000.0, 0.2, 0.9, 0.25],
	"nightfall": [330.0, 110.0, 1.2, 0.05, 0.3],
	"dawn": [220.0, 660.0, 1.2, 0.0, 0.3],
	"shutdown": [400.0, 30.0, 1.0, 0.2, 0.45],
	"intro_impact": [120.0, 30.0, 0.8, 0.8, 0.7],
	"intro_alarm": [700.0, 500.0, 0.4, 0.0, 0.3],
	"crash": [90.0, 20.0, 1.4, 0.9, 0.7],
	"transmit": [300.0, 2400.0, 1.6, 0.05, 0.4],
	"rain": [900.0, 600.0, 1.2, 0.95, 0.25],
	"throw": [500.0, 1100.0, 0.14, 0.5, 0.3],
	"deny": [190.0, 140.0, 0.14, 0.15, 0.3],
	"glitch": [3000.0, 200.0, 0.3, 0.85, 0.3],
	"oil": [300.0, 520.0, 0.35, 0.15, 0.3],
	"spark": [2200.0, 300.0, 0.25, 0.5, 0.45],
	"water": [500.0, 900.0, 0.18, 0.3, 0.3],
	"build": [160.0, 480.0, 0.5, 0.4, 0.4],
	"signal_in": [1800.0, 600.0, 0.9, 0.15, 0.35],
	"pickup_herb": [700.0, 1000.0, 0.09, 0.3, 0.25],
	"pickup_stone": [220.0, 160.0, 0.09, 0.5, 0.35],
}

var _cache: Dictionary = {}
var _players: Array = []
var _next := 0
var _music: AudioStreamPlayer
var _music_id := ""
var muted := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 8:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_players.append(p)
	_music = AudioStreamPlayer.new()
	_music.volume_db = -8.0
	add_child(_music)


func _find(dir: String, id: String) -> AudioStream:
	for ext in EXTS:
		var path := "res://audio/%s/%s.%s" % [dir, id, ext]
		if ResourceLoader.exists(path):
			var res: Resource = load(path)
			if res is AudioStream:
				return res
	return null


func play(id: String, volume_db: float = 0.0) -> void:
	if muted:
		return
	if not _cache.has(id):
		var st: AudioStream = _find("sfx", id)
		if st == null and FALLBACK.has(id):
			var f: Array = FALLBACK[id]
			st = _synth(f[0], f[1], f[2], f[3], f[4])
		_cache[id] = st
	var stream: AudioStream = _cache[id]
	if stream == null:
		return
	var p: AudioStreamPlayer = _players[_next]
	_next = (_next + 1) % _players.size()
	p.stream = stream
	p.volume_db = volume_db
	p.play()


func music(id: String) -> void:
	## Muzyka i tła grają tylko z plików (res://audio/music/<id>.mp3).
	if id == _music_id:
		return
	_music_id = id
	_music.stop()
	if id == "" or muted:
		return
	var st: AudioStream = _find("music", id)
	if st == null:
		return
	if st is AudioStreamMP3:
		(st as AudioStreamMP3).loop = true
	elif st is AudioStreamOggVorbis:
		(st as AudioStreamOggVorbis).loop = true
	_music.stream = st
	_music.play()


func _synth(f0: float, f1: float, dur: float, noise: float, vol: float) -> AudioStreamWAV:
	var rate := 22050
	var n := int(dur * rate)
	var data := PackedByteArray()
	data.resize(n * 2)
	var ph := 0.0
	for i in n:
		var t := float(i) / float(n)
		ph += TAU * lerpf(f0, f1, t) / rate
		var s := sin(ph)
		s = (signf(s) * 0.4 + s * 0.6) * (1.0 - noise) + randf_range(-1.0, 1.0) * noise
		s *= (1.0 - t) * vol
		data.encode_s16(i * 2, int(clampf(s, -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.stereo = false
	w.data = data
	return w
