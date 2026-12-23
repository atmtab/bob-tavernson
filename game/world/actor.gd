class_name Actor
extends Node2D
## Персонаж на клетках: стоит, сидит, ходит по пути, держит предмет над головой.

signal arrived

const SPEED := Tuning.WALK_SPEED

var id := ""
var facing := "se"
var sitting := false
var cell := Vector2.ZERO:
	set(value):
		cell = value
		position = Iso.to_px(value).round()

var _sprite: AnimatedSprite2D
var _held: Sprite2D
var _path: Array[Vector2] = []
var _step_time := 0.0


static func create(who: String, at: Vector2, look := "se", seated := false) -> Actor:
	var actor := Actor.new()
	actor.id = who
	actor.facing = look
	actor.sitting = seated
	actor.cell = at
	actor.set_skin(who)
	return actor


func set_skin(skin: String) -> void:
	if _sprite:
		_sprite.queue_free()
	_sprite = load("res://assets/characters/%s/%s.tscn" % [skin, skin]).instantiate()
	_sprite.autoplay = ""
	add_child(_sprite)
	move_child(_sprite, 0)
	_play("sit" if sitting else "idle")


func look_at_cell(target: Vector2) -> void:
	facing = Iso.facing(Iso.to_px(target) - Iso.to_px(cell), facing)
	_play("sit" if sitting else "idle")


func sit(at: Vector2, look: String) -> void:
	sitting = true
	facing = look
	cell = at
	_play("sit")


func stand_up() -> void:
	sitting = false
	_play("idle")


func hold(item: String, at := Vector2(0, -44)) -> void:
	drop()
	_held = Art.sprite(item)
	_held.position = at
	add_child(_held)


func drop() -> void:
	if _held:
		_held.queue_free()
		_held = null


## Нести на себе ещё один спрайт, кроме предмета в руках.
func carry(item: String, at: Vector2) -> void:
	if has_node(item):
		return
	var node := Art.sprite(item)
	node.name = item
	node.position = at
	add_child(node)


## Застыть, пока не подошла очередь.
func freeze(on: bool) -> void:
	_sprite.modulate = Color(0.72, 0.76, 0.95) if on else Color.WHITE
	if on:
		_sprite.pause()
	else:
		_sprite.play()


## Лечь или встать. Поворот ровно на четверть, чтобы пиксели не поплыли.
func lie(on: bool) -> void:
	_sprite.rotation = -PI / 2.0 if on else 0.0
	_sprite.position = Vector2(20, -4) if on else Vector2.ZERO


## Прыжок на месте или короткий выпад в сторону цели.
func hop(height := 14.0, side := Vector2.ZERO) -> void:
	var t := create_tween()
	t.tween_property(_sprite, "position", side / 2.0 + Vector2(0, -height), 0.12)
	t.tween_property(_sprite, "position", side, 0.1)
	t.tween_property(_sprite, "position", Vector2.ZERO, 0.12)
	await t.finished


func tint(color: Color) -> void:
	_sprite.modulate = color


func is_walking() -> bool:
	return not _path.is_empty()


func follow(points: Array[Vector2]) -> void:
	sitting = false
	_path = points
	if _path.is_empty():
		stop()
		arrived.emit()


func stop() -> void:
	_path.clear()
	_play("sit" if sitting else "idle")


## Забыть путь, не меняя позу: дальше Бобом управляют клавиши.
func stop_path() -> void:
	_path.clear()


## Идти по пути и дождаться конца.
func walk(points: Array[Vector2]) -> void:
	follow(points)
	if is_walking():
		await arrived


## Один кадр движения в экранном направлении.
func stride(px_dir: Vector2, delta: float) -> void:
	facing = Iso.facing(px_dir, facing)
	_play("walk")
	_step_time += delta
	if _step_time > 0.3:
		_step_time = 0.0
		if id.begins_with("bob"):
			Sfx.play("step", -14.0, randf_range(0.9, 1.1))


func _process(delta: float) -> void:
	if _path.is_empty():
		return
	var here := Iso.to_px(cell)
	var target := Iso.to_px(_path[0])
	var budget := SPEED * delta
	var gap := target - here
	if gap.length() > 0.5:
		stride(gap, delta)
	if gap.length() <= budget:
		cell = _path.pop_front()
		if _path.is_empty():
			_play("idle")
			arrived.emit()
	else:
		cell = Iso.to_cell(here + gap.normalized() * budget)


func _play(kind: String) -> void:
	var anim := "%s_%s" % [kind, facing]
	if _sprite.animation != StringName(anim) or not _sprite.is_playing():
		_sprite.play(anim)
