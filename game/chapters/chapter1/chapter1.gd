class_name Chapter1
extends Chapter
## Глава 1 «Там были огурцы»: первый ярус бывшей кладовки.

signal _go_on

const DIR := "res://game/chapters/chapter1/"
const PARTY := ["АЛЬДЕБРАНД", "МРАК", "ЛЮСЬЕН", "ЭЛЬМИРА"]
const SKINS := {"АЛЬДЕБРАНД": "aldebrand", "МРАК": "mrak", "ЛЮСЬЕН": "lucien", "ЭЛЬМИРА": "elmira"}

var calmed := 0
var _leaving := false
var _order_asked := 0


func _ready() -> void:
	super()
	book = ScriptBook.new(DIR + "dialogue.txt")
	_run.call_deferred()


func _run() -> void:
	ui.set_dark(true)
	Sfx.loop("choir", -18.0, 3.0)
	await ui.card([["Глава 1", 12, GameUI.PAPER], ["Там были огурцы", 24, GameUI.GOLD]], 0.7)
	await wait(1.4)
	ui.clear_card()
	await _stairs()
	await _corridor()
	await _furniture()
	await _racks()
	await _fork()
	finished.emit()


func _give_control() -> bool:
	return not _leaving


## Ждать, пока игрок не уйдёт из комнаты.
func _until_left() -> void:
	_leaving = false
	control = true
	await _go_on


func _leave() -> void:
	_leaving = true
	Sfx.play("step", -6.0, 0.8)
	_go_on.emit()


func _party(places: Array, look := "se") -> void:
	for i in PARTY.size():
		add_actor(PARTY[i], SKINS[PARTY[i]], places[i], look)


func _show(time := 0.7) -> void:
	_leaving = false
	await ui.fade_to(0.0, time)


func _look(scene: String) -> void:
	await talk(scene)


func _goal(side: Array = []) -> void:
	var rows := [{"text": "Принести огурцы за четвёртый стол"}]
	for text in side.slice(-2):
		rows.append({"text": "Побочное: " + text, "side": true})
	ui.set_journal("Главное задание", rows)


# --- Сцена 1. Носильщик -----------------------------------------------------------

func _stairs() -> void:
	await enter(DIR + "stairs.json", Vector2(3.6, 4.6), "nw")
	_party([Vector2(1.4, 3.2), Vector2(0.9, 4.4), Vector2(2.0, 1.9), Vector2(2.9, 2.6)])
	await _show(1.2)
	await talk("porter")
	bob.set_skin("bob_torch")
	Sfx.play("pour", -10.0, 0.6)
	done_without_roll()
	await talk("torch")
	await talk("order")
	_goal(["спуск в древнее подземелье"])
	ui.set_hint("Герои решают, кто идёт первым. Вас они не задерживают.")
	spot("order", "Спор о порядке", Vector2(1.6, 3.0), func():
		_order_asked += 1
		await talk("order_again"), 66, 1.7)
	spot("shelf", "Полка", Vector2(5, 0.3), _look.bind("look_shelf"), 52)
	spot("wallpaper", "Обои", Vector2(3.0, -0.3), _look.bind("look_wallpaper"), 60, 1.0)
	spot("rack", "Стеллаж", Vector2(2.2, 0.0), _look.bind("look_rack"), 66, 1.0)
	spot("exit", "Идти вперёд", Vector2(6.0, -0.2), func():
		_leaving = true
		await talk("go_first")
		_leave(), 74, 1.2)
	mark(Vector2(6, 0), 100)
	await _until_left()
	ui.set_hint("")


# --- Сцена 2. Коридор ---------------------------------------------------------------

func _corridor() -> void:
	await enter(DIR + "corridor.json", Vector2(1.6, 3.3), "se", "bob_torch")
	_party([Vector2(4.6, 2.8), Vector2(3.8, 3.7), Vector2(2.8, 2.7), Vector2(2.8, 3.9)])
	await _show()
	await talk("corridor")
	var dice: Array[GiantDie] = []
	var faces := [2, 3, 1, 4]
	for i in 4:
		var at := Vector2(1.6 + i * 2.7, 0.7)
		var die := GiantDie.create(at)
		room.things.add_child(die)
		dice.append(die)
		if i == 1:
			focus(die)
		Sfx.play("die_fall", -10.0, 1.1)
		_drop(die, faces[i], at, i)
		await wait(0.45)
	await wait(1.6)
	await talk("nothing")
	# Отряд пятится к входу, Боб остаётся на месте.
	var back := [Vector2(1.3, 2.5), Vector2(0.4, 2.7), Vector2(0.6, 3.9), Vector2(1.6, 4.0)]
	for i in 4:
		move_actor(PARTY[i], room.path(cast[PARTY[i]].cell, back[i]), "se")
	await wait(1.2)
	focus(null)
	spot("heroes", "Герои", Vector2(1.0, 3.3), _look.bind("corridor_heroes"), 66, 1.5)
	spot("sign", "Табличка", Vector2(11.0, -0.2), _read_sign, 56, 1.4)
	mark(Vector2(11.0, 0.0), 90)
	var blocker := spot("early", "Идти дальше", Vector2(15.0, -0.2), _look.bind("corridor_block"), 74, 1.3)
	blocker.active = true
	await _until_left()


func _drop(die: GiantDie, face: int, at: Vector2, index: int) -> void:
	await die.fall(face, func():
		Sfx.play("die_hit", -4.0, 1.0 + index * 0.06)
		shake(5.0))
	room.block("die%d" % index, at, Vector2(0.75, 0.7))


func _read_sign() -> void:
	unmark()
	spots.clear()
	done_without_roll()
	await talk("sign")
	var over := {"МРАК": Vector2(13.4, 3.6), "ЛЮСЬЕН": Vector2(14.6, 3.6), "ЭЛЬМИРА": Vector2(14.4, 2.5)}
	for key in over:
		await _jump(key, over[key], 2.6)
		await talk({"МРАК": "step_mrak", "ЛЮСЬЕН": "step_lucien", "ЭЛЬМИРА": "step_elmira"}[key])
	await _jump("АЛЬДЕБРАНД", Vector2(12.7, 2.4), 2.4)
	var knight: Actor = cast["АЛЬДЕБРАНД"]
	knight.lie(true)
	Sfx.play("die_hit", -5.0, 1.5)
	shake(6.0)
	await wait(0.7)
	await talk("step_fall")
	knight.lie(false)
	spot("exit", "Идти дальше", Vector2(15.0, -0.2), _leave, 74, 1.3)
	mark(Vector2(15, 0), 100)


## Подойти к ступеньке, перепрыгнуть и занять место.
func _jump(key: String, to: Vector2, row: float) -> void:
	room.unblock(key)
	var actor: Actor = cast[key]
	focus(actor)
	await actor.walk(room.path(actor.cell, Vector2(11.3, row)))
	Sfx.play("squeak", -10.0)
	actor.hop(26.0)
	var t := create_tween()
	t.tween_property(actor, "cell", Vector2(12.7, row), 0.34)
	await t.finished
	Sfx.play("step", -4.0, 0.7)
	if to.distance_to(actor.cell) > 0.3:
		await actor.walk(room.path(actor.cell, to))
	actor.look_at_cell(bob.cell)
	room.block(key, actor.cell, Vector2(0.12, 0.12))
	focus(null)


# --- Сцена 3. Мебельная ---------------------------------------------------------------

func _furniture() -> void:
	await enter(DIR + "furniture.json", Vector2(1.0, 6.2), "ne", "bob_torch")
	_party([Vector2(2.6, 5.0), Vector2(1.6, 4.2), Vector2(3.4, 6.0), Vector2(2.6, 6.8)], "ne")
	add_actor("ТАБУРЕТ", "stool_mimic", Vector2(4.2, 4.6))
	ui.set_candles(Story.candles)
	await _show()
	ui.set_hint("Свечи внизу справа: терпение Мастера. Дослушайте его, не перебивая, и он вернёт одну.")
	focus(cast["ТАБУРЕТ"])
	await describe("furniture_desc")
	ui.set_hint("")
	await talk("furniture")
	await _attack_furniture()
	await talk("furniture_end")
	_goal(["спуск в древнее подземелье", "победа над шкафом"])
	spot("stool", "Табурет", cast["ТАБУРЕТ"].cell, _stool, 30, 1.2)
	spot("wreck", "Обломки шкафа", Vector2(2.6, 0.5), _look.bind("look_wreck"), 34, 1.2)
	spot("exit", "Идти дальше", Vector2(7.0, -0.2), _pass_by, 74, 1.2)
	mark(Vector2(7, 0), 100)
	await _until_left()


func _attack_furniture() -> void:
	ui.show_queue("Инициатива. Ход 1", [["aldebrand", 18], ["elmira", 11], ["mrak", 9], ["lucien", 5]])
	await _fight_prop("wardrobe", Vector2(2.6, 0.3), [["АЛЬДЕБРАНД", Vector2(2.4, 1.5)], ["МРАК", Vector2(3.5, 1.0)]], 1, 5)
	room.remove_prop("wardrobe")
	room.add_prop("wreck", "wardrobe_destroyed", Vector2(2.6, 0.5))
	await talk("wardrobe_down")
	# Пока все смотрят на шкаф, табурет отодвигается.
	var stool: Actor = cast["ТАБУРЕТ"]
	focus(stool)
	Sfx.play("creak", -12.0, 1.8)
	await move_actor("ТАБУРЕТ", room.path(stool.cell, Vector2(7.6, 6.6)), "nw")
	await wait(0.5)
	await _fight_prop("table", Vector2(5.6, 3.4), [["ЛЮСЬЕН", Vector2(4.6, 4.4)], ["ЭЛЬМИРА", Vector2(5.8, 4.7)]], 6, 9)
	room.remove_prop("table")
	room.remove_prop("chair")
	room.add_prop("wreck2", "wardrobe_destroyed", Vector2(5.5, 3.5))
	await talk("table_down")
	# Люстра падает последней, почти сама.
	var lamp := room.add_prop("lamp", "chandelier", Vector2(4.2, 2.6), 60)
	focus(lamp)
	await _title_turn(10)
	var t := create_tween()
	t.tween_property(lamp, "offset:y", lamp.offset.y + 120.0, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await t.finished
	Sfx.play("die_hit", -2.0, 1.4)
	shake(6.0)
	room.remove_prop("lamp")
	room.add_prop("lamp_wreck", "rubble", Vector2(4.2, 2.6))
	await wait(0.6)
	ui.hide_queue()
	focus(null)


func _title_turn(turn: int) -> void:
	ui.show_queue("Инициатива. Ход %d" % turn, [["aldebrand", 18], ["elmira", 11], ["mrak", 9], ["lucien", 5]], turn % 4)
	await wait(0.25)


func _fight_prop(id: String, at: Vector2, fighters: Array, from: int, to: int) -> void:
	for f in fighters:
		move_actor(f[0], room.path(cast[f[0]].cell, f[1]), "ne")
	await wait(1.4)
	var target: Sprite2D = room.props[id]
	focus(target)
	var over := target.position - Vector2(0, 74)
	for turn in range(from, to + 1):
		await _title_turn(turn)
		var actor: Actor = cast[fighters[turn % fighters.size()][0]]
		actor.look_at_cell(at)
		var roll := randi_range(2, 19)
		await actor.hop(4.0, (target.position - actor.position) * 0.35)
		if roll >= 9:
			Sfx.play("knock", -2.0, randf_range(0.7, 0.9))
			shake(2.5)
			ui.pop("d20: %d. Попал" % roll, to_screen(over), GameUI.GOLD)
			target.modulate = Color(1.3, 0.8, 0.7)
			await wait(0.1)
			target.modulate = Color.WHITE
		else:
			Sfx.play("step", -4.0)
			ui.pop("d20: %d. Промах мимо мебели" % roll, to_screen(over))
		await wait(0.5)
	Sfx.play("die_hit", -3.0, 1.2)
	shake(5.0)


func _stool() -> void:
	var pick: int = await ui.choose("Табурет стоит в углу и очень старается быть табуретом.", [
		"Сесть.",
		"Показать на него отряду.",
		"Пройти мимо."])
	if pick == 2:
		return
	remove_spot("stool")
	if pick == 0:
		Story.flags["stool"] = "friend"
		var stool: Actor = cast["ТАБУРЕТ"]
		room.unblock("ТАБУРЕТ")
		bob.sit(stool.cell + Vector2(0.02, 0.02), "sw")
		Sfx.play("creak", -10.0, 1.7)
		await wait(0.6)
		await talk("stool_sit")
		bob.stand_up()
		bob.cell = room.stand_near(stool.cell, stool.cell, 0.9)
		follower = stool
		done_without_roll()
	else:
		Story.flags["stool"] = "dead"
		await talk("stool_show")
		var stool: Actor = cast["ТАБУРЕТ"]
		await move_actor("АЛЬДЕБРАНД", room.path(cast["АЛЬДЕБРАНД"].cell, room.stand_near(stool.cell, cast["АЛЬДЕБРАНД"].cell, 1.0)), "se")
		await cast["АЛЬДЕБРАНД"].hop(4.0, (stool.position - cast["АЛЬДЕБРАНД"].position) * 0.4)
		Sfx.play("die_hit", -3.0, 1.6)
		shake(5.0)
		var at := stool.cell
		room.unblock("ТАБУРЕТ")
		cast.erase("ТАБУРЕТ")
		stool.queue_free()
		room.add_prop("stool_wreck", "rubble", at)
		await wait(0.8)
		await talk("stool_dead")


func _pass_by() -> void:
	if not Story.flags.has("stool"):
		Story.flags["stool"] = "left"
		_leaving = true
		focus(cast["ТАБУРЕТ"])
		await wait(0.8)
		Sfx.play("creak", -14.0, 1.8)
		await talk("stool_leave")
	_leave()


# --- Сцена 4. Бой ------------------------------------------------------------------------

func _racks() -> void:
	await enter(DIR + "racks.json", Vector2(1.2, 6.4), "ne", "bob_torch")
	_party([Vector2(3.4, 5.6), Vector2(2.4, 5.0), Vector2(3.0, 7.0), Vector2(2.0, 7.4)], "ne")
	var places := [Vector2(6.4, 2.4), Vector2(7.6, 3.4), Vector2(5.4, 1.5), Vector2(8.0, 5.0)]
	for i in 4:
		add_actor("С%d" % (i + 1), "skeleton", places[i], "sw")
		cast["С%d" % (i + 1)].visible = false
		room.unblock("С%d" % (i + 1))
	cast["СКЕЛЕТ"] = cast["С1"]
	ui.set_candles(Story.candles)
	await _show()
	focus(cast["С1"])
	await describe("racks_desc")
	for i in 4:
		var bones: Actor = cast["С%d" % (i + 1)]
		bones.visible = true
		room.block("С%d" % (i + 1), bones.cell, Vector2(0.12, 0.12))
		Sfx.play("knock", -2.0, 1.2 + i * 0.12)
		bones.hop(10.0)
		await wait(0.28)
	await talk("racks")
	var fight := RackFight.new(self)
	await fight.run()
	calmed = fight.calmed
	Story.flags["calmed"] = calmed
	if calmed > 0:
		await talk("fire_empty")
	await talk("fire_done")
	await talk("rest")
	_goal(["спуск в древнее подземелье", "победа над шкафом", "победа над собой огнём"])
	spot("racks", "Копчёное вино", Vector2(4.2, 0.0), _look.bind("look_racks_after"), 66, 1.3)
	spot("exit", "К развилке", Vector2(8.0, -0.2), _leave, 74, 1.3)
	mark(Vector2(8, 0), 100)
	await _until_left()


# --- Сцена 5. Развилка -----------------------------------------------------------------------

func _fork() -> void:
	await enter(DIR + "fork.json", Vector2(1.4, 6.0), "ne", "bob_torch")
	_party([Vector2(3.4, 4.4), Vector2(2.2, 3.2), Vector2(4.6, 4.8), Vector2(3.6, 5.8)], "ne")
	ui.set_candles(Story.candles)
	await _show()
	await talk("fork")
	var heard := {}
	var listen := func(id: String, scene: String, at: Vector2):
		focus(null)
		Sfx.play("creak", -9.0, 0.45)
		shake(1.0)
		await wait(0.9)
		await talk(scene)
		heard[id] = true
		remove_spot(id)
		if heard.size() == 2:
			_leave()
	spot("left", "Левый коридор", Vector2(-0.2, 2.0), listen.bind("left", "sigh_left", Vector2.ZERO), 74, 1.3)
	spot("right", "Правый коридор", Vector2(6.0, -0.2), listen.bind("right", "sigh_right", Vector2.ZERO), 74, 1.3)
	ui.set_hint("Послушайте оба коридора.")
	await _until_left()
	ui.set_hint("")
	await _absence()
	spot("white", "Белое", Vector2(1.0, 1.0), _look.bind("look_white"), 24, 1.3)
	spot("mrak", "Мрак", cast["МРАК"].cell, _look.bind("look_mrak"), 66, 1.2)
	spot("cart", "Взять тележку", Vector2(7.6, 2.4), _take_cart, 44, 1.5)
	mark(Vector2(7.6, 2.4), 40)
	_goal(["спасение мира", "отвезти Мрака наверх"])
	await _until_left()
	await _ride_home()


func _absence() -> void:
	await move_actor("МРАК", room.path(cast["МРАК"].cell, Vector2(2.0, 1.2)), "se")
	focus(cast["МРАК"])
	await wait(0.4)
	await talk("mrak_story")
	Sfx.stop_loop("choir", 0.1)
	var mrak: Actor = cast["МРАК"]
	var frozen := room.add_prop("frozen", "char_mrak_frozen", mrak.cell)
	mrak.visible = false
	Sfx.play("click", 0.0, 0.5)
	focus(frozen)
	await wait(2.2)
	await talk("mrak_frozen")
	await wait(0.8)
	await talk("absence")
	focus(bob)
	await wait(0.9)
	bob.look_at_cell(bob.cell + Vector2(-1, -1))
	await talk("who_said")
	# Потолок молчит слишком долго.
	focus(bob)
	await wait(4.5)
	await _whiten()
	await talk("whiteness")
	if follower:
		await talk("stool_fork")
	for i in [0, 2, 3]:
		var to: Vector2 = [Vector2(1.6, 7.0), Vector2.ZERO, Vector2(2.6, 7.0), Vector2(0.8, 6.4)][i]
		move_actor(PARTY[i], room.path(cast[PARTY[i]].cell, to), "ne")


## Белизна: цвет, выцветшее, карандаш, пустая сетка.
func _whiten() -> void:
	focus(room.props["frozen"])
	var edge: Array[Vector2i] = []
	for x in 6:
		edge.append(Vector2i(x, 0))
	edge.append_array([Vector2i(0, 1), Vector2i(1, 1), Vector2i(0, 2), Vector2i(3, 1)])
	for stage in ["faded", "pencil", "white"]:
		Sfx.play("paper", -4.0, 0.6)
		for cell in edge:
			room.set_floor(cell, "white_grid" if stage == "white" else "dungeon_floor_0", "color" if stage == "white" else stage)
			# Карандашные стены прозрачны, на тёмном фоне они смотрелись бы дырой.
			if cell.y == 0 and cell.x < 4 and stage == "faded":
				room.set_wall(cell, "wall_dungeon_wallpaper_ne" if cell.x == 2 else "wall_dungeon_ne", stage)
			await wait(0.07)
		await wait(0.7)


func _take_cart() -> void:
	unmark()
	remove_spot("cart")
	await talk("cart_ready")
	room.unblock("cart")
	var cart: Sprite2D = room.props["cart"]
	focus(cart)
	var beside: Vector2 = cast["МРАК"].cell + Vector2(1.3, 1.0)
	bob.follow(room.path(bob.cell, beside + Vector2(0.9, 0.3)))
	Sfx.play("creak", -8.0, 1.2)
	var t := create_tween()
	t.tween_property(cart, "position", Iso.to_px(beside).round(), 1.8)
	await t.finished
	remove_spot("mrak")
	room.unblock("МРАК")
	var frozen: Sprite2D = room.props["frozen"]
	var up := create_tween()
	up.tween_property(frozen, "position", (Iso.to_px(beside) + Vector2(0, 1)).round(), 0.5)
	up.parallel().tween_property(frozen, "offset:y", frozen.offset.y - 12.0, 0.5)
	await up.finished
	Sfx.play("mug", -2.0, 0.6)
	done_without_roll()
	await talk("cart_loaded")
	_leave()


func _ride_home() -> void:
	spots.clear()
	ui.hide_journal()
	var cart: Sprite2D = room.props["cart"]
	var frozen: Sprite2D = room.props["frozen"]
	var shift := Iso.to_px(Vector2(1.2, 6.2)) - cart.position
	focus(cart)
	bob.follow(room.path(bob.cell, Vector2(2.2, 6.0)))
	Sfx.play("creak", -8.0, 1.0)
	var t := create_tween()
	t.tween_property(cart, "position", cart.position + shift, 3.2)
	t.parallel().tween_property(frozen, "position", frozen.position + shift, 3.2)
	await wait(2.0)
	await ui.fade_to(1.0, 1.4)
	Sfx.stop_all()
	Story.save()
