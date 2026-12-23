class_name Prologue
extends Chapter
## Пролог «Вы сидите в таверне»: заказы, драка по очереди, четвёртый стол, дверь.

enum Stage { ORDERS, BRAWL, STRANGER, CELLAR, DOOR, END }

const DIR := "res://game/chapters/prologue/"
const DOOR := Vector2i(8, 0)
const DIE_AT := Vector2(3.9, 7.6)
const FIGHTERS := [["dwarf_gray", 17], ["barber", 14], ["gravedigger", 11], ["smith", 9], ["dwarf_red", 6], ["guest_hero", 2]]

var stage := Stage.ORDERS
var orders := {"smith": false, "widow": false, "dwarves": false}
var bag: Array[String] = []
var bottle_taken := false
var basin_placed := false


func _ready() -> void:
	super()
	book = ScriptBook.new(DIR + "dialogue.txt")
	voice_dir = DIR + "voice/"
	room.build(DIR + "tavern.json")
	_place_people()
	_place_spots()
	_run.call_deferred()


func _place_people() -> void:
	bob = add_actor("БОБ", "bob", Vector2(2.6, 0.9), "se", false, false)
	add_actor("КУЗНЕЦ", "smith", Vector2(1.26, 4.01), "se", true, false)
	add_actor("ВДОВА", "widow", Vector2(2.01, 3.26), "sw", true, false)
	add_actor("КРАСНЫЙ ГНОМ", "dwarf_red", Vector2(4.86, 4.21), "se", true, false)
	add_actor("СЕРЫЙ ГНОМ", "dwarf_gray", Vector2(5.61, 3.46), "sw", true, false)
	add_actor("ЧЁРНЫЙ ГНОМ", "dwarf_black", Vector2(6.36, 4.21), "nw", true, false)
	add_actor("ГЕРОЙ", "guest_hero", Vector2(2.16, 7.01), "nw", true, false)
	add_actor("ЦИРЮЛЬНИК", "barber", Vector2(6.46, 7.41), "se", true, false)
	add_actor("МОГИЛЬЩИК", "gravedigger", Vector2(7.21, 6.66), "sw", true, false)
	add_actor("НЕЗНАКОМЕЦ", "stranger", Vector2(9.41, 5.86), "sw", true, false)
	add_actor("АЛЬДЕБРАНД", "aldebrand", Vector2(7.1, 1.0), "ne")
	add_actor("МРАК", "mrak", Vector2(8.25, 0.6), "ne")
	add_actor("ЛЮСЬЕН", "lucien", Vector2(9.2, 0.9), "nw")
	add_actor("ЭЛЬМИРА", "elmira", Vector2(8.1, 1.8), "ne")


func _place_spots() -> void:
	spot("tap", "Налить пиво", Vector2(2.1, 1.7), _take_beer, 56)
	spot("soup", "Налить суп", Vector2(5.1, 0.6), _take_soup, 60)
	spot("bill", "Взять счёт", Vector2(3.3, 1.7), _take_bill, 48)
	spot("smith", "Кузнец", Vector2(1.26, 4.01), _smith)
	spot("widow", "Вдова мельника", Vector2(2.01, 3.26), _widow)
	spot("dwarves", "Гномы", Vector2(5.6, 4.2), _dwarves, 48, 1.7)
	spot("stranger", "Незнакомец", Vector2(9.41, 6.0), _stranger, 50, 1.4)
	spot("camp", "Герои", Vector2(7.6, 1.4), _camp, 66, 1.6)
	spot("window", "Окно", Vector2(-0.3, 3.0), _look.bind("look_window"), 60, 1.0)
	spot("umbrellas", "Зонтики", Vector2(0.05, 6.1), _look.bind("look_umbrellas"), 32, 0.9)
	spot("exit", "Дверь на улицу", Vector2(-0.3, 7.0), _look.bind("look_exit"), 60, 0.9)
	spot("table6", "Стол № 6", Vector2(4.0, 7.6), _look.bind("look_table6"), 36, 1.0)
	spot("schemes", "Схемы двери", Vector2(9.1, 2.3), _look.bind("look_schemes"), 20, 0.7)
	spot("picks", "Отмычки", Vector2(7.0, 2.0), _look.bind("look_picks"), 20, 0.6)
	spot("ram", "Сгоревший таран", Vector2(9.9, 3.9), _look.bind("look_ram"), 40, 1.1)


# --- Ход сюжета --------------------------------------------------------------

func _run() -> void:
	ui.set_dark(true)
	await wait(0.6)
	Sfx.play("knock")
	await wait(0.45)
	Sfx.play("knock", -4.0, 1.2)
	await wait(0.7)
	await talk("sit")
	Sfx.loop("tavern_room", -10.0)
	Sfx.loop("tavern_tune", -16.0)
	await ui.fade_to(0.0, 1.6)
	await talk("evening")
	_update_journal()
	ui.set_hint("Ходить: WASD, стрелки или клик. Действовать: E или клик по цели.")
	control = true


func _look(scene: String) -> void:
	await talk(scene)


func _take(item: String) -> void:
	bag.append(item)
	ui.set_bag(bag)


func _give(item: String) -> void:
	bag.erase(item)
	ui.set_bag(bag)
	ui.set_hint("")


func _update_journal() -> void:
	match stage:
		Stage.ORDERS:
			ui.set_journal("Вечерние заказы", [
				{"text": "Пиво кузнецу", "done": orders.smith},
				{"text": "Суп вдове мельника", "done": orders.widow},
				{"text": "Счёт трём гномам", "done": orders.dwarves}])
		Stage.BRAWL:
			ui.set_journal("Пока все ждут хода", [
				{"text": "Забрать бутылку у цирюльника", "done": bottle_taken},
				{"text": "Подставить что-нибудь под стул могильщика", "done": basin_placed}])
		Stage.STRANGER:
			ui.set_journal("Вечерние заказы", [{"text": "Подойти к четвёртому столу"}])
		_:
			ui.set_journal("Главное задание", [
				{"text": "Принести огурцы за четвёртый стол"},
				{"text": "Побочное: судьба мира", "side": true}])


# --- Сцена 1: заказы ---------------------------------------------------------

func _take_beer() -> void:
	remove_spot("tap")
	Sfx.play("pour")
	await wait(0.8)
	bob.set_skin("bob_mug")
	_take("item_mug")
	done_without_roll()
	await talk("take_beer")


func _take_soup() -> void:
	remove_spot("soup")
	spot("hearth", "Очаг", Vector2(5.1, 0.6), _look.bind("look_hearth"), 60)
	Sfx.play("pour", -4.0, 0.8)
	await wait(0.6)
	_take("item_broth")
	done_without_roll()
	await talk("take_soup")


func _take_bill() -> void:
	remove_spot("bill")
	room.remove_prop("bill")
	Sfx.play("paper")
	_take("item_chronicle_page")
	await talk("take_bill")


func _smith() -> void:
	if stage == Stage.BRAWL:
		await talk("still_smith")
	elif "item_mug" in bag:
		_give("item_mug")
		bob.set_skin("bob")
		room.add_prop("smith_mug", "mug", Vector2(1.85, 4.1), 18)
		Sfx.play("mug")
		done_without_roll()
		await talk("smith_done")
		await _order_done("smith")
	else:
		await talk("smith_wait")


func _widow() -> void:
	if stage == Stage.BRAWL:
		await talk("still_widow")
	elif "item_broth" in bag:
		_give("item_broth")
		room.add_prop("widow_soup", "item_broth", Vector2(2.1, 3.95), 18)
		Sfx.play("mug", -3.0, 0.8)
		done_without_roll()
		await talk("widow_done")
		await _order_done("widow")
	else:
		await talk("widow_wait")


func _dwarves() -> void:
	if stage == Stage.BRAWL:
		await talk("still_dwarves")
	elif "item_chronicle_page" in bag:
		await talk("dwarves_bill")
		var pick: int = await ui.choose("Как разделить десять на троих?", [
			"По четыре с каждого, два на зонтики.",
			"Сегодня платит один, завтра другой.",
			"За счёт заведения."])
		_give("item_chronicle_page")
		done_without_roll()
		await talk(["dwarves_four", "dwarves_turns", "dwarves_free"][pick])
		await talk("dwarves_master")
		await _order_done("dwarves")
	else:
		await talk("dwarves_wait")


func _order_done(who: String) -> void:
	orders[who] = true
	remove_spot(who)
	_update_journal()
	if not false in orders.values():
		await _die_and_brawl()


# --- Сцена 1: кость и драка по очереди ----------------------------------------

func _die_and_brawl() -> void:
	ui.set_hint("")
	await wait(0.5)
	await _clear_landing()
	await talk("hero_drink")
	var die := GiantDie.create(DIE_AT)
	room.things.add_child(die)
	focus(die)
	# Свист длится 0,93 с и должен оборваться в момент удара, на 1,15 с.
	get_tree().create_timer(0.22).timeout.connect(Sfx.play.bind("die_fall", -4.0))
	await die.fall(1, func():
		Sfx.play("die_hit")
		shake(9.0)
		room.remove_prop("table6")
		room.remove_prop("table6_chair")
		room.add_prop("cracks", "floor_impact_cracks", DIE_AT, 0, true)
		room.add_prop("splinters", "wardrobe_destroyed", DIE_AT + Vector2(0.95, -0.45)))
	room.block("die", DIE_AT, Vector2(0.75, 0.75))
	remove_spot("table6")
	spot("die", "Кость", DIE_AT, _look.bind("look_die"), 70, 1.6)
	await wait(0.6)
	await talk("hero_one")
	await talk("brawl_start")

	stage = Stage.BRAWL
	Sfx.stop_loop("tavern_tune", 0.2)
	_step_up("ЦИРЮЛЬНИК", Vector2(7.9, 5.35), "sw")
	_step_up("МОГИЛЬЩИК", Vector2(7.0, 5.55), "sw")
	_step_up("ГЕРОЙ", Vector2(5.2, 5.9), "se")
	await _step_up("КУЗНЕЦ", Vector2(6.0, 5.6), "se")
	await wait(0.9)
	cast["ЦИРЮЛЬНИК"].hold("item_bottle_empty", Vector2(12, -38))
	cast["МОГИЛЬЩИК"].hold("chair_front", Vector2(0, -44))
	Sfx.play("knock")
	for key in cast:
		if cast[key] != bob and key != "НЕЗНАКОМЕЦ" and not _in_camp(key):
			cast[key].freeze(true)
	ui.show_queue("Инициатива. Раунд 1", FIGHTERS)
	await talk("brawl_frozen")

	spot("bottle", "Забрать бутылку", cast["ЦИРЮЛЬНИК"].cell, _take_bottle, 62, 1.2)
	spot("chair", "Могильщик со стулом", cast["МОГИЛЬЩИК"].cell, _under_chair, 78, 1.2)
	spot("basin", "Взять таз", Vector2(0.2, 4.9), _take_basin, 24, 1.1)
	spot("smith", "Кузнец", cast["КУЗНЕЦ"].cell, _smith, 48, 1.0)
	spot("hero", "Герой", cast["ГЕРОЙ"].cell, _look.bind("still_hero"), 48, 1.0)
	spot("widow", "Вдова мельника", Vector2(2.01, 3.26), _widow, 48, 1.0)
	spot("dwarves", "Гномы", Vector2(5.6, 4.2), _dwarves, 48, 1.7)
	_update_journal()


## Боб не должен оказаться под костью: отходит сам, если стоит близко.
func _clear_landing() -> void:
	if bob.cell.distance_to(DIE_AT) < 2.0:
		await bob.walk(room.path(bob.cell, Vector2(4.2, 5.4)))
	bob.look_at_cell(DIE_AT)


func _in_camp(key: String) -> bool:
	return key in ["АЛЬДЕБРАНД", "МРАК", "ЛЮСЬЕН", "ЭЛЬМИРА"]


func _step_up(key: String, to: Vector2, look: String) -> void:
	var actor: Actor = cast[key]
	actor.stand_up()
	await actor.walk(room.path(actor.cell, to))
	actor.cell = to
	actor.facing = look
	actor.stop()
	room.block(key, to, Vector2(0.1, 0.1))


func _take_bottle() -> void:
	remove_spot("bottle")
	cast["ЦИРЮЛЬНИК"].drop()
	bottle_taken = true
	_take("item_bottle_empty")
	done_without_roll()
	await talk("take_bottle")
	await _brawl_progress()


func _take_basin() -> void:
	remove_spot("basin")
	room.remove_prop("basin")
	Sfx.play("splash", -14.0, 1.4)
	bob.hold("stage_basin", Vector2(0, -50))
	await talk("take_basin")


func _under_chair() -> void:
	if get_spot("basin"):
		await talk("need_basin")
		return
	remove_spot("chair")
	bob.drop()
	room.add_prop("basin", "stage_basin", Vector2(7.4, 5.9))
	Sfx.play("mug", -4.0, 0.7)
	basin_placed = true
	done_without_roll()
	await talk("place_basin")
	await _brawl_progress()


func _brawl_progress() -> void:
	_update_journal()
	if not (bottle_taken and basin_placed):
		return
	for key in cast:
		cast[key].freeze(false)
	ui.show_queue("Инициатива. Раунд 1", FIGHTERS, 1)
	await talk("brawl_end")
	ui.show_queue("Инициатива. Раунд 1", FIGHTERS, 2)
	cast["МОГИЛЬЩИК"].drop()
	room.add_prop("wet_chair", "chair_front", Vector2(7.41, 5.91), 5)
	Sfx.play("splash")
	shake(3.0)
	await wait(0.7)
	await talk("brawl_splash")
	ui.hide_queue()
	for id in ["smith", "hero", "widow", "dwarves"]:
		remove_spot(id)
	bag.clear()
	ui.set_bag(bag)
	await _back_to_tables()
	Sfx.loop("tavern_tune", -16.0)
	stage = Stage.STRANGER
	_update_journal()
	mark(Vector2(9.41, 5.86), 54)


func _back_to_tables() -> void:
	await ui.fade_to(1.0, 0.5)
	for key in ["КУЗНЕЦ", "ЦИРЮЛЬНИК", "МОГИЛЬЩИК", "ГЕРОЙ"]:
		room.unblock(key)
	cast["КУЗНЕЦ"].sit(Vector2(1.26, 4.01), "se")
	cast["ГЕРОЙ"].sit(Vector2(2.16, 7.01), "nw")
	cast["ЦИРЮЛЬНИК"].sit(Vector2(6.46, 7.41), "se")
	cast["МОГИЛЬЩИК"].sit(Vector2(7.21, 6.66), "sw")
	room.remove_prop("wet_chair")
	room.remove_prop("basin")
	room.add_prop("basin", "stage_basin", Vector2(0.2, 4.9))
	room.block("basin", Vector2(0.2, 4.9), Vector2(0.15, 0.15))
	await ui.fade_to(0.0, 0.5)


# --- Сцена 2: четвёртый стол ---------------------------------------------------

func _stranger() -> void:
	match stage:
		Stage.ORDERS:
			await talk("stranger_early")
		Stage.BRAWL:
			await talk("stranger_brawl")
		Stage.STRANGER:
			unmark()
			await talk("stranger")
			focus(cast["НЕЗНАКОМЕЦ"])
			await wait(2.2)
			await talk("stranger_order")
			stage = Stage.CELLAR
			Sfx.play("quest", -4.0)
			_update_journal()
			await wait(0.8)
			await talk("quest_written")
			mark(Vector2(8.0, 0.0), 96)
			ui.set_hint("Погреб за дверью, у которой лагерь.")
		_:
			await talk("stranger_after")


# --- Сцена 3: дверь --------------------------------------------------------------

func _camp() -> void:
	match stage:
		Stage.ORDERS, Stage.STRANGER:
			await talk("camp_early")
		Stage.BRAWL:
			await talk("camp_brawl")
		Stage.CELLAR:
			await _at_the_door()


func _process(delta: float) -> void:
	super(delta)
	if stage == Stage.CELLAR and control and bob.cell.x > 6.0 and bob.cell.y < 2.6:
		control = false
		bob.stop()
		ui.hide_prompt()
		await _at_the_door()
		control = true


func _at_the_door() -> void:
	stage = Stage.DOOR
	unmark()
	ui.set_hint("")
	for key in ["АЛЬДЕБРАНД", "МРАК", "ЛЮСЬЕН", "ЭЛЬМИРА"]:
		cast[key].look_at_cell(bob.cell)
	await talk("door")
	Sfx.stop_loop("tavern_tune", 0.6)
	cast["АЛЬДЕБРАНД"].look_at_cell(cast["ЛЮСЬЕН"].cell)
	await wait(0.5)
	cast["МРАК"].look_at_cell(cast["АЛЬДЕБРАНД"].cell)
	await wait(0.4)
	cast["ЛЮСЬЕН"].look_at_cell(cast["ЭЛЬМИРА"].cell)
	await wait(0.9)
	Sfx.play("paper")
	await talk("door_silence")
	# Герои расступаются, у Боба остаётся одно действие.
	move_actor("МРАК", [Vector2(9.0, 0.35)] as Array[Vector2], "sw")
	move_actor("ЭЛЬМИРА", [Vector2(7.0, 2.2)] as Array[Vector2], "ne")
	move_actor("ЛЮСЬЕН", [Vector2(9.7, 0.9)] as Array[Vector2], "sw")
	await move_actor("АЛЬДЕБРАНД", [Vector2(6.8, 0.7)] as Array[Vector2], "ne")
	await wait(0.6)
	spots.clear()
	spot("door", "Открыть дверь", Vector2(8.0, -0.1), _open_door, 84, 1.3)


func _open_door() -> void:
	stage = Stage.END
	spots.clear()
	ui.hide_journal()
	await bob.walk(room.path(bob.cell, Vector2(8.0, 0.55)))
	bob.look_at_cell(Vector2(8.0, -1.0))
	bob.facing = "ne"
	bob.stop()
	Sfx.stop_loop("tavern_room", 0.8)
	var die := GiantDie.create(Vector2(8.3, 1.2))
	room.things.add_child(die)
	Sfx.play("handle")
	await wait(0.35)
	Sfx.play("die_fall", -6.0)
	await die.fall_and_hesitate(84.0)
	await wait(1.6)
	Sfx.play("creak")
	await wait(0.9)
	room.set_wall(DOOR, "wall_cellar_door_open_ne")
	_blue_glow()
	Sfx.loop("choir", -6.0, 2.5)
	no_roll += 1
	ui.success(to_screen(bob.position) - Vector2(0, 74), "Дверь открыта. Без броска")
	await wait(2.0)
	for key in ["АЛЬДЕБРАНД", "МРАК", "ЛЮСЬЕН", "ЭЛЬМИРА"]:
		cast[key].look_at_cell(Vector2(8.0, -0.3))
	await talk("door_open")
	await _title()


func _blue_glow() -> void:
	var glow := Sprite2D.new()
	var grad := GradientTexture2D.new()
	grad.width = 96
	grad.height = 48
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(1.0, 0.5)
	grad.gradient = Gradient.new()
	# Ступени вместо плавного перехода, чтобы свет был пиксельным.
	grad.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	grad.gradient.offsets = PackedFloat32Array([0.0, 0.45, 0.75, 1.0])
	grad.gradient.colors = PackedColorArray([Color("#7fd3f288"), Color("#5fb3e055"), Color("#4a90d02a"), Color(0, 0, 0, 0)])
	glow.texture = grad
	glow.position = Iso.to_px(Vector2(8.0, 0.1))
	glow.z_index = -1
	glow.modulate.a = 0.0
	room.things.add_child(glow)
	var t := create_tween()
	t.tween_property(glow, "modulate:a", 1.0, 1.2)
	t.tween_callback(func():
		var pulse := glow.create_tween().set_loops()
		pulse.tween_property(glow, "modulate:a", 0.7, 1.1)
		pulse.tween_property(glow, "modulate:a", 1.0, 1.1))


func _title() -> void:
	await ui.fade_to(0.72, 1.5)
	await ui.card([
		["Боб Тавернсон", 36, GameUI.GOLD],
		["и дверь, которую никто не запирал", 24, GameUI.PAPER]], 1.4)
	await wait(3.0)
	Sfx.stop_loop("choir", 2.5)
	await ui.fade_to(1.0, 1.5)
	finished.emit()


func _give_control() -> bool:
	return stage != Stage.END
