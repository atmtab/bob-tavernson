class_name Epilogue
extends Chapter
## Эпилог «Ручка»: ворота, белый лист за ними и таверна после титров.

const DIR := "res://game/chapters/epilogue/"
const TOWN := "res://game/chapters/chapter2/town.json"
const TAVERN := "res://game/chapters/prologue/tavern.json"
const ROAD_END := 32.0 # на этой клетке отъезжает камера

var _drawing := false
var _drawn := -1 # до какой колонки Мастер успел дорисовать дорогу
var _said := 0


func _ready() -> void:
	super()
	book = ScriptBook.new(DIR + "dialogue.txt")
	_run.call_deferred()


func _run() -> void:
	await title_card("Эпилог", "Ручка")
	followers["ГУСТАВ"] = ["gustav", 2.1]
	if Story.flags.get("stool") == "friend":
		followers["ТАБУРЕТ"] = ["stool_mimic", 1.2]
	await _gates()
	await _road()
	await _after_titles()
	finished.emit()


# --- Сцена 1. Ворота --------------------------------------------------------------------

func _gates() -> void:
	await enter(TOWN, Vector2(3.4, 6.8), "se", "bob_sack")
	RenderingServer.set_default_clear_color(GameUI.BLANK)
	for id in ["cart", "can", "dummy"]:
		room.remove_prop(id)
	room.whiten(Rect2i(6, 0, 16, 16), "pencil")
	room.whiten(Rect2i(0, 9, 22, 7), "pencil")
	room.whiten(Rect2i(16, 0, 6, 16), "white")
	room.whiten(Rect2i(0, 14, 22, 2), "white")
	room.whiten(Rect2i(9, 0, 5, 3), "color")
	add_actor("МАРТА", "marta", Vector2(4.4, 6.6), "sw")
	add_actor("ПЕКАРЬ", "baker", Vector2(2.2, 6.5), "se")
	add_actor("ГВИДО", "guido", Vector2(9.9, 1.2), "sw")
	add_actor("СНОСКИН", "snoskin", Vector2(8.7, 5.6), "ne")
	if Story.has("dog"):
		add_actor("СОБАКА", "dog", Vector2(1.6, 7.4), "se")
		spot("dog", "Собака", Vector2(1.6, 7.4), _look.bind("look_dog"), 30, 1.1)
	Sfx.loop("tavern_tune", -22.0)
	await _show(1.8)
	await talk("morning")
	ui.set_journal("Главное задание", [{"text": "Дойти до Ширмы"}])
	spot("marta", "Марта", Vector2(4.4, 6.6), _look.bind("look_marta"), 52, 1.1)
	spot("snoskin", "Сноскин", Vector2(8.7, 5.6), _look.bind("look_snoskin"), 70, 1.1)
	spot("white", "Карандашный дом", Vector2(9.0, 3.6), _look.bind("look_white"), 60, 1.0)
	spot("guido", "Гвидо", Vector2(9.9, 1.2), _guido, 58, 1.2)
	spot("gate", "Ворота", Vector2(11.2, 0.3), _look.bind("gate_early"), 90, 1.2)
	mark(Vector2(9.9, 1.2), 64)
	await _until_left()


func _guido() -> void:
	unmark()
	await talk("guido")
	await _stare()
	await talk("guido_2")
	# На экране остаётся одно действие.
	spots.clear()
	ui.hide_journal()
	Sfx.stop_loop("tavern_tune", 1.5)
	spot("gate", "Открыть", Vector2(11.2, 0.3), _open, 90, 1.4)


## Гвидо смотрит на табличку, на Боба и снова на табличку.
func _stare() -> void:
	var guard: Actor = cast["ГВИДО"]
	focus(guard)
	for at in [Vector2(9.3, 2.6), bob.cell, Vector2(9.3, 2.6)]:
		guard.look_at_cell(at)
		await wait(1.1)
	guard.look_at_cell(bob.cell)


func _open() -> void:
	_leaving = true
	spots.clear()
	await bob.walk(room.path(bob.cell, Vector2(11.2, 0.9)))
	bob.look_at_cell(Vector2(11.2, -1.0))
	await wait(1.2)
	Sfx.play("handle")
	await wait(0.9)
	Sfx.play("creak", 0.0, 0.8)
	await wait(0.7)
	room.remove_prop("gate")
	room.add_prop("gate", "city_gate_open", Vector2(11, -0.1))
	Sfx.loop("choir", -16.0, 2.0)
	no_roll += 1
	ui.success(to_screen(bob.position) - Vector2(0, 74), "Без броска")
	await wait(2.0)
	await talk("open")
	await ui.fade_to(1.0, 1.2)
	_leave()


# --- Дорога по белому листу ----------------------------------------------------------------

func _road() -> void:
	await enter(DIR + "road.json", Vector2(1.4, 4.0), "se", "bob_sack")
	RenderingServer.set_default_clear_color(GameUI.BLANK)
	await _show(1.6)
	await wait(1.0)
	await talk("empty")
	_drawing = true
	ui.set_hint("Идите к Ширме.")
	spot("screen", "Ширма", Vector2(35.0, 4.0), wait.bind(0.1), 60, 1.0)
	_leaving = false
	control = true
	while bob.cell.x < ROAD_END:
		await get_tree().process_frame
		await _on_the_way()
	control = false
	_leaving = true
	spots.clear()
	ui.set_hint("")
	ui.hide_prompt()
	bob.follow([Vector2(37.0, 4.0)] as Array[Vector2])
	var t := create_tween()
	t.tween_property(camera, "zoom", Vector2(0.5, 0.5), 5.0).set_trans(Tween.TRANS_SINE)
	await wait(2.0)
	await ui.card([
		["Конец первого акта", 36, GameUI.GOLD],
		["Боб Тавернсон и дверь, которую никто не запирал", 12, GameUI.PAPER]], 1.4)
	await wait(4.0)
	await ui.fade_to(1.0, 1.5)
	ui.clear_card()
	camera.zoom = Vector2.ONE
	Sfx.stop_all()


func _on_the_way() -> void:
	var steps := [7.0, 15.0, 23.0]
	if _said < steps.size() and bob.cell.x > steps[_said] and control:
		_said += 1
		control = false
		var walking := bob.is_walking()
		bob.stop()
		await talk("walk_%d" % _said)
		control = true
		# Кто шёл по клику, идёт дальше сам.
		if walking:
			bob.follow(room.path(bob.cell, Vector2(35.0, 4.0)))


func _process(delta: float) -> void:
	super(delta)
	if _drawing and bob and not _leaving or _drawing and bob and bob.is_walking():
		_draw_ahead()


## Мир появляется ровно на клетку впереди Боба, а позади обретает цвет.
func _draw_ahead() -> void:
	var front := mini(int(bob.cell.x) + 2, room.size.x - 1)
	while _drawn < front:
		_drawn += 1
		Sfx.play("paper", -16.0, randf_range(1.2, 1.6))
		for y in room.size.y:
			var from_road := absi(y - 4)
			if from_road == 0:
				room.set_floor(Vector2i(_drawn, y), "white_sketch_road")
			elif from_road <= 3 and (_drawn * 7 + y * 5) % 4 < 4 - from_road:
				room.set_floor(Vector2i(_drawn, y), "white_sketch_grass")
		if _drawn % 5 == 3:
			room.add_prop("", "tree_crooked_sketch", Vector2(_drawn, 1.6 if _drawn % 2 == 0 else 6.4))
		var ready := _drawn - 7
		if ready >= 0:
			for y in range(1, 8):
				if absi(y - 4) + (ready * 3 + y) % 2 <= 3:
					room.set_floor(Vector2i(ready, y), "path_05" if y == 4 else "grass_%d" % ((ready * 5 + y * 3) % 3))


# --- Сцена 2. После титров --------------------------------------------------------------------

func _after_titles() -> void:
	_drawing = false
	followers.clear()
	await enter(TAVERN, Vector2(2.6, 0.9))
	bob.visible = false
	room.set_wall(Vector2i(8, 0), "wall_cellar_door_open_ne")
	room.remove_prop("bill")
	room.modulate = Color(0.34, 0.34, 0.5)
	add_actor("МАРТА", "marta", Vector2(1.6, 0.9), "sw")
	add_actor("ПЕКАРЬ", "baker", Vector2(3.0, 0.9), "sw")
	var frozen := {}
	for id in Chapter4.HEROES:
		frozen[id] = room.add_prop(id, "char_%s_frozen_sit" % id, Chapter4.HEROES[id])
	for at in [Chapter4.HEROES["elmira"], Chapter4.HEROES["aldebrand"]]:
		room.add_prop("", "stool", at - Vector2(0.01, 0.01))
	focus(frozen["elmira"])
	await _show(2.0)
	await wait(2.0)
	Sfx.play("ok", -8.0, 1.5)
	await wait(1.0)
	await talk("far")
	focus(frozen["elmira"])
	await wait(1.2)
	var skins := {"mrak": "МРАК", "lucien": "ЛЮСЬЕН", "elmira": "ЭЛЬМИРА", "aldebrand": "АЛЬДЕБРАНД"}
	for id in skins:
		room.remove_prop(id)
		add_actor(skins[id], id, Chapter4.HEROES[id], "se", true, false)
		Sfx.play("click", -4.0, 1.2)
		await wait(0.35)
	var t := create_tween()
	t.tween_property(room, "modulate", Color(0.9, 0.86, 0.92), 1.4)
	Sfx.loop("tavern_room", -18.0)
	await talk("awake")
	var knight: Actor = cast["АЛЬДЕБРАНД"]
	focus(knight)
	await knight.walk(room.path(knight.cell, Vector2(8.0, 0.4)))
	knight.visible = false
	await wait(1.2)
	await talk("cellar")
	await talk("elmira")
	knight.visible = true
	focus(knight)
	await knight.walk(room.path(knight.cell, Vector2(6.2, 2.4)))
	var die := GiantDie.create(Vector2(5.6, 5.6))
	room.things.add_child(die)
	focus(die)
	Sfx.play("die_fall", -4.0)
	await die.fall(20, func():
		Sfx.play("die_hit")
		shake(9.0))
	await wait(1.0)
	await talk("twenty")
	Sfx.play("quest")
	ui.set_journal("Журнал героев", [{"text": "Найти и остановить Боба Тавернсона"}])
	focus(die)
	await wait(4.0)
	await ui.fade_to(1.0, 1.6)
	Sfx.stop_all()
