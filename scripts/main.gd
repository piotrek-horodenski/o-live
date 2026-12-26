extends Node
## Korzeń gry: przełącza ekran tytułowy, intro, rozgrywkę i zakończenia.

const WorldS = preload("res://scripts/world.gd")
const HudS = preload("res://scripts/hud.gd")
const TouchS = preload("res://scripts/touch.gd")
const IntroS = preload("res://scripts/intro.gd")
const ScreensS = preload("res://scripts/screens.gd")

var ui: CanvasLayer
var world: Node = null
var current: Node = null


func _ready() -> void:
	ui = CanvasLayer.new()
	ui.layer = 10
	add_child(ui)
	var args := OS.get_cmdline_user_args()
	for a in args:
		if a.begins_with("--autotest"):
			Game.no_save = true
			Game.fixed_seed = 777
			Game.SAVE_PATH = "user://autotest_save.json"
			Sfx.muted = true
			var at: Node = load("res://scripts/autotest.gd").new()
			at.main = self
			at.args = args
			add_child(at)
			return
	show_title()


func _clear() -> void:
	Engine.time_scale = 1.0
	Game.paused = false
	Game.cutscene = false
	Game.travel_open = false
	for ch in ui.get_children():
		ch.queue_free()
	if world != null and is_instance_valid(world):
		world.queue_free()
	world = null
	Game.world = null


func show_title() -> void:
	_clear()
	var s := ScreensS.new()
	s.mode = "title"
	s.picked.connect(_on_title_pick)
	ui.add_child(s)
	current = s


func _on_title_pick(id: String) -> void:
	match id:
		"new":
			Game.reset()
			Game.delete_save()
			show_intro()
		"continue":
			if Game.load_game():
				start_game()
			else:
				Game.reset()
				show_intro()
		"quick":
			Game.quick_start()
			Game.delete_save()
			start_game()
		"quit":
			get_tree().quit()


func show_intro() -> void:
	_clear()
	var i := IntroS.new()
	i.finished.connect(start_game)
	ui.add_child(i)
	current = i


func start_game() -> void:
	_clear()
	Sfx.music("")
	world = WorldS.new()
	world.ending_chosen.connect(show_ending)
	world.quit_to_menu.connect(show_title)
	world.answer_received.connect(show_answer)
	world.travelled.connect(func() -> void: start_game.call_deferred())
	add_child(world)
	ui.add_child(HudS.new())
	ui.add_child(TouchS.new())
	current = world


func show_answer() -> void:
	## Odpowiedź Arki: plansza na tle gry, po której zaczyna się drugi rozdział.
	Game.cutscene = true
	var s := ScreensS.new()
	s.mode = "answer"
	s.ending_id = Game.message if Game.message != "" else "silence"
	s.picked.connect(func(_x: String) -> void:
		s.queue_free()
		Game.cutscene = false
		if world != null and is_instance_valid(world):
			world.after_answer())
	ui.add_child(s)


func show_ending(id: String) -> void:
	Game.delete_save()
	_clear()
	var s := ScreensS.new()
	s.mode = "ending"
	s.ending_id = id
	s.picked.connect(func(_x: String) -> void: show_title())
	ui.add_child(s)
	current = s


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED:
		if world != null and is_instance_valid(world):
			Game.save_game()
