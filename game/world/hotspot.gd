class_name Hotspot
extends RefCounted
## Точка, с которой Боб может что-то сделать.

var id := ""
var label := ""
var cell := Vector2.ZERO
var reach := 1.25
var height := 48.0 # где над полом показывать подсказку
var action: Callable # вызывается с await
var active := true


func _init(hid: String, text: String, at: Vector2, on_use: Callable, h := 48.0, r := 1.25) -> void:
	id = hid
	label = text
	cell = at
	action = on_use
	height = h
	reach = r
