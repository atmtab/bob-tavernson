extends Node
## Проходит пролог сам: ходит по клеткам кликами и нажимает на реплики.
## Запуск: godot --path . res://tests/playthrough.tscn -- [папка для снимков]

const ORDER := ["camp", "stranger", "window", "smith", "tap", "smith", "soup", "widow", "bill", "dwarves",
	"dwarves", "hero", "bottle", "chair", "basin", "chair", "die", "stranger", "ram", "camp", "door"]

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


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		shots = args[0]
	Engine.time_scale = 4.0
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
		if step >= ORDER.size():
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
			_key(KEY_2)
			idle = 0.0
		elif ui._typing == null:
			var text: String = ui._master_text.text if ui._master.visible else ui._box_text.text
			if not seen.has(text):
				seen[text] = true
				voiced += int(Sfx._voice.playing)
				_shot("say")
				idle = 0.0
			_key(KEY_E)
		else:
			_key(KEY_E)
		return
	var ch: Chapter = main.chapter
	if ch == null or not ch.control:
		if shot_timer > 1.6:
			_shot("cut")
		return
	if step >= ORDER.size():
		return
	if ch.bob.is_walking():
		return
	if ch._rest > 0.0:
		return
	var s := ch.get_spot(ORDER[step])
	if s == null:
		push_error("Нет точки %s, шаг %d" % [ORDER[step], step])
		get_tree().quit(1)
		return
	var px := Iso.to_px(s.cell) - Vector2(0, s.height * 0.4)
	_shot("go_" + s.id)
	print(step, " ", s.id)
	pending = true
	ch._click(px)
	if ch.control and ch._target != s:
		push_error("Клик по «%s» попал в «%s»" % [s.id, ch._target.id if ch._target else "пол"])
		get_tree().quit(1)
	cooldown = 3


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
