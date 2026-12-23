extends Node
## Точка входа: масштаб окна, стартовый экран, запуск главы, экран конца.

signal _go

var chapters := [
	["Пролог. Вы сидите в таверне", Prologue],
	["Глава 1. Там были огурцы", Chapter1],
	["Глава 2. Нижние Завязки", Chapter2],
]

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
	var titles := chapters.map(func(c: Array): return c[0])
	var from: int = await ui.choose("Откуда начнём?", titles)
	Story.open_bookmark(from)
	for i in range(from, chapters.size()):
		Story.bookmark(i)
		var deeds := await _play(chapters[i][1].new())
		ui.reset()
		await ui.card(_end_card(i, deeds), 0.5)
		await _any_key()
		ui.clear_card()
	Sfx.stop_all()
	ui.queue_free()


func _end_card(index: int, deeds: int) -> Array:
	var rows := []
	var next := "Любая клавиша: дальше"
	match index:
		0:
			rows = ["Сделано без броска: %d" % deeds, "Дверей взломано: 0. Открыто: 1"]
			next = "Любая клавиша: спуститься в погреб"
		1:
			var stool: String = {"friend": "идёт с вами", "dead": "теперь полезная древесина",
				"left": "остался в темноте"}.get(Story.flags.get("stool", "left"))
			rows = ["Огурцы: не найдены", "Скелетов выслушано: %d" % Story.flags.get("calmed", 0),
				"Табурет: " + stool, "Героев на ногах: 3 из 4"]
			next = "Любая клавиша: проснуться"
		2:
			rows = ["Огурцы: не найдены", "Страниц летописи прочитано: %d из 12" % Story.flags.get("pages", 0),
				"Собака: " + ("целая" if Story.has("dog") else "половина"),
				"Крысы: " + ("с договором" if Story.has("rats") else "бастуют"), "Героев на ногах: 2 из 4"]
			next = "Любая клавиша: спуститься ещё раз"
	var out := [["Конец пролога" if index == 0 else "Конец главы %d" % index, 24, GameUI.GOLD]]
	for text in rows:
		out.append([text, 12, GameUI.PAPER])
	if index == chapters.size() - 1:
		out.append(["Звуки и голоса созданы в ElevenLabs, elevenlabs.io", 12, GameUI.PAPER])
		next = "Любая клавиша: вернуться к началу"
	out.append([next, 12, GameUI.GOLD])
	return out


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
