class_name Fighter
extends RefCounted
## Участник боя: персонаж, хиты и полоска здоровья над головой.

var key := ""
var name := ""
var actor: Actor
var hp := 10
var max_hp := 10
var hostile := false
var gone := false # вышел из боя
var bar := Node2D.new()
var _fill := ColorRect.new()


func _init(who: String, title: String, body: Actor, hits: int, enemy := false) -> void:
	key = who
	name = title
	actor = body
	hp = hits
	max_hp = hits
	hostile = enemy
	var back := ColorRect.new()
	back.color = Color("#2a1a22")
	back.size = Vector2(26, 5)
	back.position = Vector2(-13, -68)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fill.position = Vector2(-12, -67)
	_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.z_index = 15
	bar.add_child(back)
	bar.add_child(_fill)
	actor.add_child(bar)
	_draw_bar()


func up() -> bool:
	return hp > 0 and not gone


func change(amount: int) -> void:
	var was_down := hp <= 0
	hp = clampi(hp + amount, 0, max_hp)
	_draw_bar()
	if hp == 0 and not was_down:
		actor.lie(true)
	elif hp > 0 and was_down:
		actor.lie(false)


func leave() -> void:
	gone = true
	bar.visible = false


func _draw_bar() -> void:
	_fill.size = Vector2(roundf(24.0 * hp / max_hp), 3)
	_fill.color = Color("#cf4f42") if hostile else Color("#7aa35f")
