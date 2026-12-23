class_name ScriptBook
extends RefCounted
## Реплики главы из текстового файла, чтобы править их без кода.
##   == название сцены
##   ИМЯ (настроение): текст

const EMPTY: Array = []

var scenes := {}


func _init(path: String) -> void:
	var current: Array = []
	for raw in FileAccess.get_file_as_string(path).split("\n"):
		var line := raw.strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		if line.begins_with("=="):
			current = []
			scenes[line.trim_prefix("==").strip_edges()] = current
			continue
		var cut := line.find(":")
		var who := line.left(cut).strip_edges()
		var mood := ""
		if who.ends_with(")"):
			mood = who.get_slice("(", 1).trim_suffix(")")
			who = who.get_slice("(", 0).strip_edges()
		current.append([who, mood, line.substr(cut + 1).strip_edges()])


func lines(scene: String) -> Array:
	if not scenes.has(scene):
		push_error("Нет сцены «%s» в тексте главы" % scene)
		return EMPTY
	return scenes[scene]
