class_name Sorts
extends Node2D
## Runes du grimoire et leurs fusions : dégâts, durée, et mise en scène. Trois couches de dessin : au sol (lumière),
## par-dessus les personnages (matière), puis la lumière.

const ORDRE := ["feu", "givre", "foudre", "vent"] ## haut, droite, bas, gauche de la roue
const RUNES := {
	"feu": {"nom": "Vague ardente", "c": Color("ff8a3a"), "c2": Color("ffe08a"), "icone": "brasier", "cd": 3.2},
	"givre": {"nom": "Éclats de givre", "c": Color("7fd0ff"), "c2": Color("e8fbff"), "icone": "eclat_givre", "cd": 3.6},
	"foudre": {"nom": "Fente-éclair", "c": Color("ffe25a"), "c2": Color("fffbd0"), "icone": "fente", "cd": 4.0},
	"vent": {"nom": "Moulinet", "c": Color("7af0c0"), "c2": Color("e0fff2"), "icone": "moulinet", "cd": 6.0},
}
const FUSIONS := {
	"feu+vent": ["Tornade de flammes", "tornade"], "feu+givre": ["Choc de vapeur", "vapeur"], "feu+foudre": ["Nova de plasma", "plasma"],
	"givre+vent": ["Blizzard", "blizzard"], "foudre+vent": ["Œil de l'orage", "oeil"], "foudre+givre": ["Prison de cristal", "prison"],
}
const FENETRE := 1.0 ## deux runes différentes lancées dans ce délai fusionnent

var salle: Salle
var sol: Node2D
var matiere: Node2D
var z: Array[Dictionary] = [] ## sorts en cours
var derniere := ""
var der_n := 0
var der_t := 9.0
var fusions := 0
var _t := 0.0


func _init() -> void:
	var a := CanvasItemMaterial.new()
	a.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	material = a
	sol = Node2D.new()
	sol.material = a
	sol.draw.connect(_dessine_sol)
	matiere = Node2D.new()
	matiere.draw.connect(_dessine_matiere)
	if Jeu.hd:
		texture_filter = TEXTURE_FILTER_LINEAR
		sol.texture_filter = TEXTURE_FILTER_LINEAR


func _ajoute(d: Dictionary) -> void:
	d["t"] = 0.0
	d["tic"] = 0.0
	z.append(d)


func vide() -> void:
	z.clear()


# ---------------------------------------------------------------- lancers

func vague(p: Vector2, s: Vector2, n: int) -> void:
	_ajoute({"k": "vague", "p": p + s * 14.0, "s": s, "v": [250.0, 270.0, 290.0][n], "r": [16.0, 26.0, 42.0][n], "deg": [17.0, 30.0, 52.0][n], "n": n, "dur": [0.5, 0.62, 0.8][n], "touches": {}})
	Son.joue("feu_boom" if n == 2 else "feu_hit", -5.0, 1.2 - 0.2 * n)
	salle.fxl.halo(p + s * 16.0 - Vector2(0, 8), 40 + 24 * n, Color(1.0, 0.5, 0.15), 0.3)
	salle.fx.eclats(p + s * 14.0 - Vector2(0, 8), 8 + 8 * n, [Color("ff9a4a"), Color("ffe08a"), Color("d8402a")], 150, 0.45, -30, s.angle(), 0.9)


func givre(p: Vector2, s: Vector2, n: int) -> void:
	Son.joue("givre_cast", -5.0, 1.2 - 0.15 * n)
	salle.fxl.halo(p + s * 14.0 - Vector2(0, 8), 40 + 20 * n, Color(0.3, 0.7, 1.0), 0.3)
	if n < 2:
		var nb := 3 + 2 * n
		for i in nb:
			var a := s.angle() + (i - (nb - 1) * 0.5) * 0.17
			_ajoute({"k": "eclat", "p": p + Vector2.from_angle(a) * 12.0, "s": Vector2.from_angle(a), "v": 330.0, "r": 7.0, "deg": 10.0 + 2.0 * n, "dur": 0.55, "touches": {}})
		return
	for i in 9: # une crête de glace qui avance
		var w := s.orthogonal() * (sin(i * 2.4) * 9.0)
		_ajoute({"k": "pic", "p": salle.borne(p + s * (22.0 + i * 17.0) + w, 3.0, true), "r": 20.0, "h": 24.0 + 13.0 * sin(PI * (i + 1) / 10.0), "deg": 34.0, "retard": i * 0.045, "dur": 1.1, "inc": randf_range(-0.25, 0.25)})


## Éclair vertical qui frappe un point.
func colonne(p: Vector2, deg: float, r: float = 24.0, retard: float = 0.0) -> void:
	_ajoute({"k": "colonne", "p": p, "deg": deg, "r": r, "retard": retard, "dur": 0.34})


## À appeler à chaque rune lancée : une rune différente de la précédente, assez vite, et les deux fusionnent.
func rune_lancee(r: String, n: int) -> void:
	if derniere != "" and derniere != r and der_t < FENETRE:
		var a := [derniere, r]
		a.sort()
		_fusionne("+".join(a), derniere, r, 1.0 + 0.22 * (n + der_n))
		derniere = ""
		der_t = 9.0
		return
	derniere = r
	der_n = n
	der_t = 0.0


func _fusionne(cle: String, a: String, b: String, k: float) -> void:
	fusions += 1
	var h := salle.heros
	var e := salle.vise(h.position, h.sens, 190.0)
	var p := e.position if e != null else h.position + h.sens * 70.0
	p = salle.borne(p, 10.0, true)
	var f: Array = FUSIONS[cle]
	if f[1] == "oeil":
		p = h.position
	_ajoute({"k": f[1], "p": p, "f": k, "retard": 0.16, "dur": {"tornade": 3.4, "vapeur": 2.2, "plasma": 1.5, "blizzard": 3.6, "oeil": 3.2, "prison": 1.7}[f[1]], "g": randf() * TAU})
	var ca: Color = RUNES[a]["c"]
	var cb: Color = RUNES[b]["c"]
	salle.fige_un_peu(0.11)
	salle.ralentit(0.30)
	salle.assombrit(0.75, 0.7)
	salle.tremble(6.0)
	salle.onde.emit(p, 1.0, ca.lerp(cb, 0.5))
	salle.fusion.emit(str(f[0]), a, b)
	Son.joue("ultimate", -4.0, 1.15)
	for c: Color in [ca, cb]:
		salle.fxl.halo(p - Vector2(0, 8), 130, Color(c.darkened(0.45), 0.8), 0.5)
	salle.fxl.etoile(p - Vector2(0, 12), 96, ca.lerp(cb, 0.5).lightened(0.4), 0.4)
	salle.fxl.anneau(p, 8, 120, ca, 0.55, 12)
	salle.fxl.anneau(p, 4, 84, cb, 0.45, 8)
	for i in 26:
		var an := TAU * i / 26.0
		salle.fxl.braise(p - Vector2(0, 8) + Vector2.from_angle(an) * 8.0, Vector2.from_angle(an) * randf_range(110, 240), ca if i % 2 else cb, 0.7)


# ---------------------------------------------------------------- avancée

func tick(dt: float) -> void:
	_t += dt
	if not salle.heros.gestes.charge() and not salle.heros.gestes.ouverte: # charger le second sort ne fait pas perdre la fusion
		der_t += dt
	var i := 0
	while i < z.size():
		var d := z[i]
		if float(d.get("retard", 0.0)) > 0.0:
			d["retard"] = float(d["retard"]) - dt
			i += 1
			continue
		var t0 := float(d["t"])
		var t := t0 + dt
		d["t"] = t
		d["tic"] = float(d["tic"]) - dt
		call("_" + str(d["k"]), d, dt, t0 == 0.0)
		if i >= z.size() or not is_same(z[i], d): # la mort du boss a vidé la liste
			break
		if t >= float(d["dur"]):
			z.remove_at(i)
			continue
		i += 1
	redessine()


func redessine() -> void:
	queue_redraw()
	sol.queue_redraw()
	matiere.queue_redraw()


func _bat(d: Dictionary, p: float) -> bool:
	if float(d["tic"]) > 0.0:
		return false
	d["tic"] = p
	return true


func _traverse(d: Dictionary, o: Dictionary, recul: float) -> int:
	var n := 0
	for e in salle.ennemis.duplicate():
		if e.pv > 0.0 and not (d["touches"] as Dictionary).has(e) and e.position.distance_to(d["p"]) < e.r + float(d["r"]):
			d["touches"][e] = true
			if o.has("givre"):
				e.givre = maxf(e.givre, float(o["givre"]))
			salle.heros.frappe(e, float(d["deg"]), d["s"], recul, o)
			n += 1
	return n


func _vague(d: Dictionary, dt: float, _debut: bool) -> void:
	var s: Vector2 = d["s"]
	var p: Vector2 = (d["p"] as Vector2) + s * float(d["v"]) * dt * (1.0 - 0.45 * float(d["t"]) / float(d["dur"]))
	d["p"] = p
	var n := int(d["n"])
	if _bat(d, 0.028):
		var w := s.orthogonal() * randf_range(-1, 1) * float(d["r"])
		salle.fxl.braise(p + w - Vector2(0, randf() * 16.0), -s * 40.0 + Vector2(0, -randf_range(20, 70)), [Color("ff7a24"), Color("ffc84c"), Color("ff4a1c")][randi() % 3], 0.6)
		salle.brulure(p + w * 0.8, 7.0 + 3.0 * n)
	if _traverse(d, {"feu": 6.0 + 4.0 * n, "echo": true, "c": Color("ffb03a")}, 110.0 + 50.0 * n) > 0:
		salle.fige_un_peu(0.03 + 0.02 * n)
		salle.tremble(1.5 + n * 1.5)
	if Salle.bord(p) > 1.06:
		d["t"] = 99.0


func _eclat(d: Dictionary, dt: float, _debut: bool) -> void:
	var p: Vector2 = (d["p"] as Vector2) + (d["s"] as Vector2) * float(d["v"]) * dt
	d["p"] = p
	if _bat(d, 0.04):
		salle.fxl.braise(p - Vector2(0, 9), Vector2(randf_range(-12, 12), 18), Color("a8e8ff"), 0.4)
	if _traverse(d, {"givre": 2.2, "echo": true, "c": Color("a8e8ff")}, 50.0) > 0:
		salle.fx.eclats(p - Vector2(0, 9), 7, [Color("e8fbff"), Color("7fd0ff")], 130, 0.4, 160)
		Son.joue("givre_hit", -10.0, 1.2)
		d["t"] = 99.0
	if Salle.bord(p) > 1.06:
		d["t"] = 99.0


func _pic(d: Dictionary, _dt: float, debut: bool) -> void:
	if debut:
		var p: Vector2 = d["p"]
		salle.fx.eclats(p, 8, [Color("e8fbff"), Color("7fd0ff"), Color("4a90d0")], 120, 0.5, 220)
		salle.fxl.halo(p - Vector2(0, 10), 34, Color(0.35, 0.75, 1.0), 0.25)
		salle.tremble(2.2)
		Son.joue("givre_hit", -8.0, 0.9)
		for e in salle.ennemis.duplicate():
			if e.pv > 0.0 and e.position.distance_to(p) < e.r + float(d["r"]) and float(e.get_meta("pic", -9.0)) < _t - 0.5:
				e.set_meta("pic", _t)
				e.givre = 3.5
				salle.heros.frappe(e, float(d["deg"]), Vector2.ZERO, 0.0, {"echo": true, "c": Color("a8e8ff")})


func _colonne(d: Dictionary, _dt: float, debut: bool) -> void:
	if debut:
		var p: Vector2 = d["p"]
		var pts: Array = [p + Vector2(randf_range(-16, 16), -190), p + Vector2(randf_range(-14, 14), -110), p + Vector2(randf_range(-8, 8), -50), p]
		salle.fxl.foudre(pts, Color("ffe25a"), 0.26, true)
		if int(Jeu.profil["eclair"]) == 0:
			salle.fxl.foudre([pts[1], p + Vector2(randf_range(-40, 40), -40)], Color("c8b0ff"), 0.18)
		salle.fxl.halo(p, 60, Color(1.0, 0.9, 0.4), 0.28)
		salle.fxl.etoile(p, 34, Color("fffbd0"), 0.2)
		salle.fxl.anneau(p, 4, float(d["r"]) * 1.5, Color("ffe25a"), 0.3, 6)
		salle.fx.eclats(p, 7, [Color("fffbd0"), Color("ffe25a")], 150, 0.4, 200)
		salle.brulure(p, 9.0)
		salle.tremble(2.5)
		Son.joue("foudre_hit", -7.0)
		salle.zone(p, float(d["r"]), float(d["deg"]), 70, {"echo": true, "c": Color("ffe25a")})


func _aspire(p: Vector2, r: float, v: float, dt: float) -> void:
	for e in salle.ennemis:
		if e.vit_max > 0.0 and e.pv > 0.0:
			var u := p - e.position
			var l := u.length()
			if l < r and l > 6.0:
				e.position += (u / l + u.orthogonal() / l * 0.6) * v * dt * (0.35 if e.lourd() else 1.0)


func _tornade(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("wave_swoosh", -2.0, 0.6)
		Son.joue("feu_boom", -3.0, 0.8)
	var e := salle.vise(p, Vector2.ZERO, 260.0)
	if e != null:
		p = salle.borne(p.move_toward(e.position, 46.0 * dt), 8.0, true)
		d["p"] = p
	_aspire(p, 105.0, 95.0, dt)
	if randf() < dt * 60.0:
		var a := randf() * TAU
		salle.fxl.braise(p + Vector2(cos(a) * 30, sin(a) * 14), Vector2(-sin(a) * 90, cos(a) * 40 - randf_range(70, 170)), [Color("ff7a24"), Color("ffd860"), Color("ff4a1c")][randi() % 3], 0.8)
	if _bat(d, 0.24):
		salle.brulure(p + Vector2(randf_range(-14, 14), randf_range(-8, 8)), 12.0)
		salle.zone(p, 40.0, 10.0 * float(d["f"]), 0, {"echo": true, "feu": 8.0, "doux": true, "c": Color("ffb03a")})
		salle.tremble(1.4)


func _vapeur(d: Dictionary, _dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("lame_boom", -2.0, 0.8)
		Son.joue("feu_boom", -4.0, 1.3)
		salle.tremble(8.0)
		salle.zone(p, 82.0, 58.0 * float(d["f"]), 260, {"echo": true, "c": Color("ffffff")})
		for i in 46:
			var a := randf() * TAU
			var q := randf()
			salle.fx.fumee(p + Vector2(cos(a), sin(a) * 0.7) * 20.0 * q, Vector2(cos(a), sin(a) * 0.65) * randf_range(60, 230), randf_range(9, 20), randf_range(0.9, 2.0))
	if _bat(d, 0.3):
		for e in salle.ennemis:
			if e.position.distance_to(p) < 86.0:
				e.givre = maxf(e.givre, 0.6)


func _plasma(d: Dictionary, _dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("arcane_cast", -3.0, 1.4)
	if float(d["t"]) > 0.42 and not d.has("boum"):
		d["boum"] = true
		d["tic"] = 0.0
		Son.joue("lame_boom", -1.0, 0.7)
		salle.tremble(9.0)
		salle.onde.emit(p, 0.8, Color("ff9ad0"))
		salle.fxl.halo(p, 150, Color(1.0, 0.6, 0.7), 0.5)
		salle.fxl.etoile(p - Vector2(0, 14), 130, Color("fff0e0"), 0.35)
		salle.zone(p, 66.0, 48.0 * float(d["f"]), 200, {"echo": true, "feu": 8.0, "c": Color("ffb0d0")})
	if d.has("boum") and _bat(d, 0.15):
		var cible := p + Vector2.from_angle(randf() * TAU) * Vector2(randf_range(30, 90), randf_range(20, 66))
		var viv: Array = salle.ennemis.filter(func(x: Ennemi) -> bool: return x.pv > 0.0 and x.position.distance_to(p) < 130.0)
		if not viv.is_empty() and randf() < 0.7:
			cible = (viv[randi() % viv.size()] as Ennemi).position
		colonne(cible, 13.0 * float(d["f"]), 26.0)
		salle.fxl.foudre([p - Vector2(0, 14), cible - Vector2(0, 8)], Color("ff8ac0"), 0.2)
		salle.fx.eclats(cible, 8, [Color("ff9a4a"), Color("ffe08a")], 130, 0.5, 60)


func _blizzard(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("wave_swoosh", -3.0, 1.2)
		Son.joue("givre_cast", -2.0, 0.7)
	_aspire(p, 100.0, 26.0, dt)
	if _bat(d, 0.3):
		for e in salle.ennemis:
			if e.position.distance_to(p) < 96.0 + e.r:
				e.givre = maxf(e.givre, 1.4)
		salle.zone(p, 96.0, 8.5 * float(d["f"]), 0, {"echo": true, "doux": true, "c": Color("a8e8ff")})
		var a := randf() * TAU
		var q := salle.borne(p + Vector2(cos(a), sin(a) * 0.7) * randf_range(10, 84), 3.0, true)
		_ajoute({"k": "pic", "p": q, "r": 14.0, "h": randf_range(16, 30), "deg": 14.0 * float(d["f"]), "dur": 0.9, "inc": randf_range(-0.3, 0.3)})


func _oeil(d: Dictionary, dt: float, debut: bool) -> void:
	d["p"] = (d["p"] as Vector2).lerp(salle.heros.position, minf(1.0, dt * 6.0))
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("thunder", -2.0, 0.9)
		Son.joue("wave_swoosh", -5.0, 0.8)
	for s in salle.tirs:
		if not bool(s["ami"]) and (s["p"] as Vector2).distance_to(p) < 92.0:
			s["t"] = 99.0
	if int(Jeu.profil["eclair"]) > 0 and fmod(float(d["t"]), 0.09) < dt: # des arcs courent sur l'anneau
		var a := float(d["t"]) * 7.0 + 2.1 * (randi() % 3)
		salle.fxl.foudre([p + Vector2(cos(a), sin(a) * 0.62) * 92.0 - Vector2(0, 10), p + Vector2(cos(a + 0.75), sin(a + 0.75) * 0.62) * 92.0 - Vector2(0, 18)], Color("ffe25a"))
	if _bat(d, 0.2):
		var viv: Array = salle.ennemis.filter(func(x: Ennemi) -> bool: return x.pv > 0.0 and x.position.distance_to(p) < 125.0)
		if not viv.is_empty():
			colonne((viv[randi() % viv.size()] as Ennemi).position, 15.0 * float(d["f"]), 20.0)
		else:
			colonne(p + Vector2.from_angle(randf() * TAU) * Vector2(88, 62), 0.1, 14.0)


func _prison(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("givre_cast", -1.0, 0.7)
		Son.joue("quake", -6.0, 1.3)
		salle.tremble(6.0)
		for i in 11:
			var a := TAU * i / 11.0 + float(d["g"])
			_ajoute({"k": "pic", "p": p + Vector2(cos(a), sin(a) * 0.7) * 44.0, "r": 4.0, "h": 34.0 + 12.0 * sin(i * 2.6), "deg": 0.0, "retard": 0.02 * i, "dur": 1.12 - 0.02 * i, "inc": cos(a) * 0.35, "prison": true})
	_aspire(p, 90.0, 120.0 if float(d["t"]) < 0.5 else 0.0, dt)
	for e in salle.ennemis:
		if e.position.distance_to(p) < 52.0 + e.r:
			e.givre = maxf(e.givre, 0.8)
	if float(d["t"]) > 0.35 and float(d["t"]) < 1.1 and _bat(d, 0.13):
		var a := randf() * TAU
		salle.fxl.foudre([p + Vector2(cos(a), sin(a) * 0.7) * 44.0 - Vector2(0, 28), p + Vector2(randf_range(-14, 14), -randf() * 20.0), p - Vector2(cos(a), sin(a) * 0.7) * 44.0 - Vector2(0, 28)], Color("b8e0ff"), 0.14)
		salle.zone(p, 46.0, 6.0 * float(d["f"]), 0, {"echo": true, "doux": true, "c": Color("ffe25a")})
	if float(d["t"]) > 1.12 and not d.has("boum"):
		d["boum"] = true
		Son.joue("barrier_break", -1.0, 0.8)
		Son.joue("thunder", -3.0, 1.2)
		salle.tremble(9.0)
		salle.onde.emit(p, 0.7, Color("a8e0ff"))
		salle.fxl.etoile(p - Vector2(0, 14), 120, Color("e8fbff"), 0.35)
		salle.fxl.halo(p, 130, Color(0.5, 0.8, 1.0), 0.45)
		salle.fx.eclats(p - Vector2(0, 14), 50, [Color("ffffff"), Color("a8e8ff"), Color("5aa0e0"), Color("ffe25a")], 260, 0.8, 240)
		colonne(p, 1.0, 30.0)
		salle.zone(p, 74.0, 46.0 * float(d["f"]), 180, {"echo": true, "c": Color("a8e8ff")})


# ---------------------------------------------------------------- dessin

const P72 := Vector2(1.0, 0.62)


## Cercle runique posé au sol.
static func cercle(o: Node2D, p: Vector2, r: float, c: Color, rot: float, cotes: int = 3) -> void:
	o.draw_set_transform(p, 0.0, P72)
	o.draw_arc(Vector2.ZERO, r, 0, TAU, 40, c, 1.5)
	o.draw_arc(Vector2.ZERO, r * 0.84, 0, TAU, 36, Color(c, c.a * 0.55), 1.0)
	for k in 2:
		var pts := PackedVector2Array()
		for i in cotes + 1:
			pts.append(Vector2.from_angle(rot * (1.0 if k == 0 else -1.0) + TAU * i / cotes + k * PI / cotes) * r * 0.82)
		o.draw_polyline(pts, Color(c, c.a * 0.8), 1.0)
	for i in 12:
		var u := Vector2.from_angle(-rot * 0.7 + TAU * i / 12.0)
		o.draw_line(u * r * 0.86, u * r * (0.98 if i % 3 else 1.1), c, 1.5 if i % 3 else 2.5)
	o.draw_set_transform(Vector2.ZERO)


func _dessine_sol() -> void:
	var h := salle.heros
	var tex: Texture2D = preload("res://assets/images/halo.png")
	var g := h.gestes
	if g.charge() or (g.tenu >= 0 and g.t > 0.1):
		var c: Color = RUNES[Jeu.sorts[g.tenu]]["c"]
		var n := g.palier()
		var r: float = [17.0, 25.0, 35.0][n] + 1.5 * sin(_t * 12.0)
		cercle(sol, h.position, r, Color(c, 0.9), _t * (2.0 + n * 1.6), 3 + n)
		if n == 2:
			cercle(sol, h.position, r * 1.35, Color(c, 0.35), -_t * 1.4, 6)
		sol.draw_texture_rect(tex, Rect2(h.position - Vector2(r, r * 0.62) * 2.0, Vector2(r, r * 0.62) * 4.0), false, Color(c, 0.55 + 0.15 * n))
	if g.ouverte:
		var k := minf(1.0, g.t_roue * 8.0)
		cercle(sol, h.position, 48.0 * k, Color(0.55, 0.32, 0.9, 0.85), g.t_roue * 0.9, 4)
		for i in 4:
			var c2: Color = RUNES[ORDRE[i]]["c"]
			var q := h.position + Vector2.from_angle(-PI * 0.5 + i * PI * 0.5) * P72 * 48.0 * k
			sol.draw_texture_rect(tex, Rect2(q - Vector2(26, 18), Vector2(52, 36)), false, Color(c2, 1.0 if g.choix == i else 0.45))
	for d in z:
		if float(d.get("retard", 0.0)) > 0.0:
			continue
		var p: Vector2 = d["p"]
		var t := float(d["t"])
		var fin := clampf((float(d["dur"]) - t) / 0.4, 0.0, 1.0) * minf(1.0, t * 6.0)
		match str(d["k"]):
			"vague":
				var r := float(d["r"]) * 1.7
				sol.draw_texture_rect(tex, Rect2(p - Vector2(r, r * 0.7), Vector2(r, r * 0.7) * 2.0), false, Color(1.0, 0.45, 0.12, 0.8 * fin))
			"tornade":
				sol.draw_texture_rect(tex, Rect2(p - Vector2(96, 62), Vector2(192, 124)), false, Color(1.0, 0.42, 0.1, 0.9 * fin))
				cercle(sol, p, 48.0, Color(1.0, 0.55, 0.2, 0.55 * fin), t * 4.0, 5)
			"blizzard":
				sol.draw_texture_rect(tex, Rect2(p - Vector2(130, 84), Vector2(260, 168)), false, Color(0.3, 0.6, 0.95, 0.7 * fin))
				cercle(sol, p, 98.0, Color(0.6, 0.88, 1.0, 0.5 * fin), t * 0.7, 6)
			"oeil":
				sol.draw_texture_rect(tex, Rect2(p - Vector2(130, 84), Vector2(260, 168)), false, Color(0.55, 0.5, 0.2, 0.6 * fin))
				cercle(sol, p, 94.0, Color(1.0, 0.9, 0.4, 0.6 * fin), -t * 1.6, 8)
			"prison":
				sol.draw_texture_rect(tex, Rect2(p - Vector2(90, 58), Vector2(180, 116)), false, Color(0.35, 0.7, 1.0, 0.8 * fin))
				cercle(sol, p, 50.0, Color(0.7, 0.92, 1.0, 0.8 * fin), t * 1.2, 6)
			"plasma":
				cercle(sol, p, 20.0 + 46.0 * minf(1.0, t * 2.4), Color(1.0, 0.6, 0.75, 0.8 * fin), t * 3.0, 4)


func _pic_dessin(d: Dictionary) -> void:
	var t := float(d["t"])
	var e := minf(1.0, t / 0.07) * (1.0 + 0.18 * maxf(0.0, 1.0 - t / 0.16))
	var a := clampf((float(d["dur"]) - t) / 0.25, 0.0, 1.0)
	if d.has("prison"):
		a = 1.0
	var p: Vector2 = d["p"]
	var h := float(d["h"]) * e
	for j: Array in [[-0.38, 0.55, -5.0], [0.42, 0.62, 5.0], [0.0, 1.0, 0.0]]:
		var inc := float(d["inc"]) + float(j[0])
		var b := p + Vector2(float(j[2]), 0)
		var hh := h * float(j[1])
		var w := 3.0 + hh * 0.13
		var s := b + Vector2(sin(inc), -cos(inc)) * hh
		var m := b.lerp(s, 0.62)
		var n := (s - b).orthogonal().normalized()
		matiere.draw_colored_polygon(PackedVector2Array([b - n * (w + 1.2), m - n * (w + 1.6), s + (s - b).normalized() * 2.0, m + n * (w + 1.6), b + n * (w + 1.2)]), Color(0.08, 0.14, 0.32, a))
		matiere.draw_colored_polygon(PackedVector2Array([b - n * w * 0.8, m - n * w, s, m]), Color(Color("4a98dc"), a) if n.x > 0 else Color(Color("d8f6ff"), a))
		matiere.draw_colored_polygon(PackedVector2Array([b + n * w * 0.8, m + n * w, s, m]), Color(Color("d8f6ff"), a) if n.x > 0 else Color(Color("4a98dc"), a))
		matiere.draw_line(b, s, Color(1, 1, 1, 0.8 * a), 1.0)


func _dessine_matiere() -> void:
	var l: Array = z.filter(func(d: Dictionary) -> bool: return str(d["k"]) in ["pic", "eclat"] and float(d.get("retard", 0.0)) <= 0.0)
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return (a["p"] as Vector2).y < (b["p"] as Vector2).y)
	for d: Dictionary in l:
		if str(d["k"]) == "pic":
			_pic_dessin(d)
			continue
		var p := (d["p"] as Vector2) - Vector2(0, 9)
		var s: Vector2 = d["s"]
		var n := s.orthogonal() * 3.4
		matiere.draw_colored_polygon(PackedVector2Array([p - s * 10.0, p + n * 1.35, p + s * 13.5, p - n * 1.35]), Color("14305c"))
		matiere.draw_colored_polygon(PackedVector2Array([p - s * 8.5, p + n, p + s * 11.5]), Color("5aa8e8"))
		matiere.draw_colored_polygon(PackedVector2Array([p - s * 8.5, p - n, p + s * 11.5]), Color("e0f8ff"))


func _draw() -> void:
	var tex: Texture2D = preload("res://assets/images/halo.png")
	for d in z:
		if float(d.get("retard", 0.0)) > 0.0:
			continue
		var p: Vector2 = d["p"]
		var t := float(d["t"])
		var fin := clampf((float(d["dur"]) - t) / 0.35, 0.0, 1.0)
		match str(d["k"]):
			"vague":
				var a := (d["s"] as Vector2).angle()
				var r := float(d["r"])
				var q := p - (d["s"] as Vector2) * r * 0.7 - Vector2(0, 7)
				for j in 4:
					var rr := r * (1.12 - 0.13 * j) * (1.0 + 0.05 * sin(t * 40.0 + j))
					Effets.lune(self, q, rr, a, 1.25 - 0.10 * j, rr * (0.52 - 0.05 * j), Color([Color("d8301c"), Color("ff7a24"), Color("ffc84c"), Color("fff6d0")][j], [0.55, 0.6, 0.65, 0.8][j] * fin))
				for j in 7: # langues de feu sur la crête
					var b := a + lerpf(-1.1, 1.1, j / 6.0)
					var o := q + Vector2(cos(b), sin(b) * 0.8) * r
					var hh := (7.0 + 5.0 * sin(t * 31.0 + j * 2.1)) * (0.6 + r / 40.0)
					draw_colored_polygon(PackedVector2Array([o + Vector2(-3, 1), o + Vector2(sin(t * 20 + j) * 2.0, -hh), o + Vector2(3, 1)]), Color(1.0, 0.6, 0.2, 0.7 * fin))
			"eclat":
				draw_texture_rect(tex, Rect2(p - Vector2(15, 24), Vector2(30, 30)), false, Color(0.4, 0.8, 1.0, 0.6))
			"pic":
				draw_texture_rect(tex, Rect2(p - Vector2(22, 34), Vector2(44, 48)), false, Color(0.25, 0.55, 0.9, 0.45 * fin))
			"tornade":
				var nv := minf(1.0, t * 3.0) * fin
				for i in 20:
					var u := i / 19.0
					var rr := lerpf(9.0, 40.0, pow(u, 1.25)) * nv * (1.0 + 0.08 * sin(t * 17.0 + i * 1.3))
					var c := p + Vector2(sin(t * 4.6 + u * 4.2) * 9.0 * u, -u * 92.0 * nv - 2.0)
					var a0 := t * (15.0 - 6.0 * u) + i * 0.8
					draw_set_transform(c, 0.0, Vector2(1.0, 0.34))
					for j in 3:
						draw_arc(Vector2.ZERO, rr * (1.0 - 0.14 * j), a0 + j * 2.1, a0 + j * 2.1 + 1.9, 12, Color([Color("ff5a1c"), Color("ff9a2c"), Color("ffe08a")][j], 0.62 * nv), 5.0 - j)
				draw_set_transform(Vector2.ZERO)
				draw_texture_rect(tex, Rect2(p - Vector2(66, 118), Vector2(132, 150)), false, Color(1.0, 0.42, 0.1, 0.5 * nv))
			"plasma":
				if t < 0.45:
					var r := 6.0 + 34.0 * t / 0.45
					var c := p - Vector2(0, 26)
					draw_texture_rect(tex, Rect2(c - Vector2(r, r) * 2.4, Vector2(r, r) * 4.8), false, Color(1.0, 0.4, 0.6, 0.9))
					draw_circle(c, r * 0.62, Color("ff9ac8"))
					draw_circle(c, r * 0.4, Color.WHITE)
					for j in 5:
						var a := randf() * TAU
						draw_polyline(PackedVector2Array([c + Vector2.from_angle(a) * r * 0.5, c + Vector2.from_angle(a + 0.3) * r * 0.9, c + Vector2.from_angle(a - 0.1) * r * 1.5]), Color("ffe25a"), 1.5)
			"blizzard":
				for i in 64:
					var g := float(i) * 2.39996
					var hh := fmod(i * 0.618 + t * (0.5 + 0.3 * sin(i)), 1.0)
					var rr := 18.0 + 82.0 * fmod(i * 0.377, 1.0)
					var a := g + t * (5.2 - rr * 0.028)
					var q := p + Vector2(cos(a) * rr, sin(a) * rr * 0.62 - (1.0 - hh) * 64.0)
					var v := Vector2(-sin(a), cos(a) * 0.62 + 0.25) * (6.0 + rr * 0.10)
					draw_line(q - v, q + v, Color(0.75, 0.94, 1.0, 0.7 * fin * sin(PI * hh)), 1.0 + float(i % 3 == 0))
				for i in 5:
					draw_set_transform(p - Vector2(0, 8 + i * 11), 0.0, Vector2(1.0, 0.36))
					draw_arc(Vector2.ZERO, 92.0 - i * 9.0, t * 4.0 + i, t * 4.0 + i + 3.6, 26, Color(0.55, 0.82, 1.0, 0.3 * fin), 5.0)
				draw_set_transform(Vector2.ZERO)
			"oeil":
				for i in 7:
					draw_set_transform(p - Vector2(0, 4 + i * 6), 0.0, P72)
					var a := -t * (3.4 - 0.2 * i) + i * 1.1
					draw_arc(Vector2.ZERO, 92.0 - 3.0 * i, a, a + 2.7, 30, Color(Color("7af0c0") if i % 2 else Color("ffe25a"), 0.34 * fin), 4.5)
				draw_set_transform(Vector2.ZERO)
				for j in (3 if int(Jeu.profil["eclair"]) == 0 else 0):
					var a2 := t * 7.0 + j * 2.1
					var u := p + Vector2(cos(a2), sin(a2) * 0.62) * 92.0 - Vector2(0, 10)
					var w := p + Vector2(cos(a2 + 0.7), sin(a2 + 0.7) * 0.62) * 92.0 - Vector2(0, 16)
					draw_polyline(PackedVector2Array([u, u.lerp(w, 0.35) + Vector2(randf_range(-7, 7), randf_range(-7, 7)), u.lerp(w, 0.7) + Vector2(randf_range(-7, 7), randf_range(-7, 7)), w]), Color(1.0, 0.96, 0.7, fin), 1.5)
