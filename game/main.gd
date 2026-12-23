extends Node
## Точка входа: масштаб окна, стартовый экран, запуск главы, экран конца.

signal _go

var ui: GameUI
var chapter: Chapter
var _waiting := false


func _ready() -> void:
	RenderingServer.set_default_clear_color(GameUI.NIGHT)
	get_window().size_changed.connect(_fit)
	_fit()
	while true:
		await _play_once()


## Пиксели остаются квадратными при любом размере окна: масштаб всегда целый.
func _fit() -> void:
	var window := get_window()
	var s := Vector2(window.size)
	window.content_scale_factor = maxf(1.0, minf(floorf(s.y / 300.0), floorf(s.x / 440.0)))


func _play_once() -> void:
	ui = GameUI.new()
	add_child(ui)
	ui.set_dark(true)
	ui.card([
		["Стул свободен", 24, GameUI.GOLD],
		["Нажмите любую клавишу, чтобы сесть", 12, GameUI.PAPER]], 0.4)
	await _any_key()
	Sfx.play("knock", -6.0, 0.8)
	ui.clear_card()
	var from: int = await ui.choose("Откуда начнём?", [
		"Пролог. Вы сидите в таверне",
		"Глава 1. Там были огурцы"])
	if from == 0:
		var deeds := await _play(Prologue.new())
		await ui.card([
			["Конец пролога", 24, GameUI.GOLD],
			["Сделано без броска: %d" % deeds, 12, GameUI.PAPER],
			["Дверей взломано: 0. Открыто: 1", 12, GameUI.PAPER],
			["Любая клавиша: спуститься в погреб", 12, GameUI.GOLD]], 0.6)
		await _any_key()
		ui.clear_card()
	Story.start_over()
	await _play(Chapter1.new())
	var stool: String = {"friend": "идёт с вами", "dead": "теперь полезная древесина",
		"left": "остался в темноте"}.get(Story.flags.get("stool", "left"))
	ui.hide_candles()
	await ui.card([
		["Конец главы 1", 24, GameUI.GOLD],
		["Огурцы: не найдены", 12, GameUI.PAPER],
		["Скелетов выслушано: %d" % Story.flags.get("calmed", 0), 12, GameUI.PAPER],
		["Табурет: " + stool, 12, GameUI.PAPER],
		["Героев на ногах: 3 из 4", 12, GameUI.PAPER],
		["Звуки и голоса созданы в ElevenLabs, elevenlabs.io", 12, GameUI.PAPER],
		["Любая клавиша: вернуться к началу", 12, GameUI.GOLD]], 0.5)
	await _any_key()
	Sfx.stop_all()
	ui.queue_free()


## Проиграть главу и вернуть, сколько дел сделано без броска.
func _play(next: Chapter) -> int:
	chapter = next
	chapter.ui = ui
	add_child(chapter)
	move_child(chapter, 0)
	await chapter.finished
	var deeds: int = chapter.no_roll
	chapter.queue_free()
	chapter = null
	return deeds


func _any_key() -> void:
	_waiting = true
	await _go
	_waiting = false


func _input(event: InputEvent) -> void:
	if not _waiting:
		return
	var key: bool = event is InputEventKey and event.pressed and not event.echo
	var click: bool = event is InputEventMouseButton and event.pressed
	if key or click:
		get_viewport().set_input_as_handled()
		_go.emit()
