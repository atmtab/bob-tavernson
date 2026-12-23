class_name Story
## Что игра помнит между главами. Хранится в браузере игрока.
## На входе в каждую главу делается закладка, с неё можно начать снова.

const PATH := "user://story.cfg"

static var flags := {}
static var candles := 3 # две свечи сгорели за одиннадцать дней у двери


static func start_over() -> void:
	flags = {}
	candles = 3


## Поступок, по которому в конце акта выбирается класс: help, craft, talk, brawl.
static func deed(kind: String) -> void:
	flags["deed_" + kind] = flags.get("deed_" + kind, 0) + 1


static func has(flag: String) -> bool:
	return flags.get(flag, false)


static func bookmark(chapter: int) -> void:
	var file := ConfigFile.new()
	file.load(PATH)
	file.set_value("chapter%d" % chapter, "flags", flags)
	file.set_value("chapter%d" % chapter, "candles", candles)
	file.save(PATH)


## Вернуть решения, с которыми игрок пришёл в эту главу.
static func open_bookmark(chapter: int) -> void:
	start_over()
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		flags = file.get_value("chapter%d" % chapter, "flags", {})
		candles = file.get_value("chapter%d" % chapter, "candles", 3)
