extends Node
## Проходит игру сам: ходит по клеткам кликами и нажимает на реплики.
## Запуск: godot --path . res://tests/playthrough.tscn -- [from=0..2] [to=0..2] [stool=0|1|2] [shots=папка]
## from: с пролога или сразу с главы 1. stool: сесть, показать отряду, пройти мимо.

const PROLOGUE := ["camp", "stranger", "window", "smith", "tap", "smith", "soup", "widow", "bill", "dwarves",
	"dwarves", "hero", "bottle", "chair", "basin", "chair", "die", "stranger", "ram", "camp", "door"]
const CHAPTER1 := ["order", "shelf", "rack", "exit", "heroes", "early", "sign", "exit", "stool", "wreck", "exit",
	"racks", "exit", "left", "right", "white", "mrak", "cart"]
const CHAPTER2 := ["page10", "stranger", "plan", "elmira", "exit", "cart", "bakery", "bakery", "guido", "guido", "sign", "gate",
	"dog_front", "page1", "rats", "digger", "barber", "white", "dog_back", "aglaya", "shop", "haggle", "poles", "ladder", "bench",
	"counter", "ladder", "bench", "counter", "ladder", "bench", "counter", "page5", "exit", "page2", "page3", "page4", "page6",
	"page7", "page8", "page9", "page11", "page12", "can", "lucien", "tavern", "heroes", "snoskin", "water", "snoskin"]

## Что выбирать, если ответ отличается от второго.
const ANSWERS := {"Чем заменить огурцы?": 3, "Ворота города. Закрыты.": 0, "Чем закончить забастовку?": 0,
	"Вдова не отдаёт Люсьена.": 0, "Что подсказать Гвидо?": 2}


const CHAPTER3 := ["left", "left", "right", "white", "trick", "ask", "exit", "door", "door", "elmira", "elmira", "door", "exit",
	"mirror", "exit", "bottle", "cork", "sack", "exit", "jar", "exit"]

const CHAPTER4 := ["guido", "window", "stranger", "fix_mrak", "fix_lucien", "fix_elmira", "fix_aldebrand", "stranger",
	"stamp", "chair", "ink"]
const EPILOGUE := ["marta", "white", "snoskin", "gate", "guido", "gate", "screen"]

var order: Array = []
var from := 0
var upto := 9
var stool := 0
var asked := 0
var fight_steps := 0
var main: Node
var shots := ""
var step := 0
var seen := {}
var idle := 0.0
var shot_id := 0
var shot_timer := 0.0
var cooldown := 0
var pending := false
var voiced := 0
var lonely := false # никого не просить о помощи в главе 4
var sign_sheet := true
var patient := true # не торопить злодея


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"from": from = int(value)
			"to": upto = int(value)
			"stool": stool = int(value)
			"lonely": lonely = value == "1"
			"sign": sign_sheet = value == "1"
			"patient": patient = value == "1"
			"shots": shots = value
	var chapters := [PROLOGUE, CHAPTER1, CHAPTER2, CHAPTER3, CHAPTER4, EPILOGUE]
	for i in range(from, mini(upto + 1, chapters.size())):
		order += chapters[i]
	Engine.time_scale = 6.0
	Beta.enabled = false
	main = load("res://game/main.tscn").instantiate()
	add_child(main)


func _process(delta: float) -> void:
	idle += delta
	cooldown -= 1
	if cooldown > 0:
		return
	shot_timer += delta
	if idle > 40.0:
		push_error("Застряли на шаге %d" % step)
		get_tree().quit(1)
		return
	if main._waiting:
		if step >= order.size():
			set_process(false)
			print("ПРОЙДЕНО, шагов: ", step, ", реплик: ", seen.size(), ", с голосом: ", voiced)
			_shot("end")
			await get_tree().create_timer(0.5).timeout
			get_tree().quit(0)
			return
		_key(KEY_SPACE)
		return
	if pending and main.chapter and not main.chapter.control:
		pending = false
		step += 1
		idle = 0.0
	var ui: GameUI = main.ui
	if ui.busy:
		if ui._choices_panel.visible:
			_shot("choice")
			_choose(ui._choices.get_child(0).text)
			idle = 0.0
		elif ui._typing == null:
			var text: String = ui._master_text.text if ui._master.visible else ui._box_text.text
			if not seen.has(text):
				seen[text] = true
				voiced += int(Sfx._voice.playing)
				_shot("say")
				idle = 0.0
			_key(KEY_E)
		elif not (patient and ui._box_name.text.begins_with("МОР’ГХА")):
			_key(KEY_E)
		return
	var ch: Chapter = main.chapter
	if ch == null or not ch.control:
		if shot_timer > 1.6:
			_shot("cut")
		return
	if ch.bob.is_walking():
		return
	if ch._rest > 0.0 or ui._fade.modulate.a > 0.1 and ch is Prologue:
		return
	if ui._buttons.visible:
		if ch is Chapter4:
			_closing(ch)
		else:
			_fight(ch)
		return
	if not ch.safe_spots.is_empty() and ch.get_spot("bottle") == null:
		if ch.safe_spots.all(func(at: Vector2): return at.distance_to(ch.bob.cell) > 0.6):
			ch._click(Iso.to_px(ch.safe_spots[0]))
			cooldown = 6
		_shot("safe")
		idle = 0.0
		return
	if step >= order.size():
		return
	var s := ch.get_spot(order[step])
	if s == null:
		push_error("Нет точки %s, шаг %d" % [order[step], step])
		get_tree().quit(1)
		return
	var px := Iso.to_px(s.cell) - Vector2(0, s.height * 0.4)
	_shot("go_" + s.id)
	print(step, " ", s.id)
	pending = true
	if order[step] == "stool" and stool == 2:
		step += 1
		pending = false
		return
	ch._click(px)
	if ch.control and ch._target != s:
		push_error("Клик по «%s» попал в «%s»" % [s.id, ch._target.id if ch._target else "пол"])
		get_tree().quit(1)
	cooldown = 3


func _choose(title: String) -> void:
	if title.begins_with("Откуда"):
		_key(KEY_1 + from)
	elif title.begins_with("Табурет"):
		_key(KEY_1 + stool)
	elif title.begins_with("Что ты делаешь"):
		_key(KEY_1 if sign_sheet else KEY_2)
	elif ANSWERS.has(title):
		_key(KEY_1 + ANSWERS[title])
	elif title.begins_with("«Зимой и летом"):
		var ui: GameUI = main.ui
		var last := ui._choices.get_child_count() - 2
		_key(KEY_1 + (last - 1 if main.chapter._heard else asked % 3))
	elif title.begins_with("А можно"):
		_key(KEY_1 + asked % 3)
		asked += 1
	else:
		_key(KEY_2)


## В бою Боб берёт первое полезное дело, раз в три хода просит Мастера, иначе пропускает.
func _fight(ch: Chapter) -> void:
	fight_steps += 1
	idle = 0.0
	_shot("fight")
	if fight_steps > 120:
		push_error("Бой не кончается")
		get_tree().quit(1)
		return
	if fight_steps % 5 == 2 and asked < 4:
		_key(KEY_Q)
		return
	for prefix in ["give_", "ask_", "drag_", "brazier", "rack", "bones", "potions"]:
		for s in ch.spots:
			if s.id.begins_with(prefix) and ch.room.stand_near(s.cell, ch.bob.cell, s.reach - 0.1) != Vector2.INF:
				ch._click(Iso.to_px(s.cell) - Vector2(0, s.height * 0.4))
				cooldown = 6
				return
	_key(KEY_F)


## Во второй фазе закрытия Боб просит всех по очереди, в четвёртый ход тратит свечу.
func _closing(ch: Chapter) -> void:
	idle = 0.0
	fight_steps += 1
	_shot("closing")
	if fight_steps % 5 == 4 and Story.candles > 0:
		_key(KEY_Q)
	elif lonely or ch.spots.is_empty():
		_key(KEY_F)
	else:
		var s: Hotspot = ch.spots[fight_steps % ch.spots.size()]
		ch._click(Iso.to_px(s.cell) - Vector2(0, s.height * 0.4))
		cooldown = 6


func _key(code: Key) -> void:
	cooldown = 4
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = true
	Input.parse_input_event(e)
	var up: InputEventKey = e.duplicate()
	up.pressed = false
	Input.parse_input_event(up)


func _shot(tag: String) -> void:
	shot_timer = 0.0
	if shots == "":
		return
	shot_id += 1
	get_viewport().get_texture().get_image().save_jpg("%s/%03d_%s.jpg" % [shots, shot_id, tag], 0.9)
