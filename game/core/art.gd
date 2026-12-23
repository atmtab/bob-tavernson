class_name Art
## Доступ к графике по именам из assets/manifest.json.

static var manifest: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/manifest.json"))


static func sprite(id: String) -> Sprite2D:
	var info: Dictionary = manifest.sprites[id]
	if info.has("scene"):
		return load(info.scene).instantiate()
	var node := Sprite2D.new()
	node.texture = texture(id)
	node.centered = false
	node.offset = -Vector2(info.anchor[0], info.anchor[1])
	return node


static func texture(id: String) -> AtlasTexture:
	var info: Dictionary = manifest.sprites[id]
	var sheet: String = info.group + ("_color" if info.staged else "")
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/%s/%s.png" % [info.group, sheet])
	atlas.region = Rect2(info.region[0], info.region[1], info.region[2], info.region[3])
	return atlas


## Голова и плечи персонажа для окна реплики.
static func portrait(id: String) -> AtlasTexture:
	var info: Dictionary = manifest.characters[id]
	var atlas := AtlasTexture.new()
	atlas.atlas = load("res://assets/characters/%s/%s.png" % [id, id])
	var w := minf(28.0, info.cell[0])
	var h := minf(28.0, info.cell[1])
	if info.cell[1] > 80: # огр: голова крупная и сидит низко
		atlas.region = Rect2(info.anchor[0] - 22, 4, 46, 46)
		return atlas
	atlas.region = Rect2((info.cell[0] - w) / 2.0, maxf(0.0, info.anchor[1] - 45.0), w, h)
	return atlas
