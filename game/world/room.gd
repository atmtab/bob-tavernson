class_name Room
extends Node2D
## Комната из JSON: тайлы, предметы, препятствия и поиск пути.
## Препятствия хранятся на сетке в четверть клетки, ей же пользуются и клавиатура, и клик.

const TILESET := preload("res://assets/tiles/world_tileset.tres")
const SUB := 4
const BODY := 0.2 # половина ширины идущего, в клетках

var size := Vector2i.ZERO
var things := Node2D.new() # всё, что сортируется по глубине
var props := {} # id -> Sprite2D
var houses: Array[Sprite2D] = [] # высокие дома, за которыми может скрыться Боб
var background := GameUI.NIGHT

var _paper: TileMapLayer # белый лист под карандашными клетками, они прозрачны
var _floor: TileMapLayer
var _marks: TileMapLayer
var _walls := {}
var _blocks := {} # id -> Rect2 в клетках
var _astar := AStarGrid2D.new()
var _stale := true # препятствия изменились, сетку пути надо пересчитать
var _tiles := {} # клетка -> имя тайла, чтобы менять ей стадию Белизны
var _wall_tiles := {"ne": {}, "nw": {}}
var _all_props: Array[Sprite2D] = []


func build(path: String) -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	size = Vector2i(data.size[0], data.size[1])
	background = Color(data.get("background", GameUI.NIGHT.to_html()))
	_paper = _layer(-4, self)
	_floor = _layer(-3, self)
	_marks = _layer(-2, self)
	things.y_sort_enabled = true
	add_child(things)
	# Угол комнаты занимает одну клетку двумя стенами, поэтому слоёв два.
	_walls = {"ne": _layer(0, things), "nw": _layer(0, things)}
	var variants: Array = data.floor
	for x in size.x:
		for y in size.y:
			set_floor(Vector2i(x, y), variants[(x * 7 + y * 5 + x * y) % variants.size()])
	for x in size.x:
		set_wall(Vector2i(x, 0), data.walls_ne.get(str(x), data.wall_ne))
	for y in size.y:
		set_wall(Vector2i(0, y), data.walls_nw.get(str(y), data.wall_nw))
	for key in data.get("tiles", {}):
		var at: PackedStringArray = String(key).split(",")
		set_floor(Vector2i(int(at[0]), int(at[1])), data.tiles[key])
	for p in data.props:
		add_prop(p.get("id", ""), p.name, Vector2(p.at[0], p.at[1]), p.get("z", 0), p.get("flat", false))
		if p.has("block"):
			_blocks[p.get("id", str(_blocks.size()))] = _rect(Vector2(p.at[0], p.at[1]), Vector2(p.block[0], p.block[1]))
	_rebuild()


func add_prop(id: String, prop: String, at: Vector2, z := 0.0, flat := false) -> Sprite2D:
	var node := Art.sprite(prop)
	node.position = Iso.to_px(at).round()
	node.offset.y -= z
	if flat:
		node.z_index = -1
	things.add_child(node)
	node.set_meta("cell", at)
	node.set_meta("name", prop)
	_all_props.append(node)
	if prop.begins_with("house_"):
		houses.append(node)
	if id != "":
		props[id] = node
	return node


func remove_prop(id: String) -> void:
	if props.has(id):
		_all_props.erase(props[id])
		houses.erase(props[id])
		props[id].queue_free()
		props.erase(id)
	unblock(id)


func set_wall(cell: Vector2i, tile: String, stage := "color") -> void:
	if tile == "":
		return
	var side := "nw" if tile.ends_with("_nw") else "ne"
	_wall_tiles[side][cell] = tile
	put_tile(_walls[side], cell, tile, stage)


func set_floor(cell: Vector2i, tile: String, stage := "color") -> void:
	_tiles[cell] = tile
	put_tile(_floor, cell, tile, stage)


## Перевести часть комнаты на стадию Белизны: color, faded, pencil или white.
func whiten(area: Rect2i, stage: String) -> void:
	for x in range(area.position.x, area.end.x):
		for y in range(area.position.y, area.end.y):
			whiten_cell(Vector2i(x, y), stage)
	for node in _all_props:
		if area.has_point(Vector2i((node.get_meta("cell") as Vector2).round())):
			set_stage(node, stage)


func whiten_cell(cell: Vector2i, stage: String) -> void:
	if not _tiles.has(cell):
		return
	if stage == "pencil":
		put_tile(_paper, cell, "white_grid")
	else:
		_paper.erase_cell(cell)
	if stage == "white":
		put_tile(_floor, cell, "white_grid")
	else:
		put_tile(_floor, cell, _tiles[cell], stage)
	for side in _walls:
		if _wall_tiles[side].has(cell):
			if stage == "white":
				_walls[side].erase_cell(cell)
			else:
				put_tile(_walls[side], cell, _wall_tiles[side][cell], stage)


func set_stage(node: Sprite2D, stage: String) -> void:
	node.visible = stage != "white"
	var info: Dictionary = Art.manifest.sprites[node.get_meta("name")]
	if info.staged and stage != "white":
		var sheet: Texture2D = load("res://assets/%s/%s_%s.png" % [info.group, info.group, stage])
		if node.texture is AtlasTexture:
			node.texture = node.texture.duplicate()
			node.texture.atlas = sheet
		else:
			node.texture = sheet


## Метки ходов поверх пола. Пустое имя убирает метку.
func set_mark(cell: Vector2i, tile: String) -> void:
	if tile == "":
		_marks.erase_cell(cell)
	else:
		put_tile(_marks, cell, tile)


func clear_marks() -> void:
	_marks.clear()


func put_tile(layer: TileMapLayer, cell: Vector2i, tile: String, stage := "color") -> void:
	var info: Dictionary = Art.manifest.tiles[tile]
	layer.set_cell(cell, int(info.sources.get(stage, info.sources.color)), Vector2i(int(info.atlas[0]), int(info.atlas[1])))


func block(id: String, at: Vector2, half: Vector2) -> void:
	_blocks[id] = _rect(at, half)
	_stale = true


func unblock(id: String) -> void:
	if _blocks.erase(id):
		_stale = true


func free_at(cell: Vector2) -> bool:
	_refresh()
	var id := _sub(cell)
	return _astar.is_in_boundsv(id) and not _astar.is_point_solid(id)


## Ближайшее место, где можно встать, не дальше reach от цели.
func stand_near(target: Vector2, from: Vector2, reach: float) -> Vector2:
	_refresh()
	var best := Vector2.INF
	var best_cost := INF
	var region := _astar.region
	for x in region.size.x:
		for y in region.size.y:
			var id := Vector2i(x, y)
			var c := _center(id)
			if _astar.is_point_solid(id) or c.distance_to(target) > reach:
				continue
			var steps := _astar.get_id_path(_nearest_free(from), id).size()
			if steps == 0:
				continue
			var cost := steps + c.distance_to(target) * 3.0
			if cost < best_cost:
				best_cost = cost
				best = c
	return best


func path(from: Vector2, to: Vector2) -> Array[Vector2]:
	_refresh()
	var out: Array[Vector2] = []
	for id in _astar.get_id_path(_nearest_free(from), _nearest_free(to)):
		out.append(_center(id))
	if out.size() > 1:
		out.remove_at(0)
	return out


func _nearest_free(cell: Vector2) -> Vector2i:
	var start := _sub(cell).clamp(Vector2i.ZERO, _astar.region.size - Vector2i.ONE)
	if not _astar.is_point_solid(start):
		return start
	var best := start
	var best_d := INF
	for x in _astar.region.size.x:
		for y in _astar.region.size.y:
			var id := Vector2i(x, y)
			var d := _center(id).distance_to(cell)
			if d < best_d and not _astar.is_point_solid(id):
				best_d = d
				best = id
	return best


func _refresh() -> void:
	if _stale:
		_rebuild()


func _rebuild() -> void:
	_stale = false
	_astar.region = Rect2i(Vector2i.ZERO, size * SUB)
	_astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_astar.update()
	for x in size.x * SUB:
		for y in size.y * SUB:
			var c := _center(Vector2i(x, y))
			# У дальних стен оставляем место для плинтуса, у ближних краёв — для ног.
			var solid := c.x < -0.2 or c.y < -0.2 or c.x > size.x - 0.7 or c.y > size.y - 0.7
			for r: Rect2 in _blocks.values():
				if solid:
					break
				solid = r.has_point(c)
			_astar.set_point_solid(Vector2i(x, y), solid)


func _rect(at: Vector2, half: Vector2) -> Rect2:
	var grown := half + Vector2(BODY, BODY)
	return Rect2(at - grown, grown * 2.0)


func _sub(cell: Vector2) -> Vector2i:
	return Vector2i(((cell + Vector2(0.5, 0.5)) * SUB).floor())


func _center(id: Vector2i) -> Vector2:
	return (Vector2(id) + Vector2(0.5, 0.5)) / SUB - Vector2(0.5, 0.5)


func _layer(z: int, parent: Node) -> TileMapLayer:
	var layer := TileMapLayer.new()
	layer.tile_set = TILESET
	layer.z_index = z
	layer.y_sort_enabled = z == 0
	layer.position = Vector2(-32, -16)
	parent.add_child(layer)
	return layer
