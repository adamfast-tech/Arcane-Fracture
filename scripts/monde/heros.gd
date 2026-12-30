class_name Heros
extends Node2D
## L'Épéiste : combo de trois coups, esquive, Fente, Moulinet, Échos, et Retour d'Écho au moment de mourir.

const VITESSE := 122.0
const COUPS := [[10.0, 40.0, 2.7, 0.29, 95.0], [11.0, 42.0, 2.7, 0.29, 95.0], [21.0, 50.0, 3.2, 0.42, 235.0]] ## dégâts, portée, ouverture, durée, recul

var salle: Salle
var sp: Planche
var etat := "libre" ## libre, attaque, esquive, fente, moulinet, touche, mort
var t := 0.0
var sens := Vector2.UP
var coup := 0
var frappe_faite := false
var suite := 0.0 ## temps pour enchaîner le combo
var inv := 0.0
var recul_v := Vector2.ZERO
var esquives := 1.0
var cd := {"feu": 0.0, "givre": 0.0, "foudre": 0.0, "vent": 0.0}
var gestes := Gestes.new()
var _sort: Dictionary = {} ## sort demandé, lancé dès que possible : {r, n, t}
var _niv := 1 ## puissance du sort en cours
var charges_fente := 1
var bouclier := 0.0
var retour: Dictionary = {} ## Retour d'Écho en cours
var _hist: Array = []
var _ht := 0.0
var _phase := 0.0
var _touches: Dictionary = {}
var _coups_total := 0
var _repos_lame := 9.0 ## temps depuis le dernier coup (Iaidō)
var _critique_sur := false ## Riposte parfaite : prochain coup critique
var _echo: Dictionary = {} ## Écho jumeau : coup à répéter
var _orb := 0.0
var _orb_t: Dictionary = {}
var _tic := 0.0
var _fin_combo := 0.0
var eclair := 0.0


func _ready() -> void:
	gestes.heros = self
	sp = Planche.de("heros")
	if salle.ecl != null:
		salle.ecl.acteur(sp, "heros")
	add_child(sp)
	sp.montre("repos", 0, 4)
	esquives = float(max_esquives())
	charges_fente = max_fentes()
	bouclier = 20.0 * Jeu.n("garde_haute")


func max_esquives() -> int:
	return 1 + Jeu.n("pas_du_vent")


func max_fentes() -> int:
	return 1 + Jeu.n("fente_percante")


func cd_max(r: String) -> float:
	return float(Sorts.RUNES[r]["cd"]) * (pow(0.75, Jeu.n("valse")) if r == "vent" else 1.0)


func pret(r: String) -> bool:
	return charges_fente > 0 if r == "foudre" else float(cd[r]) <= 0.0


## Demande de sort (gestes) : gardée un instant si le héros est occupé.
func lance(r: String, n: int) -> void:
	_sort = {"r": r, "n": n, "t": 0.4}


func palier_atteint(n: int) -> void:
	var c: Color = Sorts.RUNES[Jeu.sorts[gestes.tenu]]["c"]
	Son.joue("rune_glow", -9.0 + n * 3.0, 0.9 + 0.35 * n)
	salle.fxl.anneau(position, 34.0 + 10.0 * n, 6.0, c, 0.25, 6.0)
	salle.fxl.halo(position - Vector2(0, 10), 46.0 + 26.0 * n, c, 0.3)
	salle.fxl.etoile(position - Vector2(0, 12), 26.0 + 24.0 * n, c.lightened(0.5), 0.22)
	salle.tremble(1.0 + n)


func rune_equipee(r: String) -> void:
	var c: Color = Sorts.RUNES[r]["c"]
	salle.fxl.anneau(position, 6.0, 52.0, c, 0.35, 8.0)
	salle.fxl.halo(position - Vector2(0, 10), 80.0, c, 0.4)
	for i in 14:
		salle.fxl.braise(position - Vector2(0, 10), Vector2.from_angle(TAU * i / 14.0) * 120.0, c, 0.5)


func cadence() -> float:
	return 1.0 + 0.14 * Jeu.n("danse_lames")


func soigne(v: float) -> void:
	if Jeu.pv <= 0.0:
		return
	var a := Jeu.pv
	Jeu.pv = minf(Jeu.pv_max, Jeu.pv + v)
	if Jeu.pv > a:
		salle.fx.texte(position - Vector2(0, 30), "+%d" % roundi(Jeu.pv - a), Color("8ff0a0"))


# ---------------------------------------------------------------- temps

func pose_repos(dt: float) -> void:
	if etat == "mort":
		return
	_phase += dt
	sp.montre("repos", int(_phase / 0.28) % 4)


func tick(dt: float) -> void:
	if not retour.is_empty():
		_retour(dt)
		return
	if etat == "mort":
		t += dt
		sp.montre("defaite", int(t / 0.13))
		return
	t += dt
	inv = maxf(0.0, inv - dt)
	suite = maxf(0.0, suite - dt)
	_repos_lame += dt
	eclair = maxf(0.0, eclair - dt * 5.0)
	sp.eclair(eclair)
	sp.modulate.a = 0.55 if inv > 0.0 and etat not in ["esquive", "fente"] and int(inv * 20.0) % 2 == 0 else 1.0
	esquives = minf(float(max_esquives()), esquives + dt / 0.85)
	for k: String in cd:
		cd[k] = maxf(0.0, float(cd[k]) - dt)
	if float(cd["foudre"]) <= 0.0 and charges_fente < max_fentes():
		charges_fente += 1
		if charges_fente < max_fentes():
			cd["foudre"] = cd_max("foudre")
	if not _sort.is_empty():
		_sort["t"] = float(_sort["t"]) - dt
		if float(_sort["t"]) <= 0.0:
			_sort.clear()
	_aura(dt)
	recul_v = recul_v.lerp(Vector2.ZERO, minf(1.0, dt * 9.0))
	position += recul_v * dt
	var d := Entrees.dir()
	match etat:
		"libre":
			_libre(d, dt)
		"attaque":
			_attaque(d, dt)
		"esquive":
			position += sens * 400.0 * dt
			sp.montre("esquive", int(t / 0.09) % 2, Planche.dir_de(sens))
			_trainee(dt, Color(0.45, 0.85, 1.0, 0.55))
			if t > 0.19:
				_libere()
		"fente":
			_fente(dt)
		"moulinet":
			_moulinet(d, dt)
		"lance":
			position += d * VITESSE * 0.3 * dt
			sp.montre("lance" if sp.a_anim("lance") else "taille2", int(t / 0.09) if sp.a_anim("lance") else 2 + int(t / 0.07), Planche.dir_de(sens))
			if t > 0.2:
				_libere()
		"touche":
			sp.montre("touche", int(t / 0.08))
			if t > 0.16:
				_libere()
	position = salle.borne(position, 7.0)
	_echos_actifs(dt)
	_ht += dt
	if _ht > 0.05:
		_ht = 0.0
		_hist.append([position, sp.dir8, sp.anim, sp.img, Jeu.pv])
		if _hist.size() > 60:
			_hist.pop_front()


func _libere() -> void:
	etat = "libre"
	t = 0.0


func _libre(d: Vector2, dt: float) -> void:
	if _actions(d):
		return
	var ch := gestes.charge()
	if d == Vector2.ZERO and ch and sp.a_anim("charge"):
		_phase += dt
		sp.montre("charge", int(_phase / 0.11) % 4, Planche.dir_de(sens))
		return
	if d != Vector2.ZERO:
		var vk := 0.55 if ch else 1.0
		sens = d.normalized()
		position += d * VITESSE * vk * dt
		_phase += dt * d.length() * (0.7 if ch else 1.0)
		var av := int(_phase / 0.075) % 8
		if av != sp.img and av in [2, 6]:
			salle.fx.eclats(position, 2, [Color("6e5e52"), Color("4a8050")], 26, 0.3, 30)
		sp.montre("course", av, Planche.dir_de(sens))
	else:
		_phase += dt
		sp.montre("repos", int(_phase / 0.28) % 4)


## Actions possibles depuis l'état libre, ou en annulant la fin d'un coup.
func _actions(d: Vector2) -> bool:
	if Entrees.prend("esquive"):
		if esquives >= 1.0:
			esquives -= 1.0
			etat = "esquive"
			t = 0.0
			if d != Vector2.ZERO:
				sens = d.normalized()
			inv = maxf(inv, 0.27)
			Son.joue("esquive", -7.0)
			salle.fx.eclats(position, 7, [Color("9af0d0"), Color.WHITE], 80, 0.3, 0, sens.angle() + PI, 0.7)
			if Jeu.n("eclat_givre") > 0:
				_onde_givre()
			return true
		Son.joue("shot_hit", -22.0, 0.7)
	if not _sort.is_empty():
		var r := str(_sort["r"])
		if pret(r):
			var n := int(_sort["n"])
			_sort.clear()
			_incante(r, n, d)
			return true
	if not gestes.charge() and not gestes.ouverte and (Entrees.prend("attaque") or Entrees.attaque_tenue()) and _fin_combo <= 0.0:
		coup = coup % 3 if suite > 0.0 else 0
		_lance_coup(d)
		return true
	return false


## Lance une rune avec sa puissance (0 : faible, 1 : moyenne, 2 : forte), puis cherche une fusion.
func _incante(r: String, n: int, d: Vector2) -> void:
	_niv = n
	t = 0.0
	_tic = 0.0
	_vise(d, 210.0)
	if n == 2:
		salle.tremble(4.0)
		salle.onde.emit(position, 0.35, Sorts.RUNES[r]["c"])
	match r:
		"foudre":
			charges_fente -= 1
			if float(cd["foudre"]) <= 0.0:
				cd["foudre"] = cd_max("foudre")
			etat = "fente"
			_touches.clear()
			inv = maxf(inv, 0.32)
			Son.joue("lame_cast", -5.0, 1.25 - 0.15 * n)
		"vent":
			cd["vent"] = cd_max("vent")
			etat = "moulinet"
			Son.joue("wave_swoosh", -8.0, 1.4 - 0.15 * n)
		_:
			cd[r] = cd_max(r)
			etat = "lance"
			if r == "feu":
				salle.sorts.vague(position, sens, n)
			else:
				salle.sorts.givre(position, sens, n)
	salle.sorts.rune_lancee(r, n)


## Magie qui s'amasse autour du héros pendant la charge.
func _aura(_dt: float) -> void:
	if not gestes.charge():
		return
	var c: Color = Sorts.RUNES[Jeu.sorts[gestes.tenu]]["c"]
	var n := gestes.palier()
	for i in 1 + n:
		var a := randf() * TAU
		var q := randf_range(30.0, 46.0 + 12.0 * n)
		var p := position - Vector2(0, 10) + Vector2(cos(a), sin(a) * 0.8) * q
		salle.fxl.braise(p, (position - Vector2(0, 10) - p) * 3.2 + Vector2(cos(a), sin(a)).orthogonal() * 40.0, c, 0.34)
	if n == 2 and randf() < 0.35:
		salle.fxl.braise(position + Vector2(randf_range(-16, 16), randf_range(-4, 6)), Vector2(0, -130), c.lightened(0.4), 0.45)


func _vise(d: Vector2, portee: float) -> void:
	var e := salle.vise(position, d, portee)
	if e != null:
		sens = (e.position - position).normalized()
	elif d != Vector2.ZERO:
		sens = d.normalized()


func _lance_coup(d: Vector2) -> void:
	_vise(d, 95.0)
	etat = "attaque"
	t = 0.0
	frappe_faite = false
	Son.joue("lame_%d" % coup, -9.0 if coup < 2 else -6.0)


func _attaque(d: Vector2, dt: float) -> void:
	var c: Array = COUPS[coup]
	var dur := float(c[3]) / cadence()
	var k := t / dur
	var a: String = ["taille1", "taille2", "taille3"][coup]
	sp.montre(a, int(k * sp.nb(a)), Planche.dir_de(sens))
	# Élan : on avance vers la cible sans la traverser.
	if k > 0.1 and k < 0.55:
		var e := salle.vise(position, sens, 60.0)
		if e == null or e.position.distance_to(position) > e.r + 16.0:
			position += sens * ([95.0, 95.0, 170.0][coup] as float) * cadence() * dt
	if not frappe_faite and k > ([0.22, 0.22, 0.5][coup] as float):
		frappe_faite = true
		_tranche(position, sens, coup, false)
		if coup == 2 and Jeu.n("echo_jumeau") > 0:
			_echo = {"t": 0.32, "p": position, "s": sens, "reg": sp.region_rect, "off": sp.offset}
	if frappe_faite and not _sort.is_empty() and pret(str(_sort["r"])): # un sort coupe la fin du coup
		_suite_coup()
		_libere()
		_actions(d)
		return
	if k > 0.5:
		if Entrees.prend("esquive"):
			_suite_coup()
			Entrees.appuie("esquive")
			_libere()
			_actions(d)
			return
	if k >= 1.0:
		_suite_coup()
		_libere()


func _suite_coup() -> void:
	coup += 1
	suite = 0.45
	_repos_lame = 0.0
	if coup >= 3:
		coup = 0
		_fin_combo = 0.1


func _tranche(p: Vector2, s: Vector2, i: int, double: bool) -> void:
	var c: Array = COUPS[i]
	var an := s.angle()
	var r := float(c[1])
	var col := Color("ffe2c8") if not double else Color("8fd8ff")
	if i == 2 and Jeu.n("lame_ardente") > 0:
		col = Color("ff9a4a")
	(salle.fxl if double else salle.fx).croissant(p - Vector2(0, 10), an, 1.0 if i == 1 else -1.0, r, col, 0.2 if i < 2 else 0.27, float(c[2]))
	if i == 2:
		salle.fx.eclats(p + s * 34.0, 8, [Color("6e5e52"), Color("d8dce8")], 110, 0.4, 200)
		salle.tremble(2.5)
	var n := 0
	for e in salle.ennemis.duplicate():
		if e.pv <= 0.0:
			continue
		var d: Vector2 = e.position - p
		if d.length() - e.r > r:
			continue
		if d.length() > e.r + 9.0 and absf(angle_difference(d.angle(), an)) > float(c[2]) * 0.5 + 0.2:
			continue
		var o := {"coup": i}
		if i == 2 and Jeu.n("lame_ardente") > 0:
			o["feu"] = 8.0 * Jeu.n("lame_ardente")
		if double:
			o["echo"] = true
		frappe(e, float(c[0]) * (0.7 if double else 1.0), s.lerp(d.normalized(), 0.4).normalized(), float(c[4]), o)
		n += 1
	if n > 0 and not double:
		salle.fige_un_peu(0.035 if i < 2 else 0.075)
		salle.tremble(1.2 if i < 2 else 3.5, s)
		_critique_sur = false
		_repos_lame = 0.0
		_coups_total += 1
		if Jeu.n("tranche_orage") > 0 and _coups_total % 4 == 0:
			_orage(p)
	if Jeu.n("contre_attaque") > 0:
		_renvoie(p, r + 10.0, an, float(c[2]))


func _renvoie(p: Vector2, r: float, an: float, ouv: float) -> void:
	for s in salle.tirs:
		if bool(s["ami"]):
			continue
		var d: Vector2 = (s["p"] as Vector2) - p
		if d.length() < r and absf(angle_difference(d.angle(), an)) < ouv * 0.5 + 0.3:
			s["ami"] = true
			s["v"] = -(s["v"] as Vector2) * 1.7
			s["deg"] = 16.0
			s["t"] = 0.0
			s["c"] = Color("8fd8ff")
			s.erase("tourne")
			Son.joue("barrier_hit", -10.0, 1.4)


func _orage(p: Vector2) -> void:
	var pts: Array = [p - Vector2(0, 12)]
	var pris: Array = []
	var ici := p
	for i in 3:
		var best: Ennemi = null
		var bd := 130.0
		for e in salle.ennemis:
			if e.pv > 0.0 and e not in pris and e.position.distance_to(ici) < bd:
				bd = e.position.distance_to(ici)
				best = e
		if best == null:
			break
		pris.append(best)
		ici = best.position
		pts.append(ici - Vector2(0, 10))
	if pris.is_empty():
		return
	salle.fxl.foudre(pts, Color("fff06a"))
	Son.joue("foudre_hit", -7.0)
	for e: Ennemi in pris:
		frappe(e, 13.0 * Jeu.n("tranche_orage"), Vector2.ZERO, 0.0, {"echo": true, "c": Color("fff06a")})


func _onde_givre() -> void:
	salle.fxl.halo(position, 70, Color(0.3, 0.7, 1.0), 0.35)
	salle.fx.anneau(position, 8, 54, Color("8fe0ff"), 0.4, 8)
	Son.joue("givre_cast", -11.0)
	for e in salle.ennemis:
		if e.position.distance_to(position) < 54.0 + e.r:
			e.givre = 2.5 * Jeu.n("eclat_givre")


## Applique un coup du héros à un ennemi : critiques, saignée, feu, textes.
func frappe(e: Ennemi, deg: float, d: Vector2, recul: float, o: Dictionary = {}) -> void:
	if e.pv <= 0.0:
		return
	var direct := not bool(o.get("echo", false))
	deg *= 1.0 + 0.18 * Jeu.n("fil_acier")
	var crit := Jeu.rng.randf() < 0.06 + 0.12 * Jeu.n("lame_aceree")
	var mult := 1.8
	if direct and o.has("coup"):
		if _critique_sur:
			crit = true
		if Jeu.n("iaido") > 0 and _repos_lame > 1.5:
			crit = true
			mult = 3.0
	if crit:
		deg *= mult
		if direct and Jeu.n("saignee") > 0:
			e.sang = 4.0
			e.sang_d = 5.0 * Jeu.n("saignee")
	if o.has("feu"):
		e.feu = 3.0
		e.feu_d = float(o["feu"])
	deg = e.subit(deg * randf_range(0.93, 1.07), d, recul)
	var p := e.position - Vector2(0, 12 if e != salle.boss else 34)
	salle.fx.texte(p - Vector2(0, 14), str(maxi(1, roundi(deg))), Color("ffd24a") if crit else (o.get("c", Color.WHITE) as Color), crit)
	if not bool(o.get("doux", false)):
		salle.fx.eclats(p, 5 if not crit else 10, [Color.WHITE, Color(str(e.d["sang"]))], 130, 0.35, 180, d.angle() if d != Vector2.ZERO else INF, 0.9)
		salle.fxl.halo(p, 18 if not crit else 34, Color(1.0, 0.85, 0.6), 0.14)
		salle.fxl.etoile(p, 20 if not crit else 44, Color("fff2d8") if not crit else Color("ffd860"), 0.15 if not crit else 0.24)
		for i in 3 if not crit else 8:
			salle.fxl.braise(p, (d if d != Vector2.ZERO else Vector2.UP).rotated(randf_range(-0.8, 0.8)) * randf_range(90, 210), Color("ffd8a0"), 0.35)
	if crit:
		Son.coup("coup_crit", -1.5)
		if direct and o.has("coup"): # l'épée seule : un arrêt à chaque petit dégât ferait ramer le jeu
			var lourd := int(o["coup"]) >= 2
			salle.fige_un_peu(0.095 if lourd else 0.06)
			salle.tremble(4.5 if lourd else 2.2, d)
	elif int(o.get("coup", 0)) >= 2:
		Son.coup("coup_lourd", -2.5)
	elif o.has("coup"):
		Son.coup("coup", -4.5)
	else:
		Son.varie("choc", 3, -8.0)


func _fente(dt: float) -> void:
	var dur: float = [0.16, 0.21, 0.29][_niv]
	if t - dt <= 0.0:
		_echo["fd"] = position
	position = salle.borne(position + sens * 640.0 * dt, 7.0)
	sp.montre("fente", 1, Planche.dir_de(sens))
	_trainee(dt, Color(1.0, 0.86, 0.42, 0.65))
	var deg: float = ([22.0, 32.0, 56.0][_niv] as float) * (1.0 + 0.4 * Jeu.n("fente_percante"))
	salle.fxl.braise(position - Vector2(randf_range(-6, 6), randf_range(2, 20)), -sens * 60.0, Color("ffe25a"), 0.35)
	for e in salle.ennemis.duplicate():
		if e.pv > 0.0 and not _touches.has(e) and e.position.distance_to(position) < e.r + ([16.0, 18.0, 25.0][_niv] as float):
			_touches[e] = true
			frappe(e, deg, sens, 150.0, {"coup": 3})
			salle.fige_un_peu(0.05)
			salle.tremble(3.0, sens)
	if t > dur:
		var d0: Vector2 = _echo.get("fd", position)
		_echo.erase("fd")
		salle.fxl.trait_(d0 - Vector2(0, 10), position - Vector2(0, 10), Color("ffe25a"), 0.25, 6.0 + 3.0 * _niv)
		salle.fxl.foudre([d0 - Vector2(0, 10), position - Vector2(0, 10)], Color("ffe25a"))
		if _niv == 2: # la foudre retombe sur le sillage
			for i in 5:
				salle.sorts.colonne(d0.lerp(position, (i + 0.5) / 5.0), 16.0, 28.0, 0.05 * i)
		_repos_lame = 0.0
		_libere()


func _moulinet(d: Vector2, dt: float) -> void:
	position += d * VITESSE * 0.75 * dt
	sp.montre("moulinet", 0, int(t / 0.035) % 8)
	var r: float = ([40.0, 46.0, 62.0][_niv] as float) * (1.0 + 0.35 * Jeu.n("valse"))
	if _niv == 2:
		salle.sorts._aspire(position, 110.0, 80.0, dt)
	_tic -= dt
	if _tic <= 0.0:
		_tic = 0.13
		salle.fx.croissant(position - Vector2(0, 9), t * 24.0, 1.0, r, Color("a8f4d8"), 0.2, 4.6)
		for i in 3 + 2 * _niv:
			var ab := randf() * TAU
			salle.fxl.braise(position + Vector2(cos(ab), sin(ab) * 0.7) * r * 0.8 - Vector2(0, 9), Vector2(-sin(ab), cos(ab) * 0.7) * 150.0, Color("7af0c0"), 0.35)
		Son.joue("sw_air", -11.0, 1.1 + t * 0.3)
		if salle.zone(position, r, 8.5, 55.0, {"moulinet": true}) > 0:
			salle.tremble(1.5)
		for s in salle.tirs:
			if not bool(s["ami"]) and (s["p"] as Vector2).distance_to(position) < r + 6.0:
				s["t"] = 99.0
	if t > ([0.5, 0.95, 1.3][_niv] as float):
		if _niv == 2: # dernière rafale
			salle.fx.anneau(position, 12, r * 1.7, Color("a8f4d8"), 0.4, 12)
			salle.fxl.halo(position, 110, Color(0.4, 1.0, 0.75), 0.35)
			salle.zone(position, r * 1.5, 26.0, 260.0, {"moulinet": true})
			salle.tremble(5.0)
			Son.joue("lame_boom", -6.0, 1.2)
		_repos_lame = 0.0
		_libere()


func _trainee(dt: float, c: Color) -> void:
	_tic -= dt
	if _tic <= 0.0:
		_tic = 0.032
		salle.fxl.fantome(sp, position, c)


func _echos_actifs(dt: float) -> void:
	_fin_combo = maxf(0.0, _fin_combo - dt)
	if _echo.has("t"):
		_echo["t"] = float(_echo["t"]) - dt
		if float(_echo["t"]) <= 0.0:
			var p: Vector2 = _echo["p"]
			salle.fxl._ajoute({"k": "fantome", "p": p, "tex": sp.texture, "reg": _echo["reg"], "off": _echo["off"], "ech": sp.scale.x, "c": Color(0.4, 0.75, 1.0, 0.9), "dur": 0.4})
			_tranche(p, _echo["s"], 2, true)
			Son.joue("astral_cast", -12.0, 1.3)
			_echo.clear()
	var n := 2 * Jeu.n("lames_orbitales")
	if n > 0:
		_orb += dt * 3.6
		for k in _orb_t.keys():
			_orb_t[k] = float(_orb_t[k]) - dt
		for i in n:
			var q := position + Vector2.from_angle(_orb + TAU * i / n) * Vector2(36, 27)
			for e in salle.ennemis.duplicate():
				if e.pv > 0.0 and e.position.distance_to(q) < e.r + 7.0 and float(_orb_t.get(e, 0.0)) <= 0.0:
					_orb_t[e] = 0.55
					frappe(e, 7.0, (e.position - position).normalized(), 40.0, {"echo": true, "c": Color("d8dce8")})
	queue_redraw()


func _draw() -> void:
	var n := 2 * Jeu.n("lames_orbitales")
	for i in n:
		var a := _orb + TAU * i / n
		var q := (Vector2.from_angle(a) * Vector2(36, 27) - Vector2(0, 10)).round()
		var u := Vector2(-sin(a), cos(a) * 0.72).normalized()
		draw_line(q - u * 7.0, q + u * 9.0, Color("0e0a1c"), 5.0)
		draw_line(q - u * 6.0, q + u * 8.0, Color("d8dce8"), 3.0)
		draw_line(q - u * 6.0, q - u * 2.0, Color("e0b850"), 3.0)
	if bouclier > 0.0:
		draw_set_transform(Vector2(0, -11), 0.0, Vector2(1, 1.15))
		draw_arc(Vector2.ZERO, 16.0, 0, TAU, 28, Color(1.0, 0.92, 0.62, 0.7), 1.0)
		draw_circle(Vector2.ZERO, 16.0, Color(1.0, 0.9, 0.5, 0.1))
		draw_set_transform(Vector2.ZERO)


# ---------------------------------------------------------------- coups reçus et Retour d'Écho

## Renvoie vrai si le coup a porté.
func recoit(deg: float, de: Vector2) -> bool:
	if etat == "mort" or not retour.is_empty() or salle.finie:
		return false
	if inv > 0.0:
		if etat == "esquive" and Jeu.n("riposte") > 0 and not _critique_sur:
			_critique_sur = true
			salle.ralentit(0.55)
			salle.fxl.halo(position - Vector2(0, 10), 60, Color(0.6, 0.4, 1.0), 0.4)
			salle.fx.texte(position - Vector2(0, 34), "PARFAIT", Color("c79aff"))
			Son.joue("parfait", -2.0)
		return false
	eclair = 1.0
	salle.tremble(5.0, position - de)
	salle.fige_un_peu(0.07)
	inv = 0.75
	if bouclier > 0.0:
		var a := minf(bouclier, deg)
		bouclier -= a
		deg -= a
		Son.joue("barrier_break" if bouclier <= 0.0 else "barrier_hit", -6.0)
		if deg <= 0.0:
			return true
	Jeu.pv -= deg
	Son.joue("blesse", -3.0)
	salle.fx.texte(position - Vector2(0, 32), "-%d" % roundi(deg), Color("ff5a6e"), true)
	salle.fx.eclats(position - Vector2(0, 12), 10, [Color("ff5a6e"), Color("a02a34")], 120, 0.4, 200)
	recul_v = (position - de).normalized() * 170.0
	if Jeu.pv <= 0.0:
		if Jeu.sceaux > 0:
			_debut_retour()
		else:
			Jeu.pv = 0.0
			etat = "mort"
			t = 0.0
			sp.modulate.a = 1.0
			salle.ralentit(1.2)
			Son.joue("defeat", -4.0)
			salle.heros_mort.emit()
	elif etat not in ["fente", "moulinet"]:
		etat = "touche"
		t = 0.0
	return true


func _debut_retour() -> void:
	Jeu.sceaux -= 1
	Jeu.pv = 1.0
	var pv := 0.0
	for h: Array in _hist:
		pv = maxf(pv, float(h[4]))
	retour = {"t": 0.0, "i": _hist.size() - 1, "pv": clampf(pv, Jeu.pv_max * 0.45, Jeu.pv_max)}
	_echo.clear()
	sp.modulate.a = 1.0
	sp.eclair(0.0)
	Son.joue("ombre_cast", -2.0, 0.6)
	salle.message.emit("RETOUR D'ÉCHO")


func _retour(dt: float) -> void:
	retour["t"] = float(retour["t"]) + dt
	var k := clampf(float(retour["t"]) / 1.1, 0.0, 1.0)
	var i := int((1.0 - k * k) * float(retour["i"]))
	if i >= 0 and i < _hist.size():
		var h: Array = _hist[i]
		position = h[0]
		sp.montre(str(h[2]), int(h[3]), int(h[1]))
	_trainee(dt, Color(0.6, 0.4, 1.0, 0.7))
	if k >= 1.0:
		Jeu.pv = float(retour["pv"])
		retour = {}
		_hist.clear()
		etat = "libre"
		inv = 1.6
		esquives = float(max_esquives())
		salle.tirs.clear()
		salle.alertes.clear()
		salle.fxl.halo(position, 130, Color(0.6, 0.4, 1.0), 0.6)
		salle.fx.anneau(position, 10, 110, Color("c79aff"), 0.6, 12)
		salle.tremble(6.0)
		Son.joue("arcane_hit", -2.0, 0.8)
		for e in salle.ennemis:
			e.repousse((e.position - position).normalized(), 260.0)
