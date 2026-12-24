class_name Chapter2
extends Chapter
## Глава 2 «Нижние Завязки»: завтрак, открытый город, лавка и вечерний ревизор.

const DIR := "res://game/chapters/chapter2/"
const TAVERN := "res://game/chapters/prologue/tavern.json"
const AT_TAVERN := Vector2(3.0, 6.7)
const AT_SHOP := Vector2(3.3, 12.9)
const PAGES := {1: Vector2(9.4, 6.9), 2: Vector2(0.7, 15.0), 3: Vector2(8.6, 15.0), 4: Vector2(17.4, 3.6),
	6: Vector2(10.6, 3.8), 7: Vector2(6.4, 8.6), 8: Vector2(16.6, 14.9), 9: Vector2(1.4, 8.4),
	11: Vector2(17.6, 6.4), 12: Vector2(14.0, 14.7)}
const DAYLIGHT := [Color(1, 1, 1), Color(1, 0.98, 0.93), Color(1, 0.94, 0.84), Color(1, 0.86, 0.74),
	Color(0.9, 0.74, 0.72), Color(0.68, 0.64, 0.82)]
const WHITE_FROM := 19 # с этой колонки начинается Белизна

var done := {} # mrak, ladder, lucien, white, gate
var talked := {} # кого уже спросили, что уже видели
var pages := {}
var bag: Array[String] = []

var _cart := false # Боб везёт тележку
var _enter_shop := false
var _money := 5
var _trade := 0 # шаг торговли: купить, разобрать, продать, и так три круга


func _ready() -> void:
	super()
	book = ScriptBook.new(DIR + "dialogue.txt")
	voice_dir = DIR + "voice/"
	_run.call_deferred()


func _run() -> void:
	await title_card("Глава 2", "Нижние Завязки")
	if Story.flags.get("stool") == "friend":
		followers["ТАБУРЕТ"] = ["stool_mimic", 1.3]
	await _breakfast()
	var at := AT_TAVERN
	while true:
		await _town(at)
		if not _enter_shop:
			break
		await _shop()
		at = AT_SHOP
	await _night()
	finished.emit()


func _take(item: String) -> void:
	bag.append(item)
	ui.set_bag(bag)


func _give(item: String) -> void:
	bag.erase(item)
	ui.set_bag(bag)


# --- Страницы летописи ------------------------------------------------------------

func _page(id: int, at: Vector2, z := 0.0) -> void:
	if pages.has(id):
		return
	room.add_prop("page%d" % id, "item_chronicle_page", at, z)
	spot("page%d" % id, "Страница", at, _read_page.bind(id), 20 + z, 1.0)


func _read_page(id: int) -> void:
	pages[id] = true
	Story.flags["pages"] = pages.size()
	remove_spot("page%d" % id)
	room.remove_prop("page%d" % id)
	Sfx.play("paper")
	await talk("page_%d" % id)
	if Story.candles < Tuning.CANDLES:
		Story.candles += 1
		Sfx.play("ok", -4.0)
	ui.set_candles(Story.candles)
	ui.pop("Летопись: %d из 12" % pages.size(), to_screen(bob.position) - Vector2(0, 84), GameUI.GOLD)
	if pages.size() == 12:
		Story.flags["chronicle"] = true
		await talk("pages_all")


# --- Сцена 1. Завтрак ----------------------------------------------------------------

func _breakfast() -> void:
	await enter(TAVERN, Vector2(2.6, 0.9))
	room.set_wall(Vector2i(8, 0), "wall_cellar_door_open_ne")
	room.remove_prop("bill")
	add_actor("НЕЗНАКОМЕЦ", "stranger", Vector2(9.41, 5.86), "sw", true, false)
	add_actor("АЛЬДЕБРАНД", "aldebrand", Vector2(7.4, 1.5), "sw")
	add_actor("ЭЛЬМИРА", "elmira", Vector2(9.6, 2.2), "se")
	cast["ЭЛЬМИРА"].lie(true)
	Sfx.loop("tavern_room", -14.0)
	Sfx.loop("tavern_tune", -20.0)
	ui.set_candles(Story.candles)
	await _show(1.2)
	await talk("morning")
	if followers.has("ТАБУРЕТ"):
		await talk("stool_morning")
	_goal(["накормить всех завтраком"])
	spot("stranger", "Незнакомец", Vector2(9.41, 6.0), _offer, 50, 1.4)
	spot("plan", "Альдебранд", cast["АЛЬДЕБРАНД"].cell, _plan, 66, 1.4)
	spot("elmira", "Эльмира", Vector2(9.8, 2.2), _look.bind("look_elmira"), 30, 1.3)
	spot("cellar", "Погреб", Vector2(8.0, 0.0), _look.bind("look_cellar"), 84, 1.1)
	_page(10, Vector2(3.3, 1.85), 27)
	mark(Vector2(9.41, 5.86), 54)
	await _until_left()


func _offer() -> void:
	if talked.has("stranger"):
		await talk("stranger_after")
		return
	unmark()
	await talk("stranger")
	var left := {"Предложить грибы.": "offer_mushrooms", "Предложить капусту.": "offer_cabbage",
		"Предложить яйцо.": "offer_egg", "Пообещать огурцы.": ""}
	while true:
		var pick: String = left.keys()[await ui.choose("Чем заменить огурцы?", left.keys())]
		if left[pick] == "":
			break
		await talk(left[pick])
		left.erase(pick)
	await talk("stranger_doom")
	talked["stranger"] = true
	mark(cast["АЛЬДЕБРАНД"].cell, 74)
	_way_out()


func _plan() -> void:
	if talked.has("plan"):
		await talk("plan_again")
		return
	talked["plan"] = true
	if talked.has("stranger"):
		unmark()
	await talk("plan")
	_take("item_coins")
	_way_out()


func _way_out() -> void:
	if talked.has("plan") and talked.has("stranger"):
		_goal(["купить лестницу", "собрать отряд"])
		spot("exit", "Выйти в город", Vector2(-0.3, 7.0), _leave, 74, 1.2)
		mark(Vector2(0, 7), 96)


# --- Город ---------------------------------------------------------------------------------

func _town(at: Vector2) -> void:
	_enter_shop = false
	await enter(DIR + "town.json", at, "se")
	Sfx.stop_loop("tavern_tune")
	room.block("white", Vector2(20.4, 8.0), Vector2(1.6, 9.0))
	_paint_day()
	add_actor("ПЕКАРЬ", "baker", Vector2(7.2, 4.6), "sw")
	add_actor("МАРТА", "marta", Vector2(8.3, 4.6), "sw")
	add_actor("ВДОВА", "widow", Vector2(15.6, 6.4), "sw")
	add_actor("АГЛАЯ", "aglaya", Vector2(11.4, 14.6), "sw")
	add_actor("ГВИДО", "guido", Vector2(9.9, 1.2), "sw")
	add_actor("ЗУБЧИК", "zubchik", Vector2(9.6, 7.8), "se")
	add_actor("КРЫСА1", "rat", Vector2(9.0, 8.4), "se")
	add_actor("КРЫСА2", "rat", Vector2(8.7, 7.6), "se")
	add_actor("НОВИЧОК", "newbie", Vector2(10.7, 8.0), "nw")
	add_actor("МОГИЛЬЩИК", "gravedigger", Vector2(15.6, 10.3), "sw")
	add_actor("ЦИРЮЛЬНИК", "barber", Vector2(13.7, 9.9), "sw")
	_town_spots()
	ui.set_candles(Story.candles)
	_day_plan()
	await _show()
	if not talked.has("town"):
		talked["town"] = true
		await talk("town")
		ui.set_hint("Город открыт. Дела можно делать в любом порядке, сначала отвезите Мрака.")
	if done.size() == 5:
		await _call_evening()
	await _until_left()


func _town_spots() -> void:
	if done.has("mrak"):
		room.remove_prop("cart")
	else:
		room.add_prop("mrak", "char_mrak_frozen", Vector2(4.62, 6.93), 12)
		spot("cart", "Тележка с Мраком", Vector2(4.6, 6.9), _take_cart, 56, 1.4)
		mark(Vector2(4.6, 6.9), 60)
	spot("bakery", "Пекарня", Vector2(7.8, 4.7), _bakery, 60, 1.4)
	spot("tavern", "Таверна", Vector2(3.0, 6.0), _tavern_door, 74, 1.2)
	spot("shop", "Лавка Полцены", Vector2(3.3, 12.4), _shop_door, 60, 1.2)
	if not done.has("lucien"):
		add_actor("ЛЮСЬЕН", "lucien", Vector2(14.2, 6.8), "ne")
		spot("lucien", "Люсьен", Vector2(14.2, 6.8), _song, 66, 1.4)
	spot("widow", "Вдова мельника", Vector2(15.6, 6.4), _widow, 56, 1.2)
	spot("white", "Белое поле", Vector2(18.3, 7.0), _white, 40, 1.4)
	spot("aglaya", "Летописица Аглая", Vector2(11.4, 14.6), _aglaya, 52, 1.4)
	spot("guido", "Гвидо", Vector2(9.9, 1.2), _guido, 58, 1.2)
	spot("sign", "Табличка", Vector2(9.3, 2.6), _look.bind("sign"), 56, 1.2)
	spot("gate", "Ворота", Vector2(11.2, 0.3), _gate, 90, 1.3)
	spot("rats", "Зубчик и новичок", Vector2(10.1, 7.9), _rats, 58, 1.5)
	spot("digger", "Могильщик", Vector2(15.6, 10.3), _priest.bind("digger"), 58, 1.2)
	spot("barber", "Цирюльник", Vector2(13.7, 9.9), _priest.bind("barber"), 58, 1.2)
	spot("well", "Колодец", Vector2(7.4, 7.4), _look.bind("look_well"), 60, 1.1)
	spot("board", "Объявления", Vector2(10.4, 9.2), _look.bind("look_board"), 48, 1.0)
	spot("stall", "Прилавок", Vector2(5.6, 10.4), _look.bind("look_stall"), 60, 1.1)
	if talked.has("can"):
		room.remove_prop("can")
	else:
		spot("can", "Лейка", Vector2(13.4, 6.4), _pick.bind("can", "item_watering_can"), 20, 1.0)
	if talked.has("dummy"):
		room.remove_prop("dummy")
	else:
		spot("dummy", "Чучело", Vector2(9.0, 10.4), _dummy, 48, 1.0)
	if not Story.has("dog"):
		add_actor("ПОЛСОБАКИ ЗАДНЯЯ", "dog_back_half", Vector2(17.5, 14.2), "se")
		spot("dog_back", "Полсобаки", Vector2(17.5, 14.2), _dog_back, 30, 1.3)
		if not followers.has("ПОЛСОБАКИ"):
			add_actor("ПОЛСОБАКИ", "dog_front_half", Vector2(8.4, 0.5), "ne")
			spot("dog_front", "Полсобаки", Vector2(8.4, 0.5), _dog_front, 30, 1.2)
	for id in PAGES:
		_page(id, PAGES[id])


func _day_plan() -> void:
	ui.set_journal("Главное задание", [
		{"text": "Принести огурцы за четвёртый стол"},
		{"text": "Усадить Мрака у окна", "done": done.has("mrak")},
		{"text": "Купить лестницу", "done": done.has("ladder")},
		{"text": "Забрать Люсьена от вдовы", "done": done.has("lucien")},
		{"text": "Узнать, куда делась улица", "done": done.has("white")},
		{"text": "Посмотреть на ворота", "done": done.has("gate")}])


## Чем больше дел сделано, тем позже час и тем ближе Белизна.
func _paint_day() -> void:
	room.modulate = DAYLIGHT[done.size()]
	_sky()
	var edge := WHITE_FROM - int(done.size() / 3.0)
	room.whiten(Rect2i(edge, 0, room.size.x - edge, room.size.y), "white")
	room.whiten(Rect2i(edge - 1, 0, 1, room.size.y), "pencil")
	room.whiten(Rect2i(edge - 2, 0, 1, room.size.y), "faded")


func _sky() -> void:
	RenderingServer.set_default_clear_color(room.background * DAYLIGHT[done.size()])


func _finish(what: String) -> void:
	if done.has(what):
		return
	done[what] = true
	Sfx.play("quest", -8.0)
	_day_plan()
	ui.set_hint("")
	var before: int = int((done.size() - 1) / 3.0)
	var t := create_tween()
	t.tween_property(room, "modulate", DAYLIGHT[done.size()], 1.5)
	if room.houses.size() > 0:
		_sky()
	if int(done.size() / 3.0) > before and room.houses.size() > 0:
		await t.finished
		_paint_day()
		Sfx.play("paper", -2.0, 0.6)
		await talk("white_grows")
	if done.size() == 5 and room.houses.size() > 0:
		await _call_evening()


func _call_evening() -> void:
	await talk("evening_call")
	mark(Vector2(3.0, 6.0), 96)


func _tavern_door() -> void:
	if done.size() == 5:
		_leave()
	else:
		await talk("look_tavern")


func _shop_door() -> void:
	if _cart:
		await talk("cart_block")
		return
	_enter_shop = true
	_leave()


func _pick(id: String, item: String) -> void:
	talked[id] = true
	remove_spot(id)
	room.remove_prop(id)
	_take(item)
	await talk("take_" + id)


func _dummy() -> void:
	if talked.has("rats") or talked.has("lucien"):
		await _pick("dummy", "item_travel_sack")
	else:
		await talk("look_dummy")


# --- Сцена 2. Круглый сирота -------------------------------------------------------------------

func _take_cart() -> void:
	unmark()
	remove_spot("cart")
	await talk("cart_take")
	room.unblock("cart")
	_cart = true
	mark(Vector2(7.8, 4.7), 70)


func _process(delta: float) -> void:
	super(delta)
	if not _cart or bob == null or not room.props.has("cart"):
		return
	var cart: Sprite2D = room.props["cart"]
	var gap := bob.position - cart.position
	if gap.length() > 34.0:
		cart.position = cart.position.lerp(bob.position - gap.normalized() * 34.0, 1.0 - exp(-8.0 * delta)).round()
	room.props["mrak"].position = cart.position + Vector2(0, 1)


func _bakery() -> void:
	if not done.has("mrak"):
		if not _cart:
			await talk("marta_after" if talked.has("bakery") else "cart_block")
			return
		unmark()
		await talk("bakery")
		await talk("bakery_mrak")
		await ui.fade_to(1.0, 0.6)
		_cart = false
		room.remove_prop("cart")
		room.remove_prop("mrak")
		await wait(0.5)
		bob.cell = Vector2(7.6, 5.6)
		await ui.fade_to(0.0, 0.6)
		done_without_roll()
		await talk("mrak_seated")
		await _finish("mrak")
	elif not Story.has("pie"):
		await talk("pie")
		Story.flags["pie"] = true
		Story.deed("help")
		_take("item_pie")
	else:
		talked["bakery"] = not talked.get("bakery", false)
		await talk("marta_after" if talked["bakery"] else "baker_after")


# --- Сцена 3. Лавка ------------------------------------------------------------------------------

func _shop() -> void:
	await enter(DIR + "shop.json", Vector2(0.9, 5.2), "ne")
	add_actor("ВЕСЫ", "vesy", Vector2(2.6, 1.0), "sw")
	add_actor("АЛЬДЕБРАНД", "aldebrand", Vector2(2.5, 3.2), "ne")
	room.modulate = DAYLIGHT[done.size()].lerp(Color.WHITE, 0.5)
	ui.set_candles(Story.candles)
	_page(5, Vector2(7.3, 5.6))
	spot("haggle", "Альдебранд", Vector2(2.5, 3.2), _haggle, 66, 1.2)
	spot("exit", "Выйти", Vector2(-0.3, 5.0), _leave, 74, 1.1)
	if done.has("ladder"):
		_vesy_down()
	else:
		spot("ladder", "Лестницы", Vector2(6.2, 0.2), _buy, 70, 1.3)
		spot("poles", "Шесты", Vector2(5.0, 0.2), _look.bind("look_poles"), 70, 1.0)
		spot("bench", "Верстак", Vector2(6.0, 3.6), _saw, 40, 1.3)
		spot("counter", "Весы Полцены", Vector2(3.2, 2.0), _sell, 60, 1.3)
	await _show()
	if not talked.has("shop"):
		talked["shop"] = true
		await talk("shop")
	if not done.has("ladder"):
		_money_board()
	await _until_left()


func _money_board() -> void:
	ui.set_journal("Экономика", [
		{"text": "Лестница: 5 медяков"},
		{"text": "Шест: 20 медяков, возьмут за 10"},
		{"text": "В лестнице 2 шеста"},
		{"text": "У Боба: %d медяков" % _money}])


func _haggle() -> void:
	if talked.has("priest") or not (talked.has("digger") and talked.has("barber")):
		await talk("shop_haggle")
		if not talked.has("priest"):
			await talk("broth_early")
		return
	talked["priest"] = true
	Story.flags["broth"] = true
	Story.deed("help")
	cast["АЛЬДЕБРАНД"].hold("item_broth")
	Sfx.play("mug", -4.0, 0.8)
	done_without_roll()
	await talk("broth_ready")
	cast["АЛЬДЕБРАНД"].drop()


func _buy() -> void:
	if _trade % 3 != 0:
		await talk("need_saw")
		return
	var lap := int(_trade / 3.0)
	await talk("buy_%d" % (lap + 1))
	ui.pop("-%d медяков" % _money, to_screen(bob.position) - Vector2(0, 84), Color("#ff9a86"))
	_money = 0
	_trade += 1
	bob.hold("ladder_10ft", Vector2(12, -2))
	Sfx.play("knock", -6.0, 1.3)
	_money_board()
	mark(Vector2(6.0, 3.6), 40)


func _saw() -> void:
	if _trade % 3 != 1:
		await talk("no_ladder" if _trade % 3 == 0 else "saw_1")
		return
	var lap := int(_trade / 3.0)
	bob.drop()
	for i in 3 + lap * 2:
		Sfx.play("knock", -6.0, randf_range(1.2, 1.6))
		bob.hop(3.0)
		await wait(0.22 - lap * 0.04)
	bob.hold("pole_10ft", Vector2(12, -2))
	_trade += 1
	Story.deed("craft")
	await talk("saw_%d" % (lap + 1))
	mark(Vector2(3.2, 2.0), 66)


func _sell() -> void:
	if _trade % 3 != 2:
		await talk("look_ladders")
		return
	var lap := int(_trade / 3.0)
	unmark()
	bob.drop()
	_money = [20, 80, 320][lap]
	ui.pop("+%d медяков" % _money, to_screen(bob.position) - Vector2(0, 84), GameUI.GOLD)
	Sfx.play("ok", -4.0, 1.0 + lap * 0.1)
	for i in lap * 3 + 1:
		room.add_prop("", "pole_10ft", Vector2(4.6 + i * 0.09, 1.0 + (i % 3) * 0.12))
	_trade += 1
	_money_board()
	if lap == 2:
		_vesy_down()
		shake(3.0)
		Sfx.play("die_hit", -10.0, 1.6)
	await talk("sell_%d" % (lap + 1))
	if lap < 2:
		mark(Vector2(6.2, 0.2), 76)
		return
	await talk("shop_end")
	done_without_roll()
	_give("item_coins")
	_day_plan()
	await _finish("ladder")


func _vesy_down() -> void:
	for id in ["ladder", "poles", "bench", "counter"]:
		remove_spot(id)
	room.unblock("ВЕСЫ")
	cast["ВЕСЫ"].sit(Vector2(4.5, 2.7), "sw")
	room.block("ВЕСЫ", Vector2(4.5, 2.7), Vector2(0.12, 0.12))
	spot("vesy", "Весы Полцены", Vector2(4.5, 2.7), _look.bind("shop_done"), 48, 1.2)


# --- Сцена 4. Песня под окном ------------------------------------------------------------------------

func _song() -> void:
	if not talked.has("lucien"):
		talked["lucien"] = true
		Sfx.play("quest", -8.0, 1.2)
		await talk("song")
		var frozen := room.add_prop("lucien", "char_lucien_frozen", cast["ЛЮСЬЕН"].cell)
		cast["ЛЮСЬЕН"].visible = false
		Sfx.play("click", 0.0, 0.5)
		focus(frozen)
		await wait(1.8)
		await talk("song_frozen")
		await talk("widow_wants")
	elif not room.props.has("lucien"):
		room.add_prop("lucien", "char_lucien_frozen", cast["ЛЮСЬЕН"].cell)
		cast["ЛЮСЬЕН"].visible = false
	var ways := {"Поговорить с ней честно.": "widow_talk"}
	if "item_watering_can" in bag:
		ways["Обменять на лейку."] = "widow_can"
	if "item_travel_sack" in bag:
		ways["Обменять на чучело."] = "widow_dummy"
	ways["Поискать что-нибудь на обмен."] = "widow_later"
	var way: String = ways[ways.keys()[await ui.choose("Вдова не отдаёт Люсьена.", ways.keys())]]
	await talk(way)
	match way:
		"widow_later":
			return
		"widow_talk":
			Story.flags["widow"] = true
			Story.deed("talk")
		"widow_can":
			_give("item_watering_can")
		"widow_dummy":
			_give("item_travel_sack")
			room.add_prop("widow_dummy", "scarecrow_dummy", Vector2(16.4, 6.7))
	remove_spot("lucien")
	await ui.fade_to(1.0, 0.6)
	room.remove_prop("lucien")
	room.unblock("ЛЮСЬЕН")
	cast.erase("ЛЮСЬЕН")
	bob.cell = AT_TAVERN + Vector2(0.4, 0.3)
	camera.remove_meta("at")
	await wait(0.5)
	await ui.fade_to(0.0, 0.6)
	done_without_roll()
	await talk("lucien_home")
	await _finish("lucien")


func _widow() -> void:
	if done.has("lucien"):
		await talk("widow_after")
	else:
		await _song()


# --- Сцена 5. Белизна --------------------------------------------------------------------------------

func _white() -> void:
	await talk("white_again" if talked.has("white") else "white")
	talked["white"] = true


func _aglaya() -> void:
	if done.has("white"):
		await talk("aglaya_after")
		return
	await talk("aglaya")
	var part := 1
	while part <= 3:
		var pick: int = await ui.choose("Аглая набирает воздух.", ["А если коротко?", "Слушать."])
		if pick == 0:
			part = 1
			await talk("aglaya_short")
		else:
			await talk("aglaya_%d" % part)
			part += 1
	await talk("aglaya_thanks")
	Story.deed("talk")
	await _finish("white")


# --- Сцена 6. Ворота ----------------------------------------------------------------------------------

func _guido() -> void:
	if not talked.has("guido"):
		talked["guido"] = true
		await talk("guido")
		return
	if talked.has("phrase"):
		await talk("phrase_after")
		return
	await talk("phrase_start")
	var pick: int = await ui.choose("Что подсказать Гвидо?", [
		"«Проходите, пожалуйста».", "«Как ваши дела?»", "«Я устал»."])
	await talk("phrase_%d" % (pick + 1))
	talked["try%d" % pick] = true
	if talked.has("try0") and talked.has("try1") and talked.has("try2") or pick == 2:
		talked["phrase"] = true
		Story.flags["phrase"] = true
		Story.deed("talk")


func _gate() -> void:
	if done.has("gate"):
		await talk("gate_again")
		return
	while true:
		var pick: int = await ui.choose("Ворота города. Закрыты.", ["Открыть.", "Осмотреть.", "Отойти."])
		if pick == 2:
			return
		if pick == 1:
			await talk("gate_look")
			continue
		break
	focus(bob)
	bob.look_at_cell(Vector2(11.2, -1.0))
	await wait(1.6)
	Sfx.play("step", -10.0, 0.7)
	await wait(0.8)
	await talk("gate_open")
	await _finish("gate")


# --- Побочные задания -----------------------------------------------------------------------------------

func _rats() -> void:
	if Story.flags.has("rats"):
		await talk("rats_after" if Story.has("rats") else "rats_after_no")
		return
	await talk("rats_again" if talked.has("rats") else "rats")
	talked["rats"] = true
	var pick: int = await ui.choose("Чем закончить забастовку?", [
		"Новички бьют чучело, крысы отдыхают.",
		"Крысы убегают, новички догоняют.",
		"Пусть всё будет как раньше.",
		"Надо подумать."])
	if pick == 3:
		return
	if pick == 0 and talked.has("dummy") and not "item_travel_sack" in bag:
		await talk("rats_no_dummy")
		return
	if pick == 0:
		if "item_travel_sack" in bag:
			_give("item_travel_sack")
		else:
			talked["dummy"] = true
			remove_spot("dummy")
			room.remove_prop("dummy")
		room.add_prop("rat_dummy", "scarecrow_dummy", Vector2(10.6, 6.8))
	Story.flags["rats"] = pick != 2
	await talk(["rats_dummy", "rats_run", "rats_no"][pick])
	if pick == 2:
		Story.deed("brawl")
	else:
		Story.deed("talk")
		done_without_roll()


func _priest(who: String) -> void:
	await talk(who + "_after" if talked.has(who) else who)
	talked[who] = true


func _dog_front() -> void:
	Sfx.play("squeak", -4.0, 0.6)
	await talk("dog_front")
	remove_spot("dog_front")
	add_follower("ПОЛСОБАКИ", "dog_front_half", 0.9)


func _dog_back() -> void:
	if not followers.has("ПОЛСОБАКИ"):
		await talk("dog_back")
		return
	remove_spot("dog_back")
	remove_follower("ПОЛСОБАКИ")
	var front: Actor = cast["ПОЛСОБАКИ"]
	var back: Actor = cast["ПОЛСОБАКИ ЗАДНЯЯ"]
	front.stop_path()
	var t := create_tween()
	t.tween_property(front, "cell", back.cell + Vector2(0.15, 0), 0.7)
	await t.finished
	for key in ["ПОЛСОБАКИ", "ПОЛСОБАКИ ЗАДНЯЯ"]:
		cast[key].queue_free()
		cast.erase(key)
		room.unblock(key)
	add_actor("СОБАКА", "dog", back.cell, "se", false, false)
	Story.flags["dog"] = true
	Story.deed("help")
	Sfx.play("ok")
	cast["СОБАКА"].hop(18.0)
	await talk("dog_whole")
	await talk("dog_after")
	add_follower("СОБАКА", "dog", 1.7)


# --- Сцена 7. Несанкционированный успех -------------------------------------------------------------------

func _night() -> void:
	bag.clear()
	ui.set_bag(bag)
	remove_follower("ПОЛСОБАКИ")
	await enter(TAVERN, Vector2(2.6, 0.9))
	room.set_wall(Vector2i(8, 0), "wall_cellar_door_open_ne")
	room.remove_prop("bill")
	room.modulate = Color(0.86, 0.8, 0.9)
	room.add_prop("mrak", "char_mrak_frozen_sit", Vector2(1.26, 4.01))
	room.add_prop("lucien", "char_lucien_frozen_sit", Vector2(2.01, 3.26))
	add_actor("НЕЗНАКОМЕЦ", "stranger", Vector2(9.41, 5.86), "sw", true, false)
	add_actor("АЛЬДЕБРАНД", "aldebrand", Vector2(7.4, 1.5), "sw")
	add_actor("ЭЛЬМИРА", "elmira", Vector2(6.8, 2.6), "sw")
	add_actor("КУЗНЕЦ", "smith", Vector2(2.16, 7.01), "nw", true, false)
	Sfx.loop("tavern_room", -18.0)
	await _show(1.2)
	await talk("night")
	Sfx.stop_loop("tavern_room", 0.4)
	Sfx.play("creak", -2.0, 0.7)
	add_actor("СНОСКИН", "snoskin", Vector2(0.6, 7.6), "se", false, false)
	focus(cast["СНОСКИН"])
	await cast["СНОСКИН"].walk(room.path(Vector2(0.6, 7.6), Vector2(7.7, 5.0)))
	room.block("СНОСКИН", cast["СНОСКИН"].cell, Vector2(0.12, 0.12))
	cast["СНОСКИН"].look_at_cell(bob.cell)
	await talk("snoskin_in")
	ui.set_journal("Вечерние заказы", [{"text": "Вода новому гостю"}])
	spot("water", "Налить воды", Vector2(0.3, 0.3), _pour, 40, 1.3)
	spot("snoskin", "Новый гость", cast["СНОСКИН"].cell, _serve, 70, 1.4)
	spot("heroes", "Мрак и Люсьен", Vector2(1.7, 3.8), _look.bind("look_heroes_night"), 56, 1.1)
	spot("stranger", "Незнакомец", Vector2(9.41, 6.0), _look.bind("stranger_night"), 50, 1.1)
	mark(Vector2(0.3, 0.3), 50)
	await _until_left()


func _pour() -> void:
	remove_spot("water")
	unmark()
	Sfx.play("pour", -4.0, 1.2)
	await wait(0.8)
	bob.set_skin("bob_mug")
	_take("item_water")
	await talk("take_water")
	mark(cast["СНОСКИН"].cell, 76)


func _serve() -> void:
	if not "item_water" in bag:
		await talk("snoskin_wait")
		await talk("snoskin_nowater")
		return
	_leaving = true
	unmark()
	ui.hide_journal()
	_give("item_water")
	bob.set_skin("bob")
	Sfx.play("mug")
	done_without_roll()
	await wait(1.2)
	await talk("walk_1")
	await talk("walk_2")
	await talk("snoskin")
	Sfx.play("paper", 0.0, 1.2)
	add_actor("ЛИСТ", "character_sheet", Vector2(0.4, 5.2), "se", false, false)
	focus(cast["ЛИСТ"])
	await cast["ЛИСТ"].hop(26.0)
	await cast["ЛИСТ"].walk(room.path(cast["ЛИСТ"].cell, bob.cell + Vector2(-0.8, 0.6)))
	await talk("sheet_in")
	await talk("snoskin_end")
	room.unblock("СНОСКИН")
	cast["СНОСКИН"].walk(room.path(cast["СНОСКИН"].cell, Vector2(0.3, 7.2)))
	await wait(2.6)
	Sfx.play("creak", -4.0, 0.7)
	cast["СНОСКИН"].visible = false
	focus(null)
	await talk("night_end")
	await ui.fade_to(1.0, 1.4)
	Sfx.stop_all()
	_leave()
