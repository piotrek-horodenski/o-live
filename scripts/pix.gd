extends RefCounted
## Rysowanie sprite'ów pixel-art z tablic tekstu. Każdy znak to kolor z palety,
## kropka to przezroczystość. Dzięki temu gra nie potrzebuje plików graficznych.

static func draw(ci: CanvasItem, rows: Array, pal: Dictionary, at: Vector2, px: float = 1.0, flip: bool = false, tint: Color = Color.WHITE) -> void:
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
			while x2 + 1 < n and row[x2 + 1] == ch:
				x2 += 1
			var col: Color = pal.get(ch, Color.MAGENTA)
			var w: int = x2 - x + 1
			var dx: float = float(n - x2 - 1) if flip else float(x)
			ci.draw_rect(Rect2(at.x + dx * px, at.y + y * px, w * px, px), col * tint)
			x = x2 + 1
