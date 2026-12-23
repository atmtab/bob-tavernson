class_name RackFight
extends RefCounted
## Бой в винном погребе. Герои и скелеты ходят сами, Боб действует между чужими ходами.
## Проиграть нельзя: в конце третьего раунда Эльмира всё равно запускает огненный шар.

signal _bob_done

const ROUNDS := 3
const STEP := 14 # длина хода в четвертях клетки
const NAMES := {"МРАК": 9, "АЛЬДЕБРАНД": 14, "ЛЮСЬЕН": 9, "ЭЛЬМИРА": 8}
const BONES := ["С1", "С2", "С3", "С4"]

var ch: Chapter
var heroes: Array[Fighter] = []
var bones: Array[Fighter] = []
var round_no := 1
var calmed := 0
var helped := 0
var _closed := false # скелеты ищут пальто
var _sure_hit := false
var _dark := false
var _rack_pushed := false
var _bag := "" # potion или bone
var _potions := 3
var _bob_turn := false


func _init(chapter: Chapter) -> void:
	ch = chapter


func run() -> void:
	for key in NAMES:
		heroes.append(Fighter.new(key, key.capitalize(), ch.cast[key], NAMES[key]))
	for key in BONES:
		bones.append(Fighter.new(key, "Скелет", ch.cast[key], 9, true))
	await ch.talk("hint_fight")
	ch.ui.set_journal("Обслужить бой", [
		{"text": "Подать зелье раненому"},
		{"text": "Найти, чья это кость"},
		{"text": "Задвинуть стеллаж, поправить огонь"}])
	while round_no <= ROUNDS:
		_queue(0)
		await _hero_turn(_hero("МРАК"))
		await _bob()
		_queue(1)
		await _skeletons_turn()
		await _bob()
		_queue(2)
		await _hero_turn(_hero("АЛЬДЕБРАНД"))
		_queue(3)
		await _lucien()
		if round_no == 2:
			await _light_goes_out()
		await _bob()
		_queue(4)
		await _elmira()
		round_no += 1
	_cleanup()


# --- Ход Боба -------------------------------------------------------------------

func _bob() -> void:
	if _enemies().is_empty():
		return
	_bob_turn = true
	_spots()
	_buttons()
	ch.ui.set_hint("")
	ch.control = true
	await _bob_done
	_bob_turn = false
	ch.control = false
	ch.bob.stop()
	ch.ui.hide_prompt()
	ch.ui.set_buttons([])
	ch.spots.clear()
	ch.room.clear_marks()


func _finish() -> void:
	if _bob_turn and not ch.ui.busy:
		_bob_done.emit()


func _served() -> void:
	helped += 1
	ch.done_without_roll()
	_bob_done.emit.call_deferred()


func _buttons() -> void:
	ch.ui.set_buttons([
		[KEY_Q, "А можно я…", _can_i],
		[KEY_F, "Пусть ходят дальше", _finish]])


func _spots() -> void:
	ch.spots.clear()
	ch.room.clear_marks()
	if _bag == "" and _potions > 0:
		_help("potions", "Взять зелье", Vector2(0.3, 7.9), _take_potion, 44)
	if _bag == "":
		for id in ["bones", "bones2"]:
			if ch.room.props.has(id):
				_help(id, "Поднять кость", Vector2(8.8, 6.2) if id == "bones" else Vector2(1.2, 2.2), _take_bone.bind(id), 24)
	if not _rack_pushed:
		_help("rack", "Задвинуть стеллаж", Vector2(3.0, 3.4), _push_rack, 70, 1.4)
	if _dark:
		_help("brazier", "Сменить огонь", Vector2(9.2, 2.0), _light, 56)
	for f in heroes:
		if _bag == "potion" and f.hp < f.max_hp:
			_help("give_" + f.key, "Подать зелье: " + f.name, f.actor.cell, _give_potion.bind(f), 72)
		elif _bag != "potion" and f.hp == 0:
			_help("drag_" + f.key, "Оттащить: " + f.name, f.actor.cell, _drag.bind(f), 40)
	for f in _enemies():
		if _bag == "bone":
			_help("ask_" + f.key, "Не ваша ли кость?", f.actor.cell, _ask.bind(f), 72)
		else:
			ch.spot("talk_" + f.key, "Скелет", f.actor.cell, ch.talk.bind("skeleton_talk"), 72, 1.1)


func _help(id: String, label: String, at: Vector2, action: Callable, height := 48.0, reach := 1.25) -> void:
	ch.spot(id, label, at, action, height, reach)
	ch.room.set_mark(Vector2i(at.round()), "mark_help")


func _take_potion() -> void:
	_bag = "potion"
	_potions -= 1
	if _potions == 0:
		ch.room.remove_prop("potion_top")
	Sfx.play("mug", -4.0, 1.3)
	ch.ui.set_bag(["item_potion"])
	_spots()


func _give_potion(f: Fighter) -> void:
	_bag = ""
	ch.ui.set_bag([])
	Sfx.play("pour", -4.0, 1.2)
	f.change(7)
	_pop(f, "+7", Color("#a9d18e"))
	_served()


func _take_bone(id: String) -> void:
	_bag = "bone"
	ch.room.remove_prop(id)
	Sfx.play("knock", -4.0, 1.4)
	ch.bob.hold("coffin_shelf_bones", Vector2(0, -50))
	_spots()


func _ask(f: Fighter) -> void:
	_bag = ""
	ch.bob.drop()
	calmed += 1
	await ch.talk("bone_thanks" if calmed == 1 else "bone_second")
	f.leave()
	ch.room.unblock(f.key)
	ch.move_actor(f.key, ch.room.path(f.actor.cell, Vector2(0.4 + calmed * 0.9, 0.8 if calmed < 3 else 1.6)), "se")
	_served()


func _drag(f: Fighter) -> void:
	ch.room.unblock(f.key)
	Sfx.play("step", -4.0, 0.7)
	var corner := Vector2(8.6, 7.6) if f.actor.cell.x > 5.0 else Vector2(1.6, 7.6)
	var t := ch.create_tween()
	t.tween_property(f.actor, "cell", corner, 0.9)
	ch.bob.follow(ch.room.path(ch.bob.cell, corner + Vector2(-0.6, -0.3)))
	await t.finished
	ch.room.block(f.key, corner, Vector2(0.12, 0.12))
	f.change(4)
	_pop(f, "Встаёт", Color("#a9d18e"))
	_served()


func _push_rack() -> void:
	_rack_pushed = true
	var rack: Sprite2D = ch.room.props["rack"]
	var to := Vector2(4.6, 3.9)
	Sfx.play("creak", -4.0, 0.8)
	ch.room.unblock("rack")
	var t := ch.create_tween()
	t.tween_property(rack, "position", Iso.to_px(to), 0.7)
	await t.finished
	ch.room.block("rack", to, Vector2(0.5, 0.9))
	Sfx.play("knock")
	for f in _enemies():
		if not ch.room.free_at(f.actor.cell):
			f.actor.cell = ch.room.stand_near(f.actor.cell, f.actor.cell, 1.5)
	# Стеллаж отгораживает скелетов: их ближайший ход пропадает.
	_closed = true
	_served()


func _light() -> void:
	_dark = false
	Sfx.play("pour", -6.0, 0.6)
	ch.room.modulate = Color.WHITE
	_served()


func _can_i() -> void:
	if not _bob_turn or ch.ui.busy or not ch.control:
		return
	ch.control = false
	ch.bob.stop()
	if Story.candles == 0:
		await ch.talk("no_candles")
		ch.control = true
		return
	if not Story.flags.get("asked", false):
		Story.flags["asked"] = true
		await ch.talk("can_i")
	var pick: int = await ch.ui.choose("А можно я… (одна свеча)", [
		"…скажу, что мы закрываемся?",
		"…налью всем за счёт заведения?",
		"…попрошу, чтобы Альдебранд попал?",
		"Нет, ничего."])
	if pick == 3:
		ch.control = true
		return
	Story.candles -= 1
	ch.ui.set_candles(Story.candles)
	Sfx.play("squeak", -8.0, 0.6)
	match pick:
		0:
			_closed = true
			await ch.talk("can_closed")
		1:
			await ch.talk("can_drinks")
			for f in heroes:
				f.change(4)
				_pop(f, "+4", Color("#a9d18e"))
		2:
			_sure_hit = true
			await ch.talk("can_die")
	helped += 1
	_bob_done.emit()


# --- Чужие ходы -------------------------------------------------------------------

func _hero_turn(f: Fighter) -> void:
	var foes := _enemies()
	if not f.up() or foes.is_empty():
		return
	ch.focus(f.actor)
	var foe := _closest(f, foes)
	await _approach(f, foe)
	var sure := _sure_hit and f.key == "АЛЬДЕБРАНД"
	if sure:
		_sure_hit = false
	await _strike(f, foe, 20 if sure else randi_range(1, 20), 5 if f.key == "МРАК" else 6)


func _lucien() -> void:
	var f := _hero("ЛЮСЬЕН")
	var foes := _enemies()
	if not f.up() or foes.is_empty():
		return
	ch.focus(f.actor)
	Sfx.play("quest", -8.0, 1.2)
	f.actor.look_at_cell(foes[0].actor.cell)
	await f.actor.hop(8.0)
	_pop(f, ["Песня. Скелету нечем слушать", "Подмигивает. Скелету нечем смутиться", "Поёт припев ещё раз"][round_no - 1])
	await ch.wait(1.3)


func _elmira() -> void:
	var f := _hero("ЭЛЬМИРА")
	ch.focus(f.actor)
	if round_no < ROUNDS:
		await f.actor.hop(4.0)
		_pop(f, ["Готовит заклинание", "Всё ещё готовит"][round_no - 1])
		await ch.wait(1.1)
		return
	ch.focus(null)
	await ch.talk("fire_ready")
	await _fireball()


func _skeletons_turn() -> void:
	if _closed:
		_closed = false
		for f in _enemies():
			_pop(f, "Пропускает ход")
		await ch.wait(1.0)
		return
	for f in _enemies():
		var targets: Array[Fighter] = []
		for h in heroes:
			# Эльмиру не трогают: от неё пахнет дымом.
			if h.up() and h.key != "ЭЛЬМИРА":
				targets.append(h)
		if targets.is_empty():
			return
		ch.focus(f.actor)
		var foe := _closest(f, targets)
		await _approach(f, foe)
		await _strike(f, foe, randi_range(1, 20), 4)


func _approach(f: Fighter, foe: Fighter) -> void:
	if f.actor.cell.distance_to(foe.actor.cell) <= 1.3:
		return
	ch.room.unblock(f.key)
	var goal := ch.room.stand_near(foe.actor.cell, f.actor.cell, 1.1)
	if goal != Vector2.INF:
		var points := ch.room.path(f.actor.cell, goal)
		if points.size() > STEP:
			points.resize(STEP)
		await f.actor.walk(points)
	ch.room.block(f.key, f.actor.cell, Vector2(0.12, 0.12))


func _strike(f: Fighter, foe: Fighter, roll: int, damage: int) -> void:
	f.actor.look_at_cell(foe.actor.cell)
	if f.actor.cell.distance_to(foe.actor.cell) > 1.6:
		_pop(f, "Не дошёл")
		await ch.wait(Tuning.FIGHT_PAUSE)
		return
	_pop(f, "d20: %d" % roll, GameUI.GOLD)
	Sfx.play("die_small", -8.0)
	await ch.wait(Tuning.FIGHT_PAUSE)
	var need := 14 if _dark and not f.hostile else 9
	await f.actor.hop(4.0, (Iso.to_px(foe.actor.cell) - Iso.to_px(f.actor.cell)) * 0.4)
	if roll >= need:
		var hit := damage * 2 if roll == 20 else damage
		foe.change(-hit)
		Sfx.play("knock", 0.0, 0.8)
		ch.shake(2.0)
		_pop(foe, "-%d" % hit, Color("#ff9a86"))
		if foe.hostile and foe.hp == 0:
			ch.room.unblock(foe.key)
	else:
		_pop(foe, "Мимо" if not _dark or f.hostile else "Мимо, темно")
	await ch.wait(Tuning.FIGHT_PAUSE)


func _light_goes_out() -> void:
	_dark = true
	ch.focus(ch.room.props["brazier"])
	Sfx.play("paper", 0.0, 0.7)
	var t := ch.create_tween()
	t.tween_property(ch.room, "modulate", Color(0.62, 0.62, 0.78), 0.5)
	await t.finished
	ch.ui.pop("Огонь гаснет. Герои мажут", ch.to_screen(ch.room.props["brazier"].position) - Vector2(0, 70))
	await ch.wait(1.0)
	ch.focus(null)


func _fireball() -> void:
	var flash := ColorRect.new()
	flash.color = Color("#ffb347")
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ch.ui.add_child(flash)
	Sfx.play("die_hit", 0.0, 0.7)
	Sfx.play("pour", -2.0, 0.5)
	ch.shake(12.0)
	ch.room.modulate = Color.WHITE
	var soot := Color(0.42, 0.38, 0.42)
	for f in heroes:
		f.change(1 - f.hp if f.hp > 0 else 1)
		f.actor.tint(soot)
	for f in bones:
		f.actor.tint(soot)
		if f.up():
			f.change(-f.hp)
			ch.room.unblock(f.key)
	ch.bob.tint(Color(0.7, 0.66, 0.68))
	if ch.followers.has("ТАБУРЕТ"):
		ch.cast["ТАБУРЕТ"].tint(soot)
	for id in ["rack"]:
		if ch.room.props.has(id):
			ch.room.props[id].modulate = soot
	var t := ch.create_tween()
	t.tween_property(flash, "modulate:a", 0.0, 1.1)
	t.tween_callback(flash.queue_free)
	await ch.wait(1.3)


func _cleanup() -> void:
	ch.focus(null)
	ch.ui.hide_queue()
	ch.ui.set_bag([])
	ch.bob.drop()
	for f in heroes + bones:
		f.bar.visible = false


# --- Мелочи -----------------------------------------------------------------------

func _hero(key: String) -> Fighter:
	for f in heroes:
		if f.key == key:
			return f
	return null


func _enemies() -> Array[Fighter]:
	return bones.filter(func(f: Fighter): return f.up())


func _closest(f: Fighter, list: Array[Fighter]) -> Fighter:
	var best := list[0]
	for other in list:
		if other.actor.cell.distance_to(f.actor.cell) < best.actor.cell.distance_to(f.actor.cell):
			best = other
	return best


func _queue(current: int) -> void:
	ch.ui.show_queue("Инициатива. Раунд %d" % round_no, [
		["mrak", 19], ["skeleton", 14], ["aldebrand", 12], ["lucien", 8], ["elmira", 3]], current)


func _pop(f: Fighter, text: String, color := GameUI.PAPER) -> void:
	ch.ui.pop(text, ch.to_screen(f.actor.position) - Vector2(0, 84), color)
