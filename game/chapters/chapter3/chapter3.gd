class_name Chapter3
extends Chapter
## Глава 3 «Квантовый огр»: развилка, загадка, зеркало злодея и дракон из пробки.

const DIR := "res://game/chapters/chapter3/"
const FORK := "res://game/chapters/chapter1/fork.json"
const WRONG := ["Лич.", "Время.", "Стыд.", "Концепция смерти.", "Герцог Вальдемар.", "Невидимый дракон.",
	"Плащ Альдебранда.", "Густав.", "Стена."]

var bag: Array[String] = []

var _seen := {} # в каких коридорах уже встретили огра
var _tricked := false
var _tried := {} # неверные ответы на загадку
var _theory := 1
var _heard := false # Эльмиру дослушали
var _on_gustav := {} # кого несёт Густав: спрайт -> место


func _ready() -> void:
	super()
	book = ScriptBook.new(DIR + "dialogue.txt")
	_run.call_deferred()


func _run() -> void:
	Sfx.loop("choir", -18.0, 3.0)
	await title_card("Глава 3", "Квантовый огр")
	followers["ЛИСТ"] = ["character_sheet", 1.0]
	if Story.flags.get("stool") == "friend":
		followers["ТАБУРЕТ"] = ["stool_mimic", 1.7]
	await _fork()
	await _riddle()
	await _mirror()
	await _treasure()
	finished.emit()


func _take(item: String) -> void:
	bag.append(item)
	ui.set_bag(bag)


# --- Сцена 1. Снова развилка -------------------------------------------------------

func _fork() -> void:
	await enter(FORK, Vector2(1.6, 6.0), "ne", "bob_torch")
	room.remove_prop("cart")
	for x in 6:
		for y in 2:
			room.whiten_cell(Vector2i(x, y), "white" if x + y * 2 < 4 and x != 3 else "faded")
	room.whiten_cell(Vector2i(3, 0), "faded")
	add_actor("АЛЬДЕБРАНД", "aldebrand", Vector2(2.8, 4.6), "ne")
	add_actor("ЭЛЬМИРА", "elmira", Vector2(3.8, 5.6), "ne")
	ui.set_candles(Story.candles)
	await _show(1.2)
	await talk("again")
	_goal(["второй спуск"])
	spot("left", "Левый коридор", Vector2(-0.2, 2.0), _meet.bind("left"), 74, 1.3)
	spot("right", "Правый коридор", Vector2(6.0, -0.2), _meet.bind("right"), 74, 1.3)
	spot("white", "Белое", Vector2(1.0, 1.0), _look.bind("look_white"), 24, 1.0)
	await _until_left()


func _meet(side: String) -> void:
	var at: Vector2 = {"left": Vector2(1.0, 2.6), "right": Vector2(6.0, 1.0)}[side]
	if not cast.has("ГУСТАВ"):
		Sfx.play("creak", -9.0, 0.45)
		add_actor("ГУСТАВ", "gustav", at, "se")
		Sfx.play("die_hit", -6.0, 0.8)
		shake(5.0)
		focus(cast["ГУСТАВ"])
		await wait(0.5)
		await talk("ogre_first")
	elif cast["ГУСТАВ"].cell.distance_to(at) < 1.0:
		await talk("ogre_same")
	else:
		await _dash(at)
		shake(4.0)
		await talk("ogre_second")
	_seen[side] = true
	if _seen.size() == 2 and not _tricked and get_spot("trick") == null:
		spot("trick", "Сделать вид, что выбираем", Vector2(3.4, 3.0), _trick, 40, 1.2)
		mark(Vector2(3.4, 3.0), 30)


## Огр перебегает из коридора в коридор куда быстрее, чем ему хотелось бы.
func _dash(to: Vector2) -> void:
	var ogre: Actor = cast["ГУСТАВ"]
	room.unblock("ГУСТАВ")
	focus(ogre)
	Sfx.play("step", -2.0, 0.6)
	ogre.look_at_cell(to)
	var t := create_tween()
	t.tween_property(ogre, "cell", to, 0.7)
	await t.finished
	ogre.look_at_cell(bob.cell)
	room.block("ГУСТАВ", to, Vector2(0.4, 0.3))


func _trick() -> void:
	unmark()
	_tricked = true
	remove_spot("trick")
	for id in ["left", "right"]:
		remove_spot(id)
	bob.look_at_cell(Vector2(0, 2))
	await _dash(Vector2(1.0, 2.6))
	bob.look_at_cell(Vector2(6, 0))
	await _dash(Vector2(6.0, 1.0))
	bob.look_at_cell(Vector2(0, 2))
	await _dash(Vector2(1.6, 2.6))
	await talk("trick")
	spot("ask", "Спросить огра", cast["ГУСТАВ"].cell, _ask, 80, 1.6)
	mark(cast["ГУСТАВ"].cell, 74)


func _ask() -> void:
	unmark()
	remove_spot("ask")
	Story.deed("talk")
	await talk("ask")
	var ogre: Actor = cast["ГУСТАВ"]
	ogre.stand_up()
	ogre.sit(ogre.cell, "se")
	Sfx.play("die_hit", -12.0, 0.7)
	shake(2.0)
	await wait(1.0)
	await talk("ask_sit")
	focus(ogre)
	ogre.look_at_cell(Vector2(0, 2))
	await wait(1.0)
	ogre.stand_up()
	ogre.look_at_cell(Vector2(6, 0))
	await wait(1.0)
	await talk("ask_choose")
	await _dash(Vector2(3.2, 1.6))
	ogre.look_at_cell(Vector2(3.2, -2.0))
	await wait(0.4)
	Sfx.play("die_hit", 0.0, 0.7)
	shake(11.0)
	room.set_wall(Vector2i(3, 0), "wall_dungeon_broken_ne")
	room.add_prop("", "rubble", Vector2(3.9, 0.9))
	done_without_roll()
	await wait(1.0)
	await talk("passage")
	add_follower("ГУСТАВ", "gustav", 2.1)
	_goal(["второй спуск", "третий коридор"])
	spot("exit", "Идти прямо", Vector2(3.0, -0.2), _leave, 74, 1.3)
	mark(Vector2(3, 0), 100)


## Поставить на плечи Густаву тех, кого он несёт.
func _load_gustav() -> void:
	for frozen in _on_gustav:
		cast["ГУСТАВ"].carry(frozen, _on_gustav[frozen])


# --- Сцена 2. Загадка для детей -----------------------------------------------------

func _riddle() -> void:
	await enter(DIR + "riddle.json", Vector2(1.4, 5.4), "ne", "bob_torch")
	add_actor("АЛЬДЕБРАНД", "aldebrand", Vector2(3.2, 2.0), "ne")
	add_actor("ЭЛЬМИРА", "elmira", Vector2(5.6, 1.8), "nw")
	ui.set_candles(Story.candles)
	await _show()
	focus(cast["АЛЬДЕБРАНД"])
	await describe("riddle_desc")
	await talk("riddle")
	_clock()
	ui.set_hint("Ответ можно назвать у двери. А Эльмиру можно просто дослушать.")
	spot("door", "Назвать ответ", Vector2(4.0, -0.2), _answer, 74, 1.4)
	spot("elmira", "Выслушать Эльмиру", Vector2(5.6, 1.8), _listen, 72, 1.3)
	await _until_left()


func _clock() -> void:
	ui.set_journal("Главное задание", [
		{"text": "Принести огурцы за четвёртый стол"},
		{"text": "Побочное: загадка для детей", "side": true},
		{"text": "Часов прошло: %d" % (_tried.size() + _theory - 1), "side": true}])


func _answer() -> void:
	ui.set_hint("")
	var left := range(WRONG.size()).filter(func(i: int): return not _tried.has(i))
	var options := left.map(func(i: int): return WRONG[i])
	if _heard:
		options.append("Ёлка.")
	options.append("Промолчать.")
	var pick: int = await ui.choose("«Зимой и летом одним цветом»", options)
	if pick == options.size() - 1:
		return
	if _heard and pick == options.size() - 2:
		await _open_riddle()
		return
	_tried[left[pick]] = true
	await talk("wrong_%d" % (left[pick] + 1))
	_clock()


func _listen() -> void:
	if _heard:
		await talk("theory_again")
		return
	_theory = 1
	ui.set_hint("")
	while _theory <= 4:
		await talk("theory_%d" % _theory)
		_theory += 1
		_clock()
		if _theory <= 4:
			var pick: int = await ui.choose("Эльмира переводит дух.", ["«Короче».", "Слушать дальше."])
			if pick == 0:
				_theory = 1
				_clock()
				await talk("theory_cut")
				return
	_heard = true
	Story.flags["elmira"] = true
	Story.deed("talk")
	await talk("theory_end")
	mark(Vector2(4, 0), 100)


func _open_riddle() -> void:
	unmark()
	remove_spot("door")
	remove_spot("elmira")
	await talk("fir")
	Sfx.play("creak", -2.0, 0.7)
	room.set_wall(Vector2i(4, 0), "wall_dungeon_arch_ne")
	done_without_roll()
	await wait(0.6)
	await talk("elmira_last")
	var at: Vector2 = cast["ЭЛЬМИРА"].cell
	var frozen := room.add_prop("elmira", "char_elmira_frozen", at)
	cast["ЭЛЬМИРА"].visible = false
	Sfx.stop_loop("choir", 0.1)
	Sfx.play("click", 0.0, 0.5)
	focus(frozen)
	await wait(2.0)
	await talk("elmira_frozen")
	var ogre: Actor = cast["ГУСТАВ"]
	remove_follower("ГУСТАВ")
	focus(ogre)
	await ogre.walk(room.path(ogre.cell, at + Vector2(-0.4, 1.0)))
	room.remove_prop("elmira")
	room.unblock("ЭЛЬМИРА")
	_on_gustav["char_elmira_frozen"] = Vector2(-26, -40)
	_load_gustav()
	Sfx.play("mug", -4.0, 0.6)
	add_follower("ГУСТАВ", "gustav", 2.1)
	await talk("hero_two_stool" if followers.has("ТАБУРЕТ") else "hero_two")
	_goal(["второй спуск", "нести Эльмиру осторожно"])
	spot("exit", "Войти", Vector2(4.0, -0.2), _leave, 74, 1.4)
	mark(Vector2(4, 0), 100)


# --- Сцена 3. Властелин Апострофов ------------------------------------------------------

func _mirror() -> void:
	await enter(DIR + "mirror.json", Vector2(1.2, 5.6), "ne", "bob_torch")
	_load_gustav()
	add_actor("АЛЬДЕБРАНД", "aldebrand", Vector2(2.4, 3.6), "ne")
	ui.set_candles(Story.candles)
	await _show()
	await move_actor("АЛЬДЕБРАНД", room.path(Vector2(2.4, 3.6), Vector2(4.6, 2.8)), "ne")
	Sfx.loop("choir", -16.0, 1.0)
	_swap_mirror("villain_mirror_active")
	focus(room.props["mirror"])
	shake(3.0)
	await talk("mirror")
	await _monologue()
	_swap_mirror("villain_mirror")
	Sfx.stop_loop("choir", 0.5)
	if Story.has("overlord"):
		await talk("mirror_after")
	spot("mirror", "Зеркало", Vector2(3.4, 0.9), _look.bind("mirror_off"), 80, 1.2)
	spot("exit", "Идти дальше", Vector2(7.0, -0.2), _leave, 74, 1.3)
	mark(Vector2(7, 0), 100)
	await _until_left()


func _swap_mirror(to: String) -> void:
	room.remove_prop("mirror")
	room.add_prop("mirror", to, Vector2(3.4, 0.8))
	room.block("mirror", Vector2(3.4, 0.8), Vector2(0.3, 0.25))
	voices["МОР’ГХА’РА’ЗУЛ"] = room.props["mirror"]


## Злодей замечает, когда его речь проматывают. После третьего раза обижается.
func _monologue() -> void:
	ui.set_hint("Реплики можно торопить. Но он это заметит.")
	var skipped := 0
	for line in book.lines("monologue"):
		focus(room.props["mirror"])
		ui.hurried = false
		await ui.say(line[0], line[1], line[2])
		if not ui.hurried:
			continue
		skipped += 1
		if skipped == 3:
			ui.set_hint("")
			await talk("offended")
			Story.deed("brawl")
			return
		await talk("not_finished" if skipped == 1 else "not_finished_2")
	ui.set_hint("")
	Story.flags["overlord"] = true
	Story.deed("talk")
	focus(room.props["mirror"])
	await wait(1.6)
	await talk("listened")
	focus(null)


# --- Сцены 4 и 5. Дракон первого уровня --------------------------------------------------

func _treasure() -> void:
	await enter(DIR + "treasure.json", Vector2(1.2, 6.4), "ne", "bob_torch")
	_load_gustav()
	add_actor("АЛЬДЕБРАНД", "aldebrand", Vector2(3.4, 5.0), "ne")
	ui.set_candles(Story.candles)
	await _show()
	focus(room.props["jar"])
	await talk("treasure")
	remove_follower("ГУСТАВ")
	remove_follower("ЛИСТ")
	remove_follower("ТАБУРЕТ")
	var fight := DragonFight.new(self)
	await fight.run()
	_goal(["Древний Красный Дракон, 0,75 л"])
	await _last_hero()


func _last_hero() -> void:
	var knight: Actor = cast["АЛЬДЕБРАНД"]
	room.unblock("АЛЬДЕБРАНД")
	focus(knight)
	await knight.walk(room.path(knight.cell, bob.cell + Vector2(-0.45, 0.35)))
	knight.set_skin("aldebrand_no_helm")
	knight.facing = "se"
	knight.stop()
	bob.look_at_cell(knight.cell)
	Sfx.play("mug", -4.0, 0.6)
	await wait(0.8)
	await talk("last")
	knight.visible = false
	var frozen := room.add_prop("aldebrand", "char_aldebrand_frozen", knight.cell)
	Sfx.play("click", 0.0, 0.5)
	focus(frozen)
	await wait(2.4)
	await talk("last_frozen")
	focus(bob)
	await wait(4.0)
	await talk("last_quiet")
	await wait(0.8)
	await talk("hand")
	bob.cell = room.stand_near(bob.cell + Vector2(0.6, 0.4), bob.cell, 0.6)
	room.block("АЛЬДЕБРАНД", knight.cell, Vector2(0.12, 0.12))
	spot("jar", "Банка огурцов", Vector2(4.4, 1.2), _take_jar, 60, 1.4)
	spot("sack", "Старый мешок", Vector2(5.6, 1.9), _take_sack, 30, 1.1)
	spot("exit", "Наверх", Vector2(-0.2, 6.0), _go_up, 74, 1.4)
	mark(Vector2(4.4, 1.2), 74)
	await _until_left()
	await ui.fade_to(1.0, 1.4)
	Sfx.stop_all()


func _take_jar() -> void:
	unmark()
	remove_spot("jar")
	room.remove_prop("jar")
	room.add_prop("jar", "pedestal", Vector2(4.4, 1.2))
	room.block("jar", Vector2(4.4, 1.2), Vector2(0.3, 0.3))
	Sfx.play("quest", -4.0)
	_take("item_pickle_jar")
	done_without_roll()
	ui.set_journal("Главное задание", [{"text": "Принести огурцы за четвёртый стол"},
		{"text": "Огурцы: есть", "done": true}])
	await talk("take_jar")


func _take_sack() -> void:
	remove_spot("sack")
	room.remove_prop("sack")
	Sfx.play("paper", -4.0, 0.7)
	_take("item_travel_sack")
	bob.set_skin("bob_sack")
	await talk("take_sack")


func _go_up() -> void:
	if get_spot("jar") or get_spot("sack"):
		await talk("leave_first")
		return
	_leaving = true
	var ogre: Actor = cast["ГУСТАВ"]
	focus(ogre)
	room.unblock("ГУСТАВ")
	await ogre.walk(room.path(ogre.cell, room.props["aldebrand"].get_meta("cell") + Vector2(0.5, 0.7)))
	room.remove_prop("aldebrand")
	_on_gustav["char_aldebrand_frozen"] = Vector2(24, -40)
	_load_gustav()
	Sfx.play("mug", -4.0, 0.6)
	await talk("gustav_carry")
	focus(bob)
	await wait(0.8)
	await talk("up")
	_leave()
