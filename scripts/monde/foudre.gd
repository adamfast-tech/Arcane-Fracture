class_name Foudre
extends RefCounted
## Un éclair, dans l'un des trois styles à l'essai (?eclair=1..3) : 1 orage, 2 plasma, 3 lame. Le style 0 (trait tremblé) reste dans effets.gd.
## Couche additive : tout le style 1 et 2, le halo du 3. Couche normale : le corps du 3, pour son contour sombre.

const VIOLET := Color(0.50, 0.30, 1.0)
const ENCRE := Color("2b1052")

var style := 1
var c: Color
var a: Vector2
var b: Vector2
var ciel := false
var dur := 0.36
var _brins: Array = [] ## {l: points, w: demi-largeurs, f: intensités, sol: bool}
var _halo := {}
var _corps := {}
var _coeur := {}
var _ph := PackedFloat32Array()
var _long := 1.0

static var _flou: ImageTexture
static var _net: ImageTexture


func _init(s: int, p0: Vector2, p1: Vector2, coul: Color, tombe: bool) -> void:
	style = s
	a = p0
	b = p1
	c = coul
	ciel = tombe
	_long = a.distance_to(b)
	if _flou == null:
		_flou = _profil(func(r: float) -> float: return maxf(0.0, exp(-r * r * 5.0) - 0.0067))
		_net = _profil(func(r: float) -> float: return 1.0 - smoothstep(0.5, 1.0, r))
	match style:
		1:
			dur = 0.40 if ciel else 0.30
			_orage()
		2:
			dur = 0.46 if ciel else 0.34
			for i in 24:
				_ph.append(randf() * TAU)
		3:
			dur = 0.34 if ciel else 0.28
			_lame()


## Bande de texture : en travers le profil, en long l'intensité (u = 0 éteint, u = 1 plein).
static func _profil(f: Callable) -> ImageTexture:
	var im := Image.create(16, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var v: float = f.call(absf((y + 0.5) / 32.0 - 1.0))
		for x in 16:
			im.set_pixel(x, y, Color(1, 1, 1, v * x / 15.0))
	return ImageTexture.create_from_image(im)


## Force de la lumière à l'instant t (sert aussi de lampe dans la salle).
func force(t: float) -> float:
	match style:
		1:
			if t < 0.034:
				return 0.18
			var s := 0.0
			for q: Vector2 in [Vector2(0.034, 1.0), Vector2(0.115, 0.72), Vector2(0.18, 0.40)]:
				if t >= q.x:
					s = maxf(s, q.y * exp(-(t - q.x) / 0.055))
			return s
		2:
			return minf(1.0, t * 30.0) * (1.0 - pow(t / dur, 2.2)) * (0.82 + 0.18 * sin(t * 90.0))
	return 1.0 if t < 0.05 else maxf(0.0, 1.0 - (t - 0.05) / (dur - 0.05))


# --- 1. Orage : canal principal brisé à toutes les échelles, ramures qui s'effilent, plusieurs décharges dans le même canal.

static func _brise(p: Vector2, q: Vector2, amp: float, pas: float) -> PackedVector2Array:
	var l := PackedVector2Array([p, q])
	var am := p.distance_to(q) * amp
	while l[0].distance_to(l[1]) > pas and l.size() < 100:
		var m := PackedVector2Array()
		for i in l.size() - 1:
			m.append(l[i])
			m.append((l[i] + l[i + 1]) * 0.5 + (l[i + 1] - l[i]).orthogonal().normalized() * randf_range(-am, am))
		m.append(l[-1])
		l = m
		am *= 0.53
	return l


func _ajoute(l: PackedVector2Array, w0: float, w1: float, f0: float, f1: float, haut: bool = false, sol: bool = false) -> void:
	var w := PackedFloat32Array()
	var f := PackedFloat32Array()
	var n := l.size() - 1
	for i in l.size():
		var u := float(i) / n
		w.append(lerpf(w0, w1, u) * (0.8 + 0.4 * randf()))
		f.append(lerpf(f0, f1, u) * (minf(1.0, u * 5.0) if haut else 1.0))
	_brins.append({"l": l, "w": w, "f": f, "sol": sol})


func _ramure(l: PackedVector2Array, i: int, long: float, ouv: float, w: float, f: float, niveau: int) -> void:
	var d := (l[mini(i + 3, l.size() - 1)] - l[maxi(0, i - 3)]).normalized().rotated(ouv)
	var r := _brise(l[i], l[i] + d * long, 0.13, 5.0)
	_ajoute(r, w, 0.25, f, 0.0)
	if niveau > 0 and r.size() > 6:
		for j in 1 + randi() % 2:
			_ramure(r, randi_range(2, r.size() - 3), long * randf_range(0.35, 0.55), -signf(ouv) * randf_range(0.4, 0.9), w * 0.55, f * 0.6, niveau - 1)


func _orage() -> void:
	var l := _brise(a, b, 0.10 if ciel else 0.085, 4.0)
	_ajoute(l, 1.5 if ciel else 1.0, 1.15 if ciel else 1.0, 1.0, 1.0, ciel)
	var s := 1.0 if randf() < 0.5 else -1.0
	for i in (6 if ciel else clampi(int(_long / 26.0), 1, 3)):
		s = -s
		var j := int(l.size() * randf_range(0.18, 0.82))
		_ramure(l, j, (_long * randf_range(0.14, 0.30)) if ciel else randf_range(12.0, 24.0), s * randf_range(0.35, 0.85), 0.75, randf_range(0.45, 0.8), 1 if ciel else 0)
	if ciel: # la décharge court au sol
		var g := randf() * TAU
		for i in 5:
			var an := g + TAU * i / 5.0 + randf_range(-0.4, 0.4)
			_ajoute(_brise(b, b + Vector2(cos(an), sin(an) * 0.6) * randf_range(18.0, 36.0), 0.16, 4.0), 0.9, 0.2, 0.9, 0.0, false, true)
	_halo = _rubans(_brins, 15.0, 0.0, 3)
	_corps = _rubans(_brins, 3.4, 0.8, 1)
	_coeur = _rubans(_brins, 0.85, 0.25, 1)


## Triangles de plusieurs brins, prêts à dessiner d'un coup. saut : on garde un point sur « saut » (le halo n'a pas besoin des petites cassures).
static func _rubans(brins: Array, ech: float, plus: float, saut: int) -> Dictionary:
	var v := PackedVector2Array()
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	var premier := 0
	for br: Dictionary in brins:
		var l: PackedVector2Array = br["l"]
		var w: PackedFloat32Array = br["w"]
		var f: PackedFloat32Array = br["f"]
		var ix := PackedInt32Array()
		var i := 0
		while i < l.size() - 1:
			ix.append(i)
			i += saut
		ix.append(l.size() - 1)
		for k in ix.size():
			var p := l[ix[k]]
			var av := (p - l[ix[k - 1]]).normalized() if k > 0 else Vector2.ZERO
			var ap := (l[ix[k + 1]] - p).normalized() if k < ix.size() - 1 else Vector2.ZERO
			var t := (av + ap).normalized() if av + ap != Vector2.ZERO else ap
			var n := t.orthogonal()
			var ong := maxf(0.65, absf(n.dot((ap if ap != Vector2.ZERO else av).orthogonal())))
			var e := n * (w[ix[k]] * ech + plus) / ong
			v.append(p - e)
			v.append(p + e)
			uv.append(Vector2(f[ix[k]], 0.0))
			uv.append(Vector2(f[ix[k]], 1.0))
			if k > 0:
				var o := v.size() - 4
				ind.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
		if premier == 0:
			premier = ind.size()
	return {"v": v, "uv": uv, "i": ind, "n0": premier}


static func _pose(o: RID, m: Dictionary, coul: Color, tex: Texture2D, part: float = 1.0) -> void:
	var ind: PackedInt32Array = m["i"]
	if part < 1.0: # le canal principal seul, pas encore arrivé en bas
		ind = ind.slice(0, maxi(1, int(int(m["n0"]) / 6.0 * part)) * 6)
	if not ind.is_empty():
		RenderingServer.canvas_item_add_triangle_array(o, ind, m["v"], PackedColorArray([coul]), m["uv"], PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


# --- 2. Plasma : trois filaments vivants qui s'enroulent, avec des perles de lumière.

func _filament(k: int, t: float) -> Dictionary:
	var n := clampi(int(_long / 7.0), 8, 26)
	var d := (b - a).normalized()
	var o := d.orthogonal()
	var amp: float = (17.0 if ciel else 11.0) * ([0.55, 1.0, 1.1][k] as float)
	var f: PackedFloat32Array = _ph.slice(k * 4, k * 4 + 4)
	var pas := floorf(t * 26.0)
	var l := PackedVector2Array()
	var w := PackedFloat32Array()
	var it := PackedFloat32Array()
	for i in n + 1:
		var u := float(i) / n
		var env := pow(sin(PI * minf(1.0, u * (0.5 if ciel else 1.0) + (0.5 if ciel else 0.0))), 0.7)
		var x := u * _long
		var h := fposmod(sin(i * 12.9898 + pas * 78.233 + f[3] * 9.0) * 43758.5453, 1.0) - 0.5
		var y := sin(x * 0.045 + f[0] + t * 13.0) * 0.6 + sin(x * 0.10 + f[1] - t * 22.0) * 0.32 + h * 0.55
		l.append(a + d * x + o * y * amp * env)
		w.append(([1.25, 0.8, 0.7][k] as float) * (0.75 + 0.5 * absf(sin(x * 0.09 + f[2] - t * 30.0))))
		it.append((minf(1.0, u * 5.0) if ciel else 1.0) * ([1.0, 0.8, 0.7][k] as float))
	return {"l": l, "w": w, "f": it, "sol": false}


func _couronne(t: float) -> Array: # arcs qui rampent autour du point touché
	var r := []
	var pas := floorf(t * 20.0)
	for k in 4:
		var g := fposmod(sin(k * 41.3 + pas * 17.7 + _ph[k]) * 9631.7, 1.0) * TAU
		var ray := 12.0 + 44.0 * t + 5.0 * k
		var l := PackedVector2Array()
		var w := PackedFloat32Array()
		var it := PackedFloat32Array()
		for i in 8:
			var an := g + i * 0.19
			var rr := ray * (1.0 + 0.22 * sin(i * 2.4 + pas * 3.1 + k))
			l.append(b + Vector2(cos(an), sin(an) * 0.6) * rr)
			w.append(0.7)
			it.append(sin(PI * i / 7.0))
		r.append({"l": l, "w": w, "f": it, "sol": true})
	return r


# --- 3. Lame : silhouette franche, pointue, trois tons, qui se brise en éclats.

func _zigzag(p: Vector2, q: Vector2, amp: float, long: float, w: float, pointe0: float) -> void:
	var d := q - p
	var n := clampi(roundi(d.length() / long), 2, 9)
	var o := d.orthogonal().normalized()
	var l := PackedVector2Array([p])
	var ww := PackedFloat32Array([w * pointe0])
	var s := 1.0 if randf() < 0.5 else -1.0
	for i in range(1, n):
		var u := (i + randf_range(-0.12, 0.12)) / n
		var y := s * amp * randf_range(0.55, 1.0)
		var e := w * sin(PI * lerpf(0.5 * pointe0, 1.0, u)) * randf_range(0.75, 1.15)
		l.append(p + d * (u + 0.13 / n) + o * y) # grande diagonale, puis petit retour
		l.append(p + d * (u - 0.10 / n) - o * y * 0.45)
		ww.append(e)
		ww.append(e * 1.1)
		s = -s if randf() < 0.75 else s
	l.append(q)
	ww.append(0.0)
	_brins.append({"l": l, "w": ww})


func _lame() -> void:
	_zigzag(a, b, 14.0 if ciel else 7.0, 36.0 if ciel else 24.0, 4.2 if ciel else 2.3, 1.0 if ciel else 0.0)
	var l: PackedVector2Array = _brins[0]["l"]
	var d := (b - a).normalized()
	var s := 1.0
	for i in (3 if ciel else mini(2, int(_long / 45.0))): # épines
		s = -s
		var p := l[clampi(int(l.size() * (0.25 + 0.24 * i)), 1, l.size() - 2)]
		_zigzag(p, p + d.rotated(s * randf_range(0.5, 0.9)) * randf_range(26.0, 48.0) * (1.0 if ciel else 0.5), 4.0, 16.0, 1.9 if ciel else 1.3, 1.0)
	if ciel:
		var g := randf() * TAU
		for i in 5:
			var an := g + TAU * i / 5.0 + randf_range(-0.3, 0.3)
			_zigzag(b, b + Vector2(cos(an), sin(an) * 0.6) * randf_range(20.0, 34.0), 2.6, 13.0, 2.0, 1.0)
	var h := []
	for br in _brins:
		var f := PackedFloat32Array()
		f.resize((br["l"] as PackedVector2Array).size())
		f.fill(1.0)
		h.append({"l": br["l"], "w": br["w"], "f": f})
	_halo = _rubans(h, 3.0, 5.0, 1)


## Morceaux de la lame : q = 0 entière, q = 1 disparue ; g épaissit, plus ajoute un contour.
func _eclats(q: float, g: float, plus: float) -> Dictionary:
	var v := PackedVector2Array()
	var ind := PackedInt32Array()
	for br: Dictionary in _brins:
		var l: PackedVector2Array = br["l"]
		var w: PackedFloat32Array = br["w"]
		for i in l.size() - 1:
			var m := (l[i] + l[i + 1]) * 0.5
			var ec := Vector2.from_angle(m.x * 3.7 + m.y) * 7.0 * q
			var k := 1.0 - q
			var d := (l[i + 1] - l[i]).normalized()
			var n := d.orthogonal() # chaque segment garde sa vraie épaisseur ; il dépasse un peu pour fermer les angles
			var w0 := w[i] * g + (plus if w[i] > 0.0 else plus * 0.5)
			var w1 := w[i + 1] * g + (plus if w[i + 1] > 0.0 else plus * 0.5)
			var a0 := d * (w[i] * g * 0.55 * float(i > 0) + plus)
			var a1 := d * (w[i + 1] * g * 0.55 + plus * (1.0 if w[i + 1] > 0.0 else 2.2))
			var o := v.size()
			for x: Vector2 in [l[i] - n * w0 - a0, l[i] + n * w0 - a0, l[i + 1] - n * w1 + a1, l[i + 1] + n * w1 + a1]:
				v.append(m + ec + (x - m) * Vector2(k, k))
			ind.append_array([o, o + 1, o + 2, o + 1, o + 3, o + 2])
	return {"v": v, "i": ind}


static func _plein(o: RID, m: Dictionary, coul: Color) -> void:
	RenderingServer.canvas_item_add_triangle_array(o, m["i"], m["v"], PackedColorArray([coul]))


# --- Dessin

func trace(n: Node2D, t: float, additif: bool) -> void:
	var o := n.get_canvas_item()
	var f := force(t)
	match style:
		1:
			var part := 1.0 if t >= 0.034 else clampf(t / 0.034 + 0.35, 0.35, 0.95)
			_pose(o, _halo, Color(c.lerp(VIOLET, 0.65), (0.46 if ciel else 0.26) * f), _flou, part)
			_pose(o, _corps, Color(c.lerp(VIOLET, clampf(0.75 - f, 0.0, 0.7)), (1.0 if ciel else 0.9) * f), _flou, part)
			_pose(o, _coeur, Color(1, 1, 1, minf(1.0, 1.5 * f)), _net, part)
			_lueur_sol(n, f, 44.0)
		2:
			var br := [_filament(0, t), _filament(1, t), _filament(2, t)]
			var tout := br + (_couronne(t) if ciel else [])
			_pose(o, _rubans(br, 13.0, 0.0, 2), Color(c.lerp(Color(1.0, 0.45, 0.15), 0.35), 0.10 * f), _flou)
			_pose(o, _rubans(tout, 2.6, 0.5, 1), Color(c.lerp(Color(1.0, 0.5, 0.08), 0.45), 0.7 * f), _flou)
			_pose(o, _rubans(tout, 0.62, 0.12, 1), Color(1.0, 0.97, 0.86, f), _net)
			var l: PackedVector2Array = br[0]["l"]
			for i in 3:
				var u := fposmod(t * 3.4 + i / 3.0, 1.0) * (l.size() - 1)
				var p := l[int(u)].lerp(l[mini(int(u) + 1, l.size() - 1)], fposmod(u, 1.0))
				n.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(6, 6), Vector2(12, 12)), false, Color(1.0, 0.95, 0.75, 0.8 * f))
			_lueur_sol(n, f * 0.8, 40.0)
		3:
			var q := clampf((t - 0.13) / (dur - 0.13), 0.0, 1.0)
			if additif:
				_pose(o, _halo, Color(c, 0.22 * f), _flou)
				_lueur_sol(n, f * 0.8, 40.0)
			elif t < 0.05:
				_plein(o, _eclats(0.0, 1.5, 2.2), ENCRE)
				_plein(o, _eclats(0.0, 1.5, 0.0), Color.WHITE)
			else:
				_plein(o, _eclats(q, 1.0, 1.7), ENCRE)
				_plein(o, _eclats(q, 1.0, 0.0), c.lerp(Color(1.0, 0.62, 0.12), 0.25 + 0.5 * q))
				_plein(o, _eclats(minf(1.0, q * 1.5), 0.42, 0.0), Color("fffdf0"))


func _lueur_sol(n: Node2D, f: float, r: float) -> void:
	if ciel:
		n.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(b - Vector2(r, r * 0.6), Vector2(r * 2.0, r * 1.2)), false, Color(c.lightened(0.3), 0.34 * f))
