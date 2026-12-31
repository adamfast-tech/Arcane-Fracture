class_name Formes
extends RefCounted
## Toutes les formes que peut prendre une rune, réglées par data/classes.json. Chaque forme en cours est une entrée de Sorts.z :
## méthode « _forme » pour l'avancée, « sol_forme », « mat_forme » et « lum_forme » pour le dessin (sol, matière, lumière).

var s: Sorts
var salle: Salle


func _init(so: Sorts) -> void:
	s = so
	salle = so.salle


func _c(v: Variant, n: int) -> float:
	return float((v as Array)[mini(n, (v as Array).size() - 1)]) if v is Array else float(v)


## Étendue des sorts, compétences comprises.
func _z() -> float:
	return 1.0 + Jeu.st("zone") * 0.01


## Ce que l'élément fait à sa victime.
static func effet(el: String, k: float = 1.0) -> Dictionary:
	var o := {"echo": true, "el": el, "c": (Jeu.ELEMENTS[el]["c"] as Color).lightened(0.25)}
	match el:
		"feu":
			o["feu"] = 6.0 * k
		"givre":
			o["givre"] = 2.0 * k
		"foudre":
			o["sonne"] = 0.18 * k
		"lumiere":
			o["marque"] = 3.0 * k
		"ombre":
			o["drain"] = 0.06 * k
		"nature":
			o["poison"] = 5.0 * k
		"terre":
			o["sonne"] = 0.32 * k
	return o


func _cible(portee: float = 210.0, devant: float = 80.0) -> Vector2:
	var h := salle.heros
	var e := salle.vise(h.position, h.sens, portee)
	return salle.borne(e.position if e != null else h.position + h.sens * devant, 8.0, true)


## Ennemis vivants, du plus proche au plus lointain.
func proches(p: Vector2, r: float) -> Array:
	var l: Array = salle.ennemis.filter(func(x: Ennemi) -> bool: return x.pv > 0.0 and x.position.distance_to(p) < r + x.r)
	l.sort_custom(func(a: Ennemi, b: Ennemi) -> bool: return a.position.distance_squared_to(p) < b.position.distance_squared_to(p))
	return l


## Lance une rune qui n'est pas un mouvement du héros. n : puissance, 0 à 2.
func lance(r: Dictionary, n: int, p: Vector2, u: Vector2) -> void:
	var o: Dictionary = r["o"]
	var el := str(r["el"])
	var c: Color = r["c"]
	var d := {"el": el, "c": c, "c2": r["c2"], "n": n, "s": u}
	if o.has("deg"):
		d["deg"] = _c(o["deg"], n)
	if o.has("r"):
		d["r"] = _c(o["r"], n) * _z()
	if o.has("dur"):
		d["dur"] = _c(o["dur"], n)
	var nb := int(_c(o.get("nb", 1), n)) + (int(Jeu.st("proj")) + Jeu.n("carquois") if str(r["forme"]) in ["salve", "ames", "eclats"] else 0)
	salle.fxl.halo(p + u * 14.0 - Vector2(0, 8), 40 + 20 * n, Color(c.darkened(0.2), 0.8), 0.3)
	_son(el, n)
	match str(r["forme"]):
		"vague":
			s.vague(p, u, n, el, float(d["deg"]))
		"eclats":
			if o.has("m"):
				for i in nb:
					var a := u.angle() + (i - (nb - 1) * 0.5) * 0.15
					s.ajoute({"k": "eclat", "p": p + Vector2.from_angle(a) * 12.0, "s": Vector2.from_angle(a), "v": 330.0, "r": 7.0, "deg": d["deg"], "dur": 0.6, "touches": {}, "m": o["m"], "perce": o.has("perce"), "el": el})
			else:
				s.givre(p, u, n)
		"salve":
			for i in nb:
				var a := u.angle() + (i - (nb - 1) * 0.5) * 0.11
				_fleche(p, Vector2.from_angle(a), float(d["deg"]), el, {"v": 430.0 - absf(i - (nb - 1) * 0.5) * 14.0, "recul": 70.0})
		"trait":
			_fleche(p, u, float(d["deg"]), el, {"v": 470.0, "r": d["r"], "perce": 99, "gros": o.has("gros"), "chaine": int(_c(o["chaine"], n)) if o.has("chaine") else 0, "recul": float(o.get("recul", 90.0)), "ech": 1.3 + 0.35 * n + (0.7 if o.has("gros") else 0.0), "dur": 0.75})
			salle.tremble(2.0 + n * 1.5, u)
		"ames":
			for i in nb:
				var a := u.angle() + PI + (i - (nb - 1) * 0.5) * 0.5
				s.ajoute({"k": "ame", "p": p, "s": Vector2.from_angle(a), "v": 150.0, "r": 6.0, "deg": d["deg"], "dur": 2.4, "el": el, "c": c, "retard": 0.05 * i, "obj": "plume" if el == "vent" else ""})
		"boule":
			d.merge({"k": "boule", "p": p + u * 14.0, "v": 250.0 if not o.has("fleche") else 400.0, "dur": 1.1, "re": d["r"], "o": o, "r": 9.0 + 3.0 * n}, true)
			s.ajoute(d)
		"rayon":
			d.merge({"k": "rayon", "p": p, "l": _c(o["l"], n), "w": _c(o["w"], n), "dur": 0.42}, true)
			if o.has("tenu"):
				d["dur"] = _c(o["tenu"], n)
				d["tenu"] = true
			s.ajoute(d)
		"pluie":
			var q := _cible()
			var viv := proches(q, 90.0)
			for i in nb:
				var but := q + Vector2.from_angle(i * 2.4) * Vector2(1, 0.7) * sqrt(float(i) / nb) * (44.0 + 26.0 * n)
				if i < viv.size():
					but = (viv[i] as Ennemi).position
				chute(but, str(o["objet"]), float(d["deg"]), 20.0, el, 0.12 + 0.07 * i)
		"marteau":
			chute(_cible(), "marteau", float(d["deg"]), float(d["r"]), el, 0.1, 2.0 + 0.7 * n)
		"couronne":
			for i in nb:
				s.ajoute({"k": "eclat", "p": p, "s": Vector2.from_angle(TAU * i / nb), "v": 240.0, "r": 7.0, "deg": d["deg"], "dur": 0.55, "touches": {}, "m": "feuille", "perce": true, "el": el})
		"chaine":
			chaine(p, nb, float(d["deg"]), el, float(o.get("drain", 0.0)))
		"nova":
			nova(p, float(d["r"]), float(d["deg"]), el, float(o.get("recul", 120.0)))
			if o.has("bouc"):
				salle.heros.bouclier += _c(o["bouc"], n)
		"martyre":
			if Jeu.pv > float(o["prix"]) + 1.0:
				Jeu.pv -= float(o["prix"])
			var touches := proches(p, float(d["r"])).size()
			nova(p, float(d["r"]), float(d["deg"]), el, 90.0)
			salle.heros.soigne(minf(18.0, touches * 3.0))
		"crete":
			crete(p, u, nb, float(d["deg"]), str(o["m"]), el, 0.0)
		"seisme":
			for i in nb:
				crete(p, u.rotated(TAU * i / nb), 4 + n, float(d["deg"]), str(o["m"]), el, 0.05)
			salle.tremble(4.0 + 2.0 * n)
			Son.joue("quake", -3.0, 1.1 - 0.1 * n)
		"ronces":
			var q := _cible()
			var m := 7 + 3 * n
			for i in m:
				var v := Vector2.from_angle(TAU * i / m) * Vector2(1, 0.7) * float(d["r"]) * (0.45 if i % 2 else 0.85)
				s.ajoute({"k": "pic", "m": "ronce", "p": salle.borne(q + v, 3.0, true), "r": 0.0, "h": 26.0 + 8.0 * (i % 3), "deg": 0.0, "retard": 0.02 * i, "dur": 1.5, "inc": -v.x * 0.012, "el": el, "muet": i > 1})
			for e: Ennemi in proches(q, float(d["r"])):
				e.etourdit(1.1 + 0.4 * n)
			salle.zone(q, float(d["r"]), float(d["deg"]), 0.0, effet(el))
		"vortex":
			d.merge({"k": "vortex", "p": _cible()}, true)
			s.ajoute(d)
		"orbe":
			d.merge({"k": "orbe", "p": p + u * 16.0, "v": 74.0, "dur": 2.0 + 0.4 * n}, true)
			s.ajoute(d)
		"piege":
			d.merge({"k": "champ", "p": _cible(190.0, 70.0), "genre": "epines"}, true)
			s.ajoute(d)
		"source", "sanctuaire":
			d.merge({"k": "champ", "p": p, "genre": str(r["forme"]), "soin": _c(o.get("soin", 0.0), n)}, true)
			s.ajoute(d)
		"colonnes":
			var i := 0
			for e: Ennemi in proches(p, 240.0).slice(0, nb):
				s.ajoute({"k": "pilier", "p": e.position, "suit": e, "deg": d["deg"], "r": 22.0, "retard": 0.12 + 0.07 * i, "dur": 0.42, "el": el, "c": Color("ff3a4a") if o.has("sang") else c, "sang": o.has("sang")})
				i += 1
			if i == 0:
				s.ajoute({"k": "pilier", "p": p + u * 60.0, "deg": d["deg"], "r": 22.0, "retard": 0.1, "dur": 0.42, "el": el, "c": c, "sang": o.has("sang")})
		"cri":
			nova(p, float(d["r"]), float(d["deg"]), el, 200.0)
			Son.joue("roar_small", -2.0, 0.7)
			salle.tremble(5.0)
			for i in nb:
				var viv := proches(p, 220.0)
				var q := (viv[i % viv.size()] as Ennemi).position if not viv.is_empty() else p + Vector2.from_angle(TAU * i / nb) * Vector2(70, 48)
				s.colonne(q + Vector2(randf_range(-6, 6), randf_range(-6, 6)), float(d["deg"]), 24.0, 0.15 + 0.1 * i)
		"invoque":
			for i in nb:
				salle.allie(str(o["allie"]), p + u.rotated((i - (nb - 1) * 0.5) * 0.9) * 28.0, 12.0 + 3.0 * n)
		"orbite":
			s.z.assign(s.z.filter(func(x: Dictionary) -> bool: return str(x["k"]) != "orbite"))
			d.merge({"k": "orbite", "p": p, "nb": nb, "m": str(o["m"]), "vus": {}}, true)
			s.ajoute(d)
		"totem":
			d.merge({"k": "totem", "p": salle.borne(p + u * 26.0, 8.0), "objet": o["objet"], "soin": float(o.get("soin", 0.0)), "ardeur": float(o.get("ardeur", 0.0))}, true)
			s.ajoute(d)
		"muraille":
			salle.heros.bouclier += _c(o["bouc"], n)
			Son.joue("shield_up", -4.0)
			for i in 12:
				var v := Vector2.from_angle(TAU * i / 12.0) * Vector2(1, 0.7) * (38.0 + 8.0 * n)
				s.ajoute({"k": "pic", "m": "roche", "p": salle.borne(p + v, 3.0, true), "r": 17.0, "h": 24.0 + 6.0 * n, "deg": d["deg"], "retard": 0.012 * i, "dur": 1.3, "inc": v.x * 0.01, "el": el, "muet": i > 0})
			salle.zone(p, 52.0 + 8.0 * n, 1.0, 260.0, effet(el))
		"spectres":
			for i in nb:
				var w := u.orthogonal() * (i - (nb - 1) * 0.5) * 24.0
				s.ajoute({"k": "spectre", "p": p + w - u * (26.0 + 14.0 * (i % 2)), "s": u, "v": 300.0, "r": 14.0, "deg": d["deg"], "dur": 0.95, "retard": 0.05 * i, "touches": {}, "el": el, "c": c})
		"boomerang":
			d.merge({"k": "boomerang", "p": p + u * 12.0, "o0": p, "v": 340.0, "dur": 1.15 + 0.15 * n, "touches": {}}, true)
			s.ajoute(d)
		"rage":
			if Jeu.pv > float(o["prix"]) + 1.0:
				Jeu.pv -= float(o["prix"])
			salle.heros.rage = float(d["dur"])
			nova(p, float(d["r"]), float(d["deg"]), el, 160.0)
			Son.joue("roar_small", -3.0, 0.8)


func _son(el: String, n: int) -> void:
	var nom: String = {"feu": "feu_hit", "givre": "givre_cast", "foudre": "foudre_hit", "vent": "wave_swoosh", "lumiere": "lumiere_cast", "ombre": "ombre_cast", "nature": "nature_cast", "terre": "quake"}[el]
	Son.joue(nom, -7.0 + n, 1.2 - 0.15 * n)


# ---------------------------------------------------------------- briques

func _fleche(p: Vector2, u: Vector2, deg: float, el: String, o: Dictionary = {}) -> void:
	var d := {"k": "fleche", "p": p + u * 12.0, "s": u, "v": 430.0, "r": 6.0, "deg": deg, "dur": 0.62, "touches": {}, "perce": 0, "el": el, "chaine": 0, "recul": 60.0, "ech": 0.85, "obj": "fleche"}
	d.merge(o, true)
	if Jeu.cle("oeil_faucon"):
		d["perce"] = maxi(2, int(d["perce"]))
	s.ajoute(d)


func chute(p: Vector2, objet: String, deg: float, r: float, el: String, retard: float = 0.0, ech: float = 1.0, haut: float = 170.0) -> void:
	s.ajoute({"k": "chute", "p": salle.borne(p, 4.0, true), "obj": objet, "deg": deg, "r": r, "el": el, "c": Jeu.ELEMENTS[el]["c"], "retard": retard, "dur": 0.75, "ech": ech, "h": haut})


func nova(p: Vector2, r: float, deg: float, el: String, recul: float) -> void:
	s.ajoute({"k": "nova", "p": p, "r": r, "deg": deg, "recul": recul, "el": el, "c": Jeu.ELEMENTS[el]["c"], "c2": Jeu.ELEMENTS[el]["c2"], "dur": 0.5, "vus": {}})
	salle.tremble(2.5)


func crete(p: Vector2, u: Vector2, nb: int, deg: float, m: String, el: String, retard: float) -> void:
	for i in nb:
		var w := u.orthogonal() * sin(i * 2.4) * 7.0
		s.ajoute({"k": "pic", "m": m, "p": salle.borne(p + u * (22.0 + i * 17.0) + w, 3.0, true), "r": 19.0, "h": 22.0 + 13.0 * sin(PI * (i + 1) / (nb + 1.0)), "deg": deg, "retard": retard + i * 0.045, "dur": 1.0, "inc": u.x * 0.3 + randf_range(-0.2, 0.2), "el": el, "muet": i % 2 == 1})


func chaine(p: Vector2, nb: int, deg: float, el: String, drain: float = 0.0) -> void:
	var c: Color = Jeu.ELEMENTS[el]["c"]
	if drain > 0.0:
		c = Color("c070ff")
	var pts: Array = [p - Vector2(0, 14)]
	var pris: Array = []
	var ici := p
	for i in nb:
		var l := proches(ici, 170.0 if i == 0 else 130.0).filter(func(x: Ennemi) -> bool: return x not in pris)
		if l.is_empty():
			break
		pris.append(l[0])
		ici = (l[0] as Ennemi).position
		pts.append(ici - Vector2(0, 10))
	if pris.is_empty():
		var u := salle.heros.sens
		pts.append(p + u * 90.0 - Vector2(0, 8))
	salle.fxl.foudre(pts, c)
	Son.joue("foudre_hit", -6.0, 1.0 if drain <= 0.0 else 0.7)
	var o := effet(el)
	if drain > 0.0:
		o["drain"] = drain
		o["c"] = Color("d8a0ff")
	for e: Ennemi in pris:
		salle.fxl.halo(e.position - Vector2(0, 8), 40, Color(c, 0.8), 0.25)
		salle.heros.frappe(e, deg, Vector2.ZERO, 0.0, o)


# ---------------------------------------------------------------- avancée des formes

func _fleche_fin(d: Dictionary, p: Vector2) -> void:
	salle.fx.eclats(p - Vector2(0, 9), 4, [Color("b08050"), Jeu.ELEMENTS[d["el"]]["c"]], 90, 0.3, 160)
	d["t"] = 99.0


func f_fleche(d: Dictionary, dt: float, _debut: bool) -> void:
	var u: Vector2 = d["s"]
	var p: Vector2 = (d["p"] as Vector2) + u * float(d["v"]) * dt
	d["p"] = p
	var el := str(d["el"])
	if d.has("chasse"): # suit sa proie
		var l := proches(p, 150.0)
		if not l.is_empty():
			d["s"] = u.slerp(((l[0] as Ennemi).position - p).normalized(), minf(1.0, dt * 6.0))
	if (float(d["ech"]) > 1.0 or d.has("lueur")) and s.bat(d, 0.02):
		salle.fxl.braise(p - Vector2(0, 9) + Vector2(randf_range(-4, 4), randf_range(-4, 4)), -u * 50.0, Jeu.ELEMENTS[el]["c"], 0.4)
	for e: Ennemi in salle.ennemis.duplicate():
		if e.pv <= 0.0 or (d["touches"] as Dictionary).has(e) or e.position.distance_to(p) > e.r + float(d["r"]):
			continue
		d["touches"][e] = true
		var o: Dictionary = d.get("opts", effet(el)) as Dictionary
		var deg := float(d["deg"])
		if Jeu.classe == "archer": # Œil du chasseur : la distance paie
			deg *= 1.0 + 0.4 * clampf((p.distance_to(salle.heros.position) - 40.0) / 160.0, 0.0, 1.0)
		salle.heros.frappe(e, deg, u, float(d["recul"]), o)
		if o.has("coup"):
			salle.heros.touche_tir(int(o["coup"]), e, p)
		if int(d["chaine"]) > 0:
			chaine(e.position, int(d["chaine"]), deg * 0.5, el)
		if bool(d.get("gros", false)):
			salle.tremble(4.0, u)
			salle.fige_un_peu(0.05)
		if int(d["perce"]) <= 0:
			_fleche_fin(d, p)
			return
		d["perce"] = int(d["perce"]) - 1
	if Salle.bord(p) > 1.06:
		_fleche_fin(d, p)


func f_ame(d: Dictionary, dt: float, _debut: bool) -> void:
	var p: Vector2 = d["p"]
	var u: Vector2 = d["s"]
	var l := proches(p, 260.0)
	if not l.is_empty():
		var e: Ennemi = l[0]
		u = u.slerp((e.position - p).normalized(), minf(1.0, dt * (3.0 + 5.0 * float(d["t"]))))
		if e.position.distance_to(p) < e.r + 9.0:
			salle.heros.frappe(e, float(d["deg"]), u, 40.0, effet(str(d["el"]), 1.4))
			salle.fxl.halo(p - Vector2(0, 8), 34, Color(d["c"], 0.8), 0.25)
			d["t"] = 99.0
	d["s"] = u
	d["p"] = p + u * (float(d["v"]) + 190.0 * minf(1.0, float(d["t"]))) * dt
	if s.bat(d, 0.03):
		salle.fxl.braise(p - Vector2(0, 9), -u * 30.0, d["c"], 0.5)


func f_boule(d: Dictionary, dt: float, _debut: bool) -> void:
	var u: Vector2 = d["s"]
	var p: Vector2 = (d["p"] as Vector2) + u * float(d["v"]) * dt
	d["p"] = p
	var c: Color = d["c"]
	if s.bat(d, 0.02):
		for i in 2:
			salle.fxl.braise(p - Vector2(randf_range(-5, 5), 9 + randf_range(-5, 5)), -u * 50.0 + Vector2(0, -20), c if i else d["c2"], 0.45)
	var fin := Salle.bord(p) > 1.0 or float(d["t"]) > 1.05
	for e in salle.ennemis:
		if e.pv > 0.0 and e.position.distance_to(p) < e.r + float(d["r"]):
			fin = true
	if fin:
		explose(p, float(d["re"]), float(d["deg"]), str(d["el"]), int(d["n"]))
		var o: Dictionary = d["o"]
		if o.has("nuage") or o.has("flaque"):
			s.ajoute({"k": "champ", "p": p, "genre": "nuage" if o.has("nuage") else "flaque", "r": float(d["re"]), "deg": 5.0 + 1.5 * int(d["n"]), "dur": 2.6 + 0.7 * int(d["n"]), "el": d["el"], "c": c, "c2": d["c2"], "soin": 0.0 if o.has("nuage") else 1.6})
		d["t"] = 99.0


func explose(p: Vector2, r: float, deg: float, el: String, n: int = 1) -> void:
	var c: Color = Jeu.ELEMENTS[el]["c"]
	var c2: Color = Jeu.ELEMENTS[el]["c2"]
	Son.joue({"feu": "feu_boom", "nature": "nature_boom", "givre": "givre_hit", "lumiere": "lumiere_cast", "foudre": "thunder"}.get(el, "arcane_hit"), -6.0 + n, 1.1 - 0.1 * n)
	salle.fxl.halo(p - Vector2(0, 6), r * 1.6, Color(c, 0.9), 0.35)
	salle.fxl.anneau(p, 6, r, c2, 0.35, 9)
	salle.fxl.etoile(p - Vector2(0, 10), r * 1.1, c2, 0.24)
	salle.fx.eclats(p - Vector2(0, 8), 10 + 8 * n, [c, c2, c.darkened(0.3)], 170, 0.5, -20 if el == "feu" else 200)
	for i in 6 + 4 * n:
		salle.fxl.braise(p - Vector2(0, 8), Vector2.from_angle(randf() * TAU) * randf_range(60, 200), c if i % 2 else c2, 0.6)
	if el == "feu":
		salle.brulure(p, r * 0.6)
	salle.tremble(2.0 + 1.5 * n)
	salle.zone(p, r, deg, 130.0, effet(el))


func f_rayon(d: Dictionary, dt: float, debut: bool) -> void:
	var h := salle.heros
	if d.has("tenu"):
		if h.etat != "canal" and float(d["t"]) > 0.06:
			d["t"] = maxf(float(d["t"]), float(d["dur"]) - 0.1)
		var e := salle.vise(h.position, h.sens, float(d["l"]) + 30.0)
		var v := Entrees.dir()
		if v == Vector2.ZERO and e != null:
			v = (e.position - h.position).normalized()
		if v != Vector2.ZERO:
			d["s"] = (d["s"] as Vector2).slerp(v.normalized(), minf(1.0, dt * 4.0))
		h.sens = d["s"]
		d["p"] = h.position
	var u: Vector2 = d["s"]
	var p: Vector2 = d["p"]
	if s.bat(d, 0.1 if d.has("tenu") else 9.0):
		var l := float(d["l"])
		var w := float(d["w"])
		var n := 0
		for e: Ennemi in salle.ennemis.duplicate():
			if e.pv <= 0.0:
				continue
			var q := (e.position - p).rotated(-u.angle())
			if q.x > -4.0 and q.x < l + e.r and absf(q.y) < w + e.r:
				h.frappe(e, float(d["deg"]), u, 26.0 if d.has("tenu") else 160.0, effet(str(d["el"])))
				n += 1
		if n > 0 and not d.has("tenu"):
			salle.fige_un_peu(0.05)
		salle.tremble(1.0 if d.has("tenu") else 4.0, u)
		for i in 6:
			salle.fxl.braise(p + u * randf() * l - Vector2(0, 10), u.orthogonal() * randf_range(-70, 70), d["c"], 0.4)
		if debut:
			salle.fxl.etoile(p + u * 12.0 - Vector2(0, 10), 50.0, d["c2"], 0.3)


func lum_rayon(o: Node2D, d: Dictionary, fin: float) -> void:
	var p := (d["p"] as Vector2) + (d["s"] as Vector2) * 12.0 - Vector2(0, 10)
	var u: Vector2 = d["s"]
	var k := fin * minf(1.0, float(d["t"]) * 14.0)
	var w := float(d["w"]) * k * (1.0 + 0.12 * sin(float(d["t"]) * 60.0))
	var b := p + u * float(d["l"])
	var n := u.orthogonal()
	for j in 4:
		var e: float = w * [2.2, 1.3, 0.7, 0.3][j]
		var c: Color = [Color(d["c"], 0.22), Color(d["c"], 0.5), Color(d["c2"], 0.7), Color(1, 1, 1, 0.95)][j]
		o.draw_primitive(PackedVector2Array([p - n * e * 0.6, p + n * e * 0.6, b + n * e, b - n * e]), PackedColorArray([c, c, Color(c, c.a * 0.25), Color(c, c.a * 0.25)]), PackedVector2Array())
		o.draw_circle(p, e * 0.7, c)
		o.draw_circle(b, e * 0.9, Color(c, c.a * 0.4))


func f_chute(d: Dictionary, _dt: float, _debut: bool) -> void:
	if float(d["t"]) > 0.24 and not d.has("boum"):
		d["boum"] = true
		var p: Vector2 = d["p"]
		var el := str(d["el"])
		var c: Color = d["c"]
		var gros := float(d["ech"]) > 1.6
		salle.fxl.anneau(p, 4, float(d["r"]) * 1.4, c, 0.3, 6 if not gros else 12)
		salle.fxl.halo(p - Vector2(0, 6), float(d["r"]) * 1.9, Color(c, 0.8), 0.28)
		salle.fx.eclats(p, 6 if not gros else 26, [Color("6e5e52"), c, Color.WHITE], 120 if not gros else 220, 0.45, 220)
		salle.tremble(1.6 if not gros else 8.0)
		if gros:
			Son.joue("quake", -1.0, 0.8)
			Son.joue("thunder", -3.0, 0.9)
			salle.onde.emit(p, 0.7, c)
			salle.fige_un_peu(0.08)
			salle.brulure(p, 26.0)
		else:
			Son.varie("choc", 3, -9.0)
		var o := effet(el)
		if gros:
			o["sonne"] = 1.2
		salle.zone(p, float(d["r"]), float(d["deg"]), 60.0 if not gros else 260.0, o)


func mat_chute(o: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	var p: Vector2 = d["p"]
	var k := clampf(t / 0.24, 0.0, 1.0)
	var a := PI * 0.5 + 0.18
	if str(d["obj"]) == "marteau":
		a = PI * 0.5
	var h := (1.0 - k * k) * float(d["h"])
	if str(d["obj"]) in ["etoile", "rocher", "boule"] and k >= 1.0:
		return
	Objets.trace(o, str(d["obj"]), p - Vector2(sin(0.18) * h, h + 9.0 * float(d["ech"])), a if str(d["obj"]) != "etoile" else t * 9.0, float(d["ech"]) * (1.0 if str(d["obj"]) != "epee" else 1.2), d["c"], fin if k >= 1.0 else 1.0)


func lum_chute(o: Node2D, d: Dictionary, _fin: float) -> void:
	var t := float(d["t"])
	if t < 0.26:
		var p: Vector2 = d["p"]
		var h := (1.0 - pow(t / 0.26, 2.0)) * float(d["h"])
		var w := 5.0 * float(d["ech"])
		o.draw_primitive(PackedVector2Array([p + Vector2(-w, -h), p + Vector2(w, -h), p + Vector2(0, -h - 90)]), PackedColorArray([Color(d["c"], 0.6), Color(d["c"], 0.6), Color(d["c"], 0)]), PackedVector2Array())


func sol_chute(o: Node2D, d: Dictionary, _fin: float) -> void:
	var t := float(d["t"])
	if t < 0.24:
		o.draw_set_transform(d["p"], 0.0, Sorts.P72)
		o.draw_arc(Vector2.ZERO, float(d["r"]) * (1.4 - t * 2.0), 0, TAU, 24, Color(d["c"], 0.7), 1.6)
		o.draw_set_transform(Vector2.ZERO)


func f_nova(d: Dictionary, _dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		for i in 18:
			var a := TAU * i / 18.0
			salle.fxl.braise(p - Vector2(0, 6), Vector2(cos(a), sin(a) * 0.7) * float(d["r"]) * 2.6, d["c"] if i % 2 else d["c2"], 0.5)
	var r := float(d["r"]) * minf(1.0, float(d["t"]) / 0.26)
	for e: Ennemi in salle.ennemis.duplicate():
		if e.pv > 0.0 and not (d["vus"] as Dictionary).has(e) and e.position.distance_to(p) < r + e.r:
			d["vus"][e] = true
			salle.heros.frappe(e, float(d["deg"]), (e.position - p).normalized(), float(d["recul"]), effet(str(d["el"])))


func sol_nova(o: Node2D, d: Dictionary, fin: float) -> void:
	var k := minf(1.0, float(d["t"]) / 0.26)
	var r := float(d["r"]) * (1.0 - pow(1.0 - k, 2.0))
	var p: Vector2 = d["p"]
	o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r, r * 0.7) * 1.3, Vector2(r, r * 0.7) * 2.6), false, Color(d["c"], 0.7 * fin))
	Sorts.cercle(o, p, r, Color(d["c2"], 0.8 * fin), float(d["t"]) * 4.0, 5)


func lum_nova(o: Node2D, d: Dictionary, fin: float) -> void:
	var k := minf(1.0, float(d["t"]) / 0.3)
	var r := float(d["r"]) * (1.0 - pow(1.0 - k, 2.0))
	for j in 3:
		Effets.arc_plat(o, (d["p"] as Vector2) - Vector2(0, 3 + 4 * j), maxf(0.0, r - 12.0 + 3.0 * j), r - 2.0 * j, 0.0, TAU, Color([d["c"], d["c"], d["c2"]][j], [0.4, 0.45, 0.6][j] * fin), 26)
	if str(d["el"]) == "feu":
		for i in 16:
			var a := TAU * i / 16.0
			var q := (d["p"] as Vector2) + Vector2(cos(a), sin(a) * 0.72) * r
			var hh := (12.0 + 8.0 * sin(float(d["t"]) * 40.0 + i * 2.0)) * fin + 1.0
			o.draw_colored_polygon(PackedVector2Array([q + Vector2(-5, 2), q + Vector2(0, -hh), q + Vector2(5, 2)]), Color(1.0, 0.6, 0.2, 0.7 * fin))


func f_vortex(d: Dictionary, dt: float, _debut: bool) -> void:
	var p: Vector2 = d["p"]
	var r := float(d["r"])
	s.aspire(p, r * 1.5, 120.0, dt)
	if randf() < dt * 50.0:
		var a := randf() * TAU
		var q := Vector2(cos(a), sin(a) * 0.7) * r
		salle.fxl.braise(p + q, -q * 2.0 + q.orthogonal() * 1.4, d["c"], 0.5)
	if s.bat(d, 0.2):
		salle.zone(p, r * 0.75, float(d["deg"]), 0.0, effet(str(d["el"])).merged({"doux": true}))
	if float(d["t"]) > float(d["dur"]) - 0.12 and not d.has("boum"):
		d["boum"] = true
		explose(p, r, float(d["deg"]) * 3.0, str(d["el"]), int(d["n"]))


func sol_vortex(o: Node2D, d: Dictionary, fin: float) -> void:
	var p: Vector2 = d["p"]
	var r := float(d["r"])
	o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r, r * 0.66) * 1.5, Vector2(r, r * 0.66) * 3.0), false, Color(d["c"], 0.8 * fin))
	o.draw_set_transform(p, 0.0, Sorts.P72)
	for i in 5:
		var a := -float(d["t"]) * (3.0 + i) + i * 1.3
		o.draw_arc(Vector2.ZERO, r * (1.0 - 0.17 * i) * fin, a, a + 4.2, 26, Color(d["c2"], 0.35 + 0.1 * i), 3.0)
	o.draw_set_transform(Vector2.ZERO)


func mat_vortex(o: Node2D, d: Dictionary, fin: float) -> void:
	trou(o, d["p"], float(d["r"]) * 0.42 * fin, d["c"])


## Disque d'ombre avec un bord brillant.
static func trou(o: Node2D, p: Vector2, r: float, c: Color) -> void:
	if r < 1.0:
		return
	o.draw_set_transform(p, 0.0, Sorts.P72)
	o.draw_circle(Vector2.ZERO, r * 1.08, c.darkened(0.3))
	o.draw_circle(Vector2.ZERO, r, Color("06030e"))
	o.draw_set_transform(Vector2.ZERO)


func f_orbe(d: Dictionary, dt: float, _debut: bool) -> void:
	var p: Vector2 = (d["p"] as Vector2) + (d["s"] as Vector2) * float(d["v"]) * dt
	d["p"] = p
	s.aspire(p, float(d["r"]) * 2.4, 60.0, dt)
	if s.bat(d, 0.16):
		salle.zone(p, float(d["r"]), float(d["deg"]), 10.0, effet(str(d["el"])).merged({"doux": true}))
		salle.fxl.braise(p - Vector2(0, 12), Vector2.from_angle(randf() * TAU) * 60.0, d["c"], 0.6)
	if Salle.bord(p) > 1.05:
		d["t"] = 99.0


func mat_orbe(o: Node2D, d: Dictionary, fin: float) -> void:
	var p := (d["p"] as Vector2) - Vector2(0, 14)
	var r := float(d["r"]) * 0.62 * fin * minf(1.0, float(d["t"]) * 5.0)
	o.draw_circle(p, r * 1.1, (d["c"] as Color).darkened(0.35))
	o.draw_circle(p, r, Color("0a0416"))
	for i in 3:
		var a := float(d["t"]) * (4.0 + i) + i * 2.1
		o.draw_arc(p, r * (0.9 - 0.25 * i), a, a + 2.4, 12, Color(d["c2"], 0.8), 1.6)


func lum_orbe(o: Node2D, d: Dictionary, fin: float) -> void:
	var p := (d["p"] as Vector2) - Vector2(0, 14)
	var r := float(d["r"]) * 1.5
	o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(d["c"], 0.6 * fin))


## Zones au sol : épines, source, sanctuaire, nuage, flaque.
func f_champ(d: Dictionary, dt: float, _debut: bool) -> void:
	var g := str(d["genre"])
	var h := salle.heros
	if g == "source":
		d["p"] = h.position
	var p: Vector2 = d["p"]
	var r := float(d["r"])
	var dedans := h.position.distance_to(p) < r + 4.0
	if g == "sanctuaire" and dedans:
		h.abri = 0.15
	if g == "nuage" and randf() < dt * 26.0:
		var a := randf() * TAU
		salle.fx.fumee_c(p + Vector2(cos(a), sin(a) * 0.7) * r * sqrt(randf()), Vector2(0, -8), randf_range(8, 16), 0.9, d["c"])
	if g in ["source", "sanctuaire"] and randf() < dt * 22.0:
		var a := randf() * TAU
		salle.fxl.braise(p + Vector2(cos(a), sin(a) * 0.7) * r * sqrt(randf()), Vector2(0, -50), d["c2"], 0.8)
	if s.bat(d, 0.4):
		if float(d["soin"] if d.has("soin") else 0.0) > 0.0 and dedans:
			h.soigne(float(d["soin"]))
		var o := effet(str(d["el"]), 0.8)
		o["doux"] = true
		if g == "flaque":
			o["givre"] = 1.0
		salle.zone(p, r, float(d["deg"]), 0.0, o)
		if g == "epines":
			for i in 3:
				var a := randf() * TAU
				s.ajoute({"k": "pic", "m": "ronce", "p": salle.borne(p + Vector2(cos(a), sin(a) * 0.7) * r * sqrt(randf()), 3.0, true), "r": 0.0, "h": randf_range(12, 22), "deg": 0.0, "dur": 0.6, "inc": randf_range(-0.4, 0.4), "el": d["el"], "muet": true})


func sol_champ(o: Node2D, d: Dictionary, fin: float) -> void:
	var p: Vector2 = d["p"]
	var r := float(d["r"])
	o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r, r * 0.66) * 1.4, Vector2(r, r * 0.66) * 2.8), false, Color(d["c"], 0.75 * fin))
	Sorts.cercle(o, p, r, Color(d["c2"], 0.65 * fin), float(d["t"]) * 0.8, {"sanctuaire": 6, "source": 4, "flaque": 8}.get(str(d["genre"]), 5))


func lum_champ(o: Node2D, d: Dictionary, fin: float) -> void:
	if str(d["genre"]) == "sanctuaire":
		for i in 8:
			var a := TAU * i / 8.0 + float(d["t"]) * 0.3
			Objets.pilier(o, (d["p"] as Vector2) + Vector2(cos(a), sin(a) * 0.62) * float(d["r"]), 7.0, 46.0, d["c"], 0.7 * fin)


func f_pilier(d: Dictionary, _dt: float, debut: bool) -> void:
	if debut:
		if d.has("suit") and is_instance_valid(d["suit"]) and (d["suit"] as Ennemi).pv > 0.0:
			d["p"] = (d["suit"] as Ennemi).position
		var p: Vector2 = d["p"]
		var c: Color = d["c"]
		if d["sang"]:
			Son.joue("nature_boom", -8.0, 0.7)
			salle.fx.eclats(p, 18, [Color("c0182c"), Color("ff5a6e"), Color("7a0c1c")], 200, 0.7, 260, -PI / 2, 0.7)
		else:
			Son.joue("lumiere_cast" if str(d["el"]) == "lumiere" else "foudre_hit", -8.0, 0.8)
			salle.fx.eclats(p, 8, [c, Color.WHITE], 140, 0.4, 200)
		salle.fxl.halo(p, 50, Color(c, 0.8), 0.3)
		salle.fxl.anneau(p, 4, float(d["r"]) * 1.5, c, 0.3, 6)
		salle.tremble(2.5)
		salle.brulure(p, 9.0)
		salle.zone(p, float(d["r"]), float(d["deg"]), 60.0, effet(str(d["el"])))


func lum_pilier(o: Node2D, d: Dictionary, fin: float) -> void:
	Objets.pilier(o, d["p"], float(d["r"]) * 0.9 * (0.6 + 0.4 * fin), 260.0 if not d["sang"] else 90.0 * minf(1.0, float(d["t"]) * 9.0), d["c"], fin)


func f_orbite(d: Dictionary, _dt: float, _debut: bool) -> void:
	var p := salle.heros.position
	d["p"] = p
	var t := float(d["t"])
	for i in int(d["nb"]):
		var a := t * 5.0 + TAU * i / int(d["nb"])
		var rr := 40.0 + 10.0 * sin(t * 3.0 + i)
		var q := p + Vector2(cos(a), sin(a) * 0.72) * rr
		for e: Ennemi in salle.ennemis.duplicate():
			if e.pv > 0.0 and e.position.distance_to(q) < e.r + 9.0 and float((d["vus"] as Dictionary).get(e, -9.0)) < t - 0.3:
				d["vus"][e] = t
				salle.heros.frappe(e, float(d["deg"]), (e.position - p).normalized(), 50.0, effet(str(d["el"])))
	for q2 in salle.tirs:
		if not bool(q2["ami"]) and (q2["p"] as Vector2).distance_to(p) < 52.0 and s.bat(d, 0.12):
			q2["t"] = 99.0


func mat_orbite(o: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	for i in int(d["nb"]):
		var a := t * 5.0 + TAU * i / int(d["nb"])
		var q := (d["p"] as Vector2) + Vector2(cos(a), sin(a) * 0.72) * (40.0 + 10.0 * sin(t * 3.0 + i)) - Vector2(0, 12)
		Objets.trace(o, str(d["m"]), q, a * 2.0, 1.0, d["c"], minf(fin, t * 6.0))


func f_totem(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	var h := salle.heros
	if debut:
		Son.joue("champion", -8.0, 1.1)
		salle.tremble(3.0)
		salle.fx.eclats(p, 12, [Color("6e5e52"), d["c"]], 120, 0.5, 220)
	if h.position.distance_to(p) < float(d["r"]) and float(d["ardeur"]) > 0.0:
		h.ardeur = maxf(h.ardeur, 0.2)
		h.ardeur_k = float(d["ardeur"])
	if randf() < dt * 14.0:
		var a := randf() * TAU
		salle.fxl.braise(p + Vector2(cos(a), sin(a) * 0.7) * float(d["r"]) * randf(), Vector2(0, -60), d["c"], 0.7)
	if s.bat(d, 0.8):
		salle.fxl.anneau(p, 8, float(d["r"]), d["c"], 0.5, 7)
		salle.fxl.halo(p - Vector2(0, 30), 50, Color(d["c"], 0.7), 0.4)
		Son.joue("rune_glow", -14.0, 0.8)
		salle.zone(p, float(d["r"]), float(d["deg"]), 40.0, effet(str(d["el"])))
		if float(d["soin"]) > 0.0 and h.position.distance_to(p) < float(d["r"]):
			h.soigne(float(d["soin"]) * 2.0)


func sol_totem(o: Node2D, d: Dictionary, fin: float) -> void:
	var p: Vector2 = d["p"]
	var r := float(d["r"])
	o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r, r * 0.66) * 1.3, Vector2(r, r * 0.66) * 2.6), false, Color(d["c"], 0.6 * fin))
	Sorts.cercle(o, p, r, Color(d["c"], 0.6 * fin), float(d["t"]) * 0.7, 4)


func mat_totem(o: Node2D, d: Dictionary, fin: float) -> void:
	Objets.plante(o, str(d["objet"]), d["p"], float(d["t"]), d["c"], fin)


func f_spectre(d: Dictionary, dt: float, debut: bool) -> void:
	if debut and not d.has("muet"):
		Son.joue("summon_spirit", -10.0, 1.1)
	var u: Vector2 = d["s"]
	d["p"] = (d["p"] as Vector2) + u * float(d["v"]) * dt
	if s.bat(d, 0.03):
		salle.fxl.braise((d["p"] as Vector2) - u * 18.0 - Vector2(0, randf_range(0, 16)), -u * 30.0, d["c"], 0.5)
	s.traverse(d, effet(str(d["el"])), 150.0)


func lum_spectre(o: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	Objets.trace(o, "spectre", (d["p"] as Vector2) - Vector2(0, 14 + 3.0 * absf(sin(t * 18.0))), (d["s"] as Vector2).angle(), 1.1, d["c"], fin * minf(1.0, t * 6.0))


func f_boomerang(d: Dictionary, dt: float, _debut: bool) -> void:
	var t := float(d["t"])
	var m := float(d["dur"]) * 0.5
	var p: Vector2 = d["p"]
	if t < m:
		p += (d["s"] as Vector2) * float(d["v"]) * (1.0 - t / m) * dt * 1.6
	else:
		if not d.has("retour"):
			d["retour"] = true
			(d["touches"] as Dictionary).clear()
		p = p.move_toward(salle.heros.position, float(d["v"]) * (t - m) / m * dt * 2.4)
		if p.distance_to(salle.heros.position) < 12.0:
			d["t"] = 99.0
			salle.heros.cd[str(d["el"])] = float(salle.heros.cd[str(d["el"])]) * 0.6
			Son.joue("shield_up", -14.0, 1.6)
	d["p"] = p
	if s.bat(d, 0.07):
		Son.joue("sw_air", -15.0, 1.3)
		salle.fxl.braise(p - Vector2(0, 10), Vector2.from_angle(randf() * TAU) * 50.0, d["c"], 0.4)
	s.traverse(d, effet(str(d["el"])), 90.0)


func mat_boomerang(o: Node2D, d: Dictionary, _fin: float) -> void:
	Objets.trace(o, "hache", (d["p"] as Vector2) - Vector2(0, 10), float(d["t"]) * 22.0, 1.0 + 0.3 * int(d["n"]), d["c"])


func lum_boomerang(o: Node2D, d: Dictionary, _fin: float) -> void:
	var a := float(d["t"]) * 22.0
	for i in 2:
		o.draw_arc((d["p"] as Vector2) - Vector2(0, 10), float(d["r"]), a + i * PI - 1.6, a + i * PI, 12, Color(d["c"], 0.7), 3.0)


func mat_fleche(o: Node2D, d: Dictionary, _fin: float) -> void:
	Objets.trace(o, str(d["obj"]), (d["p"] as Vector2) - Vector2(0, 10), (d["s"] as Vector2).angle(), float(d["ech"]), d.get("c", Jeu.ELEMENTS[d["el"]]["c"]))


func lum_fleche(o: Node2D, d: Dictionary, _fin: float) -> void:
	var p := (d["p"] as Vector2) - Vector2(0, 10)
	var u: Vector2 = d["s"]
	var n := u.orthogonal() * 2.6 * float(d["ech"])
	var c: Color = d.get("c", Jeu.ELEMENTS[d["el"]]["c"])
	o.draw_primitive(PackedVector2Array([p + n, p - n, p - u * 44.0 * float(d["ech"])]), PackedColorArray([Color(c, 0.6), Color(c, 0.6), Color(c, 0)]), PackedVector2Array())
	if d.has("lueur"):
		var r := 11.0 * float(d["ech"])
		o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r, r) * 1.6, Vector2(r, r) * 3.2), false, Color(c, 0.8))


func mat_ame(o: Node2D, d: Dictionary, _fin: float) -> void:
	if str(d["obj"]) != "":
		Objets.trace(o, str(d["obj"]), (d["p"] as Vector2) - Vector2(0, 10), (d["s"] as Vector2).angle(), 0.9, d["c"])


func lum_ame(o: Node2D, d: Dictionary, _fin: float) -> void:
	var p := (d["p"] as Vector2) - Vector2(0, 10)
	o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(12, 12), Vector2(24, 24)), false, Color(d["c"], 0.9))
	o.draw_circle(p, 2.6, Color(1, 1, 1, 0.9))


func mat_boule(o: Node2D, d: Dictionary, _fin: float) -> void:
	var p := (d["p"] as Vector2) - Vector2(0, 10)
	if (d["o"] as Dictionary).has("fleche"):
		Objets.trace(o, "fleche", p, (d["s"] as Vector2).angle(), 1.1 + 0.2 * int(d["n"]), d["c"])
	else:
		Objets.trace(o, "boule", p, 0.0, 0.75 + 0.3 * int(d["n"]) + 0.06 * sin(float(d["t"]) * 40.0), d["c"])


func lum_boule(o: Node2D, d: Dictionary, _fin: float) -> void:
	var p := (d["p"] as Vector2) - Vector2(0, 10)
	var r := 22.0 + 8.0 * int(d["n"])
	o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(d["c"], 0.9))


## Lame spectrale : un trait qui coupe à travers p.
func f_spectrale(d: Dictionary, _dt: float, debut: bool) -> void:
	if not debut:
		return
	var u := Vector2.from_angle(float(d["a"])) * float(d.get("l", 74.0))
	var p: Vector2 = d["p"]
	salle.fxl.trait_(p - u - Vector2(0, 10), p + u - Vector2(0, 10), Color("b8e0ff"), 0.3, 9.0)
	Son.joue("lame_%d" % (randi() % 3), -12.0, 1.4)
	for e: Ennemi in salle.ennemis.duplicate():
		if e.pv > 0.0 and Geometry2D.get_closest_point_to_segment(e.position, p - u, p + u).distance_to(e.position) < e.r + 10.0:
			salle.heros.frappe(e, float(d["deg"]), Vector2.ZERO, 0.0, {"echo": true, "fus": true, "doux": true, "c": Color("b8e0ff")})


func f_meteore(d: Dictionary, dt: float, debut: bool) -> void:
	var p: Vector2 = d["p"]
	if debut:
		Son.joue("feu_boom", -4.0, 0.4)
	var t := float(d["t"])
	if t < 0.85:
		salle.tremble(2.0 + 6.0 * t)
		for i in 3:
			salle.fxl.braise(p + Vector2(110, -260) * (1.0 - t / 0.85) + Vector2(randf_range(-20, 20), randf_range(-30, 10)), Vector2(90, -160), [Color("ff7a24"), Color("ffd860"), Color("7f9cff")][i], 0.8)
	elif not d.has("boum"):
		d["boum"] = true
		explose(p, float(d["r"]), 0.01, "feu", 2)
		salle.tremble(14.0)
		salle.fige_un_peu(0.12)
		salle.onde.emit(p, 1.0, Color("ffb06a"))
		Son.joue("lame_boom", 1.0, 0.5)
		Son.joue("quake", 1.0, 0.7)
		var o := effet("feu", 2.0)
		o["ult"] = true
		salle.zone(p, float(d["r"]), float(d["deg"]), 320.0, o)
		for i in 12:
			salle.brulure(p + Vector2.from_angle(i * 2.4) * 15.0 * sqrt(i), 22.0)
			salle.fx.fumee(p + Vector2.from_angle(TAU * i / 12.0) * 20.0, Vector2.from_angle(TAU * i / 12.0) * 150.0, 18.0, 1.4)


func sol_meteore(o: Node2D, d: Dictionary, fin: float) -> void:
	var t := float(d["t"])
	var p: Vector2 = d["p"]
	var r := float(d["r"])
	o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r, r * 0.66) * 1.3, Vector2(r, r * 0.66) * 2.6), false, Color(1.0, 0.4, 0.15, 0.9 * fin))
	for i in 3:
		Sorts.cercle(o, p, r * (1.0 - 0.27 * i) * minf(1.0, t * 5.0), Color([Color("7f9cff"), Color("ff8a3a"), Color("ffe08a")][i], 0.8 * fin), t * (2.0 + i) * (1 if i % 2 else -1), 5 + i)


func mat_meteore(o: Node2D, d: Dictionary, _fin: float) -> void:
	var t := float(d["t"])
	if t < 0.86:
		Objets.trace(o, "rocher", (d["p"] as Vector2) + Vector2(110, -260) * (1.0 - pow(t / 0.86, 1.6)) - Vector2(0, 20), t * 3.0, 4.6, Color("d0602a"))


func lum_meteore(o: Node2D, d: Dictionary, _fin: float) -> void:
	var t := float(d["t"])
	if t < 0.86:
		var p := (d["p"] as Vector2) + Vector2(110, -260) * (1.0 - pow(t / 0.86, 1.6)) - Vector2(0, 20)
		var u := Vector2(110, -260).normalized()
		var n := u.orthogonal() * 44.0
		o.draw_primitive(PackedVector2Array([p + n, p - n, p + u * 210.0]), PackedColorArray([Color(1, 0.5, 0.15, 0.8), Color(1, 0.5, 0.15, 0.8), Color(1, 0.3, 0.1, 0)]), PackedVector2Array())
		o.draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(90, 90), Vector2(180, 180)), false, Color(1, 0.55, 0.2, 0.9))
	else:
		var k := maxf(0.0, 1.0 - (t - 0.86) / 0.6)
		Objets.pilier(o, d["p"], 70.0 * k, 300.0, Color("ff9a4a"), k)
