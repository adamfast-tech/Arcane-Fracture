class_name Fusions
extends RefCounted
## Les vingt-deux fusions ajoutées aux six d'origine. Même principe que Formes : f_, sol_, mat_, lum_.
## d["f"] : puissance (charges des deux runes, classe, compétences).

const SUR_HEROS := ["petales", "cathedrale", "racines", "aurore", "sable", "ailes"]
const HALO := preload("res://assets/images/halo.png")

var s: Sorts
var salle: Salle


func _init(so: Sorts) -> void:
	s = so
	salle = so.salle


static func o(el: String, doux: bool = false, k: float = 1.0) -> Dictionary:
	var d := Formes.effet(el, k)
	d["fus"] = true
	if doux:
		d["doux"] = true
	return d


static func _c(el: String) -> Color:
	return Jeu.ELEMENTS[el]["c"]


func _proches(p: Vector2, r: float) -> Array:
	return s.formes.proches(p, r)


func _boum(p: Vector2, r: float, a: Color, b: Color, k: float = 9.0) -> void:
	salle.tremble(k)
	salle.onde.emit(p, 0.7, a.lerp(b, 0.5))
	salle.fxl.halo(p, r * 1.9, Color(a, 0.9), 0.45)
	salle.fxl.etoile(p - Vector2(0, 14), r * 1.7, b.lightened(0.5), 0.35)
	salle.fxl.anneau(p, 8, r * 1.2, b, 0.45, 12)
	salle.fx.eclats(p - Vector2(0, 10), 34, [a, b, Color.WHITE], 250, 0.7, 200)


func _halo_sol(n: Node2D, p: Vector2, r: float, c: Color, f: float) -> void:
	n.draw_texture_rect(HALO, Rect2(p - Vector2(r, r * 0.66), Vector2(r, r * 0.66) * 2.0), false, Color(c, f))


func _boule_l(n: Node2D, p: Vector2, r: float, c: Color, f: float) -> void:
	n.draw_texture_rect(HALO, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(c, f))


# ---------------------------------------------------------------- feu + lumière : Soleil captif

func f_soleil(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("lumiere_cast", -2.0, 0.6)
	if randf() < dt * 40.0:
		var a := randf() * TAU
		salle.fxl.braise(p - Vector2(0, 44) + Vector2.from_angle(a) * 20.0, Vector2.from_angle(a) * 110.0, _c("lumiere"), 0.6)
	if s.bat(d, 0.16): # trois rayons tournent comme une horloge
		for i in 3:
			var a := float(d["t"]) * 2.4 + TAU * i / 3.0
			for e: Ennemi in salle.ennemis.duplicate():
				var q := (e.position - p).rotated(-a)
				if e.pv > 0.0 and q.x > 0.0 and q.x < 120.0 and absf(q.y) < 13.0 + e.r:
					salle.heros.frappe(e, 13.0 * float(d["f"]), (e.position - p).normalized(), 20.0, o("feu", true))
			salle.brulure(p + Vector2.from_angle(a) * randf_range(20, 110), 8.0)
	if float(d["t"]) > 2.65 and not d.has("boum"):
		d["boum"] = true
		Son.joue("feu_boom", -1.0, 0.6)
		_boum(p, 78, _c("feu"), _c("lumiere"))
		salle.zone(p, 78, 48.0 * float(d["f"]), 220, o("lumiere"))


func sol_soleil(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 130, Color(1.0, 0.62, 0.2), 0.9 * fin)
	Sorts.cercle(n, d["p"], 56, Color(1.0, 0.85, 0.5, 0.8 * fin), float(d["t"]) * 2.4, 12)


func lum_soleil(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	var p := (d["p"] as Vector2) - Vector2(0, 14.0 + 30.0 * minf(1.0, t * 2.0))
	for i in 3:
		var a := t * 2.4 + TAU * i / 3.0
		var u := Vector2(cos(a), sin(a))
		var b := (d["p"] as Vector2) + u * 122.0
		var w := u.orthogonal() * 13.0
		n.draw_primitive(PackedVector2Array([p - w * 0.2, p + w * 0.2, b + w, b - w]), PackedColorArray([Color(1, 0.9, 0.6, 0.8 * fin), Color(1, 0.9, 0.6, 0.8 * fin), Color(1, 0.6, 0.2, 0.05), Color(1, 0.6, 0.2, 0.05)]), PackedVector2Array())
	for i in 14:
		var a := t * 1.1 + TAU * i / 14.0
		var l := 25.0 + 6.0 * sin(t * 9.0 + i * 2.0)
		var u := Vector2.from_angle(a)
		n.draw_primitive(PackedVector2Array([p + u.orthogonal() * 4.0 + u * 14.0, p + u * l, p - u.orthogonal() * 4.0 + u * 14.0]), PackedColorArray([Color(1, 0.6, 0.2, fin), Color(1, 0.4, 0.1, 0), Color(1, 0.6, 0.2, fin)]), PackedVector2Array())
	_boule_l(n, p, 52, Color(1.0, 0.7, 0.3), fin)
	n.draw_circle(p, 16.0 * fin, Color("ffd070"))
	n.draw_circle(p, 11.0 * fin, Color("fffbe0"))


# ---------------------------------------------------------------- feu + nature : Brasier sauvage

func f_incendie(d: Dictionary, _dt: float, debut: bool) -> void:
	if debut:
		Son.joue("feu_boom", -3.0, 0.8)
		Son.joue("nature_boom", -4.0)
		d["foyers"] = [[d["p"], 0.0]]
	var t := float(d["t"])
	if s.bat(d, 0.28):
		var l: Array = d["foyers"]
		var src: Vector2 = l[randi() % l.size()][0]
		var viv := _proches(src, 130.0)
		var q := (viv[randi() % viv.size()] as Ennemi).position if not viv.is_empty() and randf() < 0.75 else src + Vector2.from_angle(randf() * TAU) * randf_range(30, 60)
		q = salle.borne(q, 6.0, true)
		if l.size() < 11:
			l.append([q, t])
			salle.fxl.trait_(src - Vector2(0, 8), q - Vector2(0, 8), _c("feu"), 0.3, 5.0)
			s.ajoute({"k": "pic", "m": "ronce", "p": q, "r": 0.0, "h": 34.0, "deg": 0.0, "dur": 1.0, "inc": randf_range(-0.3, 0.3), "el": "nature", "muet": true})
		for y: Array in l:
			salle.zone(y[0], 26.0, 6.5 * float(d["f"]), 0, o("feu", true))
			salle.brulure(y[0], 13.0)


func sol_incendie(n: Node2D, d: Dictionary, fin: float) -> void:
	for y: Array in d.get("foyers", []):
		_halo_sol(n, y[0], 46, _c("feu"), 0.8 * fin)


func lum_incendie(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for y: Array in d.get("foyers", []):
		var m := minf(1.0, (t - float(y[1])) * 4.0) * fin
		for i in 7:
			var x := (i - 3) * 6.0
			var h := (34.0 - absf(x) * 1.0 + 10.0 * sin(t * 13.0 + i * 1.9 + (y[0] as Vector2).x)) * m + 1.0
			var q := (y[0] as Vector2) + Vector2(x, 3.0 - absf(x) * 0.12)
			n.draw_colored_polygon(PackedVector2Array([q + Vector2(-6, 0), q + Vector2(sin(t * 9.0 + i) * 4.0, -h), q + Vector2(6, 0)]), Color([Color("ff5a1c"), Color("ff9a2c"), Color("c8e05a")][i % 3], 0.5 * m))


# ---------------------------------------------------------------- feu + ombre : Soleil noir

func f_soleil_noir(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("ombre_cast", -1.0, 0.6)
	s.aspire(p, 150.0, 130.0, dt)
	if randf() < dt * 70.0:
		var a := randf() * TAU
		var q := Vector2(cos(a), sin(a) * 0.7) * randf_range(60, 120)
		salle.fxl.braise(p + q - Vector2(0, 30), -q * 2.2, [_c("feu"), _c("ombre")][randi() % 2], 0.5)
	if s.bat(d, 0.2):
		salle.zone(p, 50, 8.0 * float(d["f"]), 0, o("ombre", true))
	if float(d["t"]) > 2.0 and not d.has("boum"):
		d["boum"] = true
		Son.joue("lame_boom", 0.0, 0.5)
		_boum(p, 96, _c("ombre"), _c("feu"), 11.0)
		salle.zone(p, 96, 62.0 * float(d["f"]), 260, o("feu"))


func sol_soleil_noir(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 130, _c("ombre"), 0.9 * fin)
	Sorts.cercle(n, d["p"], 64, Color(_c("feu"), 0.7 * fin), -float(d["t"]) * 3.0, 6)


func mat_soleil_noir(n: Node2D, d: Dictionary, _f: float) -> void:
	var t := float(d["t"])
	var r := (30.0 * minf(1.0, t * 2.0) if t < 1.7 else maxf(0.0, 30.0 - (t - 1.7) * 100.0)) * (1.0 + 0.04 * sin(t * 30.0))
	if r > 1.0:
		n.draw_circle((d["p"] as Vector2) - Vector2(0, 34), r, Color("05020a"))


func lum_soleil_noir(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	var p := (d["p"] as Vector2) - Vector2(0, 34)
	var r := 30.0 * minf(1.0, t * 2.0) if t < 1.7 else maxf(0.0, 30.0 - (t - 1.7) * 100.0)
	for i in 22:
		var a := TAU * i / 22.0 + t * 0.8
		var u := Vector2.from_angle(a)
		var l := r + (10.0 + 9.0 * sin(t * 11.0 + i * 2.4)) * minf(1.0, r / 20.0)
		n.draw_primitive(PackedVector2Array([p + u * r + u.orthogonal() * 5.0, p + u * l, p + u * r - u.orthogonal() * 5.0]), PackedColorArray([Color(_c("feu"), fin), Color(_c("ombre"), 0), Color(_c("feu"), fin)]), PackedVector2Array())
	n.draw_arc(p, r + 1.0, 0, TAU, 40, Color(1.0, 0.8, 0.6, 0.9 * fin), 2.4)


# ---------------------------------------------------------------- feu + terre : Volcan

func f_volcan(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("quake", 0.0, 0.7)
		salle.tremble(9.0)
		salle.zone(p, 58, 34.0 * float(d["f"]), 200, o("terre"))
		for i in 9:
			var a := TAU * i / 9.0
			s.ajoute({"k": "pic", "m": "roche", "p": p + Vector2(cos(a), sin(a) * 0.7) * 24.0, "r": 0.0, "h": 34.0, "deg": 0.0, "retard": 0.01 * i, "dur": 3.1, "inc": -cos(a) * 0.55, "el": "terre", "muet": true})
	if randf() < dt * 50.0:
		salle.fxl.braise(p - Vector2(randf_range(-8, 8), 34), Vector2(randf_range(-70, 70), -randf_range(90, 220)), [_c("feu"), Color("ffd860"), Color("ff4a1c")][randi() % 3], 0.9)
	if s.bat(d, 0.2):
		var viv := _proches(p, 150.0)
		var q := (viv[randi() % viv.size()] as Ennemi).position if not viv.is_empty() and randf() < 0.6 else p + Vector2.from_angle(randf() * TAU) * Vector2(1, 0.7) * randf_range(40, 110)
		s.formes.chute(q, "rocher", 17.0 * float(d["f"]), 26.0, "feu", 0.0, 0.9, 110.0)
		s.z[-1]["fus"] = true
		salle.fxl.trait_(p - Vector2(0, 36), p.lerp(q, 0.5) - Vector2(0, 120), _c("feu"), 0.25, 5.0)


func sol_volcan(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 96, Color(1, 0.35, 0.08), fin)


func lum_volcan(n: Node2D, d: Dictionary, fin: float) -> void:
	Objets.pilier(n, (d["p"] as Vector2) - Vector2(0, 22), 15.0, 60.0 + 14.0 * sin(float(d["t"]) * 22.0), Color("ff7a24"), fin)
	_boule_l(n, (d["p"] as Vector2) - Vector2(0, 30), 46, Color(1, 0.45, 0.1), 0.9 * fin)


# ---------------------------------------------------------------- foudre + lumière : Jugement céleste

func f_jugement(d: Dictionary, _dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("rune_glow", -2.0, 0.6)
	if float(d["t"]) > 0.55 and not d.has("boum"):
		d["boum"] = true
		Son.joue("thunder", 0.0, 0.7)
		_boum(p, 74, _c("lumiere"), _c("foudre"), 11.0)
		salle.zone(p, 74, 78.0 * float(d["f"]), 180, o("lumiere"))
		var i := 0
		for e: Ennemi in _proches(p, 260.0):
			s.colonne(e.position, 20.0 * float(d["f"]), 22.0, 0.12 + 0.07 * i)
			i += 1


func sol_jugement(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	_halo_sol(n, d["p"], 140, _c("lumiere"), fin)
	for i in 3:
		Sorts.cercle(n, d["p"], (84.0 - 22.0 * i) * minf(1.0, t * 3.0), Color(_c("foudre" if i % 2 else "lumiere"), 0.8 * fin), t * (1.5 + i) * (1 if i % 2 else -1), 4 + 2 * i)


func lum_jugement(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	if t < 0.55:
		Objets.pilier(n, d["p"], 6.0 + 14.0 * t, 300.0, _c("lumiere"), 0.6)
	else:
		var k := clampf(1.0 - (t - 0.55) / 0.9, 0.0, 1.0)
		Objets.pilier(n, d["p"], 64.0 * (0.3 + 0.7 * k), 330.0, _c("lumiere"), k)
		Objets.pilier(n, d["p"], 26.0 * k, 330.0, Color.WHITE, k * fin)


# ---------------------------------------------------------------- foudre + nature : Arbre-foudre

func f_arbre_foudre(d: Dictionary, _dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("nature_boom", -1.0, 0.7)
		Son.joue("thunder", -5.0, 1.2)
		salle.tremble(6.0)
	if s.bat(d, 0.24):
		var cime := p - Vector2(randf_range(-26, 26), randf_range(52, 84))
		var viv := _proches(p, 150.0)
		for i in 2:
			var q := (viv[randi() % viv.size()] as Ennemi).position if not viv.is_empty() else p + Vector2.from_angle(randf() * TAU) * Vector2(90, 60)
			salle.fxl.foudre([cime, q - Vector2(0, 8)], Color("d8ff6a"))
			salle.zone(q, 18.0, 13.0 * float(d["f"]), 30.0, o("foudre", true).merged({"poison": 5.0}))
			salle.fxl.halo(q, 30, Color("d8ff6a"), 0.2)
		Son.joue("foudre_hit", -11.0, 1.2)


func mat_arbre_foudre(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	_branche(n, d["p"], -PI / 2, 34.0 * minf(1.0, t * 4.0), 7.0, 4, float(d["g"]), Color(Color("241430"), fin), 3.0)
	_branche(n, d["p"], -PI / 2, 34.0 * minf(1.0, t * 4.0), 7.0, 4, float(d["g"]), Color(Color("4a7a4a"), fin), 0.0)


func lum_arbre_foudre(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	_branche(n, d["p"], -PI / 2, 34.0 * minf(1.0, t * 4.0), 3.0, 4, float(d["g"]), Color(Color("e8ff8a"), (0.5 + 0.5 * absf(sin(t * 23.0))) * fin), 0.0)
	_boule_l(n, (d["p"] as Vector2) - Vector2(0, 66), 66, Color("b8e84a"), 0.7 * fin)


func _branche(n: Node2D, p: Vector2, a: float, l: float, w: float, reste: int, g: float, c: Color, plus: float) -> void:
	var q := p + Vector2.from_angle(a) * l
	n.draw_line(p, q, c, w + plus)
	if reste > 0:
		for i in 2:
			_branche(n, q, a + (i * 2 - 1) * (0.42 + 0.16 * sin(g + reste * 3.0 + i)), l * (0.72 + 0.08 * sin(g * 3.0 + reste + i * 2.0)), w * 0.66, reste - 1, g + 1.7 * i + 0.4, c, plus)


# ---------------------------------------------------------------- foudre + ombre : Orage du néant

func f_orage_neant(d: Dictionary, _dt: float, debut: bool) -> void:
	if debut:
		Son.joue("thunder", -1.0, 0.6)
		Son.joue("ombre_cast", -3.0, 0.8)
	if s.bat(d, 0.32): # une chaîne relie tous les ennemis, et tous paient
		var l := _proches(d["p"], 230.0)
		if l.is_empty():
			return
		var pts: Array = [(d["p"] as Vector2) - Vector2(0, 60)]
		for e: Ennemi in l:
			pts.append(e.position - Vector2(0, 10))
		if l.size() > 1:
			pts.append((l[0] as Ennemi).position - Vector2(0, 10))
		salle.fxl.foudre(pts, Color("b070ff"))
		Son.joue("foudre_hit", -9.0, 0.7)
		for e: Ennemi in l:
			salle.heros.frappe(e, (10.0 + 1.6 * minf(6.0, l.size())) * float(d["f"]), Vector2.ZERO, 0.0, o("ombre", true).merged({"sonne": 0.1}))
			salle.fxl.halo(e.position - Vector2(0, 8), 34, _c("ombre"), 0.22)


func sol_orage_neant(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 170, Color(0.4, 0.2, 0.8), 0.7 * fin)
	Sorts.cercle(n, d["p"], 40, Color(_c("ombre"), 0.8 * fin), float(d["t"]) * 5.0, 3)


func mat_orage_neant(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for i in 7:
		var a := i * 0.9 + t * 0.7
		n.draw_circle((d["p"] as Vector2) - Vector2(0, 66) + Vector2(cos(a) * 26.0, sin(a * 1.7) * 7.0), (13.0 + 3.0 * sin(i * 2.0)) * minf(1.0, t * 5.0), Color(Color("1c1034"), 0.75 * fin))


# ---------------------------------------------------------------- foudre + terre : Champ magnétique

func f_aimant(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("quake", -3.0, 1.2)
		Son.joue("arcane_cast", -4.0, 0.6)
	s.aspire(p, 170.0, 150.0 if float(d["t"]) < 1.5 else 0.0, dt)
	if float(d["t"]) < 1.6 and s.bat(d, 0.18):
		var a := randf() * TAU
		salle.fxl.foudre([p + Vector2(cos(a) * 46, sin(a) * 24 - 60), p + Vector2(cos(a + 2) * 46, sin(a + 2) * 24 - 60)], _c("foudre"), false, 0.16)
		salle.zone(p, 60, 6.0 * float(d["f"]), 0, o("foudre", true))
	if float(d["t"]) > 1.7 and not d.has("boum"):
		d["boum"] = true
		Son.joue("quake", 1.0, 0.7)
		_boum(p, 92, _c("terre"), _c("foudre"), 11.0)
		salle.brulure(p, 34.0)
		salle.zone(p, 92, 74.0 * float(d["f"]), 120, o("terre", false, 3.0))


func sol_aimant(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 120, _c("foudre"), 0.6 * fin)
	for i in 3:
		var r := fmod(1.0 - float(d["t"]) * 0.9 + i / 3.0, 1.0) * 110.0
		n.draw_set_transform(d["p"], 0.0, Sorts.P72)
		n.draw_arc(Vector2.ZERO, maxf(1.0, r), 0, TAU, 30, Color(_c("foudre"), 0.5 * fin), 2.0)
		n.draw_set_transform(Vector2.ZERO)


func mat_aimant(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for i in 9:
		var a := t * 2.2 + TAU * i / 9.0
		var haut := 64.0 * minf(1.0, t * 2.0) if t < 1.55 else maxf(0.0, 64.0 - (t - 1.55) * 460.0)
		var r := 46.0 if t < 1.55 else 46.0 + (t - 1.55) * 60.0
		Objets.trace(n, "rocher", (d["p"] as Vector2) + Vector2(cos(a) * r, sin(a) * r * 0.55 - haut), t * 3.0 + i, 0.9 + 0.25 * sin(i * 2.0), _c("terre"), fin)


# ---------------------------------------------------------------- givre + lumière : Aurore boréale

func f_aurore(d: Dictionary, _dt: float, debut: bool) -> void:
	d["p"] = (d["p"] as Vector2).lerp(salle.heros.position, 0.05)
	if debut:
		Son.joue("astral_cast", -1.0, 0.7)
	if s.bat(d, 0.4):
		salle.zone(d["p"], 128, 9.5 * float(d["f"]), 0, o("givre", true))
		salle.heros.soigne(1.0)


func sol_aurore(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 190, Color(0.3, 0.9, 0.75), 0.65 * fin)


func lum_aurore(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for v in 3:
		var pts := PackedVector2Array()
		var cols := PackedColorArray()
		for i in 25:
			var x := -150.0 + i * 12.5
			var y := sin(x * 0.026 + t * (1.2 + 0.3 * v) + v * 2.0) * 16.0 - 34.0 - 22.0 * v
			var c: Color = [Color("5affb0"), Color("6ad0ff"), Color("c080ff")][v]
			var h := 66.0 + 16.0 * sin(x * 0.05 - t * 2.0 + v)
			var q := (d["p"] as Vector2) + Vector2(x, y)
			if i > 0:
				var f0 := fin * minf(1.0, t * 2.0) * (1.0 - absf(x) / 160.0)
				n.draw_primitive(PackedVector2Array([pts[-1], q, q - Vector2(0, h), pts[-1] - Vector2(0, h)]), PackedColorArray([Color(c, 0.65 * f0), Color(c, 0.65 * f0), Color(c, 0), Color(c, 0)]), PackedVector2Array())
			pts.append(q)
			cols.append(c)


# ---------------------------------------------------------------- givre + nature : Jardin d'hiver

func f_jardin(d: Dictionary, _dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("givre_cast", -2.0, 1.2)
		Son.joue("nature_cast", -4.0, 1.3)
		d["fleurs"] = []
	var l: Array = d["fleurs"]
	var t := float(d["t"])
	if l.size() < 13 and s.bat(d, 0.07):
		var i := l.size()
		l.append([salle.borne(p + Vector2.from_angle(i * 2.4) * Vector2(1, 0.7) * sqrt(i) * 24.0, 4.0, true), t, false])
		Son.joue("rune_glow", -18.0, 1.0 + 0.07 * i)
	for i in l.size():
		if not l[i][2] and t > 1.35 + i * 0.07:
			l[i][2] = true
			var q: Vector2 = l[i][0]
			salle.fx.eclats(q - Vector2(0, 10), 9, [Color.WHITE, _c("givre"), _c("nature")], 160, 0.5, 160)
			salle.fxl.halo(q - Vector2(0, 8), 40, _c("givre"), 0.25)
			salle.fxl.anneau(q, 4, 32, _c("givre"), 0.3, 6)
			salle.tremble(2.4)
			Son.joue("givre_hit", -11.0, 0.8 + 0.05 * i)
			salle.zone(q, 30.0, 19.0 * float(d["f"]), 40, o("givre", true).merged({"poison": 5.0}))


func mat_jardin(n: Node2D, d: Dictionary, _f: float) -> void:
	var t := float(d["t"])
	for y: Array in d.get("fleurs", []):
		if y[2]:
			continue
		var m := minf(1.0, (t - float(y[1])) * 5.0)
		var q := (y[0] as Vector2)
		n.draw_line(q, q - Vector2(0, 13 * m), Color("2e6a3c"), 2.6)
		for i in 6:
			Objets.trace(n, "petale", q - Vector2(0, 14 * m) + Vector2.from_angle(TAU * i / 6.0 + t * 0.6) * Vector2(1, 0.75) * 6.0 * m, TAU * i / 6.0 + t * 0.6, 0.75 * m + 0.01, _c("givre"))
		n.draw_circle(q - Vector2(0, 14 * m), 3.0 * m, Color("ffe08a"))


# ---------------------------------------------------------------- givre + ombre : Nuit éternelle

func f_nuit(d: Dictionary, dt: float, debut: bool) -> void:
	if debut:
		Son.joue("ombre_cast", 0.0, 0.5)
		salle.ralentit(0.5)
	salle.assombrit(0.95, 0.2)
	for e in salle.ennemis:
		if float(d["t"]) < 2.4:
			e.etourdit(0.12)
			e.givre = maxf(e.givre, 0.3)
	for q in salle.tirs:
		if not bool(q["ami"]):
			q["p"] = (q["p"] as Vector2) - (q["v"] as Vector2) * dt * 0.92
	if float(d["t"]) > 2.4 and not d.has("boum"):
		d["boum"] = true
		Son.joue("barrier_break", 0.0, 0.7)
		salle.tremble(10.0)
		for e: Ennemi in salle.ennemis.duplicate():
			if e.pv > 0.0:
				salle.fxl.trait_(e.position + Vector2(-40, -46), e.position + Vector2(40, 26), _c("givre").lightened(0.5), 0.35, 8.0)
				salle.fxl.trait_(e.position + Vector2(40, -46), e.position + Vector2(-40, 26), _c("ombre").lightened(0.4), 0.35, 8.0)
				salle.heros.frappe(e, 58.0 * float(d["f"]), Vector2.ZERO, 0.0, o("ombre"))


func lum_nuit(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	var c := salle.cam_pos
	for i in 46: # la neige s'est arrêtée en l'air
		var q := c + Vector2(fmod(i * 97.3, 480.0) - 240.0, fmod(i * 53.7, 270.0) - 135.0 + sin(t + i) * 1.5)
		n.draw_circle(q, 1.0 + (i % 3) * 0.5, Color(0.8, 0.9, 1.0, (0.35 + 0.3 * sin(t * 2.0 + i)) * fin))
	var l := c + Vector2(150, -92)
	_boule_l(n, l, 60, Color(0.6, 0.65, 1.0), 0.8 * fin)
	n.draw_circle(l, 17.0, Color(0.92, 0.95, 1.0, fin))
	n.draw_arc(l, 17.0, 0.6, 2.6, 14, Color(0.6, 0.5, 1.0, fin), 4.0)


# ---------------------------------------------------------------- givre + terre : Avalanche

func f_avalanche(d: Dictionary, dt: float, debut: bool) -> void:
	var u: Vector2 = d["s"]
	if debut:
		Son.joue("quake", 0.0, 0.8)
		var e := salle.vise(salle.heros.position, u, 240.0)
		if e != null:
			u = (e.position - salle.heros.position).normalized()
		d["s"] = u
		d["blocs"] = []
		for i in 7:
			d["blocs"].append([salle.heros.position - u * (30.0 + 16.0 * (i % 3)) + u.orthogonal() * (i - 3) * 22.0, randf_range(0.8, 1.6), {}])
	salle.tremble(4.0, u)
	for y: Array in d["blocs"]:
		var q: Vector2 = (y[0] as Vector2) + u * (210.0 + 30.0 * float(y[1])) * dt
		y[0] = q
		if randf() < dt * 26.0:
			salle.fx.fumee(q + Vector2(randf_range(-8, 8), 4), -u * 30.0, randf_range(6, 11), 0.6)
		for e: Ennemi in salle.ennemis.duplicate():
			if e.pv > 0.0 and not (y[2] as Dictionary).has(e) and e.position.distance_to(q) < e.r + 15.0 * float(y[1]):
				y[2][e] = true
				salle.heros.frappe(e, 25.0 * float(d["f"]), u, 200.0, o("givre", true).merged({"sonne": 0.5}))


func mat_avalanche(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for y: Array in d.get("blocs", []):
		var q := (y[0] as Vector2) - Vector2(0, 12.0 * float(y[1]) + 5.0 * absf(sin(t * 9.0 + float(y[1]) * 9.0)))
		Objets.trace(n, "rocher", q, t * 8.0, 1.5 * float(y[1]), _c("givre"), fin)


# ---------------------------------------------------------------- lumière + nature : Printemps éternel

func f_printemps(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("soin_cast", 0.0, 0.8)
		Son.joue("nature_boom", -3.0, 1.2)
		_boum(p, 60, _c("nature"), _c("lumiere"), 5.0)
	if randf() < dt * 30.0:
		var a := randf() * TAU
		salle.fxl.braise(p + Vector2(cos(a), sin(a) * 0.7) * 96.0 * sqrt(randf()), Vector2(randf_range(-20, 20), -40), [_c("nature"), Color("ff9ad0"), _c("lumiere")][randi() % 3], 1.0)
	if s.bat(d, 0.36):
		salle.zone(p, 98, 8.5 * float(d["f"]), 0, o("nature", true))
		if salle.heros.position.distance_to(p) < 104.0:
			salle.heros.soigne(2.0)


func sol_printemps(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 145, Color(0.5, 0.95, 0.4), 0.8 * fin)
	Sorts.cercle(n, d["p"], 100, Color(_c("lumiere"), 0.6 * fin), float(d["t"]) * 0.5, 5)


func mat_printemps(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for i in 26:
		var m := clampf(t * 3.0 - i * 0.05, 0.0, 1.0) * fin
		if m <= 0.0:
			continue
		var q := (d["p"] as Vector2) + Vector2.from_angle(i * 2.4) * Vector2(1, 0.68) * sqrt(i / 26.0) * 94.0
		var b := sin(t * 2.4 + i) * 2.0
		n.draw_line(q, q + Vector2(b, -9 * m), Color("3a8a48"), 1.8)
		for j in 5:
			n.draw_circle(q + Vector2(b, -10 * m) + Vector2.from_angle(TAU * j / 5.0) * 3.0 * m, 2.0 * m, [Color("ff9ad0"), Color("fff0f8"), Color("ffd84a"), Color("c0a0ff")][i % 4])
		n.draw_circle(q + Vector2(b, -10 * m), 1.6 * m, Color("fff6a0"))


# ---------------------------------------------------------------- lumière + ombre : Éclipse

func f_eclipse(d: Dictionary, _dt: float, debut: bool) -> void:
	var t := float(d["t"])
	if debut:
		Son.joue("ombre_cast", 0.0, 0.7)
		Son.joue("lumiere_cast", -2.0, 0.6)
	salle.assombrit(0.9, 0.2)
	if t > 1.5 and not d.has("boum"):
		d["boum"] = true
		Son.joue("ultimate", 0.0, 0.8)
		salle.tremble(12.0)
		salle.fige_un_peu(0.1)
		salle.onde.emit(salle.heros.position, 1.0, Color("fff0d0"))
		for e: Ennemi in salle.ennemis.duplicate():
			if e.pv > 0.0:
				salle.fxl.etoile(e.position - Vector2(0, 12), 80, Color("fff0d0"), 0.4)
				salle.heros.frappe(e, 88.0 * float(d["f"]), Vector2.ZERO, 0.0, o("lumiere"))
				e.etourdit(0.8)


func lum_eclipse(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	var c := salle.cam_pos - Vector2(0, 74)
	var r := 34.0
	var ecl := clampf(t / 1.5, 0.0, 1.0)
	_boule_l(n, c, 110, Color(1.0, 0.85, 0.6), (0.4 + 0.6 * ecl) * fin)
	n.draw_circle(c, r, Color(1.0, 0.93, 0.75, fin * (1.0 - ecl)))
	for i in 30:
		var u := Vector2.from_angle(TAU * i / 30.0 + t * 0.1)
		var l := r + (16.0 + 60.0 * float(d.has("boum")) + 9.0 * sin(i * 3.1 + t * 5.0)) * ecl
		n.draw_primitive(PackedVector2Array([c + u * r + u.orthogonal() * 3.4, c + u * l, c + u * r - u.orthogonal() * 3.4]), PackedColorArray([Color(1, 0.95, 0.8, ecl * fin), Color(0.8, 0.6, 1.0, 0), Color(1, 0.95, 0.8, ecl * fin)]), PackedVector2Array())
	n.draw_arc(c, r, 0, TAU, 44, Color(1, 1, 1, ecl * fin), 2.6)


func mat_eclipse(n: Node2D, d: Dictionary, fin: float) -> void:
	var ecl := clampf(float(d["t"]) / 1.5, 0.0, 1.0)
	n.draw_circle(salle.cam_pos - Vector2(0, 74) + Vector2(80.0 * (1.0 - ecl), -20.0 * (1.0 - ecl)), 33.0, Color(Color("06030e"), fin * minf(1.0, ecl * 3.0)))


# ---------------------------------------------------------------- lumière + terre : Cathédrale

func f_cathedrale(d: Dictionary, _dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("shield_up", 0.0, 0.7)
		Son.joue("quake", -4.0, 1.1)
		salle.heros.bouclier += 16.0
		_boum(p, 70, _c("terre"), _c("lumiere"), 7.0)
		for i in 10:
			var a := TAU * i / 10.0
			s.ajoute({"k": "pic", "m": "lumiere", "p": p + Vector2(cos(a), sin(a) * 0.68) * 78.0, "r": 18.0, "h": 46.0, "deg": 26.0 * float(d["f"]), "retard": 0.03 * i, "dur": 3.3, "inc": 0.0, "el": "lumiere", "muet": i % 3 > 0})
	var dedans := salle.heros.position.distance_to(p) < 80.0
	if dedans:
		salle.heros.abri = 0.15
	for q in salle.tirs:
		if not bool(q["ami"]) and (q["p"] as Vector2).distance_to(p) < 80.0:
			q["t"] = 99.0
	if s.bat(d, 0.5):
		salle.zone(p, 82, 11.0 * float(d["f"]), 90, o("lumiere", true))


func sol_cathedrale(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 130, _c("lumiere"), 0.8 * fin)
	for i in 8: # rosace
		var u := Vector2.from_angle(TAU * i / 8.0 + float(d["t"]) * 0.2)
		n.draw_set_transform(d["p"], 0.0, Sorts.P72)
		n.draw_arc(u * 36.0, 34.0, 0, TAU, 24, Color([_c("lumiere"), Color("ff9a8a"), Color("8ac0ff")][i % 3], 0.5 * fin), 1.6)
		n.draw_set_transform(Vector2.ZERO)


func lum_cathedrale(n: Node2D, d: Dictionary, fin: float) -> void:
	for i in 10:
		var a := TAU * i / 10.0
		Objets.pilier(n, (d["p"] as Vector2) + Vector2(cos(a), sin(a) * 0.68) * 78.0, 11.0, 110.0, _c("lumiere"), 0.8 * fin * minf(1.0, float(d["t"]) * 3.0))


# ---------------------------------------------------------------- lumière + vent : Ailes de l'aube

func f_ailes(d: Dictionary, _dt: float, debut: bool) -> void:
	d["p"] = salle.heros.position
	if debut:
		Son.joue("astral_cast", 0.0, 1.1)
	if s.bat(d, 0.075) and float(d["t"]) < 2.4:
		var c := 1.0 if int(float(d["t"]) / 0.075) % 2 else -1.0
		var p := salle.heros.position + Vector2(c * randf_range(10, 34), -randf_range(4, 30))
		s.ajoute({"k": "ame", "p": p, "s": Vector2(c, -0.5).normalized(), "v": 170.0, "r": 6.0, "deg": 9.5 * float(d["f"]), "dur": 2.0, "el": "lumiere", "c": _c("lumiere"), "obj": "plume"})


func lum_ailes(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	var p := salle.heros.position - Vector2(0, 17)
	var ouv := minf(1.0, t * 4.0) * fin
	for c: float in [-1.0, 1.0]:
		for i in 9:
			var a := -0.75 + i * 0.17 + sin(t * 5.0) * 0.12
			var l := (58.0 - i * 3.6) * ouv
			var u := Vector2(cos(a) * c, sin(a))
			var w := u.orthogonal() * 5.2
			n.draw_primitive(PackedVector2Array([p, p + u * l * 0.7 + w, p + u * l, p + u * l * 0.7 - w]), PackedColorArray([Color(1, 0.95, 0.75, 0.55 * fin), Color(1, 0.85, 0.5, 0.5 * fin), Color(1, 1, 1, 0.75 * fin), Color(1, 0.85, 0.5, 0.5 * fin)]), PackedVector2Array())
	_boule_l(n, p, 60, _c("lumiere"), 0.5 * fin)


# ---------------------------------------------------------------- nature + ombre : Floraison funeste

func f_funeste(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("nature_boom", 0.0, 0.5)
	if randf() < dt * 34.0:
		var a := randf() * TAU
		salle.fx.fumee_c(p + Vector2(cos(a), sin(a) * 0.7) * 90.0 * sqrt(randf()), Vector2(randf_range(-10, 10), -14), randf_range(9, 18), 1.2, Color("8a4ad0") if randf() < 0.5 else Color("6ab04a"))
	if s.bat(d, 0.34):
		var faim := 1.0 + 0.06 * float(d.get("mange", 0))
		d["mange"] = int(d.get("mange", 0)) + salle.zone(p, 90, 8.0 * float(d["f"]) * faim, 0, o("nature", true, 1.6).merged({"drain": 0.05}, true))
		s.aspire(p, 100, 300, 0.05)


func mat_funeste(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	var m := minf(1.0, t * 3.0) * fin
	var p: Vector2 = d["p"]
	var gueule := 0.35 + 0.3 * absf(sin(t * 6.0))
	for i in 9:
		var a := TAU * i / 9.0
		var u := Vector2(cos(a), sin(a) * 0.6)
		Objets.trace(n, "petale", p + u * 26.0 * m - Vector2(0, 6), atan2(u.y, u.x), 2.6 * m + 0.01, Color("8a3ad0") if i % 2 else Color("b04ae0"))
	n.draw_set_transform(p - Vector2(0, 8), 0.0, Vector2(1, 0.7))
	n.draw_circle(Vector2.ZERO, 16.0 * m, Color("1a0a24"))
	n.draw_circle(Vector2.ZERO, 12.0 * m * gueule, Color("d8ff6a"))
	n.draw_set_transform(Vector2.ZERO)
	if m < 0.3: # dents trop petites pour être tracées
		return
	for i in 12:
		var a := TAU * i / 12.0
		var q := p - Vector2(0, 8) + Vector2(cos(a), sin(a) * 0.7) * 16.0 * m
		var base := (p - Vector2(0, 8) - q).normalized().orthogonal() * 2.0
		n.draw_colored_polygon(PackedVector2Array([q - base, q + (p - Vector2(0, 8) - q) * 0.5, q + base]), Color("fff6e0", fin))


func sol_funeste(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 135, Color(0.5, 0.3, 0.8), 0.8 * fin)


# ---------------------------------------------------------------- nature + terre : Racines du monde

func f_racines(d: Dictionary, _dt: float, debut: bool) -> void:
	if debut:
		Son.joue("quake", 0.0, 0.7)
		Son.joue("nature_boom", -2.0, 0.8)
		salle.tremble(8.0)
		for i in 7:
			var a := TAU * i / 7.0 + float(d["g"])
			for j in 7:
				var an := a + sin(j * 0.9 + i) * 0.35
				s.ajoute({"k": "pic", "m": "ronce" if (i + j) % 3 else "roche", "p": salle.borne((d["p"] as Vector2) + Vector2(cos(an), sin(an) * 0.75) * (24.0 + 20.0 * j), 3.0, true), "r": 17.0, "h": 30.0 - 2.0 * j, "deg": 30.0 * float(d["f"]), "retard": 0.055 * j, "dur": 1.9, "inc": cos(an) * 0.4, "el": "nature", "muet": j % 3 > 0 or i % 2 > 0})
	if s.bat(d, 0.3) and float(d["t"]) < 1.8:
		for e: Ennemi in _proches(d["p"], 160.0):
			e.etourdit(0.35)
		salle.zone(d["p"], 160, 3.0 * float(d["f"]), 0, o("nature", true))


func sol_racines(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 190, _c("nature"), 0.55 * fin)
	Sorts.cercle(n, d["p"], 30.0 + 130.0 * minf(1.0, float(d["t"]) * 2.4), Color(_c("nature"), 0.6 * fin), float(d["t"]), 7)


# ---------------------------------------------------------------- nature + vent : Tempête de pétales

func f_petales(d: Dictionary, dt: float, debut: bool) -> void:
	d["p"] = salle.heros.position
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("wave_swoosh", 0.0, 1.1)
	for q in salle.tirs:
		if not bool(q["ami"]) and (q["p"] as Vector2).distance_to(p) < 76.0:
			q["t"] = 99.0
	if s.bat(d, 0.17):
		salle.zone(p, 78, 8.5 * float(d["f"]), 30, o("nature", true))
	if randf() < dt * 8.0:
		Son.joue("sw_air", -14.0, 1.3)


func mat_petales(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for i in 34:
		var r := 26.0 + 52.0 * fmod(i * 0.377, 1.0)
		var a := i * 2.4 + t * (7.0 - r * 0.045)
		var h := 6.0 + 34.0 * fmod(i * 0.618 + t * 0.4, 1.0)
		Objets.trace(n, "petale", (d["p"] as Vector2) + Vector2(cos(a) * r, sin(a) * r * 0.62 - h), a + PI * 0.5 + 0.4, 0.62 + 0.2 * sin(i), [Color("ff7ab8"), Color("ffb0d8"), Color("8ad06a")][i % 3], fin * minf(1.0, t * 5.0))


func sol_petales(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 110, Color(0.95, 0.5, 0.75), 0.6 * fin)


# ---------------------------------------------------------------- ombre + terre : Gouffre

func f_gouffre(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("quake", 0.0, 0.6)
		Son.joue("ombre_cast", -2.0, 0.7)
	s.aspire(p, 140, 115, dt)
	salle.tremble(2.0)
	if s.bat(d, 0.22):
		for e: Ennemi in _proches(p, 58.0):
			e.etourdit(0.25)
		salle.zone(p, 58, 9.0 * float(d["f"]), 0, o("ombre", true))
	if float(d["t"]) > 2.2 and not d.has("boum"):
		d["boum"] = true
		Son.joue("quake", 1.0, 1.1)
		_boum(p, 72, _c("ombre"), _c("terre"), 10.0)
		salle.zone(p, 76, 50.0 * float(d["f"]), 160, o("terre", false, 2.0))


func mat_gouffre(n: Node2D, d: Dictionary, _f: float) -> void:
	var t := float(d["t"])
	var m := minf(1.0, t * 3.0) if t < 2.2 else maxf(0.0, 1.0 - (t - 2.2) * 8.0)
	if m <= 0.0:
		return
	var p: Vector2 = d["p"]
	var bord := PackedVector2Array()
	var trou := PackedVector2Array()
	for i in 18:
		var a := TAU * i / 18.0
		var r := (54.0 + 9.0 * sin(i * 2.7 + float(d["g"]))) * m
		bord.append(p + Vector2(cos(a) * (r + 5.0), sin(a) * (r + 5.0) * 0.6))
		trou.append(p + Vector2(cos(a) * r, sin(a) * r * 0.6 + 3.0))
	n.draw_colored_polygon(bord, Color("5a4038"))
	n.draw_colored_polygon(trou, Color("07030c"))
	for i in 8: # des mains sortent du trou
		var a := TAU * i / 8.0 + 0.3
		var q := p + Vector2(cos(a) * 38.0, sin(a) * 21.0) * m
		var h := (17.0 + 6.0 * sin(t * 7.0 + i * 2.0)) * m
		var x := sin(t * 5.0 + i) * 3.0
		n.draw_line(q, q + Vector2(x, -h), Color("0e0618"), 6.0)
		n.draw_line(q, q + Vector2(x, -h), Color("7a4ac0"), 3.4)
		for j in 4:
			n.draw_line(q + Vector2(x, -h), q + Vector2(x + (j - 1.5) * 3.0, -h - 6.0), Color("a878e8"), 1.8)


func sol_gouffre(n: Node2D, d: Dictionary, fin: float) -> void:
	_halo_sol(n, d["p"], 125, _c("ombre"), 0.8 * fin)


# ---------------------------------------------------------------- ombre + vent : Nuée de corbeaux

func f_corbeaux(d: Dictionary, dt: float, debut: bool) -> void:
	if debut:
		Son.joue("wave_swoosh", -1.0, 0.7)
		d["v"] = []
		for i in 14:
			d["v"].append({"p": salle.heros.position + Vector2.from_angle(TAU * i / 14.0) * 20.0, "s": Vector2.from_angle(TAU * i / 14.0), "a": 0.03 * i})
	for y: Dictionary in d["v"]:
		var q: Vector2 = y["p"]
		var u: Vector2 = y["s"]
		y["a"] = float(y["a"]) - dt
		var l := _proches(q, 330.0)
		if float(y["a"]) <= 0.0 and not l.is_empty():
			var e: Ennemi = l[(d["v"] as Array).find(y) % l.size()]
			u = u.slerp((e.position - q).normalized(), minf(1.0, dt * 7.0))
			if e.position.distance_to(q) < e.r + 8.0:
				salle.heros.frappe(e, 10.5 * float(d["f"]), u, 20.0, o("ombre", true))
				salle.fx.eclats(q - Vector2(0, 10), 4, [Color("241a3a"), _c("ombre")], 90, 0.5, 60)
				y["a"] = 0.45
				u = u.rotated(randf_range(-0.9, 0.9))
		else:
			u = u.rotated(dt * 2.4)
		y["s"] = u
		y["p"] = q + u * 235.0 * dt


func mat_corbeaux(n: Node2D, d: Dictionary, fin: float) -> void:
	for y: Dictionary in d.get("v", []):
		Objets.trace(n, "corbeau", (y["p"] as Vector2) - Vector2(0, 16), (y["s"] as Vector2).angle(), 1.0, _c("ombre"), fin)


func sol_corbeaux(n: Node2D, d: Dictionary, fin: float) -> void:
	for y: Dictionary in d.get("v", []):
		_halo_sol(n, y["p"], 14, _c("ombre"), 0.6 * fin)


# ---------------------------------------------------------------- terre + vent : Tempête de sable

func f_sable(d: Dictionary, dt: float, debut: bool) -> void:
	d["p"] = (d["p"] as Vector2).lerp(salle.heros.position, minf(1.0, dt * 4.0))
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("wave_swoosh", 0.0, 0.5)
		Son.joue("quake", -6.0, 1.3)
	for q in salle.tirs:
		if not bool(q["ami"]) and (q["p"] as Vector2).distance_to(p) < 96.0:
			q["t"] = 99.0
	if randf() < dt * 60.0:
		var a := randf() * TAU
		var r := randf_range(40, 100)
		salle.fx.fumee_c(p + Vector2(cos(a) * r, sin(a) * r * 0.62 - randf() * 20.0), Vector2(-sin(a), cos(a) * 0.62) * 170.0, randf_range(6, 13), 0.5, Color("d8b078"))
	if s.bat(d, 0.2):
		for e: Ennemi in _proches(p, 100.0):
			e.position += (e.position - p).orthogonal().normalized() * 7.0 * (0.3 if e.lourd() else 1.0)
		salle.zone(p, 100, 8.6 * float(d["f"]), 0, o("terre", true, 0.4))


func mat_sable(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for i in 11:
		var r := 50.0 + 40.0 * fmod(i * 0.41, 1.0)
		var a := i * 2.1 + t * 6.0
		Objets.trace(n, "rocher", (d["p"] as Vector2) + Vector2(cos(a) * r, sin(a) * r * 0.62 - 10.0 - 16.0 * absf(sin(i * 1.7 + t * 2.0))), t * 7.0 + i, 0.55 + 0.3 * fmod(i * 0.7, 1.0), _c("terre"), fin)


func lum_sable(n: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for i in 8:
		n.draw_set_transform((d["p"] as Vector2) - Vector2(0, 4 + i * 7), 0.0, Sorts.P72)
		var a := t * (6.4 - 0.4 * i) + i * 1.3
		n.draw_arc(Vector2.ZERO, 98.0 - 4.0 * i, a, a + 2.4, 28, Color(Color("d8a860"), 0.26 * fin), 7.0)
	n.draw_set_transform(Vector2.ZERO)
