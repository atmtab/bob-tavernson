class_name DragonFight
extends RefCounted
## Бой с винной пробкой. Три выдоха надо переждать за упавшими костями, потом заткнуть
## пробкой бутылку. Проиграть нельзя: если Боб попал под огонь, выдох отматывают назад.

const CORK := Vector2(5.4, 4.2)
const NAME := "Древний Красный Дракон"
const HITS := 546
## Куда падают кости в каждом круге и что на них выпало.
const DICE := [
	[[Vector2(7.6, 5.4), 3], [Vector2(3.4, 6.0), 7]],
	[[Vector2(7.4, 2.6), 12], [Vector2(5.8, 6.4), 2]],
	[[Vector2(3.0, 3.6), 19], [Vector2(8.2, 4.6), 1]],
]

var ch: Chapter3
var hp := HITS
var _bottle := false
var _sealed := false
var _dice: Array[GiantDie] = []


func _init(chapter: Chapter3) -> void:
	ch = chapter


func run() -> void:
	await ch.talk("dragon")
	ch.focus(null)
	var cork := ch.room.add_prop("cork", "item_cork_dragon", CORK)
	var floor_y := cork.offset.y
	cork.offset.y -= 160.0
	ch.focus(cork)
	var t := ch.create_tween()
	t.tween_property(cork, "offset:y", floor_y, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(cork, "offset:y", floor_y - 12.0, 0.12)
	t.tween_property(cork, "offset:y", floor_y, 0.12)
	await t.finished
	Sfx.play("die_small", -6.0, 1.8)
	await ch.wait(1.4)
	ch.ui.set_boss(NAME, hp, HITS)
	ch.ui.hide_journal()
	await ch.talk("cork")
	ch.room.block("cork", CORK, Vector2(0.15, 0.15))
	ch.move_actor("ГУСТАВ", ch.room.path(ch.cast["ГУСТАВ"].cell, CORK + Vector2(-1.3, -0.9)), "se")
	await ch.move_actor("АЛЬДЕБРАНД", ch.room.path(ch.cast["АЛЬДЕБРАНД"].cell, CORK + Vector2(0.1, 1.0)), "ne")
	await ch.talk("dragon_plan")
	for i in DICE.size():
		await _round(i)
	ch.ui.set_hint("")
	await ch.talk("dragon_spent")
	_spots()
	ch.spot("cork", "Заткнуть бутылку", CORK, _seal, 30, 1.4)
	ch.mark(CORK, 24)
	ch._leaving = false
	ch.control = true
	while not _sealed:
		await ch.wait(0.2)
	ch.control = false
	ch.spots.clear()
	ch.ui.hide_boss()
	await _clear_dice()


func _spots() -> void:
	ch.spots.clear()
	if not _bottle:
		ch.spot("bottle", "Пустая бутылка", Vector2(9.7, 6.2), _take_bottle, 34, 1.2)
	ch.spot("jar", "Банка огурцов", Vector2(4.4, 1.2), ch.talk.bind("jar_early"), 60, 1.2)


func _round(index: int) -> void:
	await _clear_dice()
	await _attack("АЛЬДЕБРАНД" if index % 2 == 0 else "ГУСТАВ", index, 0)
	await _attack("ГУСТАВ" if index % 2 == 0 else "АЛЬДЕБРАНД", index, 1)
	var burned := true
	while burned:
		await _inhale()
		burned = not _hidden()
		await _breath()
		if burned:
			ch.bob.tint(Color(0.42, 0.38, 0.42))
			await ch.bob.hop(20.0)
			await ch.talk("burned")
			ch.bob.tint(Color.WHITE)
	ch.clear_safe()
	await ch.talk("breath_%d" % (index + 1))


## Герой бьёт пробку. Кость падает с неба и остаётся лежать укрытием.
func _attack(key: String, index: int, slot: int) -> void:
	var at: Vector2 = DICE[index][slot][0]
	var face: int = DICE[index][slot][1]
	if ch.bob.cell.distance_to(at) < 1.5:
		ch.bob.follow(ch.room.path(ch.bob.cell, ch.room.stand_near(at + (at - CORK).normalized() * 2.0, ch.bob.cell, 1.0)))
	for other in ch.followers:
		ch.cast[other].stop_path()
	var actor: Actor = ch.cast[key]
	ch.focus(actor)
	actor.look_at_cell(CORK)
	await actor.hop(6.0, (Iso.to_px(CORK) - actor.position) * 0.3)
	Sfx.play("knock", -2.0, 1.2)
	var die := GiantDie.create(at)
	ch.room.things.add_child(die)
	ch.focus(die)
	Sfx.play("die_fall", -6.0)
	await die.fall(face, func():
		Sfx.play("die_hit", -2.0)
		ch.shake(7.0))
	_dice.append(die)
	ch.room.block("dragon_die%d" % slot, at, Vector2(0.75, 0.7))
	hp -= 1 if face > 8 else 0
	ch.ui.set_boss(NAME, hp, HITS)
	ch.ui.pop("d20: %d. %s" % [face, "Урон: 1" if face > 8 else "Промах"], ch.to_screen(Iso.to_px(CORK)) - Vector2(0, 50), GameUI.GOLD)
	ch.safe_spots.append(ch.room.stand_near(at + (at - CORK).normalized() * 1.6, at + (at - CORK).normalized() * 2.0, 0.9))
	await ch.wait(0.4)
	ch.focus(null)


## Дракон вдыхает. Пока он это делает, Боб может ходить.
func _inhale() -> void:
	_spots()
	for at in ch.safe_spots:
		ch.room.set_mark(Vector2i(at.round()), "mark_help")
	var left := Tuning.DRAGON_BREATH
	ch._leaving = false
	ch.control = true
	Sfx.play("die_fall", -10.0, 0.6)
	while left > 0.0:
		ch.ui.set_hint("Дракон вдыхает: %d. Встаньте за кость, на жёлтую клетку." % ceili(left))
		await ch.get_tree().process_frame
		# Пока открыта реплика, дракон из вежливости ждёт.
		if not ch.ui.busy:
			left -= ch.get_process_delta_time()
	while ch.ui.busy:
		await ch.get_tree().process_frame
	ch.control = false
	ch._leaving = true
	ch.bob.stop()
	ch.spots.clear()
	ch.ui.hide_prompt()
	ch.ui.set_hint("")


func _hidden() -> bool:
	return ch.safe_spots.any(func(at: Vector2): return at.distance_to(ch.bob.cell) < 0.95)


func _breath() -> void:
	ch.room.clear_marks()
	for x in ch.room.size.x:
		for y in ch.room.size.y:
			var cell := Vector2(x, y)
			if not ch.safe_spots.any(func(at: Vector2): return at.distance_to(cell) < 0.9):
				ch.room.set_mark(Vector2i(x, y), "mark_target")
	await ch.wait(0.35)
	ch.ui.flash(Color("#ff8a3c"))
	Sfx.play("die_hit", 0.0, 0.6)
	Sfx.play("pour", -2.0, 0.4)
	ch.shake(12.0)
	for key in ["АЛЬДЕБРАНД", "ГУСТАВ"]:
		ch.cast[key].tint(Color(0.6, 0.5, 0.5))
	await ch.wait(0.9)
	ch.room.clear_marks()
	for key in ["АЛЬДЕБРАНД", "ГУСТАВ"]:
		ch.cast[key].tint(Color.WHITE)


func _clear_dice() -> void:
	for i in _dice.size():
		var die := _dice[i]
		ch.room.unblock("dragon_die%d" % i)
		var t := ch.create_tween()
		t.tween_property(die, "modulate:a", 0.0, 0.3)
		t.tween_callback(die.queue_free)
	if not _dice.is_empty():
		await ch.wait(0.35)
	_dice.clear()
	ch.clear_safe()


func _take_bottle() -> void:
	_bottle = true
	ch.remove_spot("bottle")
	ch.room.remove_prop("bottle")
	ch._take("item_bottle_empty")
	ch.done_without_roll()
	await ch.talk("got_bottle")


func _seal() -> void:
	if not _bottle:
		await ch.talk("need_bottle")
		return
	ch._leaving = true
	ch.unmark()
	ch.room.remove_prop("cork")
	Sfx.play("squeak", -2.0, 0.7)
	await ch.wait(0.4)
	Sfx.play("mug", 0.0, 0.8)
	ch.bag.erase("item_bottle_empty")
	ch._take("item_bottled_dragon")
	ch.ui.set_boss(NAME, 0, HITS)
	ch.done_without_roll()
	await ch.wait(0.8)
	await ch.talk("bottled")
	Sfx.play("quest", -4.0)
	ch.ui.pop("Получено: Древний Красный Дракон (0,75 л)", ch.to_screen(ch.bob.position) - Vector2(0, 90), GameUI.GOLD)
	await ch.wait(1.6)
	_sealed = true
