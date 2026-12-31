class_name Ennemi
extends Node2D
## Créature. Approche ou garde ses distances, s'arme (alerte visible), frappe, se repose. Son « mode » (data/ennemis.json)
## décide de sa façon de frapper ; le Grand Cerf, la dryade, le feu-follet et la pixie ont la leur.

var salle: Salle
var genre := "champignon"
var d: Dictionary = {}
var sp: Planche
var pv := 1.0
var pv_max := 1.0
var r := 8.0
var vit_max := 0.0
var etat := "marche" ## marche, arme, frappe, repos, sonne
var t := 0.0
var sens := Vector2.DOWN
var v := Vector2.ZERO ## élan reçu (recul)
var givre := 0.0
var feu := 0.0
var feu_d := 0.0
var sang := 0.0
var sang_d := 0.0
var marque := 0.0 ## désigné par la lumière : +15 % de dégâts reçus
var venin := 0.0
var venin_d := 0.0
var _sonne := 0.0 ## étourdissement restant
var eclair := 0.0
var _tic := 0.0
var _phase := 0.0
var _pause := 0.0
var _touche := false
var _biais := 1.0
var _n := 0
var _cri_fait := false
var mode := ""
var nom_image := ""
var _but := Vector2.ZERO
var _depart := Vector2.ZERO


func _ready() -> void:
	d = Jeu.ennemis_db[genre]
	mode = str(d.get("mode", ""))
	pv_max = float(d["pv"]) * (1.0 + 0.13 * (Jeu.salle - 1) if int(d["cout"]) < 99 and genre != "hydre_tete" else 1.0) * Jeu.durete()
	if genre == "lapin" and Destin.a("lapin_mort"): # effet papillon : ils se souviennent
		pv_max *= 1.4
	if genre == "sylvarche" and Destin.a("sylvarche_partage") or genre == "gharok" and Destin.a("gharok_averti"):
		pv_max *= 0.85
	if genre == "gharok" and Destin.a("hache_volee"):
		d = d.duplicate()
		d["deg"] = float(d["deg"]) * 0.75
		d["vit"] = float(d["vit"]) * 1.2
	pv = pv_max
	r = float(d["r"])
	vit_max = float(d["vit"])
	nom_image = str(d.get("image", genre))
	if mode == "reflet":
		nom_image = Planche.classe(salle.reflet())
	sp = Planche.de(nom_image)
	if salle.ecl != null:
		salle.ecl.acteur(sp, nom_image)
	add_child(sp)
	_biais = 1.0 if randf() < 0.5 else -1.0
	_pause = randf_range(0.2, 0.9)
	_phase = randf() * 3.0


func lourd() -> bool:
	return bool(d.get("lourd", false))


func tick(dt: float) -> void:
	if not _effets(dt):
		return
	if _sonne > 0.0:
		_sonne -= dt
		v = v.lerp(Vector2.ZERO, minf(1.0, dt * 7.0))
		position = salle.borne(position + v * dt, r, bool(d.get("vole", false)))
		return
	var k := dt * (0.5 if givre > 0.0 else 1.0)
	t += k
	_phase += k
	v = v.lerp(Vector2.ZERO, minf(1.0, dt * 7.0))
	position += v * dt
	match etat:
		"marche":
			_marche(k)
		"arme":
			_arme(k)
		"frappe":
			_frappe(k)
		"repos":
			sp.montre(_a("marche"), int(_phase / 0.16) % sp.nb(_a("marche")), Planche.dir_de(sens))
			if t > float(d.get("repos", 1.0)):
				_etat("marche")
		"sonne":
			sp.montre(_a("marche"), 0)
			if t > _pause:
				_pause = 0.2
				_etat("marche")
	position = salle.borne(position, r, bool(d.get("vole", false)))


## Les Reflets portent l'image d'un héros : leurs mouvements s'appellent autrement.
func _a(n: String) -> String:
	if mode == "reflet":
		return {"marche": "course", "charge": "charge", "bond": "taille1"}[n]
	return n


func _etat(e: String) -> void:
	etat = e
	t = 0.0


## Brûlure, saignement, givre, éclat blanc. Faux si l'ennemi en meurt.
func _effets(dt: float) -> bool:
	eclair = maxf(0.0, eclair - dt * 8.0)
	_blanchit(eclair)
	givre = maxf(0.0, givre - dt)
	feu = maxf(0.0, feu - dt)
	sang = maxf(0.0, sang - dt)
	marque = maxf(0.0, marque - dt)
	venin = maxf(0.0, venin - dt)
	if venin <= 0.0:
		venin_d = 0.0
	if givre > 0.0:
		sp.teinte(Color("8fe0ff"), 0.55)
	elif venin > 0.0 and feu <= 0.0:
		sp.teinte(Color("7ae04a"), 0.34)
	elif feu > 0.0:
		sp.teinte(Color("ff8a3a"), 0.4 + 0.15 * sin(_phase * 20.0))
	elif sang > 0.0:
		sp.teinte(Color("e0304a"), 0.3)
	else:
		sp.teinte(Color(str(d.get("teinte", "ffffff"))), 0.42 if d.has("teinte") else 0.0)
	if mode == "reflet" and givre <= 0.0:
		sp.teinte(Color("7fb0ff"), 0.6)
	if feu > 0.0 or sang > 0.0 or venin > 0.0:
		_tic -= dt
		if _tic <= 0.0:
			_tic = 0.5
			var q := (feu_d if feu > 0.0 else 0.0) * 0.5 + (sang_d if sang > 0.0 else 0.0) * 0.5 + venin_d * 0.5
			q *= salle.heros.force({"echo": true, "doux": true}, self)
			var c := Color("ff9a4a") if feu > 0.0 else (Color("ff5a6e") if sang > 0.0 else Color("9ae06a"))
			pv -= q
			salle.fx.texte(position - Vector2(0, 24 if self != salle.boss else 60), str(maxi(1, roundi(q))), c)
			salle.fx.eclats(position - Vector2(0, 10), 4, [c, c.lightened(0.4)], 50, 0.4, -60 if feu > 0.0 else 160)
			if pv <= 0.0:
				fini()
				return false
	return true


func _marche(dt: float) -> void:
	var h := salle.heros.position - position
	var l := h.length()
	var u := h / maxf(1.0, l)
	var m := u
	var ecart := float(d.get("ecart", 0.0))
	if ecart > 0.0:
		m = u * clampf((l - ecart) / 30.0, -1.0, 1.0) + u.orthogonal() * _biais * 0.55
		if t > 2.2 and randf() < dt * 0.5:
			_biais = -_biais
	elif genre == "lapin" or d.has("sinue"):
		m = u.rotated(sin(_phase * 5.0) * 0.8)
	elif d.has("flanc") and l > 60.0: # le loup tourne autour avant de bondir
		m = u.rotated(_biais * (1.15 if l < 150.0 else 0.4))
	elif mode == "poule" and not salle.colere:
		m = Vector2.from_angle(floorf(_phase * 0.6 + _biais * 3.0) * 2.4) * (0.5 if fmod(_phase, 3.4) < 1.6 else 0.0)
	elif genre == "cerf":
		m = u.rotated(_biais * 0.5) if l < 90.0 else u
	else:
		m = u.rotated(sin(_phase * 1.3 + _biais) * 0.35)
	# Les bonds avancent par à-coups.
	var saut := genre in ["champignon", "lapin"]
	var img := int(_phase / (0.1 if not saut else 0.09)) % sp.nb(_a("marche"))
	var f := (1.7 if img in [1, 2, 3] else 0.15) if saut else 1.0
	position += m.limit_length(1.0) * vit_max * f * dt
	sens = u if ecart > 0.0 else (m.normalized() if m != Vector2.ZERO else sens)
	sp.montre(_a("marche"), img if m != Vector2.ZERO else 0, Planche.dir_de(sens))
	_pause -= dt
	if mode == "poule" and not salle.colere:
		return
	if _pause <= 0.0 and l < float(d["portee"]) and salle.heros.etat != "mort":
		_debut_arme(u, l)


func _debut_arme(u: Vector2, l: float) -> void:
	sens = u
	_etat("arme")
	_n += 1
	var hp := salle.heros.position
	match mode:
		"fleche":
			salle.alerte({"forme": "ligne", "p": position, "a": u.angle(), "l": 330.0, "w": 7.0, "dur": float(d["arme"]), "src": self, "c": Color("ffb050")})
			Son.joue("telegraph", -16.0, 1.7)
			return
		"chaman":
			Son.joue("ombre_cast", -10.0, 1.2)
			if _n % 3 == 1 and salle.ennemis.size() < 7:
				return
			for i in 3:
				var q := hp + Vector2.from_angle(TAU * i / 3.0 + randf()) * (0.0 if i == 0 else 38.0)
				salle.alerte({"forme": "cercle", "p": q, "r": 19.0, "dur": 0.8 + 0.16 * i, "deg": float(d["deg"]), "src": self, "c": Color("e060ff"), "fait": salle.impact.bind(q, 19.0, Color("e060ff"))})
			return
		"brute":
			if l > 60.0 and _n % 2 == 0:
				_but = salle.borne(hp - u * 12.0, r)
				salle.alerte({"forme": "cercle", "p": _but, "r": 52.0, "dur": 0.9, "deg": float(d["deg"]), "src": self, "fait": _atterrit})
			else:
				_but = position
				var q2 := position + u * 34.0
				salle.alerte({"forme": "cercle", "p": q2, "r": 50.0, "dur": float(d["arme"]), "deg": float(d["deg"]), "src": self, "fait": _ecrase.bind(q2, u.angle())})
			Son.joue("telegraph", -8.0, 0.8)
			return
		"saut":
			_depart = position
			_but = salle.borne(hp, r)
			salle.alerte({"forme": "cercle", "p": _but, "r": 30.0, "dur": float(d["arme"]) + float(d["frappe"]), "deg": float(d["deg"]), "src": self, "c": Color("b0e060"), "fait": salle.impact.bind(_but, 30.0, Color("a8d06a"))})
			Son.joue("roar_small", -16.0, 0.6)
			return
		"fiole":
			for i in (1 if _n % 2 else 3):
				var q3 := hp + (Vector2.ZERO if i == 0 else Vector2.from_angle(randf() * TAU) * 52.0)
				salle.lance_fiole(position, q3, 0.95 + 0.15 * i, self, float(d["deg"]))
			return
		"lanterne":
			Son.joue("telegraph", -17.0, 0.9)
			return
		"reflet":
			Son.joue("telegraph", -14.0, 1.3)
			if Jeu.classes_db[salle.reflet()]["coups"][0][0] == "taille" or l < 70.0:
				salle.alerte({"forme": "ligne", "p": position, "a": u.angle(), "l": 120.0, "w": 26.0, "dur": float(d["arme"]), "src": self, "c": Color("6fa8ff")})
			return
	match genre:
		"cerf":
			if not _cri_fait and pv < pv_max * 0.55:
				_cri_fait = true
				_etat("cri")
				sp.montre("cri", 0)
				Son.joue("roar_stag", -2.0)
				salle.tremble(5.0)
				salle.fx.anneau(position - Vector2(0, 14), 10, 90, Color("ff5fe0"), 0.6, 8)
				for i in 3:
					salle.invoque("lapin", salle._point_libre(60.0), 0.7 + 0.15 * i)
				etat = "repos"
				return
			if _n % 3 == 0:
				salle.alerte({"forme": "cercle", "p": position, "r": 66.0, "dur": 0.75, "deg": 14.0, "src": self, "fait": _pietine})
			else:
				salle.alerte({"forme": "ligne", "p": position, "a": u.angle(), "l": 290.0, "w": 30.0, "dur": float(d["arme"]), "src": self})
			Son.joue("telegraph", -8.0, 0.8)
		"dryade":
			Son.joue("nature_cast", -12.0)
			if not _soigne_possible():
				for i in 3:
					var p := salle.heros.position + Vector2.from_angle(randf() * TAU) * (26.0 * i)
					salle.alerte({"forme": "cercle", "p": p, "r": 17.0, "dur": 0.85 + 0.18 * i, "deg": float(d["deg"]), "src": self, "fait": salle.epine.bind(p)})
		"feu_follet", "pixie":
			Son.joue("telegraph", -17.0, 1.5)


func _arme(_dt: float) -> void:
	var n := sp.nb(_a("charge"))
	var dur := float(d["arme"])
	sp.montre(_a("charge"), int(t / dur * n), Planche.dir_de(sens))
	if (mode in ["bond", "poule"] or mode == "lanterne") and t < dur * 0.6:
		sens = (salle.heros.position - position).normalized()
	eclair = maxf(eclair, 0.3 * float(int(t * 18.0) % 2) * float(t > dur * 0.45))
	if t >= dur:
		_etat("frappe")
		_touche = false
		_tic_tir = 0.0
		_salve = 0
		if mode in ["bond", "reflet"]:
			Son.joue("roar_small" if mode == "bond" else "lame_0", -17.0, {"lapin": 1.4, "loup_ambre": 0.75, "vipere": 1.9, "gobelin": 1.25}.get(genre, 1.0))
		elif genre == "dryade":
			_soin()


var _tic_tir := 0.0
var _salve := 0


func _frappe(dt: float) -> void:
	var dur := float(d["frappe"])
	var nb := maxi(1, sp.nb(_a("bond")))
	sp.montre(_a("bond"), int(t / 0.09) % nb if mode == "" else mini(nb - 1, int(t / dur * nb)), Planche.dir_de(sens))
	var h := salle.heros
	match mode:
		"bond", "poule", "reflet":
			if mode == "reflet" and Jeu.classes_db[salle.reflet()]["coups"][0][0] == "tir":
				_tic_tir -= dt
				if _tic_tir <= 0.0 and _salve < 3:
					_tic_tir = 0.11
					_salve += 1
					salle.tir(position, (h.position - position).normalized().rotated((_salve - 2) * 0.16) * 190.0, float(d["deg"]), Color("8fc0ff"), 4.0)
			else:
				position += sens * float(d["elan"]) * dt * (1.0 - 0.6 * t / dur)
				if not _touche and position.distance_to(h.position) < r + 8.0:
					_touche = h.recoit(float(d["deg"]), position)
					if _touche and d.has("venin"):
						h.empoisonne(3.0)
			if randf() < dt * 30.0 and mode != "poule":
				salle.fx.fumee(position, -sens * 30.0, 5.0, 0.35)
		"fleche":
			if _salve == 0:
				_salve = 1
				salle.tir(position, sens * 340.0, float(d["deg"]), Color("ffc070"), 3.0, 1.6)
				Son.joue("sw_air", -9.0, 1.4)
		"chaman":
			if _salve == 0:
				_salve = 1
				if _n % 3 == 1 and salle.ennemis.size() < 7:
					salle.invoque("gobelin", salle.borne(position + sens.orthogonal() * 34.0, 8.0), 0.6)
				else:
					for i in 5:
						salle.tir(position, sens.rotated((i - 2) * 0.34) * 84.0, float(d["deg"]) * 0.8, Color("e060ff"), 4.5)
		"saut":
			var k := minf(1.0, t / dur)
			position = _depart.lerp(_but, k)
			sp.position.y = -sin(k * PI) * 46.0
			if t >= dur:
				sp.position.y = 0.0
				if randf() < 0.6:
					for i in 6:
						salle.tir(position, Vector2.from_angle(TAU * i / 6.0 + 0.3) * 92.0, 8.0, Color("c8e860"), 4.0, 1.5)
		"fiole":
			pass
		"lanterne":
			if _salve == 0:
				_salve = 1
				for i in 2:
					salle.tir(position, sens.rotated(0.8 * (1 - 2 * i)) * 78.0, float(d["deg"]), Color("70f0e0"), 5.0, 5.0)
					salle.tirs[-1]["chasse"] = 1.5
				Son.joue("ombre_cast", -13.0, 1.5)
		"brute":
			if _but != position and _n % 2 == 0 and _depart != Vector2.ZERO:
				pass
	match genre:
		"champignon", "lapin":
			position += sens * float(d["elan"]) * dt
			if not _touche and position.distance_to(h.position) < r + 8.0:
				_touche = h.recoit(float(d["deg"]), position)
		"cerf":
			if _n % 3 == 0:
				_etat("repos")
				return
			var a := position + sens * float(d["elan"]) * dt
			position = salle.borne(a, r)
			if int(t / 0.05) != int((t - dt) / 0.05):
				salle.fx.eclats(position, 4, [Color("6e5e52"), Color("ff5fe0")], 80, 0.4, 60)
			if not _touche and position.distance_to(h.position) < r + 9.0:
				_touche = h.recoit(float(d["deg"]), position - sens * 10.0)
			if a.distance_to(position) > 1.6:
				# Il percute la lisière ou un rocher : étourdi, à toi de frapper.
				salle.tremble(6.0)
				Son.joue("quake", -6.0)
				salle.fx.eclats(position + sens * 14.0, 16, [Color("6e5e52"), Color("4a8050"), Color("d8dce8")], 130, 0.5, 220)
				_pause = 1.5
				_etat("sonne")
				salle.fx.texte(position - Vector2(0, 60), "Étourdi", Color("ffe08a"))
				return
		"feu_follet":
			if _salve == 0:
				_salve = 1
				var a0 := (h.position - position).angle()
				for i in 3:
					salle.tir(position, Vector2.from_angle(a0 + (i - 1) * 0.32) * 92.0, float(d["deg"]), Color("ffc94d"), 4.5)
				Son.joue("lumiere_cast", -14.0)
		"pixie":
			_tic_tir -= dt
			if _tic_tir <= 0.0 and _salve < 3:
				_tic_tir = 0.15
				_salve += 1
				salle.tir(position, (h.position - position).normalized() * 165.0, float(d["deg"]), Color("d070ff"), 3.0)
				Son.joue("shot_hit", -14.0, 1.6)
	if t >= dur:
		_etat("repos")


## Bond de la brute : elle est déjà dans la zone annoncée quand l'alerte se referme.
func _atterrit() -> void:
	salle.fxl.trait_(position - Vector2(0, 14), _but - Vector2(0, 14), Color("ff70f0"), 0.25, 8.0)
	position = _but
	salle.impact(_but, 52.0, Color("ff9ad0"))
	salle.tremble(8.0)
	_etat("repos")


func _ecrase(q: Vector2, a: float) -> void:
	salle.impact(q, 50.0, Color("ff9ad0"))
	salle.tremble(7.0)
	for i in 3:
		var b := a + (i - 1) * 0.6
		salle.alerte({"forme": "ligne", "p": q, "a": b, "l": 180.0, "w": 16.0, "dur": 0.4, "deg": float(d["deg"]) * 0.7, "src": self, "fait": salle.crevasse.bind(q, b, 180.0)})


func _pietine() -> void:
	salle.fx.anneau(position, 10, 70, Color("ff9ad0"), 0.4, 10)
	salle.fx.eclats(position, 20, [Color("6e5e52"), Color("8a6a50")], 140, 0.5, 220)
	salle.tremble(5.0)
	Son.joue("quake", -5.0)


func _soigne_possible() -> bool:
	for e in salle.ennemis:
		if e != self and e.genre != "dryade" and e.pv < e.pv_max * 0.85 and e.position.distance_to(position) < 190.0:
			return true
	return false


func _soin() -> void:
	for e in salle.ennemis:
		if e != self and e.genre != "dryade" and e.pv < e.pv_max * 0.95 and e.position.distance_to(position) < 190.0:
			var s := minf(16.0, e.pv_max - e.pv)
			e.pv += s
			salle.fxl.trait_(position - Vector2(0, 30), e.position - Vector2(0, 10), Color("8ff0a0"), 0.35, 3.0)
			salle.fx.texte(e.position - Vector2(0, 26), "+%d" % roundi(s), Color("8ff0a0"))
			Son.joue("soin_cast", -14.0)


## Éclat blanc du coup reçu, adouci sur les grands corps.
func _blanchit(k: float) -> void:
	sp.eclair(k * (0.28 if genre == "sylvarche" else (0.55 if genre == "cerf" else 1.0)))


## Encaisse un coup ; renvoie les dégâts réels.
func subit(deg: float, dr: Vector2, recul: float) -> float:
	pv -= deg
	eclair = 1.0
	if not lourd():
		v += dr * recul
		if etat == "arme" and recul > 60.0 and (t < float(d["arme"]) * 0.6 or recul > 140.0) or etat in ["marche", "repos"]:
			_pause = 0.16 if recul < 140.0 else 0.34
			if etat == "arme":
				_pause += 0.25
			_etat("sonne")
	if pv <= 0.0:
		fini()
	return deg


## Poison : les doses s'ajoutent jusqu'à trois fois la première.
func poison(dur: float, deg: float) -> void:
	venin = maxf(venin, dur)
	venin_d = minf(maxf(venin_d, deg) * 1.0 + (deg * 0.5 if venin_d > 0.0 else 0.0), deg * 3.0)


## Les grands corps résistent aux étourdissements.
func etourdit(duree: float) -> void:
	_sonne = maxf(_sonne, duree * (0.25 if lourd() else 1.0) if self != salle.boss else 0.0)


func repousse(dr: Vector2, k: float) -> void:
	if not lourd():
		v += dr * k
		_pause = 0.6
		_etat("sonne")


## Mort : retiré de la salle, le corps se dissout.
func fini() -> void:
	pv = 0.0
	sp.position.y = 0.0
	salle.meurt(self)
	Son.joue(str(d["cri"]), -9.0)
	salle.fx.eclats(position - Vector2(0, 10), 14, [Color(str(d["sang"])), Salle.VIOLET, Color.WHITE], 120, 0.6, 60)
	var tw := create_tween()
	tw.tween_method(sp.dissout, 0.0, 1.0, 0.45)
	tw.parallel().tween_method(_blanchit, eclair, 0.0, 0.125) # tick() ne passe plus : sans cela l'éclat reste comme il était
	tw.tween_callback(queue_free)
