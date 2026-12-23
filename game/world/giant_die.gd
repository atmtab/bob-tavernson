class_name GiantDie
extends Node2D
## Двадцатигранник размером с телёнка. Падает с неба, когда кто-то рискует.

const TUMBLE := preload("res://assets/dice/d20_tumble_frames.tres")

var _shadow: Sprite2D
var _tumble := AnimatedSprite2D.new()
var _face: Sprite2D
var _height := 0.0:
	set(value):
		_height = value
		_tumble.position.y = -46.0 - roundf(value)


static func create(at: Vector2) -> GiantDie:
	var die := GiantDie.new()
	die.position = Iso.to_px(at).round()
	return die


func _ready() -> void:
	_shadow = Art.sprite("mark_die_shadow_2x2")
	_shadow.z_index = -1
	_shadow.modulate.a = 0.0
	add_child(_shadow)
	_tumble.sprite_frames = TUMBLE
	_tumble.z_index = 5
	_tumble.play(TUMBLE.get_animation_names()[0])
	add_child(_tumble)
	_height = 420.0


## Полное падение с отскоком. Кость остаётся лежать выпавшей гранью вверх.
func fall(result: int, on_hit: Callable) -> void:
	var t := create_tween()
	t.tween_property(_shadow, "modulate:a", 1.0, 0.7)
	t.tween_property(self, "_height", 0.0, 0.45).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(on_hit)
	t.tween_property(self, "_height", 34.0, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "_height", 0.0, 0.18).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_callback(Sfx.play.bind("die_small"))
	await t.finished
	_tumble.visible = false
	_shadow.visible = false
	_face = Art.sprite("d20_%02d" % result)
	add_child(_face)


## Упасть, заметить, что никто не бросал, и зависнуть.
func fall_and_hesitate(stop_at: float) -> void:
	var t := create_tween()
	t.tween_property(_shadow, "modulate:a", 0.6, 0.4)
	t.tween_property(self, "_height", stop_at, 0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	await t.finished
	_tumble.pause()
	Sfx.play("squeak")
	var wobble := create_tween().set_loops()
	wobble.tween_property(self, "_height", stop_at + 5.0, 0.9).set_trans(Tween.TRANS_SINE)
	wobble.tween_property(self, "_height", stop_at, 0.9).set_trans(Tween.TRANS_SINE)
