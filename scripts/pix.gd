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


static var _tex: Dictionary = {}


static func draw(ci: CanvasItem, rows: Array, pal: Dictionary, at: Vector2, px: float = 1.0, flip: bool = false, tint: Color = Color.WHITE, outline: bool = false) -> void:
	## Sprite jest malowany raz do tekstury (z marginesem na kontur), potem
	## rysowany jednym wywołaniem; odbicie przez ujemną szerokość. W widoku
	## izometrycznym grafika ma podwojoną rozdzielczość (hi).
	var hi: bool = Game.iso()
	var key := "%d|%d|%d|%d" % [rows.hash(), pal.hash(), 1 if outline else 0, 1 if hi else 0]
	var tex: Texture2D = _tex.get(key)
	if tex == null:
		tex = _bake(rows, pal, outline, hi)
		_tex[key] = tex
	var q := px * 0.5
	var k := q * (0.5 if hi else 1.0)
	var w := tex.get_width() * k
	var h := tex.get_height() * k
	if flip:
		ci.draw_texture_rect(tex, Rect2(at.x - q, at.y - q, -w, h), false, tint)
	else:
		ci.draw_texture_rect(tex, Rect2(at.x - q, at.y - q, w, h), false, tint)


static func _bake(rows: Array, pal: Dictionary, outline: bool, hi: bool) -> Texture2D:
	var hk: int = rows.hash()
	if not _hi.has(hk):
		_hi[hk] = _up(rows)
	var g: Array = _hi[hk]
	var bd := 1
	if hi:
		g = _up(g)
		bd = 2
	var h: int = g.size()
	var n := 0
	for r in g:
		n = maxi(n, (r as String).length())
	var img := Image.create(n + bd * 2, h + bd * 2, false, Image.FORMAT_RGBA8)
	if outline:
		for y in h:
			var row: String = g[y]
			for x in row.length():
				if row[x] != ".":
					img.fill_rect(Rect2i(x, y, 1 + bd * 2, 1 + bd * 2), OUTLINE)
	for y in h:
		var row2: String = g[y]
		var up: String = g[y - bd] if y >= bd else ""
		var dn: String = g[y + bd] if y < h - bd else ""
		for x in row2.length():
			var ch: String = row2[x]
			if ch == ".":
				continue
			var col: Color = pal.get(ch, Color.MAGENTA)
			if up == "" or x >= up.length() or up[x] == ".":
				col = col.lightened(0.18)
			elif dn == "" or x >= dn.length() or dn[x] == ".":
				col = col.darkened(0.2)
			img.set_pixel(x + bd, y + bd, col)
	return ImageTexture.create_from_image(img)
