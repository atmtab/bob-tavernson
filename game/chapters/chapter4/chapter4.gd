class_name Chapter4
extends Chapter
## Глава 4 «Что ты делаешь, Боб?»: огурцы за четвёртым столом, закрытие кампании и лист.

const DIR := "res://game/chapters/chapter4/"
const TAVERN := "res://game/chapters/prologue/tavern.json"
const HEROES := {"mrak": Vector2(1.26, 4.01), "lucien": Vector2(2.01, 3.26),
	"elmira": Vector2(3.0, 3.6), "aldebrand": Vector2(1.6, 5.1)}
## Что из поступков весит больше: сколько их нужно, чтобы класс подошёл полностью.
const CLASSES := {"help": 3.0, "talk": 7.0, "craft": 4.5, "brawl": 3.0}

var residents: Array[String] = [] # кто может исчезнуть во второй фазе
var bag: Array[String] = []

var _fixed := {}


func _ready() -> void:
	super()
	book = ScriptBook.new(DIR + "dialogue.txt")
	_run.call_deferred()


func _run() -> void:
	await title_card("Глава 4", "Что ты делаешь, Боб?")
	followers["ЛИСТ"] = ["character_sheet", 1.0]
	if Story.flags.get("stool") == "friend":
		followers["ТАБУРЕТ"] = ["stool_mimic", 1.6]
	await _last_evening()
	await _closing()
	await ClosingFight.new(self).run()
	await _quiet()
	await _sheet()
	await ui.fade_to(1.0, 2.0)
	Sfx.stop_all()
	finished.emit()


# --- Расстановка ----------------------------------------------------------------------

func _last_evening() -> void:
	await enter(TAVERN, Vector2(6.6, 1.6), "sw", "bob_sack")
	_dress_tavern()
	_seat_people()
	bag = ["item_bottled_dragon", "item_pickle_jar"] as Array[String]
	if Story.has("pie"):
		bag.append("item_pie")
	ui.set_bag(bag)
	ui.set_candles(Story.candles)
	ui.set_journal("Главное задание", [{"text": "Принести огурцы за четвёртый стол"},
		{"text": "Побочное: усадить героев как следует", "side": true}])
	Sfx.loop("tavern_room", -20.0)
	await _show(1.6)
	await talk("white_town")
	await talk("heroes_table")
	for id in HEROES:
		spot("fix_" + id, {"mrak": "Поправить капюшон", "lucien": "Поправить лютню",
			"elmira": "Не трогать палец", "aldebrand": "Поставить шлем рядом"}[id], HEROES[id], _fix.bind(id), 58, 1.0)
	spot("stranger", "Четвёртый стол", Vector2(9.41, 6.0), _jar, 50, 1.4)
	for who in [["guido", "ГВИДО"], ["aglaya", "АГЛАЯ"], ["vesy", "ВЕСЫ"], ["marta", "МАРТА"], ["widow", "ВДОВА"], ["gustav", "ГУСТАВ"]]:
		spot(who[0], String(who[1]).capitalize(), cast[who[1]].cell, _look.bind("look_" + who[0]), 56, 1.1)
	spot("window", "Окно", Vector2(-0.3, 3.0), _look.bind("look_window"), 60, 0.9)
	mark(HEROES["mrak"], 60)
	await _until_left()


func _dress_tavern() -> void:
	room.background = GameUI.NIGHT
	room.set_wall(Vector2i(8, 0), "wall_cellar_door_open_ne")
	room.remove_prop("bill")
	room.modulate = Color(0.92, 0.86, 0.9)
	room.add_prop("chandelier", "chandelier", Vector2(5.6, 4.21), 92)
	for at in [HEROES["elmira"] - Vector2(0.01, 0.01), HEROES["aldebrand"] - Vector2(0.01, 0.01)]:
		room.add_prop("", "stool", at)
		room.block("stool%s" % at, at, Vector2(0.1, 0.1))
	room.whiten(Rect2i(10, 0, 1, 9), "white")
	room.whiten(Rect2i(0, 8, 11, 1), "white")
	room.block("edge1", Vector2(10.6, 4.0), Vector2(0.6, 5.0))
	room.block("edge2", Vector2(5.0, 8.6), Vector2(6.0, 0.6))
	for id in HEROES:
		room.add_prop(id, "char_%s_frozen_sit" % id, HEROES[id])


func _seat_people() -> void:
	add_actor("НЕЗНАКОМЕЦ", "stranger", Vector2(9.41, 5.86), "sw", true, false)
	var seated := [["АГЛАЯ", "aglaya", Vector2(2.16, 7.01), "nw"], ["ВЕСЫ", "vesy", Vector2(7.21, 6.66), "sw"],
		["ЦИРЮЛЬНИК", "barber", Vector2(6.46, 7.41), "se"], ["МОГИЛЬЩИК", "gravedigger", Vector2(4.86, 4.21), "se"],
		["ВДОВА", "widow", Vector2(5.61, 3.46), "sw"], ["НОВИЧОК", "newbie", Vector2(6.36, 4.21), "nw"]]
	for p in seated:
		add_actor(p[0], p[1], p[2], p[3], true, false)
	add_actor("МАРТА", "marta", Vector2(3.6, 5.3), "nw")
	add_actor("ПЕКАРЬ", "baker", Vector2(0.4, 5.6), "se")
	add_actor("ГВИДО", "guido", Vector2(0.6, 6.9), "se")
	add_actor("ГУСТАВ", "gustav", Vector2(8.6, 2.4), "sw")
	residents = ["ЦИРЮЛЬНИК", "ВЕСЫ", "НОВИЧОК", "ГВИДО", "АГЛАЯ", "МОГИЛЬЩИК"]
	if Story.has("dog"):
		add_actor("СОБАКА", "dog", Vector2(6.3, 1.0), "sw")


# --- Сцена 1. Огурцы ---------------------------------------------------------------------

func _fix(id: String) -> void:
	remove_spot("fix_" + id)
	_fixed[id] = true
	var node: Sprite2D = room.props[id]
	var t := create_tween()
	t.tween_property(node, "position:y", node.position.y - 2.0, 0.12)
	t.tween_property(node, "position:y", node.position.y, 0.12)
	Sfx.play("mug", -10.0, 1.3)
	await talk("fix_" + id)
	if _fixed.size() == HEROES.size():
		await talk("fix_all")
		mark(Vector2(9.41, 5.86), 54)
	else:
		for other in HEROES:
			if not _fixed.has(other):
				mark(HEROES[other], 60)
				break


func _jar() -> void:
	if _fixed.size() < HEROES.size():
		await talk("not_yet")
		return
	unmark()
	spots.clear()
	_leaving = true
	bag.erase("item_pickle_jar")
	ui.set_bag(bag)
	room.add_prop("jar", "item_pickle_jar", Vector2(9.42, 6.62), 18)
	Sfx.play("mug")
	done_without_roll()
	await wait(0.8)
	Sfx.play("quest", 0.0)
	ui.flash(Color("#f2c14e66"), 1.4)
	ui.set_journal("Главное задание", [{"text": "Принести огурцы за четвёртый стол", "done": true}])
	await talk("jar")
	shake(6.0)
	Sfx.play("paper", 0.0, 0.5)
	for stage in ["faded", "pencil", "white"]:
		for x in [8, 9]:
			if x != 8 or stage != "white":
				room.whiten_cell(Vector2i(x, 0), stage)
		room.whiten(Rect2i(0, 7, 1, 1), stage)
		await wait(0.5)
	await talk("jar_shake")
	var guest: Actor = cast["НЕЗНАКОМЕЦ"]
	focus(guest)
	guest.hold("item_pickle", Vector2(6, -22))
	await wait(1.6)
	Sfx.play("knock", -6.0, 1.9)
	await talk("crunch")
	guest.drop()
	guest.set_skin("stranger_unhooded")
	await wait(1.8)
	await talk("faceless")
	bag.append("item_letter")
	ui.set_bag(bag)
	Sfx.play("paper")
	ui.set_journal("Главное задание", [{"text": "Принести огурцы за четвёртый стол", "done": true},
		{"text": "Дойти до Ширмы"}])
	await wait(0.8)
	_leave()


# --- Сцена 2. Закрытие кампании --------------------------------------------------------------

func _closing() -> void:
	focus(bob)
	await bob.walk(room.path(bob.cell, Vector2(6.4, 5.6)))
	Sfx.stop_loop("tavern_room", 0.4)
	for i in 3:
		Sfx.play("mug", -2.0, 0.4)
		await wait(0.7)
	Sfx.play("creak", -2.0, 0.7)
	var man := add_actor("СНОСКИН", "snoskin", Vector2(0.9, 7.2), "se", false, false)
	man.hold("item_folder", Vector2(16, -24))
	focus(man)
	await man.walk(room.path(man.cell, Vector2(3.9, 6.2)))
	room.block("СНОСКИН", man.cell, Vector2(0.12, 0.12))
	man.look_at_cell(bob.cell)
	await talk("midnight")
	await _vanish("chandelier")
	await talk("close_lamp")
	room.modulate = Color(0.78, 0.76, 0.88)
	await _vanish_hearth()
	await talk("close_hearth")
	ui.hide_journal()


func _vanish(id: String) -> void:
	focus(room.props[id])
	Sfx.play("paper", -2.0, 0.6)
	for stage in ["faded", "pencil", "white"]:
		room.set_stage(room.props[id], stage)
		await wait(0.35)
	focus(null)


func _vanish_hearth() -> void:
	room.whiten(Rect2i(5, 0, 1, 1), "faded")
	Sfx.play("paper", -2.0, 0.6)
	await wait(0.5)
	room.whiten(Rect2i(5, 0, 1, 1), "pencil")
	await wait(0.5)


# --- Фаза 3. Тишина ------------------------------------------------------------------------------

func _quiet() -> void:
	Sfx.stop_all()
	ui.hide_boss()
	ui.hide_queue()
	ui.hide_candles()
	ui.set_bag([])
	await talk("phase_three")
	Sfx.play("paper", 0.0, 0.5)
	for key in cast:
		if not key in ["БОБ", "СНОСКИН"]:
			cast[key].visible = false
	for key in followers:
		cast[key].visible = false
	# Остаются стол с героями, Боб и Ширма в окне.
	room.clear_marks()
	bob.look_at_cell(HEROES["elmira"])
	var near := create_tween()
	near.tween_property(bob, "cell", Vector2(4.6, 4.8), 1.8).set_trans(Tween.TRANS_SINE)
	var light := create_tween()
	light.tween_method(RenderingServer.set_default_clear_color, GameUI.NIGHT, GameUI.BLANK, 2.4)
	light.parallel().tween_property(room, "modulate", Color.WHITE, 2.4)
	for stage in ["faded", "pencil", "white"]:
		for x in room.size.x:
			for y in room.size.y:
				if x > 3 or y > 5 or y < 2:
					room.whiten(Rect2i(x, y, 1, 1), stage)
		await wait(0.8)
	bob.look_at_cell(HEROES["elmira"])
	focus(bob)
	await wait(2.5)
	await talk("quiet")
	await wait(1.2)
	Sfx.play("die_small", -14.0, 1.3)
	await wait(0.5)
	Sfx.play("die_small", -16.0, 1.1)
	await wait(1.6)
	await talk("quiet_2")
	if Story.has("chronicle"):
		await wait(1.0)
		await talk("chronicle")
	await wait(3.0)
	Sfx.play("die_small", -6.0)
	var small := Art.sprite("ui_action_roll")
	small.position = bob.position + Vector2(-90, 18)
	room.things.add_child(small)
	var t := create_tween()
	t.tween_property(small, "position", bob.position + Vector2(-26, 14), 1.1).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	await t.finished
	await wait(1.6)
	await talk("question")
	await wait(1.4)
	await talk("question_2")
	small.queue_free()


# --- Сцена 4. Лист ------------------------------------------------------------------------------------

func _sheet() -> void:
	var sheet: Actor = cast["ЛИСТ"]
	sheet.visible = true
	remove_follower("ЛИСТ")
	sheet.cell = bob.cell + Vector2(-0.7, 0.7)
	sheet.look_at_cell(bob.cell)
	Sfx.play("paper")
	await talk("sheet")
	var pick: int = await ui.choose("Что ты делаешь, Боб?", ["Подписать.", "Не подписывать."])
	Story.flags["signed"] = pick == 0
	if pick == 0:
		await _sign(sheet)
	else:
		Sfx.play("paper", 0.0, 1.2)
		await talk("refuse")
		done_without_roll()
	await wait(1.0)
	await talk("rules")
	await wait(1.6)
	await talk("rules_end")
	await _colors_back()
	await talk("after")
	await talk("to_bed")


func _sign(sheet: Actor) -> void:
	Sfx.play("paper", 0.0, 1.2)
	await talk("sign")
	var kind := best_class()
	Story.flags["class"] = kind
	await talk("sign_" + kind)
	sheet.visible = false
	bob.set_skin("bob_leveled")
	Sfx.play("quest")
	ui.flash(Color("#f2c14e88"))
	await wait(1.0)
	await talk("sign_roll")
	var at := bob.cell + Vector2(2.1, 0.4)
	var die := GiantDie.create(at)
	room.things.add_child(die)
	Sfx.play("die_fall", -4.0)
	focus(die)
	var face := randi_range(1, 20)
	Story.flags["first_roll"] = face
	await die.fall(face, func():
		Sfx.play("die_hit")
		shake(9.0))
	await wait(0.8)
	focus(bob)
	bob.hold("item_mug", Vector2(12, -20))
	await talk("sign_done")
	bob.drop()
	die.queue_free()


## Класс зависит от того, чего Боб за акт сделал больше.
static func best_class() -> String:
	var best := "help"
	var score := 0.0
	for kind in CLASSES:
		var s: float = Story.flags.get("deed_" + kind, 0) / CLASSES[kind]
		if s > score:
			score = s
			best = kind
	return best


func _colors_back() -> void:
	ui.flash(Color(1, 1, 1, 0.8), 1.6)
	Sfx.play("ok")
	Sfx.loop("tavern_room", -16.0)
	Sfx.loop("tavern_tune", -18.0)
	RenderingServer.set_default_clear_color(GameUI.NIGHT)
	room.modulate = Color(0.95, 0.9, 0.92)
	room.clear_marks()
	room.whiten(Rect2i(0, 0, 10, 8), "color")
	for key in cast:
		cast[key].visible = key != "ЛИСТ" or not Story.has("signed")
		cast[key].tint(Color.WHITE)
	await wait(1.6)
