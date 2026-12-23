extends Node
## Звуки и музыка из game/audio. Имя без расширения: подойдёт ogg, mp3 или wav.

const DIR := "res://game/audio/"

var _cache := {}
var _loops := {}
var _voice := AudioStreamPlayer.new()


func _ready() -> void:
	add_child(_voice)


## Озвученная реплика. Возвращает её длину или 0, если записи нет.
func speak(path: String) -> float:
	hush()
	if path == "" or not ResourceLoader.exists(path):
		return 0.0
	_voice.stream = load(path)
	_voice.play()
	_duck(true)
	return _voice.stream.get_length()


func hush() -> void:
	_voice.stop()
	_duck(false)


## Под голосом музыка и гул зала становятся тише.
func _duck(on: bool) -> void:
	for player: AudioStreamPlayer in _loops.values():
		var level: float = player.get_meta("level")
		player.create_tween().tween_property(player, "volume_db", level - (6.0 if on else 0.0), 0.25)


func play(sound: String, volume_db := 0.0, pitch := 1.0) -> void:
	var player := AudioStreamPlayer.new()
	player.stream = _stream(sound)
	player.volume_db = volume_db
	player.pitch_scale = pitch
	add_child(player)
	player.play()
	# Запас по времени нужен браузеру: finished там приходит не всегда.
	get_tree().create_timer(player.stream.get_length() / pitch + 0.3).timeout.connect(player.queue_free)


func loop(sound: String, volume_db := 0.0, fade := 1.0) -> void:
	if _loops.has(sound):
		return
	var player := AudioStreamPlayer.new()
	player.stream = _stream(sound).duplicate()
	if player.stream is AudioStreamWAV:
		player.stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
		player.stream.loop_end = int(player.stream.get_length() * player.stream.mix_rate)
	else:
		player.stream.loop = true
	player.volume_db = -50.0
	player.set_meta("level", volume_db)
	add_child(player)
	player.play()
	_loops[sound] = player
	create_tween().tween_property(player, "volume_db", volume_db, fade)


func stop_loop(sound: String, fade := 1.0) -> void:
	if not _loops.has(sound):
		return
	var player: AudioStreamPlayer = _loops[sound]
	_loops.erase(sound)
	var t := create_tween()
	t.tween_property(player, "volume_db", -50.0, fade)
	t.tween_callback(player.queue_free)


func stop_all() -> void:
	for sound in _loops.keys():
		stop_loop(sound, 0.3)


func _stream(sound: String) -> AudioStream:
	if not _cache.has(sound):
		for ext in ["ogg", "mp3", "wav"]:
			if ResourceLoader.exists(DIR + sound + "." + ext):
				_cache[sound] = load(DIR + sound + "." + ext)
				break
	return _cache[sound]
