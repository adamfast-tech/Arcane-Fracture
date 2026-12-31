class_name AutrePorteur
extends Boss
## Le Porteur d'une autre ligne du temps, capuche bleue. Il joue comme un héros : esquive, combo, runes.
## 1 : il t'étudie. 2 : il te lance tes propres Reflets et les aiguilles du cadran. Puis il meurt… et revient en
## arrière, lui aussi. 3 : toutes ses runes à la fois.

const BLEU := Color("70c0ff")
const COULEURS := {"feu": Color("ff8a3a"), "givre": Color("8fe0ff"), "foudre": Color("fff06a"), "vent": Color("9af0d0"), "ombre": Color("b07aff"), "lumiere": Color("ffe9a0")}
var orbe := true
var _dash: Dictionary = {}
var _aig := 0.0 ## aiguilles en cours : temps restant
var _aig_a := 0.0
var _aig_t := 0.0
var _hist: Array[Vector2] = []
var _inv := 0.0


func _ready() -> void:
	super._ready()
	nom = "L'Autre Porteur"
	seuils = [0.33, 0.66]
	couleur = Color("4a90e0")


func tick(dt: float) -> void:
	if not _effets(dt):
		return
	_phase += dt
	_ta += dt
	_inv = maxf(0.0, _inv - dt)
	vulnerable = maxf(0.0, vulnerable - dt)
	if vulnerable > 0.0:
		sp.teinte(Color("ffe08a"), 0.35 + 0.2 * sin(_phase * 14.0))
	_hist.append(position)
	if _hist.size() > 150:
		_hist.pop_front()
	_deroule(dt)
	if phase == 1 and pv < pv_max * 0.66:
		phase = 2
		_annonce("Tes Reflets se souviennent de toi")
		if Destin.a("gharok_epargne"):
			_apres(3.0, _tambours)
	elif phase == 2 and pv < pv_max * 0.33 and not orbe:
		phase = 3
		_annonce("Le cadran s'emballe !")
		if Destin.a("hydre_liberee"):
			_apres(3.0, _demain)
	if _aig > 0.0:
		_aiguilles(dt)
	if not _dash.is_empty():
		_file_dash(dt)
		return
	var h := salle.heros.position
	var u := h - position
	if _anim == "repos" and vulnerable <= 0.0:
		# Il tourne autour du héros, à distance de sort.
		var n := u.normalized()
		var m := n * (1.0 if u.length() > 150.0 else (-1.0 if u.length() < 90.0 else 0.0)) + n.orthogonal() * sin(_phase * 0.7) * 0.8
		sens = n
		if m.length() > 0.2:
			position = salle.borne(position + m.limit_length(1.0) * float(d["vit"]) * dt, r)
			sp.montre("course", int(_phase / 0.08) % 8, Planche.dir_de(m))
		else:
			sp.montre("repos", int(_phase / 0.2) % 4, Planche.dir_de(n))
	else:
		_joue_anim()
	if vulnerable > 0.0:
		return
	_suivant -= dt
	if _suivant <= 0.0 and salle.heros.etat != "mort" and _anim == "repos":
		_choisit(h)


func _joue_anim() -> void:
	var dd := Planche.dir_de(sens)
	match _anim:
		"charge":
			sp.montre("charge", int(_phase / 0.09) % 4, dd)
			if _ta > 0.7:
				_pose("lance")
		"lance":
			sp.montre("lance", int(_ta / 0.14), dd)
			if _ta > 0.4:
				_pose("repos")
		"taille1", "taille2", "taille3":
			sp.montre(_anim, int(_ta / 0.055), dd)
			if _ta > 0.36:
				_pose("repos")
		"sonne":
			sp.montre("touche", 1, dd)
			if vulnerable <= 0.0:
				_pose("repos")


func _choisit(h: Vector2) -> void:
	sens = (h - position).normalized()
	var choix: Array[String] = ["feu", "givre", "foudre", "lame", "lame"]
	if phase >= 2:
		choix.append_array(["ombre", "aiguilles", "vent"])
		if salle.ennemis.size() < 3 - int(phase == 3):
			choix.append("reflets")
	if phase == 3:
		choix.append_array(["aiguilles", "fusion"])
	_suivant = [1.9, 1.6, 1.2][phase - 1]
	var c := _tire_au_sort(choix)
	if COULEURS.has(c):
		_pose("charge")
		salle.fxl.halo(position - Vector2(0, 14), 46, COULEURS[c], 0.7)
	match c:
		"feu":
			for i in 2 + phase:
				_apres(0.7 + 0.32 * i, _feu.bind(i))
			_suivant += 0.8
		"givre":
			for i in 6 + 2 * phase:
				var a := TAU * i / (6 + 2 * phase) + randf() * 0.1
				_ligne(position, a, 260.0, 15.0, 0.8, 14.0, COULEURS["givre"], _glace.bind(position, a))
		"foudre":
			for i in 3 + 2 * phase:
				_apres(0.4 + 0.24 * i, func() -> void:
					var q := salle.heros.position + salle.heros.sens * 14.0 * randf()
					_cercle(q, 22.0, 0.6, 15.0, COULEURS["foudre"], _eclair_.bind(q)))
			_suivant += 0.9
		"vent":
			for i in 3:
				_apres(0.5 * i, func() -> void: _elance(salle.heros.position + (salle.heros.position - position).normalized() * 60.0, 0.42))
			_suivant += 1.2
		"lame":
			_elance(h - sens * 26.0, 0.5)
			for i in 3:
				_apres(0.62 + 0.4 * i, _taille.bind(i))
			_suivant += 1.3
		"ombre":
			for i in phase:
				_apres(0.2 + 1.0 * i, _derriere)
			_suivant += 0.9 * phase
		"aiguilles":
			_pose("charge")
			_aig = 4.2
			_aig_t = 0.0
			_aig_a = sens.angle() + 0.9
			Son.joue("rune_glow", -2.0, 0.6)
			salle.message.emit("Les aiguilles tournent")
			_suivant += 2.0
		"reflets":
			_pose("charge")
			Son.joue("ultimate", -8.0, 1.3)
			for i in phase - 1 + int(phase == 2):
				salle.invoque("reflet", salle._point_libre(90.0), 1.0)
		"fusion":
			_pose("charge")
			for i in 5:
				_apres(0.5 + 0.4 * i, _fusion.bind(i))
			_suivant += 1.6


func _feu(i: int) -> void:
	_pose("lance")
	sens = (salle.heros.position - position).normalized()
	Son.joue("feu_hit", -6.0)
	_eventail_tirs(3 + 2 * (i % 2), 0.2, 150.0, 12.0, COULEURS["feu"], 5.0)


func _glace(o: Vector2, a: float) -> void:
	salle.fxl.trait_(o - Vector2(0, 6), o + Vector2.from_angle(a) * 250.0 - Vector2(0, 6), COULEURS["givre"], 0.35, 8.0)
	for i in 5:
		salle.fx.eclats(o + Vector2.from_angle(a) * (40.0 + 44.0 * i), 3, [COULEURS["givre"], Color.WHITE], 70, 0.4, 160)
	Son.joue("givre_hit", -14.0, 1.2)


func _eclair_(q: Vector2) -> void:
	salle.fxl.foudre([q - Vector2(randf_range(-20, 20), 240), q], COULEURS["foudre"], true)
	salle.fxl.halo(q, 46, Color(1.0, 0.95, 0.5), 0.25)
	Son.joue("foudre_hit", -9.0, randf_range(0.9, 1.15))
	salle.tremble(2.5)


func _taille(i: int) -> void:
	var h := salle.heros.position
	sens = (h - position).normalized()
	position = salle.borne(position + sens * minf(30.0, maxf(0.0, h.distance_to(position) - 22.0)), r)
	_pose("taille%d" % (i + 1))
	var a := sens.angle()
	salle.alerte({"forme": "secteur", "p": position, "a": a, "r": 54.0, "ouv": 2.2, "dur": 0.3, "deg": 13.0 + 3.0 * i, "src": self, "c": BLEU, "fait": func() -> void:
		salle.fx.croissant(position - Vector2(0, 10), a, 1.0 if i % 2 == 0 else -1.0, 58.0, Color("c8e8ff"), 0.22, 2.4)
		Son.joue("sw_air", -4.0, 1.0 + 0.1 * i)})
	if i == 2 and phase >= 2:
		_couronne(position, 10, 120.0, 10.0, BLEU)


func _elance(vers: Vector2, dur: float) -> void:
	vers = salle.borne(vers, r)
	var u := vers - position
	sens = u.normalized()
	_ligne(position, sens.angle(), u.length(), 18.0, 0.32, 0.0, BLEU)
	_dash = {"de": position, "vers": vers, "t": -0.32, "dur": dur * 0.4, "touche": false}


func _file_dash(dt: float) -> void:
	_dash["t"] = float(_dash["t"]) + dt
	var k := clampf(float(_dash["t"]) / float(_dash["dur"]), 0.0, 1.0)
	sp.montre("charge" if k <= 0.0 else "esquive", 0, Planche.dir_de(sens))
	if k > 0.0:
		position = (_dash["de"] as Vector2).lerp(_dash["vers"], ease(k, 0.4))
		_inv = 0.1
		salle.fx.fantome(sp, position, Color(BLEU, 0.6))
		if not bool(_dash["touche"]) and position.distance_to(salle.heros.position) < 17.0:
			_dash["touche"] = salle.heros.recoit(12.0, _dash["de"])
	if k >= 1.0:
		_dash = {}


func _derriere() -> void:
	salle.fxl.halo(position - Vector2(0, 14), 60, COULEURS["ombre"], 0.4)
	salle.fx.eclats(position - Vector2(0, 12), 16, [COULEURS["ombre"], Color("2a1040")], 100, 0.5, -40)
	position = salle.borne(salle.heros.position - salle.heros.sens * 34.0, r)
	Son.joue("ombre_cast", -4.0, 1.2)
	sens = (salle.heros.position - position).normalized()
	_pose("charge")
	_ta = 0.3
	salle.alerte({"forme": "secteur", "p": position, "a": sens.angle(), "r": 62.0, "ouv": 2.6, "dur": 0.5, "deg": 18.0, "src": self, "c": COULEURS["ombre"], "fait": func() -> void:
		_pose("taille3")
		salle.fx.croissant(position - Vector2(0, 10), sens.angle(), 1.0, 66.0, COULEURS["ombre"], 0.26, 2.8)
		Son.joue("sw_lourd_0", -4.0, 1.2)})


## Deux aiguilles d'horloge balaient l'arène ; elles accélèrent.
func _aiguilles(dt: float) -> void:
	_aig -= dt
	_aig_t -= dt
	if _aig_t <= 0.0:
		_aig_t = 0.3 if phase < 3 else 0.24
		_aig_a += 0.36
		for l: Array in [[_aig_a, 330.0, 16.0], [_aig_a * 0.5 + PI, 210.0, 24.0]]:
			_ligne(Salle.CENTRE, float(l[0]), float(l[1]), float(l[2]), 0.62, 14.0, Color("d8b0ff"), _tic_tac.bind(float(l[0]), float(l[1])))


func _tic_tac(a: float, l: float) -> void:
	salle.fxl.trait_(Salle.CENTRE, Salle.CENTRE + Vector2.from_angle(a) * l, Color("e8d0ff"), 0.22, 9.0)
	Son.joue("ui_click", -7.0, 0.7)


func _fusion(i: int) -> void:
	_pose("lance")
	var c: Color = COULEURS.values()[i % COULEURS.size()]
	_couronne(position, 14, 86.0 + 14.0 * i, 11.0, c, i * 0.22)
	salle.fxl.halo(position - Vector2(0, 14), 80, c, 0.3)
	Son.joue("arcane_cast", -7.0, 0.8 + 0.1 * i)


## Ceux que tu as épargnés tiennent parole.
func _tambours() -> void:
	salle.voix.emit("gharok", "Tu entends ? Oui. C'est nous. TAMBOURS !")
	salle.heros.ardeur = 25.0
	salle.heros.ardeur_k = 0.25
	Son.joue("quake", 0.0, 0.7)
	salle.tremble(7.0)
	salle.fxl.halo(salle.heros.position, 110, Color(1.0, 0.6, 0.2), 0.8)


func _racine_amie() -> void:
	salle.voix.emit("sylvarche", "Le cadran a des fissures. J'y ai glissé une racine. Respire, Porteur.")
	salle.heros.soigne(Jeu.pv_max * 0.4)
	Son.joue("nature_boom", -3.0)
	for i in 7:
		salle.epine(position + Vector2.from_angle(TAU * i / 7.0) * 26.0, 0.03 * i)
	vulnerable = 3.0
	_pose("sonne")


func _demain() -> void:
	salle.voix.emit("hydre", "Nous tenons Demain. Quelques secondes. Fais-en bon usage.")
	vulnerable = 6.0
	_file.clear()
	_aig = 0.0
	_pose("sonne")
	salle.tirs.clear()
	salle.alertes.clear()
	Son.joue("wave_swoosh", 0.0, 0.5)
	salle.fxl.anneau(position, 6, 150, Color("60e0f0"), 0.8, 12)


func _annonce(t2: String) -> void:
	_file.clear()
	_pose("charge")
	_suivant = 1.4
	salle.message.emit(t2)
	salle.tremble(8.0)
	_couronne(position, 16, 100.0, 10.0, BLEU)
	Son.joue("ultimate", -3.0, 0.8)


func subit(deg: float, dr: Vector2, recul: float) -> float:
	if _inv > 0.0:
		salle.fx.texte(position - Vector2(0, 36), "ESQUIVE", BLEU)
		return 0.0
	if vulnerable > 0.0:
		deg *= 1.5
	if phase == 1:
		pv = maxf(pv, pv_max * 0.55 + deg)
	return super.subit(deg, dr, recul)


func fini() -> void:
	if orbe: # lui aussi porte une Orbe d'Écho
		orbe = false
		pv = pv_max * 0.5
		phase = 2
		_file.clear()
		_dash = {}
		_aig = 0.0
		salle.alertes.clear()
		salle.tirs.clear()
		salle.ralentit(1.2)
		Son.joue("barrier_break", 0.0, 0.8)
		Son.joue("rune_glow", 0.0, 0.5)
		salle.message.emit("Il a brisé une Orbe d'Écho")
		for i in range(_hist.size() - 1, 0, -9):
			salle.fx.fantome(sp, _hist[i], Color(BLEU, 0.7), 0.3 + 0.012 * (_hist.size() - i))
		position = _hist[0]
		_hist.clear()
		salle.fxl.halo(position - Vector2(0, 14), 130, Color(0.4, 0.7, 1.0), 0.9)
		salle.fxl.anneau(position, 6, 130, BLEU, 0.7, 10)
		_pose("repos")
		_suivant = 1.8
		if Destin.a("sylvarche_partage"):
			_apres(2.4, _racine_amie)
		return
	_a_genoux("roar_small")
	sp.montre("defaite", 3, 0)
