extends RefCounted
## Rysowanie sprite'ów pixel-art z tablic tekstu. Każdy znak to kolor z palety,
## kropka to przezroczystość. Dzięki temu gra nie potrzebuje plików graficznych.

const OUTLINE := Color(0.06, 0.06, 0.1, 0.9)


static func draw(ci: CanvasItem, rows: Array, pal: Dictionary, at: Vector2, px: float = 1.0, flip: bool = false, tint: Color = Color.WHITE, outline: bool = false) -> void:
	if outline:
		# ciemny kontur: ten sam kształt powiększony o jeden piksel w każdą stronę
		_pass(ci, rows, pal, at, px, flip, tint, true)
	_pass(ci, rows, pal, at, px, flip, tint, false)


static func _pass(ci: CanvasItem, rows: Array, pal: Dictionary, at: Vector2, px: float, flip: bool, tint: Color, edge: bool) -> void:
	for y in rows.size():
		var row: String = rows[y]
		var n: int = row.length()
		var x: int = 0
		while x < n:
			var ch: String = row[x]
			if ch == ".":
				x += 1
				continue
			var x2: int = x
			if edge:
				while x2 + 1 < n and row[x2 + 1] != ".":
					x2 += 1
			else:
				while x2 + 1 < n and row[x2 + 1] == ch:
					x2 += 1
			var w: int = x2 - x + 1
			var dx: float = float(n - x2 - 1) if flip else float(x)
			if edge:
				ci.draw_rect(Rect2(at.x + dx * px - 1.0, at.y + y * px - 1.0, w * px + 2.0, px + 2.0), Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, OUTLINE.a * tint.a))
			else:
				var col: Color = pal.get(ch, Color.MAGENTA)
				ci.draw_rect(Rect2(at.x + dx * px, at.y + y * px, w * px, px), col * tint)
			x = x2 + 1
