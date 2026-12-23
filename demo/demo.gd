extends Node2D
## Просмотр ассетов: пробные сцены собираются из scenes.json и manifest.json.
## 1-4 — сцены, стрелки или WASD — Боб, колесо мыши — масштаб (только целый, чтобы пиксели оставались ровными).

const TILESET := preload("res://assets/tiles/world_tileset.tres")
const FLAT := ["rug_round", "broken_lockpicks", "door_schemes", "mark_die_shadow_2x2"]
const SPEED := 75.0

var manifest: Dictionary
var scenes: Array
var world: Node2D
var hero: AnimatedSprite2D
var camera := Camera2D.new()
var facing := "se"


func _ready() -> void:
	manifest = JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))
	scenes = JSON.parse_string(FileAccess.get_file_as_string("res://demo/scenes.json"))
	add_child(camera)
	show_scene(0)


## Клетка (можно дробную) -> точка на экране.
static func iso(x: float, y: float) -> Vector2:
	return Vector2((x - y) * 32.0, (x + y) * 16.0)


func show_scene(index: int) -> void:
	if world:
		world.queue_free()
	hero = null
	var data: Dictionary = scenes[index]
	RenderingServer.set_default_clear_color(Color(data.background))
	world = Node2D.new()
	add_child(world)
	var floor_layer := _layer(-3)
	var marks := _layer(-2)
	# Углы занимают одну клетку двумя стенами, поэтому слоёв два.
	var sorted := Node2D.new()
	sorted.y_sort_enabled = true
	world.add_child(sorted)
	var walls := {"ne": _layer(0, sorted), "nw": _layer(0, sorted)}
	for c in data.floor:
		var sheet: String = manifest.tiles[c[2]].sheet
		_put(marks if sheet == "markers" else floor_layer, c)
	for c in data.walls:
		_put(walls["nw" if String(c[2]).ends_with("_nw") else "ne"], c)
	for s in data.sprites:
		var node := _make(s)
		node.position = iso(s.x, s.y)
		node.offset.y -= floorf(s.z / 2.0)
		if s.name in FLAT:
			node.z_index = -1
			world.add_child(node)
		else:
			sorted.add_child(node)
		if s.kind == "char" and String(s.name).begins_with("bob"):
			hero = node
	var used := floor_layer.get_used_rect()
	var middle := Vector2(used.position) + Vector2(used.size - Vector2i.ONE) / 2.0
	camera.position = (iso(middle.x, middle.y) - Vector2(0, 48)).round()
	camera.zoom = Vector2.ONE * (2.0 if used.size.x < 14 else 1.0)


func _layer(z: int, parent: Node = world) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.tile_set = TILESET
	layer.z_index = z
	layer.y_sort_enabled = z == 0
	layer.position = Vector2(-32, -16) # центр клетки (0, 0) совпадает с iso(0, 0)
	parent.add_child(layer)
	return layer


func _put(layer: TileMapLayer, c: Array) -> void:
	var tile: Dictionary = manifest.tiles[c[2]]
	var source: int = int(tile.sources.get(c[3], tile.sources.color))
	layer.set_cell(Vector2i(int(c[0]), int(c[1])), source, Vector2i(int(tile.atlas[0]), int(tile.atlas[1])))


func _make(s: Dictionary) -> Node2D:
	if s.kind == "char":
		var actor: AnimatedSprite2D = load("res://assets/characters/%s/%s.tscn" % [s.name, s.name]).instantiate()
		actor.autoplay = ""
		actor.play(s.anim)
		return actor
	var info: Dictionary = manifest.sprites[s.name]
	var sprite: Sprite2D = load(info.scene).instantiate()
	# Стадия Белизны меняется одной заменой текстуры: раскладка атласов одинаковая.
	if info.staged and s.stage != "color":
		sprite.texture = load("res://assets/%s/%s_%s.png" % [info.group, info.group, s.stage])
	return sprite


func _process(delta: float) -> void:
	if not hero:
		return
	var dir := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if dir == Vector2.ZERO:
		dir = Vector2(
			float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
	if dir == Vector2.ZERO:
		if String(hero.animation).begins_with("walk") and hero.has_meta("moved"):
			hero.play("idle_" + facing)
		return
	hero.set_meta("moved", true)
	dir = Vector2(dir.x, dir.y * 0.5).normalized()
	if dir.x != 0.0 or dir.y != 0.0:
		var ns := "n" if dir.y < 0.0 else ("s" if dir.y > 0.0 else facing[0])
		var we := "w" if dir.x < 0.0 else ("e" if dir.x > 0.0 else facing[1])
		facing = ns + we
	hero.position += dir * SPEED * delta
	camera.position = hero.position.round()
	if hero.animation != StringName("walk_" + facing):
		hero.play("walk_" + facing)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and event.keycode >= KEY_1 and event.keycode <= KEY_4:
		show_scene(event.keycode - KEY_1)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom = (camera.zoom + Vector2.ONE).minf(5.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom = (camera.zoom - Vector2.ONE).maxf(1.0)
