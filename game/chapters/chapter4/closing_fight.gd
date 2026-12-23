class_name ClosingFight
extends RefCounted
## Бой с буквой правил. Боб действует между пунктами протокола. Проиграть нельзя:
## без помощи исчезают жильцы, но финальная тишина наступает в любом случае.

signal _bob_done

const TURNS := 4
const TITLE := "Закрытие кампании"
## Клетки, к которым Сноскин прибивает сноски, по порядку.
const NAILS := [Vector2(5, 6), Vector2(4, 3), Vector2(7, 5), Vector2(3, 7), Vector2(8, 4), Vector2(6, 6), Vector2(4, 5),
	Vector2(7, 3), Vector2(5, 5), Vector2(3, 2), Vector2(8, 7), Vector2(6, 2), Vector2(8, 5), Vector2(4, 7), Vector2(7, 2)]

var ch: Chapter4
var closed := 30.0 # сколько процентов кампании уже закрыто
var gone: Array[String] = []

var _left := {} # что ещё можно сделать в этой фазе
var _nail := 0
var _asked := 0
var _bob_turn := false
var _helped := false


func _init(chapter: Chapter4) -> void:
	ch = chapter


func run() -> void:
	ch.ui.set_boss(TITLE, closed, 100.0, GameUI.PAPER)
	_tickets(0)
	await ch.talk("tickets")
	await _first_phase()
	await ch.talk("phase_two")
	await _second_phase()
	ch.ui.set_buttons([])
	ch.spots.clear()


func _tickets(current: int) -> void:
	ch.ui.show_queue("Талончики", [["snoskin", 1], ["guido", 2], ["marta", 3]], current)


# --- Фаза 1. Очередь -------------------------------------------------------------------

func _first_phase() -> void:
	ch.room.add_prop("stamp", "item_seal_stamp", Vector2(4.05, 7.62), 18)
	ch.room.add_prop("ink", "item_inkwell", Vector2(3.55, 7.7), 5)
	_left = {
		"stamp": ["Унести печать", Vector2(4.0, 7.6), 34],
		"chair": ["Подставить стул", Vector2(6.45, 7.4), 34],
		"ink": ["Подлить чернил", Vector2(2.1, 1.7), 56]}
	for i in 3:
		_tickets(0)
		ch.focus(ch.cast["СНОСКИН"])
		await ch.talk("point_%d" % (i + 1))
		_progress(8)
		ch.focus(null)
		_tickets(1)
		await _bob_moves(false)
		await _footnotes()


func _do(id: String) -> void:
	_left.erase(id)
	match id:
		"stamp":
			ch.room.remove_prop("stamp")
			ch.bag.append("item_seal_stamp")
			ch.ui.set_bag(ch.bag)
			Sfx.play("mug", -4.0)
		"chair":
			ch.room.add_prop("chair", "chair_front", ch.cast["СНОСКИН"].cell + Vector2(-0.05, -0.05))
			ch.cast["СНОСКИН"].hop(4.0)
			Sfx.play("creak", -6.0, 1.4)
		"ink":
			Sfx.play("pour", -4.0, 1.3)
	ch.done_without_roll()
	await ch.talk("do_" + id)
	_progress(-4)
	_bob_done.emit.call_deferred()


# --- Фаза 2. Все, кому Боб помог --------------------------------------------------------------

func _second_phase() -> void:
	_left = {"gustav": ["Попросить Густава", ch.cast["ГУСТАВ"].cell, 78],
		"dragon": ["Откупорить дракона", Vector2(5.6, 4.2), 40]}
	if ch.followers.has("ТАБУРЕТ"):
		_left["stool"] = ["Попросить Табурет", ch.cast["ТАБУРЕТ"].cell, 30]
	if Story.has("rats"):
		_left["rats"] = ["Свистнуть в погреб", Vector2(8.0, 0.0), 80]
	if Story.has("pie"):
		_left["pie"] = ["Угостить пирожком", ch.cast["СНОСКИН"].cell, 70]
	if Story.has("widow"):
		_left["widow"] = ["Попросить вдову", ch.cast["ВДОВА"].cell, 56]
	if Story.has("overlord"):
		_left["overlord"] = ["Письмо в очаге", Vector2(5.1, 0.6), 60]
	for i in TURNS:
		_tickets(0)
		_progress(10)
		_helped = false
		await _bob_moves(true)
		if not _helped:
			await _lose_resident()
		await _footnotes()


func _help(id: String) -> void:
	_left.erase(id)
	_helped = true
	var man: Actor = ch.cast["СНОСКИН"]
	match id:
		"gustav":
			var ogre: Actor = ch.cast["ГУСТАВ"]
			ch.room.unblock("ГУСТАВ")
			var t := ch.create_tween()
			t.tween_property(ogre, "cell", man.cell + Vector2(1.2, -0.4), 0.7)
		"stool":
			var stool: Actor = ch.cast["ТАБУРЕТ"]
			ch.remove_follower("ТАБУРЕТ")
			var t := ch.create_tween()
			t.tween_property(stool, "cell", man.cell + Vector2(0.4, 0.5), 0.5)
			await t.finished
			man.lie(true)
			Sfx.play("die_hit", -4.0, 1.4)
			ch.shake(4.0)
		"rats":
			for i in 3:
				ch.add_actor("КРЫСА%d" % i, "rat", Vector2(7.6 + i * 0.3, 0.8), "sw", false, false)
			ch.add_actor("ЗУБЧИК", "zubchik", Vector2(7.4, 0.9), "sw", false, false)
			for key in ["КРЫСА0", "КРЫСА1", "КРЫСА2", "ЗУБЧИК"]:
				ch.cast[key].follow(ch.room.path(ch.cast[key].cell, man.cell + Vector2(randf_range(-0.9, 0.9), randf_range(0.5, 1.0))))
		"pie":
			ch.bag.erase("item_pie")
			ch.ui.set_bag(ch.bag)
			man.hold("item_pie", Vector2(12, -24))
		"dragon":
			ch.bag.erase("item_bottled_dragon")
			ch.ui.set_bag(ch.bag)
			Story.flags["dragon_free"] = true
			Sfx.play("squeak", 0.0, 0.6)
			ch.room.add_prop("cork", "item_cork_dragon", man.cell + Vector2(0.9, 0.2))
			await ch.wait(0.5)
			ch.ui.flash(Color("#ff8a3c"))
			Sfx.play("die_hit", 0.0, 0.6)
			ch.shake(12.0)
			_burn_footnotes()
		"widow":
			for key in ["ЦИРЮЛЬНИК", "НОВИЧОК", "ВДОВА"]:
				if ch.cast[key].visible:
					ch.cast[key].stand_up()
					ch.cast[key].follow(ch.room.path(ch.cast[key].cell, Vector2(8.0, 0.4)))
				ch.residents.erase(key)
		"overlord":
			Sfx.play("paper", 0.0, 1.3)
	ch.done_without_roll()
	await ch.talk("help_" + id)
	_progress(-10)
	man.lie(false)
	if id == "widow":
		for key in ["ЦИРЮЛЬНИК", "НОВИЧОК", "ВДОВА"]:
			ch.cast[key].visible = false
	_bob_done.emit.call_deferred()


func _lose_resident() -> void:
	if ch.residents.is_empty():
		return
	var key: String = ch.residents.pop_front()
	gone.append(key)
	var actor: Actor = ch.cast[key]
	ch.focus(actor)
	await ch.talk("lost")
	Sfx.play("paper", 0.0, 0.6)
	var t := ch.create_tween()
	t.tween_property(actor, "modulate", Color(3, 3, 3, 1), 0.5)
	t.tween_property(actor, "modulate:a", 0.0, 0.6)
	await t.finished
	actor.visible = false
	actor.modulate = Color.WHITE
	ch.focus(null)


# --- Общее ----------------------------------------------------------------------------------------

func _bob_moves(allies: bool) -> void:
	_bob_turn = true
	ch.spots.clear()
	for id in _left:
		var info: Array = _left[id]
		var at: Vector2 = ch.cast["ТАБУРЕТ"].cell if id == "stool" else info[1]
		ch.spot(id, info[0], at, (_help if allies else _do).bind(id), info[2], 1.5)
	var buttons := [[KEY_F, "Пропустить ход", _skip]]
	if allies:
		buttons.push_front([KEY_Q, "А можно я…", _can_i])
	ch.ui.set_buttons(buttons if allies else [])
	ch._leaving = false
	ch.control = true
	await _bob_done
	_bob_turn = false
	ch.control = false
	ch._leaving = true
	ch.bob.stop()
	ch.ui.hide_prompt()
	ch.ui.set_buttons([])
	ch.spots.clear()


func _skip() -> void:
	if _bob_turn and not ch.ui.busy and ch.control:
		_bob_done.emit()


func _can_i() -> void:
	if not _bob_turn or ch.ui.busy or not ch.control:
		return
	ch.control = false
	ch.bob.stop()
	if Story.candles == 0:
		await ch.talk("no_candles")
		ch.control = true
		return
	Story.candles -= 1
	ch.ui.set_candles(Story.candles)
	Sfx.play("squeak", -8.0, 0.6)
	_helped = true
	await ch.talk("can_i" if _asked == 0 else "can_i_2")
	_asked += 1
	_progress(-6)
	_bob_done.emit()


func _progress(amount: float) -> void:
	closed = clampf(closed + amount, 5.0, 95.0)
	ch.ui.set_boss(TITLE + ": %d%%" % closed, closed, 100.0, GameUI.PAPER)


## Каждая сноска прибивает к полу одну клетку. Путь к помощникам Сноскин перекрыть не может:
## такая сноска не держится.
func _footnotes() -> void:
	Sfx.play("paper", -4.0, 1.4)
	var placed := 0
	while placed < 2 and _nail < NAILS.size():
		var at: Vector2 = NAILS[_nail]
		var id := "note%d" % _nail
		_nail += 1
		if at.distance_to(ch.bob.cell) < 1.0:
			continue
		ch.room.block(id, at, Vector2(0.4, 0.4))
		if not _all_reachable():
			ch.room.unblock(id)
			continue
		ch.room.set_mark(Vector2i(at), "mark_footnote")
		Sfx.play("knock", -8.0, 1.6)
		placed += 1
		await ch.wait(0.25)


func _all_reachable() -> bool:
	for id in _left:
		var at: Vector2 = ch.cast["ТАБУРЕТ"].cell if id == "stool" else _left[id][1]
		if ch.room.stand_near(at, ch.bob.cell, 1.4) == Vector2.INF:
			return false
	return true


func _burn_footnotes() -> void:
	for i in NAILS.size():
		ch.room.unblock("note%d" % i)
	ch.room.clear_marks()
