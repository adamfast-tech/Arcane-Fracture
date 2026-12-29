class_name Foudre
extends RefCounted
## Un éclair de plasma : trois filaments qui s'enroulent sans arrêt, des perles de lumière qui descendent, et des arcs qui rampent autour du point touché.
## Se dessine dans la couche additive (effets.gd) et sert de lampe à la salle (eclairage.gd).

const ORANGE := Color(1.0, 0.5, 0.08)
const COUCHES := [Vector2(13.0, 0.0), Vector2(2.6, 0.5), Vector2(0.62, 0.12)] ## halo, corps, cœur : épaisseur × la largeur du filament, plus un minimum

var c: Color
var a: Vector2
var b: Vector2
var ciel := false ## tombe du ciel sur b ; sinon va de a à b
var dur := 0.34
var _long := 1.0
var _ph := PackedFloat32Array() ## phases au hasard : deux éclairs ne se ressemblent jamais
# Forme gardée d'une image à l'autre : la recalculer 30 fois par seconde suffit à l'œil et soulage les téléphones.
var _t0 := -1.0
var _v: Array[PackedVector2Array] = []
var _uv := PackedVector2Array()
var _ind := PackedInt32Array()
var _ind_fil := PackedInt32Array() ## les trois filaments seuls, sans les arcs au sol
var _corde := PackedVector2Array() ## premier filament, que suivent les perles

static var _flou: ImageTexture
static var _net: ImageTexture
static var _halo: Texture2D = preload("res://assets/images/halo.png")


func _init(p0: Vector2, p1: Vector2, coul: Color, tombe: bool = false, duree: float = 0.0) -> void:
	a = p0
	b = p1
	c = coul
	ciel = tombe
	dur = duree if duree > 0.0 else (0.46 if ciel else 0.34)
	_long = maxf(1.0, a.distance_to(b))
	for i in 12:
		_ph.append(randf() * TAU)
	if _flou == null:
		_flou = _profil(func(r: float) -> float: return maxf(0.0, exp(-r * r * 5.0) - 0.0067))
		_net = _profil(func(r: float) -> float: return 1.0 - smoothstep(0.5, 1.0, r))


## Bande de texture : en travers le profil, en long l'intensité (u = 0 éteint, u = 1 plein).
static func _profil(f: Callable) -> ImageTexture:
	var im := Image.create(16, 64, false, Image.FORMAT_RGBA8)
	for y in 64:
		var v: float = f.call(absf((y + 0.5) / 32.0 - 1.0))
		for x in 16:
			im.set_pixel(x, y, Color(1, 1, 1, v * x / 15.0))
	return ImageTexture.create_from_image(im)


## Force de la lumière à l'instant t.
func force(t: float) -> float:
	return minf(1.0, t * 30.0) * (1.0 - pow(minf(1.0, t / dur), 2.2)) * (0.82 + 0.18 * sin(t * 90.0))


## Un filament : points, largeurs, intensités.
func _filament(k: int, t: float) -> Array:
	var n := clampi(int(_long / 8.0), 6, 22)
	var d := (b - a) / _long
	var o := d.orthogonal()
	var amp: float = minf(17.0 if ciel else 11.0, _long * 0.2) * ([0.55, 1.0, 1.1][k] as float)
	var f0 := _ph[k * 4]
	var f1 := _ph[k * 4 + 1]
	var f2 := _ph[k * 4 + 2]
	var graine := floorf(t * 26.0) * 78.233 + _ph[k * 4 + 3] * 9.0 # les cassures changent 26 fois par seconde
	var large: float = [1.25, 0.8, 0.7][k]
	var vif: float = [1.0, 0.8, 0.7][k]
	var l := PackedVector2Array()
	var w := PackedFloat32Array()
	var it := PackedFloat32Array()
	for i in n + 1:
		var u := float(i) / n
		var x := u * _long
		var env := pow(sin(PI * (0.5 + 0.5 * u if ciel else u)), 0.7)
		var h := fposmod(sin(i * 12.9898 + graine) * 43758.5453, 1.0) - 0.5
		l.append(a + d * x + o * amp * env * (sin(x * 0.045 + f0 + t * 13.0) * 0.6 + sin(x * 0.10 + f1 - t * 22.0) * 0.32 + h * 0.55))
		w.append(large * (0.75 + 0.5 * absf(sin(x * 0.09 + f2 - t * 30.0))))
		it.append(vif * (minf(1.0, u * 5.0) if ciel else 1.0))
	return [l, w, it]


## Arcs qui rampent au sol, de plus en plus loin.
func _couronne(k: int, t: float) -> Array:
	var pas := floorf(t * 20.0)
	var g := fposmod(sin(k * 41.3 + pas * 17.7 + _ph[k]) * 9631.7, 1.0) * TAU
	var ray := 12.0 + 44.0 * t + 5.0 * k
	var l := PackedVector2Array()
	var w := PackedFloat32Array()
	var it := PackedFloat32Array()
	for i in 8:
		var an := g + i * 0.19
		l.append(b + Vector2(cos(an), sin(an) * 0.6) * ray * (1.0 + 0.22 * sin(i * 2.4 + pas * 3.1 + k)))
		w.append(0.7)
		it.append(sin(PI * i / 7.0))
	return [l, w, it]


func _calcule(t: float) -> void:
	_t0 = t
	var v: Array[PackedVector2Array] = [PackedVector2Array(), PackedVector2Array(), PackedVector2Array()]
	var uv := PackedVector2Array()
	var ind := PackedInt32Array()
	var n_fil := 0
	for k in (7 if ciel else 3):
		var br := _filament(k, t) if k < 3 else _couronne(k - 3, t)
		var l: PackedVector2Array = br[0]
		var w: PackedFloat32Array = br[1]
		var it: PackedFloat32Array = br[2]
		if k == 0:
			_corde = l
		for i in l.size():
			var av := (l[i] - l[i - 1]).normalized() if i > 0 else Vector2.ZERO
			var ap := (l[i + 1] - l[i]).normalized() if i < l.size() - 1 else Vector2.ZERO
			var o := (av + ap).normalized().orthogonal()
			o /= maxf(0.65, absf(o.dot((ap if i < l.size() - 1 else av).orthogonal())))
			for q in 3:
				var e := o * (w[i] * (COUCHES[q] as Vector2).x + (COUCHES[q] as Vector2).y)
				v[q].append(l[i] - e)
				v[q].append(l[i] + e)
			uv.append(Vector2(it[i], 0.0))
			uv.append(Vector2(it[i], 1.0))
			if i > 0:
				var s := uv.size() - 4
				ind.append_array([s, s + 1, s + 2, s + 1, s + 3, s + 2])
		if k == 2:
			n_fil = ind.size()
	_v = v
	_uv = uv
	_ind = ind
	_ind_fil = ind.slice(0, n_fil)


func trace(n: Node2D, t: float) -> void:
	if _t0 < 0.0 or t - _t0 >= 0.03:
		_calcule(t)
	var f := force(t)
	var r := n.get_canvas_item()
	_pose(r, _ind_fil, _v[0], _uv, Color(c.lerp(Color(1.0, 0.45, 0.15), 0.35), 0.10 * f), _flou) # pas de halo pour les arcs au sol
	_pose(r, _ind, _v[1], _uv, Color(c.lerp(ORANGE, 0.45), 0.7 * f), _flou)
	_pose(r, _ind, _v[2], _uv, Color(1.0, 0.97, 0.86, f), _net)
	for i in 3:
		var u := fposmod(t * 3.4 + i / 3.0, 1.0) * (_corde.size() - 1)
		var p := _corde[int(u)].lerp(_corde[mini(int(u) + 1, _corde.size() - 1)], fposmod(u, 1.0))
		n.draw_texture_rect(_halo, Rect2(p - Vector2(6, 6), Vector2(12, 12)), false, Color(1.0, 0.95, 0.75, 0.8 * f))
	if ciel:
		n.draw_texture_rect(_halo, Rect2(b - Vector2(40, 24), Vector2(80, 48)), false, Color(c.lightened(0.3), 0.27 * f))


static func _pose(o: RID, ind: PackedInt32Array, v: PackedVector2Array, uv: PackedVector2Array, coul: Color, tex: Texture2D) -> void:
	RenderingServer.canvas_item_add_triangle_array(o, ind, v, PackedColorArray([coul]), uv, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
