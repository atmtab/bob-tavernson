class_name Story
## Что игра помнит между главами. Хранится в браузере игрока.

const PATH := "user://story.cfg"

static var flags := {}
static var candles := 3 # две свечи сгорели за одиннадцать дней у двери


static func start_over() -> void:
	flags = {}
	candles = 3
	save()


static func save() -> void:
	var file := ConfigFile.new()
	file.set_value("story", "flags", flags)
	file.set_value("story", "candles", candles)
	file.save(PATH)


static func restore() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		flags = file.get_value("story", "flags", {})
		candles = file.get_value("story", "candles", 3)
