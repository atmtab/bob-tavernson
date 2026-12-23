class_name Chapter
extends Node
## Общее для всех глав: управление Бобом, камера, точки взаимодействия, реплики.

signal finished
signal _go_on

var ui: GameUI
var room := Room.new()
var camera := Camera2D.new()
var bob: Actor
var cast := {} # имя -> Actor
var spots: Array[Hotspot] = []
var book: ScriptBook
var voice_dir := "" # папка с записями: сцена_номер.ogg
var control := false # игрок управляет Бобом
var no_roll := 0 # сколько дел удалось без броска

var voices := {} # кто говорит, но не ходит: имя -> узел, на который смотрит камера
var followers := {} # имя -> [облик, отставание]: идут следом за Бобом

var safe_spots: Array[Vector2] = [] # где сейчас не достанет огонь
var _leaving := false # из комнаты уже уходят, управление не возвращать

var _focus: Node2D
var _follow_wait := 0.0
var _target: Hotspot # куда Боб идёт по клику
var _near: Hotspot
var _shake := 0.0
var _rest := 0.0 # пауза после реплики, чтобы лишнее нажатие не начало её заново
var _mark: Sprite2D
var _mark_time := 0.0


func _ready() -> void:
	add_child(room)
	add_child(camera)
	ui.prompt_pressed.connect(func(): if control and _near: _use(_near))


func add_actor(key: String, skin: String, at: Vector2, look := "se", seated := false, solid := true) -> Actor:
	var actor := Actor.create(skin, at, look, seated)
	room.things.add_child(actor)
	cast[key] = actor
	if solid:
		room.block(key, at, Vector2(0.12, 0.12))
	return actor


func move_actor(key: String, points: Array[Vector2], look := "") -> void:
	room.unblock(key)
	var actor: Actor = cast[key]
	await actor.walk(points)
	if look != "":
		actor.facing = look
		actor.stop()
	room.block(key, actor.cell, Vector2(0.12, 0.12))


func spot(id: String, label: String, at: Vector2, action: Callable, height := 48.0, reach := 1.25) -> Hotspot:
	var s := Hotspot.new(id, label, at, action, height, reach)
	spots.append(s)
	return s


func get_spot(id: String) -> Hotspot:
	for s in spots:
		if s.id == id:
			return s
	return null


func remove_spot(id: String) -> void:
	spots.erase(get_spot(id))


## Проиграть сцену из файла реплик. Камера смотрит на говорящего.
func talk(scene: String) -> void:
	var lines := book.lines(scene)
	if not lines.is_empty():
		Beta.scene(scene, "%s: %s" % [lines[0][0], lines[0][2]])
	for i in lines.size():
		var line: Array = lines[i]
		var actor: Actor = cast.get(line[0])
		if actor:
			_focus = actor
			if actor != bob and bob:
				bob.look_at_cell(actor.cell)
		elif voices.has(line[0]):
			_focus = voices[line[0]]
		var voice := "%s%s_%02d.ogg" % [voice_dir, scene, i + 1] if voice_dir != "" else ""
		await ui.say(line[0], line[1], line[2], voice)
	_focus = null


## Описание Мастера. Кто дослушал, не торопя, получает свечу обратно.
func describe(scene: String) -> void:
	ui.hurried = false
	await talk(scene)
	if ui.hurried:
		if not Story.flags.get("hurried", false):
			Story.flags["hurried"] = true
			await talk("candle_same")
	elif Story.candles < Tuning.CANDLES:
		Story.candles += 1
		ui.set_candles(Story.candles)
		Sfx.play("ok", -4.0)
		if not Story.flags.get("listened", false):
			Story.flags["listened"] = true
			await talk("candle_back")


## Сменить комнату. Боб появляется первым, остальных расставляет глава.
func enter(file: String, at: Vector2, look := "se", skin := "bob") -> void:
	control = false
	await ui.fade_to(1.0, 0.4)
	ui.hide_prompt()
	unmark()
	spots.clear()
	cast.clear()
	_focus = null
	_near = null
	_target = null
	room.queue_free()
	room = Room.new()
	add_child(room)
	move_child(room, 0)
	room.build(file)
	RenderingServer.set_default_clear_color(room.background)
	bob = add_actor("БОБ", skin, at, look, false, false)
	for key in followers:
		_spawn_follower(key)
	camera.remove_meta("at")


## Взять в спутники. Если персонаж уже в комнате, он пойдёт с того места, где стоит.
func add_follower(key: String, skin: String, gap := 1.3) -> void:
	followers[key] = [skin, gap]
	if cast.has(key):
		room.unblock(key)
	else:
		_spawn_follower(key)


func remove_follower(key: String) -> void:
	followers.erase(key)


func _spawn_follower(key: String) -> void:
	var at := room.stand_near(bob.cell, bob.cell, 0.5 + followers[key][1] * 0.5)
	for other in [Vector2(-0.6, 0.5), Vector2(0.6, 0.6), Vector2(-0.9, -0.4), Vector2(0.2, 1.1), Vector2(-1.2, 0.6)]:
		var c: Vector2 = bob.cell + other
		if room.free_at(c) and not cast.values().any(func(a: Actor): return a.cell.distance_to(c) < 0.45):
			at = c
			break
	add_actor(key, followers[key][0], at, bob.facing, false, false)


# --- Комнаты по очереди ------------------------------------------------------

## Ждать, пока игрок не уйдёт из комнаты.
func _until_left() -> void:
	_leaving = false
	control = true
	await _go_on


func _leave() -> void:
	_leaving = true
	Sfx.play("step", -6.0, 0.8)
	_go_on.emit()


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


## Название главы на тёмном экране.
func title_card(number: String, title: String) -> void:
	ui.set_dark(true)
	await ui.card([[number, 12, GameUI.PAPER], [title, 24, GameUI.GOLD]], 0.7)
	await wait(1.4)
	ui.clear_card()


func clear_safe() -> void:
	safe_spots.clear()
	room.clear_marks()


func focus(node: Node2D) -> void:
	_focus = node


func shake(power: float) -> void:
	_shake = power


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func done_without_roll() -> void:
	no_roll += 1
	ui.success(to_screen(bob.position) - Vector2(0, 74))


## Маркер задания над точкой.
func mark(at: Vector2, height: float) -> void:
	unmark()
	_mark = Art.sprite("ui_marker_quest")
	_mark.position = Iso.to_px(at).round()
	_mark.set_meta("h", height)
	_mark.z_index = 20
	room.things.add_child(_mark)


func unmark() -> void:
	if _mark:
		_mark.queue_free()
		_mark = null


func to_screen(world: Vector2) -> Vector2:
	return room.get_global_transform_with_canvas() * world


func _process(delta: float) -> void:
	_move_camera(delta)
	if _mark:
		_mark_time += delta
		_mark.offset.y = -24.0 - _mark.get_meta("h") - roundf(absf(sin(_mark_time * 3.0)) * 5.0)
	_move_followers(delta)
	_see_through()
	if not control or ui.busy or bob == null:
		return
	_rest -= delta
	_walk_by_keys(delta)
	_near = _nearest()
	if _near:
		ui.show_prompt(_near.label, to_screen(Iso.to_px(_near.cell)) - Vector2(0, _near.height))
	else:
		ui.hide_prompt()


func _move_followers(delta: float) -> void:
	_follow_wait -= delta
	if bob == null or _follow_wait > 0.0:
		return
	_follow_wait = 0.35
	for key in followers:
		var actor: Actor = cast.get(key)
		var gap: float = followers[key][1]
		if actor == null or not actor.visible or actor.cell.distance_to(bob.cell) <= gap:
			continue
		var points := room.path(actor.cell, bob.cell)
		points.resize(maxi(0, points.size() - int(gap * 2.5)))
		if not points.is_empty():
			actor.follow(points)


## Дом, за которым стоит Боб, становится полупрозрачным.
func _see_through() -> void:
	if bob == null:
		return
	for node: Sprite2D in room.houses:
		var area := Rect2(node.position + node.offset, node.region_rect.size)
		var behind := bob.position.y < node.position.y and area.has_point(bob.position - Vector2(0, 14))
		node.modulate.a = move_toward(node.modulate.a, 0.35 if behind else 1.0, 0.08)
	# Огр крупный и часто заслоняет Боба.
	if cast.has("ГУСТАВ"):
		var ogre: Actor = cast["ГУСТАВ"]
		var gap := ogre.position - bob.position
		var hides := gap.y > 0.0 and gap.y < 62.0 and absf(gap.x) < 40.0 and control
		ogre.modulate.a = move_toward(ogre.modulate.a, 0.55 if hides else 1.0, 0.08)


func _walk_by_keys(delta: float) -> void:
	var dir := Vector2(
		_key(KEY_D, KEY_RIGHT) - _key(KEY_A, KEY_LEFT),
		_key(KEY_S, KEY_DOWN) - _key(KEY_W, KEY_UP))
	if dir == Vector2.ZERO:
		if not bob.is_walking():
			bob.stop()
		return
	_target = null
	bob.stop_path()
	# По диагонали Боб идёт вдоль линий пола.
	var step := Vector2(dir.x, dir.y * 0.5).normalized() * Actor.SPEED * delta
	var d := Iso.to_cell(step)
	var next := bob.cell + d
	if not room.free_at(next):
		if room.free_at(bob.cell + Vector2(d.x, 0)):
			next = bob.cell + Vector2(d.x, 0)
		elif room.free_at(bob.cell + Vector2(0, d.y)):
			next = bob.cell + Vector2(0, d.y)
		else:
			next = bob.cell
	bob.stride(step, delta)
	bob.cell = next


func _key(a: Key, b: Key) -> float:
	return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0


func _nearest() -> Hotspot:
	var best: Hotspot = null
	var best_d := INF
	for s in spots:
		var d := s.cell.distance_to(bob.cell)
		if s.active and d <= s.reach and d < best_d:
			best = s
			best_d = d
	return best


func _unhandled_input(event: InputEvent) -> void:
	if not control or ui.busy:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] and _near and _rest <= 0.0:
			get_viewport().set_input_as_handled()
			_use(_near)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		get_viewport().set_input_as_handled()
		_click(room.get_global_transform_with_canvas().affine_inverse() * event.position)


func _click(px: Vector2) -> void:
	var hit: Hotspot = null
	var best := Tuning.CLICK_RADIUS
	for s in spots:
		if not s.active:
			continue
		var base := Iso.to_px(s.cell)
		var y := clampf(px.y, base.y - s.height, base.y + 6.0)
		var d := px.distance_to(Vector2(base.x, y))
		if d < best:
			best = d
			hit = s
	_target = hit
	var goal := Iso.to_cell(px)
	if hit:
		if hit.cell.distance_to(bob.cell) <= hit.reach:
			_use(hit)
			return
		goal = room.stand_near(hit.cell, bob.cell, hit.reach - 0.1)
		if goal == Vector2.INF:
			return
	bob.follow(room.path(bob.cell, goal))
	if hit:
		if bob.is_walking():
			await bob.arrived
		if _target == hit and control and not ui.busy and hit.active and hit.cell.distance_to(bob.cell) <= hit.reach:
			_use(hit)


func _use(s: Hotspot) -> void:
	_target = null
	control = false
	bob.stop()
	bob.look_at_cell(s.cell)
	ui.hide_prompt()
	Sfx.play("click", -6.0)
	await s.action.call()
	_near = null
	_rest = Tuning.REPEAT_GUARD
	if not is_queued_for_deletion():
		control = _give_control()


## Главы могут не вернуть управление, если сюжет пошёл дальше.
func _give_control() -> bool:
	return not _leaving


func _move_camera(delta: float) -> void:
	var target := _focus if _focus else bob
	if target == null:
		return
	var goal := target.position - Vector2(0, 24)
	camera.set_meta("at", (camera.get_meta("at", goal) as Vector2).lerp(goal, 1.0 - exp(-Tuning.CAMERA_SPEED * delta)))
	_shake = maxf(0.0, _shake - delta * 14.0)
	var jolt := Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake
	camera.position = (camera.get_meta("at") + jolt).round()
