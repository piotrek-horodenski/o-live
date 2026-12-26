extends RefCounted
## Rysowanie sprite'ów pixel-art z tablic tekstu. Każdy znak to kolor z palety,
## kropka to przezroczystość. Dzięki temu gra nie potrzebuje plików graficznych.
##
## Sprite jest rysowany w podwójnej rozdzielczości: tablica jest powiększana
## algorytmem Scale2x (wygładza skosy), a każdy piksel dostaje lekkie
## cieniowanie (jaśniejsza góra, ciemniejszy dół) i ciemny kontur. To ta sama
## gęstość pikseli co w ikonach interfejsu.

const OUTLINE := Color(0.06, 0.06, 0.1, 0.9)

static var _hi: Dictionary = {}


static func _up(rows: Array) -> Array:
	var h: int = rows.size()
	var w: int = (rows[0] as String).length()
	var out: Array = []
	for y in h:
		var top := ""
		var bot := ""
		for x in w:
			var p: String = rows[y][x]
			var a: String = rows[y - 1][x] if y > 0 else "."
			var b: String = rows[y][x + 1] if x < w - 1 else "."
			var c: String = rows[y][x - 1] if x > 0 else "."
			var d: String = rows[y + 1][x] if y < h - 1 else "."
			var e0 := p
			var e1 := p
			var e2 := p
			var e3 := p
			if c == a and c != d and a != b:
				e0 = a
			if a == b and a != c and b != d:
				e1 = b
			if d == c and d != b and c != a:
				e2 = c
			if b == d and b != a and d != c:
				e3 = d
			top += e0 + e1
			bot += e2 + e3
		out.append(top)
		out.append(bot)
	return out


static func draw(ci: CanvasItem, rows: Array, pal: Dictionary, at: Vector2, px: float = 1.0, flip: bool = false, tint: Color = Color.WHITE, outline: bool = false) -> void:
	var key: int = rows.hash()
	if not _hi.has(key):
		_hi[key] = _up(rows)
	var g: Array = _hi[key]
	var q := px * 0.5
	if outline:
		_pass(ci, g, pal, at, q, flip, tint, true)
	_pass(ci, g, pal, at, q, flip, tint, false)


static func _pass(ci: CanvasItem, rows: Array, pal: Dictionary, at: Vector2, q: float, flip: bool, tint: Color, edge: bool) -> void:
	var h: int = rows.size()
	var e := maxf(q, 0.5)
	for y in h:
		var row: String = rows[y]
		var n: int = row.length()
		var up: String = rows[y - 1] if y > 0 else ""
		var dn: String = rows[y + 1] if y < h - 1 else ""
		var x: int = 0
		while x < n:
			var ch: String = row[x]
			if ch == ".":
				x += 1
				continue
			var x2: int = x
			var cls := 0
			if edge:
				while x2 + 1 < n and row[x2 + 1] != ".":
					x2 += 1
			else:
				cls = 1 if (up == "" or up[x] == ".") else (2 if (dn == "" or dn[x] == ".") else 0)
				while x2 + 1 < n and row[x2 + 1] == ch:
					var c2 := 1 if (up == "" or up[x2 + 1] == ".") else (2 if (dn == "" or dn[x2 + 1] == ".") else 0)
					if c2 != cls:
						break
					x2 += 1
			var w: int = x2 - x + 1
			var dx: float = float(n - x2 - 1) if flip else float(x)
			if edge:
				ci.draw_rect(Rect2(at.x + dx * q - e, at.y + y * q - e, w * q + e * 2.0, q + e * 2.0), Color(OUTLINE.r, OUTLINE.g, OUTLINE.b, OUTLINE.a * tint.a))
			else:
				var col: Color = pal.get(ch, Color.MAGENTA)
				if cls == 1:
					col = col.lightened(0.18)
				elif cls == 2:
					col = col.darkened(0.2)
				ci.draw_rect(Rect2(at.x + dx * q, at.y + y * q, w * q, q), col * tint)
			x = x2 + 1
