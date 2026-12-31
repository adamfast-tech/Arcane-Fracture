class_name Objets
## Petits objets dessinés à la main par les sorts : flèches, épées, os, étoiles, plumes, pétales, corbeaux…
## o : là où l'on dessine ; p : centre ; a : angle de la pointe ; k : taille (1 = dans l'échelle du héros) ; f : opacité.

const NUIT := Color("120c22")


static func _t(pts: Array, p: Vector2, a: float, k: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var u := Vector2.from_angle(a) * k
	var w := u.orthogonal()
	for q: Vector2 in pts:
		out.append(p + u * q.x + w * q.y)
	return out


static func _poly(o: Node2D, pts: Array, p: Vector2, a: float, k: float, c: Color) -> void:
	o.draw_colored_polygon(_t(pts, p, a, k), c)


static func _ligne(o: Node2D, x: Vector2, y: Vector2, p: Vector2, a: float, k: float, c: Color, ep: float) -> void:
	var u := Vector2.from_angle(a) * k
	var w := u.orthogonal()
	o.draw_line(p + u * x.x + w * x.y, p + u * y.x + w * y.y, c, ep)


static func trace(o: Node2D, nom: String, p: Vector2, a: float, k: float, c: Color, f: float = 1.0) -> void:
	if k < 0.08 or f <= 0.0:
		return
	var n := Color(NUIT, f)
	var cl := Color(c.lightened(0.55), f)
	var co := Color(c, f)
	var so := Color(c.darkened(0.45), f)
	match nom:
		"fleche":
			_ligne(o, Vector2(-12, 0), Vector2(7, 0), p, a, k, n, 4.0 * k)
			_ligne(o, Vector2(-12, 0), Vector2(7, 0), p, a, k, Color("b08050", f), 1.8 * k)
			_poly(o, [Vector2(14, 0), Vector2(5, 4.6), Vector2(5, -4.6)], p, a, k, n)
			_poly(o, [Vector2(12.5, 0), Vector2(6, 3), Vector2(6, -3)], p, a, k, cl)
			for s: float in [1.0, -1.0]:
				_poly(o, [Vector2(-14, 4 * s), Vector2(-8, 0.5 * s), Vector2(-5, 0.5 * s), Vector2(-10, 4 * s)], p, a, k, co)
		"epee":
			_ligne(o, Vector2(-12, 0), Vector2(16, 0), p, a, k, n, 7.0 * k)
			_poly(o, [Vector2(-6, 0), Vector2(-6, 2.4), Vector2(12, 2.2), Vector2(18, 0)], p, a, k, Color("8fa0c0", f))
			_poly(o, [Vector2(-6, 0), Vector2(-6, -2.4), Vector2(12, -2.2), Vector2(18, 0)], p, a, k, Color("f4f8ff", f))
			_ligne(o, Vector2(-7, 5), Vector2(-7, -5), p, a, k, Color("e0b850", f), 2.6 * k)
			_ligne(o, Vector2(-13, 0), Vector2(-7, 0), p, a, k, Color("6a4030", f), 2.4 * k)
		"glace":
			_poly(o, [Vector2(-10, 0), Vector2(-4, 6), Vector2(17, 0), Vector2(-4, -6)], p, a, k, n)
			_poly(o, [Vector2(-8.5, 0), Vector2(-4, 4.4), Vector2(14.5, 0)], p, a, k, so)
			_poly(o, [Vector2(-8.5, 0), Vector2(-4, -4.4), Vector2(14.5, 0)], p, a, k, cl)
		"os":
			_ligne(o, Vector2(-8, 0), Vector2(8, 0), p, a, k, n, 5.6 * k)
			for x: float in [-9.0, 9.0]:
				for s: float in [2.0, -2.0]:
					o.draw_circle(_t([Vector2(x, s)], p, a, k)[0], 3.4 * k, n)
			_ligne(o, Vector2(-8, 0), Vector2(8, 0), p, a, k, Color("f2ead0", f), 2.8 * k)
			for x: float in [-9.0, 9.0]:
				for s: float in [2.0, -2.0]:
					o.draw_circle(_t([Vector2(x, s)], p, a, k)[0], 2.0 * k, Color("f2ead0", f))
		"crane":
			o.draw_circle(p, 6.6 * k, n)
			o.draw_circle(p, 5.0 * k, Color("f2ead0", f))
			o.draw_rect(Rect2(p + Vector2(-3, 3) * k, Vector2(6, 4) * k), Color("d8ccb0", f))
			for s: float in [-2.0, 2.0]:
				o.draw_circle(p + Vector2(s, 0) * k, 1.6 * k, Color(c.lightened(0.2), f))
		"etoile":
			var pts: Array = []
			for i in 10:
				pts.append(Vector2.from_angle(i * PI / 5.0) * (9.0 if i % 2 == 0 else 3.8))
			_poly(o, pts, p, a, k * 1.3, n)
			_poly(o, pts, p, a, k, cl)
			o.draw_circle(p, 3.0 * k, Color(1, 1, 1, f))
		"plume":
			_poly(o, [Vector2(-9, 0), Vector2(-3, 4), Vector2(9, 0), Vector2(-3, -4)], p, a, k * 1.25, n)
			_poly(o, [Vector2(-9, 0), Vector2(-3, 4), Vector2(9, 0)], p, a, k, co)
			_poly(o, [Vector2(-9, 0), Vector2(-3, -4), Vector2(9, 0)], p, a, k, Color(1, 1, 1, f))
			_ligne(o, Vector2(-12, 0), Vector2(7, 0), p, a, k, so, 1.0 * k)
		"petale", "feuille":
			_poly(o, [Vector2(-7, 0), Vector2(0, 4.6), Vector2(9, 0), Vector2(0, -4.6)], p, a, k * 1.2, n)
			_poly(o, [Vector2(-7, 0), Vector2(0, 4.0), Vector2(8, 0)], p, a, k, co)
			_poly(o, [Vector2(-7, 0), Vector2(0, -4.0), Vector2(8, 0)], p, a, k, cl)
		"hache":
			_ligne(o, Vector2(-12, 0), Vector2(9, 0), p, a, k, n, 4.6 * k)
			_ligne(o, Vector2(-12, 0), Vector2(9, 0), p, a, k, Color("8a5a38", f), 2.4 * k)
			for s: float in [1.0, -1.0]:
				_poly(o, [Vector2(3, 0), Vector2(0, 11 * s), Vector2(7, 13 * s), Vector2(13, 10 * s), Vector2(9, 0)], p, a, k * 1.08, n)
				_poly(o, [Vector2(4, 1 * s), Vector2(1.5, 10 * s), Vector2(7, 12 * s), Vector2(11.5, 9 * s), Vector2(8.5, 1 * s)], p, a, k, Color("c8d2e4", f))
				_ligne(o, Vector2(1.5, 10 * s), Vector2(11.5, 9 * s), p, a, k, cl, 1.6 * k)
		"marteau":
			_ligne(o, Vector2(-24, 0), Vector2(4, 0), p, a, k, n, 6.0 * k)
			_ligne(o, Vector2(-23, 0), Vector2(4, 0), p, a, k, Color("5a3524", f), 4.0 * k)
			_ligne(o, Vector2(-23, -0.9), Vector2(4, -0.9), p, a, k, Color("a06a40", f), 1.2 * k)
			for i in 5: # cuir tressé
				_ligne(o, Vector2(-19 + i * 4.0, -1.9), Vector2(-17 + i * 4.0, 1.9), p, a, k, Color("2c1814", f), 0.8 * k)
			_poly(o, [Vector2(-27, 0), Vector2(-25, 3), Vector2(-22, 3), Vector2(-22, -3), Vector2(-25, -3)], p, a, k, Color("e0b850", f))
			_poly(o, [Vector2(0, -11), Vector2(3, -16), Vector2(16, -16), Vector2(19, -11), Vector2(19, 11), Vector2(16, 16), Vector2(3, 16), Vector2(0, 11)], p, a, k, n)
			_poly(o, [Vector2(2, -10), Vector2(17, -10), Vector2(17, 10), Vector2(2, 10)], p, a, k, Color("7886a8", f))
			_poly(o, [Vector2(2, -10), Vector2(6.5, -10), Vector2(6.5, 10), Vector2(2, 10)], p, a, k, Color("dfe8f8", f))
			_poly(o, [Vector2(13, -10), Vector2(17, -10), Vector2(17, 10), Vector2(13, 10)], p, a, k, Color("48547a", f))
			for s: float in [1.0, -1.0]: # faces de frappe cerclées d'or
				_poly(o, [Vector2(1.6, 10 * s), Vector2(3.8, 14.4 * s), Vector2(15.4, 14.4 * s), Vector2(17.6, 10 * s)], p, a, k, Color("c08a34", f))
				_poly(o, [Vector2(1.6, 10 * s), Vector2(3.8, 14.4 * s), Vector2(7.5, 14.4 * s), Vector2(6.5, 10 * s)], p, a, k, Color("fff0b0", f))
				_ligne(o, Vector2(1.6, 9.4 * s), Vector2(17.6, 9.4 * s), p, a, k, n, 0.9 * k)
			_poly(o, [Vector2(3, 0), Vector2(9.5, -6), Vector2(16, 0), Vector2(9.5, 6)], p, a, k, n)
			_poly(o, [Vector2(4.6, 0), Vector2(9.5, -4.6), Vector2(14.4, 0), Vector2(9.5, 4.6)], p, a, k, co)
			_poly(o, [Vector2(4.6, 0), Vector2(9.5, -4.6), Vector2(9.5, 0)], p, a, k, Color(1, 1, 1, 0.85 * f))
		"rocher":
			var r: Array = []
			for i in 8:
				r.append(Vector2.from_angle(i * TAU / 8.0) * (9.0 + 2.0 * sin(i * 2.3)))
			_poly(o, r, p, a, k * 1.18, n)
			_poly(o, r, p, a, k, so)
			o.draw_circle(p - Vector2(2, 3) * k, 5.0 * k, co)
			o.draw_circle(p - Vector2(3, 4.5) * k, 2.2 * k, cl)
		"corbeau":
			var b := sin(Time.get_ticks_msec() * 0.018 + p.x * 0.1) * 6.0
			for s: float in [1.0, -1.0]:
				_poly(o, [Vector2(4, 0), Vector2(-1, 12 * s), Vector2(-6 + b * 0.4, 14 * s), Vector2(-4, 0)], p, a, k, n)
				_ligne(o, Vector2(2, 2 * s), Vector2(-3, 12 * s), p, a, k, co, 1.2 * k)
			_poly(o, [Vector2(11, 0), Vector2(3, 3.4), Vector2(-9, 2), Vector2(-9, -2), Vector2(3, -3.4)], p, a, k, Color("241a3a", f))
			o.draw_circle(_t([Vector2(6, 0)], p, a, k)[0], 1.3 * k, Color("ff6ad8", f))
		"spectre": # cavalier d'autrefois : tête de cheval, crinière, lance
			_poly(o, [Vector2(18, 0), Vector2(8, 8), Vector2(-14, 9), Vector2(-24, 3), Vector2(-24, -3), Vector2(-14, -9), Vector2(8, -8)], p, a, k, Color(c, 0.35 * f))
			_poly(o, [Vector2(16, 0), Vector2(6, 5), Vector2(-10, 5), Vector2(-20, 0), Vector2(-10, -5), Vector2(6, -5)], p, a, k, Color(c.lightened(0.3), 0.6 * f))
			_ligne(o, Vector2(-4, 6), Vector2(34, 5), p, a, k, cl, 1.8 * k)
			o.draw_circle(p + Vector2(0, -9) * k, 4.4 * k, Color(c.lightened(0.6), 0.8 * f))
		"boule":
			o.draw_circle(p, 8.0 * k, so)
			o.draw_circle(p, 6.4 * k, co)
			o.draw_circle(p - Vector2(1.5, 2) * k, 3.4 * k, cl)


## Objets plantés au sol : étendard, totem, lanterne. t : temps depuis la pose.
static func plante(o: Node2D, nom: String, p: Vector2, t: float, c: Color, f: float = 1.0) -> void:
	var m := minf(1.0, t * 7.0)
	var q := p - Vector2(0, (1.0 - m) * 30.0)
	match nom:
		"etendard":
			o.draw_line(q, q - Vector2(0, 58), Color(NUIT, f), 5.0)
			o.draw_line(q, q - Vector2(0, 57), Color("d8b860", f), 2.4)
			for i in 9:
				var x0 := i * 3.2
				var x1 := x0 + 3.4
				var y0 := sin(t * 7.0 + i * 0.6) * i * 0.35
				var y1 := sin(t * 7.0 + (i + 1) * 0.6) * (i + 1) * 0.35
				var h := 25.0 - maxf(0.0, i - 5) * 3.0
				o.draw_colored_polygon(PackedVector2Array([q + Vector2(x0, -56 + y0), q + Vector2(x1, -56 + y1), q + Vector2(x1, -56 + h + y1), q + Vector2(x0, -56 + h + y0)]), Color(Color("c8303a").lightened(0.10 * sin(t * 7.0 + i * 0.6) + 0.05), f))
			o.draw_circle(q + Vector2(12, -44), 5.0, Color("ffe08a", f))
			o.draw_circle(q - Vector2(0, 59), 3.2, Color("ffe9a0", f))
		"totem":
			for i in 3:
				var y := -16.0 * i
				var l := 11.0 - i * 1.2
				o.draw_rect(Rect2(q + Vector2(-l - 1.5, y - 17.5), Vector2(l * 2 + 3, 19)), Color(NUIT, f))
				o.draw_rect(Rect2(q + Vector2(-l, y - 16), Vector2(l * 2, 16)), Color([Color("7a4c30"), Color("96603a"), Color("b07a48")][i], f))
				o.draw_rect(Rect2(q + Vector2(-l, y - 16), Vector2(l * 0.7, 16)), Color(1, 1, 1, 0.14 * f))
				var br := 0.55 + 0.45 * sin(t * 6.0 - i * 1.1)
				for s: float in [-1.0, 1.0]:
					o.draw_rect(Rect2(q + Vector2(s * 4.6 - 1.7, y - 12), Vector2(3.4, 3.4)), Color(c.lightened(0.5 * br), f))
				o.draw_line(q + Vector2(-5, y - 4), q + Vector2(5, y - 4), Color(NUIT, f), 2.4)
			for s: float in [-1.0, 1.0]:
				o.draw_colored_polygon(PackedVector2Array([q + Vector2(s * 8, -44), q + Vector2(s * 22, -56), q + Vector2(s * 9, -34)]), Color("d8c8a0", f))
		"lanterne":
			var fer := Color("6a5a86", f)
			var clair := Color("a896c8", f)
			o.draw_line(q, q - Vector2(0, 44), Color(NUIT, f), 5.0)
			o.draw_line(q, q - Vector2(0, 43), fer, 2.6)
			o.draw_line(q - Vector2(0.8, 0), q - Vector2(0.8, 43), clair, 0.9)
			var crosse := PackedVector2Array()
			for i in 9: # crosse
				crosse.append(q + Vector2(7, -43) + Vector2.from_angle(PI + PI * i / 8.0) * Vector2(7, 8))
			o.draw_polyline(crosse, Color(NUIT, f), 4.6)
			o.draw_polyline(crosse, fer, 2.4)
			o.draw_colored_polygon(PackedVector2Array([q + Vector2(-6, 0), q + Vector2(0, -5), q + Vector2(6, 0), q + Vector2(0, 2)]), Color(NUIT, f))
			var l := q + Vector2(14 + sin(t * 2.2) * 1.2, -29)
			var eclat := 0.5 + 0.5 * sin(t * 9.0) * sin(t * 5.3)
			o.draw_line(q + Vector2(14, -43), l - Vector2(0, 9), clair, 1.0)
			for i in 3:
				o.draw_circle(l, 22.0 - i * 5.0 + eclat * 2.0, Color(c, 0.10 * f))
			o.draw_colored_polygon(PackedVector2Array([l + Vector2(0, -13), l + Vector2(9, -6), l + Vector2(7, -5), l + Vector2(8, 7), l + Vector2(4, 11), l + Vector2(-4, 11), l + Vector2(-8, 7), l + Vector2(-7, -5), l + Vector2(-9, -6)]), Color(NUIT, f))
			o.draw_colored_polygon(PackedVector2Array([l + Vector2(-5.4, -4.6), l + Vector2(5.4, -4.6), l + Vector2(6.2, 6.4), l + Vector2(-6.2, 6.4)]), Color(c.lightened(0.15), f))
			o.draw_colored_polygon(PackedVector2Array([l + Vector2(-2.4, 6), l + Vector2(-2.8, 1), l + Vector2(0, -4.0 - eclat * 1.5), l + Vector2(2.8, 1), l + Vector2(2.4, 6)]), Color(1, 1, 1, f))
			for x: float in [-2.4, 2.4]:
				o.draw_line(l + Vector2(x, -4.6), l + Vector2(x * 1.15, 6.4), Color(NUIT, 0.8 * f), 0.9)
			o.draw_colored_polygon(PackedVector2Array([l + Vector2(0, -11.4), l + Vector2(7.4, -6), l + Vector2(-7.4, -6)]), fer)
			o.draw_line(l + Vector2(0, -11.4), l + Vector2(-7.4, -6), clair, 1.0)
			o.draw_line(l + Vector2(-6, 8), l + Vector2(6, 8), fer, 2.2)


## Pics sortis du sol. m : matière ; inc : inclinaison ; h : hauteur ; a : opacité.
const MATIERES := {
	"glace": [Color("14244e"), Color("4a98dc"), Color("d8f6ff")], "roche": [Color("1c1426"), Color("6e5a52"), Color("c8a884")], "bois": [Color("1c1210"), Color("7a4e30"), Color("d0a06a")],
	"os": [Color("201a2a"), Color("a89c88"), Color("fff6e0")], "ronce": [Color("0e1c16"), Color("2e6a3c"), Color("9ae06a")], "lumiere": [Color("6a4a1c"), Color("f0b850"), Color("fffbe0")],
	"ombre": [Color("0c0618"), Color("4a2888"), Color("c890ff")],
}


static func pic(o: Node2D, p: Vector2, h: float, inc0: float, m: String, a: float) -> void:
	if h < 3.0:
		return
	var c: Array = MATIERES[m]
	var forme: Array = [[-0.38, 0.55, -5.0], [0.42, 0.62, 5.0], [0.0, 1.0, 0.0]]
	if m == "bois":
		forme = [[-0.1, 0.8, -7.0], [0.12, 0.86, 7.0], [0.0, 1.0, 0.0]]
	elif m == "ronce":
		forme = [[-0.7, 0.7, -3.0], [0.75, 0.75, 3.0], [0.0, 1.0, 0.0]]
	for j: Array in forme:
		var inc := inc0 + float(j[0])
		var b := p + Vector2(float(j[2]), 0)
		var hh := h * float(j[1])
		var w := 3.0 + hh * (0.13 if m in ["glace", "roche", "lumiere"] else 0.07)
		var s := b + Vector2(sin(inc), -cos(inc)) * hh
		var mi := b.lerp(s, 0.62)
		if m == "ronce": # tige courbe
			mi += Vector2(-signf(inc + 0.01), 0) * hh * 0.12
		var n := (s - b).orthogonal().normalized()
		o.draw_colored_polygon(PackedVector2Array([b - n * (w + 1.2), mi - n * (w + 1.6), s + (s - b).normalized() * 2.0, mi + n * (w + 1.6), b + n * (w + 1.2)]), Color(c[0], a))
		o.draw_colored_polygon(PackedVector2Array([b - n * w * 0.8, mi - n * w, s, mi]), Color(c[1] if n.x > 0 else c[2], a))
		o.draw_colored_polygon(PackedVector2Array([b + n * w * 0.8, mi + n * w, s, mi]), Color(c[2] if n.x > 0 else c[1], a))
		if m in ["glace", "lumiere"]:
			o.draw_line(b, s, Color(1, 1, 1, 0.8 * a), 1.0)
		elif m == "ronce":
			for i in 3:
				var q := b.lerp(mi, 0.3 + 0.3 * i) if i < 2 else mi.lerp(s, 0.4)
				var e := 1.0 if i % 2 == 0 else -1.0
				o.draw_colored_polygon(PackedVector2Array([q - n * e * w * 0.4, q + n * e * (w + 4.0) - Vector2(0, 3), q + n * e * w * 0.4 - Vector2(0, 4)]), Color(c[2], a))


## Cheveux de lumière, colonnes, dômes : une colonne verticale à bords doux (dans une couche additive).
static func pilier(o: Node2D, p: Vector2, larg: float, haut: float, c: Color, f: float) -> void:
	for j in 3:
		var w := larg * (1.0 - 0.3 * j)
		var k := Color(c.lightened(0.3 * j), (0.28 + 0.16 * j) * f)
		o.draw_primitive(PackedVector2Array([p + Vector2(-w, 0), p + Vector2(0, 0), p + Vector2(0, -haut), p + Vector2(-w, -haut)]), PackedColorArray([Color(k, 0), k, Color(k, 0.2 * k.a), Color(k, 0)]), PackedVector2Array())
		o.draw_primitive(PackedVector2Array([p + Vector2(w, 0), p + Vector2(0, 0), p + Vector2(0, -haut), p + Vector2(w, -haut)]), PackedColorArray([Color(k, 0), k, Color(k, 0.2 * k.a), Color(k, 0)]), PackedVector2Array())
