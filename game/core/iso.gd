class_name Iso
## Перевод между клетками и пикселями. Клетка 64x32, раскладка Diamond Down.


static func to_px(cell: Vector2) -> Vector2:
	return Vector2((cell.x - cell.y) * 32.0, (cell.x + cell.y) * 16.0)


static func to_cell(px: Vector2) -> Vector2:
	return Vector2(px.x / 64.0 + px.y / 32.0, px.y / 32.0 - px.x / 64.0)


## Направление взгляда ("se", "sw", "ne", "nw") для движения на экране.
static func facing(px_dir: Vector2, current := "se") -> String:
	var ns := "n" if px_dir.y < -0.01 else ("s" if px_dir.y > 0.01 else current[0])
	var we := "w" if px_dir.x < -0.01 else ("e" if px_dir.x > 0.01 else current[1])
	return ns + we
