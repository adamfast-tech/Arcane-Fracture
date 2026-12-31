class_name Gharok
extends Boss
## Seigneur des gobelins, possédé par la Fracture. Il marche sur toi, hache en main. 1 : combos et bond.
## 2 : les tambours battent des couronnes au sol. 3 : il tournoie, et les crevasses s'ouvrent.

const AMBRE := Color("ffb050")
const ROSE := Color("f070ff")
var _comb := 0
var _tour := 0.0
var _vol: Dictionary = {} ## bond en cours : {de, vers, t, dur}
var _tic2 := 0.0


func _ready() -> void:
	super._ready()
	nom = "Gharok, le Possédé"
	seuils = [0.3, 0.62]
	couleur = Color("e08a30")


func tick(dt: float) -> void:
	if not _effets(dt):
		return
	_phase += dt
	_ta += dt
	vulnerable = maxf(0.0, vulnerable - dt)
	if vulnerable > 0.0:
		sp.teinte(Color("ffe08a"), 0.35 + 0.2 * sin(_phase * 14.0))
	_deroule(dt)
	var h := salle.heros.position
	if phase == 1 and pv < pv_max * 0.62:
		_change(2, "Les tambours de guerre !")
	elif phase == 2 and pv < pv_max * 0.3:
		_change(3, "La Fracture le dévore !")
	if not _vol.is_empty():
		_vole(dt)
		return
	if _tour > 0.0:
		_tournoie(dt)
		return
	if _anim in ["repos", "marche"] and vulnerable <= 0.0:
		var u := (h - position)
		if u.length() > 44.0:
			position = salle.borne(position + u.normalized() * float(d["vit"]) * (1.0 + 0.16 * (phase - 1)) * dt, r)
			sens = u.normalized()
			sp.montre("marche", int(_phase / 0.1) % 8, Planche.dir_de(sens))
		else:
			sp.montre("repos", int(_phase / 0.4) % 2, Planche.dir_de(u))
	else:
		_joue_anim()
	if vulnerable > 0.0:
		return
	_suivant -= dt
	if _suivant <= 0.0 and salle.heros.etat != "mort":
		_choisit(h)


func _joue_anim() -> void:
	var dd := Planche.dir_de(sens)
	match _anim:
		"hache":
			sp.montre("charge" if _ta < 0.5 else "balaie", mini(2, int(_ta / 0.17)) if _ta < 0.5 else int((_ta - 0.5) / 0.07), dd)
			if _ta > 0.95:
				_pose("repos")
		"ecrase":
			sp.montre("charge" if _ta < 0.7 else "bond", mini(2, int(_ta / 0.2)) if _ta < 0.7 else int((_ta - 0.7) / 0.08), dd)
			if _ta > 1.2:
				_pose("repos")
		"cri":
			sp.montre("cri", int(_ta / 0.12) % 3, dd)
			if _ta > 1.1:
				_pose("repos")
		"sonne":
			sp.montre("charge", 0, dd)
			if vulnerable <= 0.0:
				_pose("repos")


func _choisit(h: Vector2) -> void:
	sens = (h - position).normalized()
	var loin := h.distance_to(position) > 110.0
	var choix: Array[String] = ["hache", "hache", "crevasses"]
	if loin:
		choix = ["bond", "bond", "crevasses"]
	if salle.ennemis.size() < 3:
		choix.append("troupe")
	if phase >= 2:
		choix.append("tambours")
	if phase == 3:
		choix.append_array(["toupie", "toupie", "fractures"])
	var vite: float = [1.0, 0.86, 0.74][phase - 1]
	_suivant = 2.0 * vite
	match _tire_au_sort(choix):
		"hache":
			_comb = 0
			_dernier = "hache"
			for i in 1 + phase:
				_apres(0.62 * i, _coup_hache.bind(i))
			_suivant += 0.55 * phase
		"bond":
			_saute(h, 0.85)
			if phase == 3:
				_apres(1.35, func() -> void: _saute(salle.heros.position, 0.7))
				_suivant += 1.2
		"crevasses":
			_pose("ecrase")
			Son.joue("telegraph", -8.0, 0.8)
			var a := sens.angle()
			var n := 3 + 2 * int(phase >= 2)
			for i in n:
				var b := a + (i - (n - 1) / 2) * 0.5
				_ligne(position, b, 330.0, 20.0, 0.75, float(d["deg"]), AMBRE, salle.crevasse.bind(position, b, 330.0))
		"troupe":
			_pose("cri")
			Son.joue("roar_stag", -4.0, 0.8)
			for i in 2 + int(phase >= 2):
				salle.invoque(["gobelin", "gobelin_archer"][i % 2], salle._point_libre(80.0), 0.9)
		"tambours":
			_pose("cri")
			for i in 5: # couronnes alternées : on danse entre les battements
				_apres(0.55 * i, _tambour.bind(i))
			_suivant += 2.2
		"toupie":
			_pose("cri")
			_ligne(position, sens.angle(), 60.0, 60.0, 0.7, 0.0, ROSE)
			_apres(0.7, func() -> void: _tour = 2.6)
			_suivant += 3.4
		"fractures":
			_pose("cri")
			salle.embrase(1.2)
			_suivant += 0.6


func _coup_hache(i: int) -> void:
	sens = (salle.heros.position - position).normalized()
	_pose("hache")
	_ta = 0.05
	var a := sens.angle()
	position = salle.borne(position + sens * 16.0, r)
	salle.alerte({"forme": "secteur", "p": position, "a": a, "r": 74.0, "ouv": 2.3, "dur": 0.46, "deg": float(d["deg"]), "src": self, "c": AMBRE, "fait": _balaye.bind(a, 1.0 if i % 2 == 0 else -1.0)})
	Son.joue("telegraph", -11.0, 1.0 + 0.1 * i)


func _balaye(a: float, s: float) -> void:
	salle.fx.croissant(position - Vector2(0, 10), a, s, 78.0, Color("ffd28a"), 0.26, 2.5)
	salle.tremble(4.0, Vector2.from_angle(a))
	Son.joue("sw_lourd_0", -4.0, 0.9)
	if phase >= 2:
		for k in 3:
			salle.tir(position, Vector2.from_angle(a + (k - 1) * 0.3) * 130.0, 11.0, ROSE, 4.5, 2.4)


func _saute(vers: Vector2, dur: float) -> void:
	vers = salle.borne(vers, r)
	sens = (vers - position).normalized()
	_vol = {"de": position, "vers": vers, "t": 0.0, "dur": dur}
	_cercle(vers, 54.0, dur, float(d["deg"]) + 4.0, AMBRE)
	Son.joue("roar_stag", -9.0, 1.2)


func _vole(dt: float) -> void:
	_vol["t"] = float(_vol["t"]) + dt
	var k := clampf((float(_vol["t"]) / float(_vol["dur"]) - 0.3) / 0.7, 0.0, 1.0)
	sp.montre("charge" if k <= 0.0 else "bond", 2 if k <= 0.0 else int(k * 2.9), Planche.dir_de(sens))
	position = (_vol["de"] as Vector2).lerp(_vol["vers"], k)
	sp.position.y = -sin(k * PI) * 76.0
	if float(_vol["t"]) >= float(_vol["dur"]):
		sp.position.y = 0.0
		_vol = {}
		salle.tremble(9.0)
		_couronne(position, 8 + 4 * int(phase >= 2), 118.0, 11.0, AMBRE, randf())
		_suivant = maxf(_suivant, 0.9)


func _tambour(i: int) -> void:
	Son.joue("quake", -5.0, 0.7 + 0.05 * i)
	salle.tremble(4.0)
	salle.fxl.anneau(position, 6, 60, AMBRE, 0.3, 8)
	var r0 := 62.0 + 46.0 * (i % 3)
	for k in int(r0 / 10.0):
		var q := position + Vector2.from_angle(TAU * k / float(int(r0 / 10.0)) + i) * r0 * Vector2(1.0, 0.8)
		if Salle.bord(q) < 1.0:
			_cercle(q, 21.0, 0.72, 13.0, AMBRE, _braise.bind(q))


func _braise(q: Vector2) -> void:
	salle.fxl.halo(q, 34, Color(1.0, 0.6, 0.2), 0.25)
	salle.fx.eclats(q, 5, [AMBRE, Color("ffe08a"), Color("6e5e52")], 90, 0.4, 200)


func _tournoie(dt: float) -> void:
	_tour -= dt
	_tic2 -= dt
	sens = sens.rotated(dt * 22.0)
	sp.montre("tourne", 0, Planche.dir_de(sens))
	var u := (salle.heros.position - position)
	position = salle.borne(position + u.normalized() * 128.0 * dt, r)
	if u.length() < 48.0:
		salle.heros.recoit(15.0, position)
	if _tic2 <= 0.0:
		_tic2 = 0.16
		salle.fx.croissant(position - Vector2(0, 10), sens.angle(), 1.0, 50.0, Color("ffd28a"), 0.2, 3.0)
		salle.tir(position, sens * 120.0, 9.0, ROSE, 4.0, 2.4)
		Son.joue("sw_air", -10.0, 0.8)
	if _tour <= 0.0:
		_pose("sonne")
		vulnerable = 2.4
		salle.message.emit("Il titube ! Frappe !")


func _change(n: int, t2: String) -> void:
	phase = n
	_file.clear()
	_vol = {}
	sp.position.y = 0.0
	_tour = 0.0
	salle.alertes.clear()
	_pose("cri")
	_suivant = 1.6
	Son.joue("roar_stag", 0.0, 0.62)
	salle.tremble(10.0)
	salle.message.emit(t2)
	_couronne(position, 14, 105.0, 10.0, ROSE)


func subit(deg: float, dr: Vector2, recul: float) -> float:
	if vulnerable > 0.0:
		deg *= 1.4
	if phase == 1:
		pv = maxf(pv, pv_max * 0.45 + deg)
	return super.subit(deg, dr, recul)


func fini() -> void:
	sp.position.y = 0.0
	_a_genoux("roar_stag")
	sp.montre("charge", 0, 0)
	sp.teinte(Color("ffffff"), 0.12)
