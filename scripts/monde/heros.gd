class_name Heros
extends Node2D
## Le Porteur, dans l'une des sept classes : combo de trois coups (lame ou tir), esquive, runes, ultime, Échos,
## et Retour d'Écho au moment de mourir. Les réglages de chaque classe sont dans data/classes.json.

var salle: Salle
var sp: Planche
var etat := "libre" ## libre, attaque, esquive, fente, moulinet, lance, canal, danse, bond, touche, mort
var t := 0.0
var sens := Vector2.UP
var coup := 0
var frappe_faite := false
var suite := 0.0 ## temps pour enchaîner le combo
var inv := 0.0
var recul_v := Vector2.ZERO
var esquives := 1.0
var cd := {"feu": 0.0, "givre": 0.0, "foudre": 0.0, "vent": 0.0, "lumiere": 0.0, "ombre": 0.0, "nature": 0.0, "terre": 0.0}
var coups: Array = [] ## [genre, dégâts, portée ou vitesse, ouverture ou rayon, durée, recul, moment, élan]
var vitesse := 122.0
var el_fente := "" ## élément de la fente de la classe, s'il y en a une
var el := "" ## élément du mouvement en cours
var rage := 0.0
var ardeur := 0.0 ## bonus de dégâts des totems et de l'oriflamme
var ardeur_k := 0.0
var abri := 0.0 ## sol sacré : dégâts reçus divisés par deux
var _danse: Array = []
var _bond: Dictionary = {}
var _canal := 0.0
var _paradoxe := 0
var _ult_t := 0.0
var gestes := Gestes.new()
var _sort: Dictionary = {} ## sort demandé, lancé dès que possible : {r, n, t}
var _niv := 1 ## puissance du sort en cours
var charges_fente := 1
var bouclier: float:
	get:
		return Jeu.bouclier
	set(v):
		Jeu.bouclier = clampf(v, 0.0, bouclier_max())
var retour: Dictionary = {} ## Retour d'Écho en cours
var _hist: Array = []
var _ht := 0.0
var _phase := 0.0
var _venin := 0.0
var _venin_t := 0.0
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
	coups = Jeu.cl["coups"]
	vitesse = float(Jeu.cl["vitesse"])
	for e: String in Jeu.runes:
		if str(Jeu.runes[e]["forme"]) == "fente":
			el_fente = e
	var pl := Planche.classe(Jeu.classe)
	sp = Planche.de(pl)
	if salle.ecl != null:
		salle.ecl.acteur(sp, pl)
	add_child(sp)
	sp.montre("repos", 0, 4)
	esquives = float(max_esquives())
	charges_fente = max_fentes()
	bouclier += 20.0 * Jeu.n("garde_haute") + Jeu.st("bouc")


func max_esquives() -> int:
	return 1 + Jeu.n("pas_du_vent") + int(Jeu.st("esq"))


func max_fentes() -> int:
	return 1 + Jeu.n("fente_percante")


func cd_max(r: String) -> float:
	var f: Dictionary = Jeu.runes[r]
	return float(f["cd"]) * (pow(0.75, Jeu.n("valse")) if str(f["forme"]) == "moulinet" else 1.0) * (1.0 - minf(0.5, Jeu.st("cd") * 0.01)) * pow(0.88, Jeu.n("sablier"))


func pret(r: String) -> bool:
	return charges_fente > 0 if r == el_fente else float(cd[r]) <= 0.0


## Demande de sort (gestes) : gardée un instant si le héros est occupé.
func lance(r: String, n: int) -> void:
	_sort = {"r": r, "n": n, "t": 0.4}


func palier_atteint(n: int) -> void:
	var c: Color = Jeu.runes[Jeu.sorts[gestes.tenu]]["c"]
	Son.joue("rune_glow", -9.0 + n * 3.0, 0.9 + 0.35 * n)
	salle.fxl.anneau(position, 34.0 + 10.0 * n, 6.0, c, 0.25, 6.0)
	salle.fxl.halo(position - Vector2(0, 10), 46.0 + 26.0 * n, c, 0.3)
	salle.fxl.etoile(position - Vector2(0, 12), 26.0 + 24.0 * n, c.lightened(0.5), 0.22)
	salle.tremble(1.0 + n)


func rune_equipee(r: String) -> void:
	var c: Color = Jeu.runes[r]["c"]
	salle.fxl.anneau(position, 6.0, 52.0, c, 0.35, 8.0)
	salle.fxl.halo(position - Vector2(0, 10), 80.0, c, 0.4)
	for i in 14:
		salle.fxl.braise(position - Vector2(0, 10), Vector2.from_angle(TAU * i / 14.0) * 120.0, c, 0.5)


func cadence() -> float:
	return (1.0 + 0.14 * Jeu.n("danse_lames") + Jeu.st("cad") * 0.01) * (1.25 if rage > 0.0 else 1.0) * (1.35 if Jeu.cle("rage_sang") and Jeu.pv < Jeu.pv_max * 0.35 else 1.0)


func allure() -> float:
	return vitesse * (1.0 + Jeu.st("vit") * 0.01 + 0.1 * Jeu.n("semelles")) * (1.15 if rage > 0.0 else 1.0)


func bouclier_max() -> float:
	return maxf(60.0, Jeu.pv_max * 0.6)


## Ajoute du bouclier, sans dépasser la limite de ce qui le donne.
func protege(v: float, lim: float = 1e9) -> void:
	if bouclier < lim:
		bouclier = minf(lim, bouclier + v)


func soigne(v: float) -> void:
	if Jeu.pv <= 0.0 or etat == "mort":
		return
	v *= 1.0 + 0.5 * Jeu.n("benediction")
	var a := Jeu.pv
	Jeu.pv = minf(Jeu.pv_max, Jeu.pv + v)
	if Jeu.pv - a >= 0.6:
		salle.fx.texte(position - Vector2(0, 30), "+%d" % roundi(Jeu.pv - a), Color("8ff0a0"))
	var trop := v - (Jeu.pv - a)
	if trop > 0.0 and Jeu.classe == "clerc": # Grâce
		protege(trop, 35.0)
	if Jeu.cle("courroux") and v >= 1.0:
		salle.fxl.anneau(position, 8, 80, Color("ffe08a"), 0.35, 6)
		salle.zone(position, 80, v * 3.0, 20.0, {"echo": true, "el": "lumiere", "doux": true, "c": Color("ffe9a0")})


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
	rage = maxf(0.0, rage - dt)
	ardeur = maxf(0.0, ardeur - dt)
	abri = maxf(0.0, abri - dt)
	_ult_t = maxf(0.0, _ult_t - dt)
	if _venin > 0.0:
		_venin -= dt
		_venin_t -= dt
		if _venin_t <= 0.0:
			_venin_t = 0.6
			Jeu.pv = maxf(1.0, Jeu.pv - 2.0)
			salle.fx.texte(position - Vector2(0, 32), "-2", Color("9ae06a"))
			salle.fx.eclats(position - Vector2(0, 12), 3, [Color("9ae06a"), Color("58b89c")], 40, 0.4, 100)
	if rage > 0.0 and randf() < dt * 24.0:
		salle.fxl.braise(position + Vector2(randf_range(-9, 9), randf_range(-26, 0)), Vector2(0, -70), Color("ff4a3a"), 0.4)
	for k: String in cd:
		cd[k] = maxf(0.0, float(cd[k]) - dt)
	if el_fente != "" and float(cd[el_fente]) <= 0.0 and charges_fente < max_fentes():
		charges_fente += 1
		if charges_fente < max_fentes():
			cd[el_fente] = cd_max(el_fente)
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
			position += d * allure() * 0.3 * dt
			sp.montre("lance" if sp.a_anim("lance") else "taille2", int(t / 0.09) if sp.a_anim("lance") else 2 + int(t / 0.07), Planche.dir_de(sens))
			if t > 0.2:
				_libere()
		"canal":
			position += d * allure() * 0.32 * dt
			_phase += dt
			sp.montre("charge", int(_phase / 0.11) % 4, Planche.dir_de(sens))
			if t > _canal:
				_libere()
		"danse":
			_danse_tick(dt)
		"bond":
			_bond_tick(dt)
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
		position += d * allure() * vk * dt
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
			if Jeu.n("eclat_givre") > 0 or Jeu.cle("zero_absolu"):
				_onde_givre()
			if Jeu.n("pavois") > 0:
				protege(5.0 * Jeu.n("pavois"), 30.0)
			if Jeu.n("pas_de_braise") > 0:
				for i in 4:
					salle.sorts.ajoute({"k": "champ", "genre": "braises", "p": salle.borne(position + sens * 20.0 * i, 3.0, true), "r": 15.0, "deg": 5.0 * Jeu.n("pas_de_braise"), "dur": 1.6, "retard": 0.04 * i, "el": "feu", "c": Color("ff8a3a"), "c2": Color("ffe08a")})
			return true
		Son.joue("shot_hit", -22.0, 0.7)
	if Entrees.prend("ultime"):
		if Jeu.ult >= 100.0:
			_ultime()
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
		salle.onde.emit(position, 0.35, Jeu.runes[r]["c"])
	el = r
	var f := str(Jeu.runes[r]["forme"])
	if r != el_fente:
		cd[r] = cd_max(r)
	match f:
		"fente":
			charges_fente -= 1
			if float(cd[r]) <= 0.0:
				cd[r] = cd_max(r)
			etat = "fente"
			_touches.clear()
			inv = maxf(inv, 0.32)
			Son.joue("lame_cast", -5.0, 1.25 - 0.15 * n)
		"moulinet":
			etat = "moulinet"
			Son.joue("wave_swoosh", -8.0, 1.4 - 0.15 * n)
		"danse":
			_danse_debut(n)
		"bond":
			_bond_debut(n)
		_:
			etat = "lance"
			var o: Dictionary = Jeu.runes[r]["o"]
			if o.has("tenu"):
				etat = "canal"
				_canal = float(o["tenu"][n])
			salle.sorts.formes.lance(Jeu.runes[r], n, position, sens)
			if Jeu.n("rune_jumelle") > 0 and etat == "lance" and Jeu.rng.randf() < 0.25:
				var p0 := position
				var s0 := sens
				get_tree().create_timer(0.22, false).timeout.connect(func() -> void:
					if is_instance_valid(salle) and etat != "mort":
						salle.sorts.formes.lance(Jeu.runes[r], n, p0, s0))
	salle.sorts.rune_lancee(r, n)


## Magie qui s'amasse autour du héros pendant la charge.
func _aura(_dt: float) -> void:
	if not gestes.charge():
		return
	var c: Color = Jeu.runes[Jeu.sorts[gestes.tenu]]["c"]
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
	_vise(d, 95.0 if str(coups[coup][0]) == "taille" else 230.0)
	etat = "attaque"
	t = 0.0
	frappe_faite = false
	if str(coups[coup][0]) == "taille":
		Son.joue("lame_%d" % coup, -9.0 if coup < 2 else -6.0)


func _attaque(d: Vector2, dt: float) -> void:
	var c: Array = coups[coup]
	var dur := float(c[4]) / cadence()
	var k := t / dur
	var a: String = ["taille1", "taille2", "taille3"][coup]
	sp.montre(a, int(k * sp.nb(a)), Planche.dir_de(sens))
	# Élan : on avance vers la cible sans la traverser. Les tireurs, eux, continuent de marcher.
	if float(c[7]) > 0.0:
		if k > 0.1 and k < 0.55:
			var e := salle.vise(position, sens, 60.0)
			if e == null or e.position.distance_to(position) > e.r + 16.0:
				position += sens * float(c[7]) * cadence() * dt
	else:
		position += d * allure() * 0.62 * dt
	if not frappe_faite and k > float(c[6]):
		frappe_faite = true
		if str(c[0]) == "taille":
			_tranche(position, sens, coup, false)
			if coup == 2 and Jeu.classe == "clerc": # la masse laisse une vague de lumière
				salle.sorts.vague(position, sens, 0, "lumiere", 10.0)
		else:
			_tire(position, sens, coup, false)
		if coup == 2:
			if Jeu.n("fourreau") > 0:
				salle.sorts.vague(position, sens, 1, "vent", 18.0)
			if Jeu.n("echo_jumeau") > 0 or Jeu.cle("double_fantome"):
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


## Coup à distance : trait arcanique, flèche ou crâne selon la classe.
func _tire(p: Vector2, u: Vector2, i: int, double: bool) -> void:
	var c: Array = coups[i]
	var o := {"coup": i}
	if double:
		o["echo"] = true
	if i == 2 and Jeu.n("lame_ardente") > 0:
		o["feu"] = 8.0 * Jeu.n("lame_ardente")
	var nb := int(Jeu.st("proj")) + Jeu.n("carquois") + (3 if i == 2 and Jeu.classe == "archer" else 1)
	var b := {"v": float(c[2]), "r": float(c[3]), "recul": float(c[5]), "opts": o}
	match Jeu.classe:
		"mage":
			b.merge({"obj": "boule", "ech": 0.42 if i < 2 else 0.85, "lueur": true, "c": Color("7f9cff") if i < 2 else Color("c79aff")})
			Son.joue("arcane_cast", -15.0 if i < 2 else -9.0, 1.5 - 0.35 * float(i == 2))
		"necromancien":
			b.merge({"obj": "crane", "ech": 0.62, "lueur": true, "c": Color("a868f0"), "chasse": true, "dur": 1.0})
			Son.joue("ombre_cast", -16.0, 1.5)
		_:
			b.merge({"ech": 0.85, "c": Color("c8f0a0")})
			Son.joue("sw_air", -10.0, 1.5 - 0.1 * i)
	for j in nb:
		salle.sorts.formes._fleche(p, u.rotated((j - (nb - 1) * 0.5) * 0.12), float(c[1]) * (0.7 if double else 1.0), "terre", b.duplicate())
	salle.fxl.halo(p + u * 14.0 - Vector2(0, 10), 26 if i < 2 else 40, Color(b["c"], 0.8), 0.14)
	if i == 2:
		salle.tremble(1.5, -u)
	_coups_total += 1
	if Jeu.n("tranche_orage") > 0 and _coups_total % 4 == 0:
		_orage(p)


## Un tir de base vient de toucher : ce que font les Échos et les Clés de voûte.
func touche_tir(i: int, e: Ennemi, p: Vector2) -> void:
	_critique_sur = false
	_repos_lame = 0.0
	if i == 2:
		if Jeu.n("note_marge") > 0:
			salle.sorts.formes.explose(p, 40.0, 16.0, "feu", 0)
		if Jeu.n("epine_mere") > 0:
			e.poison(4.0, 6.0 * Jeu.n("epine_mere"))


func _suite_coup() -> void:
	coup += 1
	suite = 0.45
	_repos_lame = 0.0
	if coup >= 3:
		coup = 0
		_fin_combo = 0.1


func _tranche(p: Vector2, s: Vector2, i: int, double: bool) -> void:
	var c: Array = coups[i]
	if str(c[0]) != "taille":
		_tire(p, s, i, double)
		return
	var an := s.angle()
	var r := float(c[2])
	var ouv := float(c[3])
	var col: Color = {"clerc": Color("ffeeb0"), "necromancien": Color("c890ff"), "chevalier": Color("dce8ff"), "berserker": Color("ffb080")}.get(Jeu.classe, Color("ffe2c8")) if not double else Color("8fd8ff")
	if i == 2 and Jeu.n("lame_ardente") > 0:
		col = Color("ff9a4a")
	(salle.fxl if double else salle.fx).croissant(p - Vector2(0, 10), an, 1.0 if i == 1 else -1.0, r, col, 0.2 if i < 2 else 0.27, ouv)
	if i == 2:
		salle.fx.eclats(p + s * 34.0, 8, [Color("6e5e52"), Color("d8dce8")], 110, 0.4, 200)
		salle.tremble(2.5)
	var n := 0
	for e: Ennemi in salle.ennemis.duplicate():
		if e.pv <= 0.0:
			continue
		var d: Vector2 = e.position - p
		if d.length() - e.r > r:
			continue
		if d.length() > e.r + 9.0 and absf(angle_difference(d.angle(), an)) > ouv * 0.5 + 0.2:
			continue
		var o := {"coup": i}
		if i == 2 and Jeu.n("lame_ardente") > 0:
			o["feu"] = 8.0 * Jeu.n("lame_ardente")
		if double:
			o["echo"] = true
		if i == 2 and Jeu.n("epine_mere") > 0:
			e.poison(4.0, 6.0 * Jeu.n("epine_mere"))
		frappe(e, float(c[1]) * (0.7 if double else 1.0), s.lerp(d.normalized(), 0.4).normalized(), float(c[5]), o)
		if i == 2 and Jeu.cle("orage_acier") and not double:
			salle.sorts.colonne(e.position, 12.0, 18.0, 0.08)
		n += 1
	if n > 0 and double and Jeu.cle("double_fantome"):
		soigne(float(n))
	if n > 0 and i == 2 and not double and Jeu.classe == "epeiste": # Lame vive
		allege(0.5)
	if n > 0 and not double:
		salle.fige_un_peu(0.035 if i < 2 else 0.075)
		salle.tremble(1.2 if i < 2 else 3.5, s)
		_critique_sur = false
		_repos_lame = 0.0
		_coups_total += 1
		if Jeu.n("tranche_orage") > 0 and _coups_total % 4 == 0:
			_orage(p)
	if Jeu.n("contre_attaque") > 0:
		_renvoie(p, r + 10.0, an, ouv)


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
	deg *= force(o, e)
	var crit := Jeu.rng.randf() < 0.06 + 0.12 * Jeu.n("lame_aceree") + Jeu.st("crit") * 0.01
	var mult := (3.0 if Jeu.cle("oeil_faucon") else 1.8) + Jeu.st("critd") * 0.01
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
	if o.has("givre"):
		e.givre = maxf(e.givre, float(o["givre"]))
	if o.has("poison"):
		e.poison(4.0, float(o["poison"]))
	if o.has("marque"):
		e.marque = maxf(e.marque, float(o["marque"]))
	if o.has("sonne"):
		e.etourdit(float(o["sonne"]))
	if crit and Jeu.cle("danse_parfaite"):
		allege(0.3)
	deg = e.subit(deg * randf_range(0.93, 1.07), d, recul)
	var vol := Jeu.st("vol") * 0.01 + float(o.get("drain", 0.0)) + (0.04 if Jeu.cle("soif") else 0.0) + (0.05 if rage > 0.0 else 0.0)
	if vol > 0.0:
		_bu += deg * vol
		if _bu >= 1.0:
			soigne(minf(3.0, floorf(_bu)))
			_bu = 0.0
	if not o.has("ult") and _ult_t <= 0.0:
		var u0 := Jeu.ult
		Jeu.ult = minf(100.0, Jeu.ult + deg * 0.05 * (1.0 + Jeu.st("ult") * 0.01 + 0.35 * Jeu.n("etincelle_vive")))
		if u0 < 100.0 and Jeu.ult >= 100.0:
			salle.message.emit("ULTIME PRÊT")
			Son.joue("champion", -6.0)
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


var _bu := 0.0 ## vol de vie en attente d'un point entier


## Multiplicateur de dégâts : compétences, attributs, Échos, état de la cible et du héros.
func force(o: Dictionary, e: Ennemi) -> float:
	var k := 1.0 + Jeu.boni + 0.18 * Jeu.n("fil_acier") + 0.2 * Jeu.n("hydromel")
	if o.has("coup") and int(o["coup"]) < 3:
		k += Jeu.st("att") * 0.01
	else:
		k += Jeu.st("rune") * 0.01
	if o.has("el"):
		k += Jeu.st("e_" + str(o["el"])) * 0.01
	if o.has("fus"):
		k += Jeu.st("fusion") * 0.01 + 0.2 * Jeu.n("resonance")
	if o.has("ult"):
		k += Jeu.st("ultd") * 0.01
	if o.has("allie"):
		k += Jeu.st("inv") * 0.01 + 0.25 * Jeu.n("os_frais")
	if Jeu.classe == "berserker": # Fureur
		k += 0.6 * (1.0 - Jeu.pv / Jeu.pv_max)
	if rage > 0.0:
		k += 0.3
	if ardeur > 0.0:
		k += ardeur_k
	if Jeu.n("derniere_heure") > 0 and Jeu.pv < Jeu.pv_max * 0.35:
		k += 0.4
	if e.marque > 0.0:
		k += 0.15
	if e.givre > 0.0 and Jeu.cle("zero_absolu"):
		k += 0.35
	if Jeu.cle("avant_garde") and not e.has_meta("vu") and not bool(o.get("doux", false)):
		k *= 3.0
	e.set_meta("vu", true)
	return k


## Retire du temps à toutes les recharges.
func allege(v: float) -> void:
	for k: String in cd:
		cd[k] = maxf(0.0, float(cd[k]) - v)


## Accent de la classe sur chaque fusion.
func fusion_faite(_cle: String, a: String, b: String, p: Vector2, k: float) -> void:
	_paradoxe += 1
	if Jeu.n("paradoxe") > 0 and _paradoxe % 3 == 0:
		get_tree().create_timer(0.7, false).timeout.connect(func() -> void:
			if is_instance_valid(salle) and etat != "mort" and not salle.finie:
				salle.fx.texte(position - Vector2(0, 40), "PARADOXE", Color("c79aff"), true)
				salle.sorts.fusionne(_cle, a, b, k * 0.7, true))
	if Jeu.cle("surcharge"):
		allege(99.0)
		charges_fente = max_fentes()
	if Jeu.cle("etoiles"):
		for i in 5:
			salle.sorts.formes.chute(p + Vector2.from_angle(i * 2.4) * 34.0, "etoile", 14.0, 20.0, "lumiere", 0.5 + 0.08 * i)
	match Jeu.classe:
		"epeiste":
			for i in 6:
				salle.sorts.ajoute({"k": "spectrale", "p": p, "a": PI * i / 6.0, "retard": 0.35 + 0.05 * i, "dur": 0.22, "deg": 9.0 * k})
		"mage":
			cd[a] = float(cd[a]) * 0.5
			cd[b] = float(cd[b]) * 0.5
			salle.sorts.formes.nova(p, 66.0, 12.0 * k, b, 40.0)
		"archer":
			for i in 7:
				salle.sorts.formes.chute(p + Vector2.from_angle(i * 2.4) * Vector2(1, 0.7) * 11.0 * sqrt(i * 3.0), "fleche", 9.0 * k, 17.0, a, 0.4 + 0.05 * i)
		"clerc":
			soigne(6.0)
			protege(8.0, 40.0)
		"necromancien":
			salle.allie("squelette", p, 14.0)
		"chevalier":
			protege(14.0, 60.0)
			for e in salle.ennemis:
				if e.position.distance_to(p) < 90.0:
					e.etourdit(0.7)
		"berserker":
			rage = maxf(rage, 3.0)
			salle.sorts.formes.nova(position, 60.0, 14.0 * k, "terre", 120.0)


func _ultime() -> void:
	Jeu.ult = 0.0
	_ult_t = 1.5
	etat = "lance"
	t = -0.25
	inv = maxf(inv, 1.6)
	Ultimes.lance(self)
	Destin.compte("ultimes")


# ---------------------------------------------------------------- Danse de la mort, saut météore

func _danse_debut(n: int) -> void:
	var r: Dictionary = Jeu.runes[el]
	_danse = salle.sorts.formes.proches(position, 170.0 + 30.0 * n).slice(0, int(r["o"]["nb"][n]))
	while not _danse.is_empty() and _danse.size() < int(r["o"]["nb"][n]) and _danse.size() < 12: # peu d'ennemis : ils reçoivent plusieurs coups
		_danse.append(_danse[_danse.size() % maxi(1, _danse.size() / 2)])
	etat = "danse"
	_bond = {"o": position, "deg": float(r["o"]["deg"][n])}
	Son.joue("ombre_cast", -5.0, 1.3)


func _danse_tick(dt: float) -> void:
	inv = maxf(inv, 0.2)
	_tic -= dt
	if _tic > 0.0:
		return
	_tic = 0.085
	while not _danse.is_empty() and (not is_instance_valid(_danse[0]) or (_danse[0] as Ennemi).pv <= 0.0):
		_danse.pop_front()
	if _danse.is_empty():
		salle.fxl.trait_(position - Vector2(0, 10), (_bond["o"] as Vector2) - Vector2(0, 10), Color("a060ff"), 0.3, 6.0)
		position = _bond["o"]
		_libere()
		return
	var e: Ennemi = _danse.pop_front()
	var a := randf() * TAU
	var q := salle.borne(e.position + Vector2.from_angle(a) * (e.r + 14.0), 7.0)
	salle.fxl.fantome(sp, position, Color(0.6, 0.3, 1.0, 0.8), 0.35)
	salle.fxl.trait_(position - Vector2(0, 10), q - Vector2(0, 10), Color("a060ff"), 0.25, 6.0)
	position = q
	sens = (e.position - q).normalized()
	sp.montre("taille%d" % (1 + randi() % 2), 2, Planche.dir_de(sens))
	salle.fxl.croissant(q - Vector2(0, 10), sens.angle(), 1.0 if randf() < 0.5 else -1.0, 40.0, Color("c890ff"), 0.22, 3.0)
	Son.joue("lame_%d" % (randi() % 3), -8.0, 1.3)
	frappe(e, float(_bond["deg"]), sens, 60.0, Formes.effet(el))
	salle.tremble(2.4, sens)


func _bond_debut(n: int) -> void:
	var o: Dictionary = Jeu.runes[el]["o"]
	var e := salle.vise(position, sens, 170.0)
	var q := salle.borne(e.position - sens * e.r * 0.5 if e != null else position + sens * 110.0, 8.0)
	_bond = {"o": position, "q": q, "deg": float(o["deg"][n]), "r": float(o["r"][n]) * (1.0 + Jeu.st("zone") * 0.01), "n": n}
	etat = "bond"
	Son.joue("wave_swoosh", -5.0, 0.8)


func _bond_tick(dt: float) -> void:
	var k := minf(1.0, t / 0.4)
	inv = maxf(inv, 0.25)
	position = (_bond["o"] as Vector2).lerp(_bond["q"], k)
	sp.position.y = -sin(k * PI) * 58.0
	sp.montre("taille3", int(k * 3.0), Planche.dir_de(sens))
	_trainee(dt, Color(1.0, 0.5, 0.2, 0.5))
	if k >= 1.0:
		sp.position.y = 0.0
		salle.sorts.formes.explose(position, float(_bond["r"]), float(_bond["deg"]), el, 1 + int(_bond["n"]) / 2 + 1)
		salle.brulure(position, 30.0)
		salle.fige_un_peu(0.06)
		_repos_lame = 0.0
		t = -0.05
		etat = "lance"


func _fente(dt: float) -> void:
	var dur: float = [0.16, 0.21, 0.29][_niv]
	if t - dt <= 0.0:
		_echo["fd"] = position
	position = salle.borne(position + sens * 640.0 * dt, 7.0)
	sp.montre("fente", 1, Planche.dir_de(sens))
	var ce: Color = Jeu.ELEMENTS[el]["c"]
	var charge := (Jeu.runes[el]["o"] as Dictionary).has("charge")
	_trainee(dt, Color(ce.lightened(0.1), 0.65))
	var deg: float = ([22.0, 32.0, 56.0][_niv] as float) * (1.0 + 0.4 * Jeu.n("fente_percante"))
	salle.fxl.braise(position - Vector2(randf_range(-6, 6), randf_range(2, 20)), -sens * 60.0, ce, 0.35)
	for e: Ennemi in salle.ennemis.duplicate():
		if e.pv > 0.0 and not _touches.has(e) and e.position.distance_to(position) < e.r + ([16.0, 18.0, 25.0][_niv] as float):
			_touches[e] = true
			var of := Formes.effet(el, 1.6 if charge else 1.0)
			of["echo"] = false
			of["coup"] = 3
			frappe(e, deg, sens, 340.0 if charge else 150.0, of)
			salle.fige_un_peu(0.05)
			salle.tremble(3.0, sens)
	if t > dur:
		var d0: Vector2 = _echo.get("fd", position)
		_echo.erase("fd")
		salle.fxl.trait_(d0 - Vector2(0, 10), position - Vector2(0, 10), ce, 0.25, 6.0 + 3.0 * _niv)
		if charge:
			salle.sorts.formes.nova(position, 34.0 + 12.0 * _niv, 10.0 + 8.0 * _niv, el, 260.0)
		else:
			salle.fxl.foudre([d0 - Vector2(0, 10), position - Vector2(0, 10)], ce)
		if _niv == 2 and not charge: # la foudre retombe sur le sillage
			for i in 5:
				salle.sorts.colonne(d0.lerp(position, (i + 0.5) / 5.0), 16.0, 28.0, 0.05 * i)
		_repos_lame = 0.0
		_libere()


func _moulinet(d: Vector2, dt: float) -> void:
	position += d * allure() * 0.75 * dt
	sp.montre("moulinet", 0, int(t / 0.035) % 8)
	var r: float = ([40.0, 46.0, 62.0][_niv] as float) * (1.0 + 0.35 * Jeu.n("valse"))
	if _niv == 2:
		salle.sorts.aspire(position, 110.0, 80.0, dt)
	_tic -= dt
	if _tic <= 0.0:
		_tic = 0.13
		salle.fx.croissant(position - Vector2(0, 9), t * 24.0, 1.0, r, Color("a8f4d8"), 0.2, 4.6)
		for i in 3 + 2 * _niv:
			var ab := randf() * TAU
			salle.fxl.braise(position + Vector2(cos(ab), sin(ab) * 0.7) * r * 0.8 - Vector2(0, 9), Vector2(-sin(ab), cos(ab) * 0.7) * 150.0, Color("7af0c0"), 0.35)
		Son.joue("sw_air", -11.0, 1.1 + t * 0.3)
		var hache := (Jeu.runes[el]["o"] as Dictionary).has("haches")
		if hache and int(t / 0.13) % 2 == 0:
			salle.sorts.ajoute({"k": "eclat", "p": position, "s": Vector2.from_angle(t * 9.0), "v": 230.0, "r": 9.0, "deg": 9.0, "dur": 0.4, "touches": {}, "m": "hache", "perce": true, "el": el})
		if salle.zone(position, r, 8.5 if not hache else 9.5, 55.0, {"moulinet": true, "el": el}) > 0:
			salle.tremble(1.5)
		for s in salle.tirs:
			if not bool(s["ami"]) and (s["p"] as Vector2).distance_to(position) < r + 6.0:
				s["t"] = 99.0
	if t > ([0.5, 0.95, 1.3][_niv] as float):
		if _niv == 2: # dernière rafale
			salle.fx.anneau(position, 12, r * 1.7, Color("a8f4d8"), 0.4, 12)
			salle.fxl.halo(position, 110, Color(0.4, 1.0, 0.75), 0.35)
			salle.zone(position, r * 1.5, 26.0, 260.0, {"moulinet": true, "el": el})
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
			for e: Ennemi in salle.ennemis.duplicate():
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
		for k in 3: # traînée
			var at := a - 0.22 * (k + 1)
			draw_circle(Vector2.from_angle(at) * Vector2(36, 27) - Vector2(0, 10), 3.0 - k * 0.7, Color(0.8, 0.86, 1.0, 0.28 - 0.08 * k))
		Objets.trace(self, "epee", q, u.angle(), 0.62, Color("d8dce8"))
	if bouclier > 0.0:
		draw_set_transform(Vector2(0, -11), 0.0, Vector2(1, 1.15))
		draw_arc(Vector2.ZERO, 16.0, 0, TAU, 28, Color(0.78, 0.85, 0.96, 0.4), 1.0)
		draw_circle(Vector2.ZERO, 16.0, Color(0.6, 0.7, 0.88, 0.09))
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
		if etat == "esquive":
			if Jeu.classe == "chevalier" and bouclier < 12.0: # Bastion
				bouclier = 12.0
				Son.joue("shield_up", -8.0)
			Destin.compte("esquives")
		return false
	deg *= Jeu.difficulte() * Jeu.danger()
	deg *= 1.0 - clampf((float(Jeu.cl["armure"]) + Jeu.st("arm") + 8.0 * Jeu.n("coeur_de_pierre")) * 0.01, 0.0, 0.6)
	if abri > 0.0:
		deg *= 0.5
	if Jeu.cle("inebranlable"):
		deg = minf(deg, 16.0)
	salle.coups_recus += 1
	eclair = 1.0
	salle.tremble(5.0, position - de)
	salle.fige_un_peu(0.07)
	inv = 0.75
	if bouclier > 0.0:
		var a := minf(bouclier, deg)
		bouclier -= a
		deg -= a
		salle.fx.texte(position - Vector2(12, 32), "-%d" % maxi(1, roundi(a)), Butins.ACIER)
		salle.fx.eclats(position - Vector2(0, 12), 16 if bouclier <= 0.0 else 7, [Butins.ACIER, Color("8a97ab"), Color.WHITE], 130, 0.45, 220)
		Son.joue("barrier_break" if bouclier <= 0.0 else "barrier_hit", -6.0)
		if bouclier <= 0.0 and Jeu.cle("voile"):
			salle.sorts.formes.nova(position, 92.0, 34.0, "lumiere", 220.0)
		if deg <= 0.0:
			return true
	Jeu.pv -= deg
	Son.joue("blesse", -3.0)
	salle.fx.texte(position - Vector2(0, 32), "-%d" % roundi(deg), Color("ff5a6e"), true)
	salle.fx.eclats(position - Vector2(0, 12), 10, [Color("ff5a6e"), Color("a02a34")], 120, 0.4, 200)
	recul_v = (position - de).normalized() * 170.0
	if deg >= 20.0 and Jeu.n("plume_grise") > 0:
		for i in 5:
			salle.sorts.ajoute({"k": "ame", "p": position, "s": Vector2.from_angle(TAU * i / 5.0), "v": 150.0, "r": 6.0, "deg": 16.0, "dur": 2.4, "el": "vent", "c": Color("f4f0e4"), "obj": "plume"})
	if Jeu.pv <= 0.0 and Jeu.cle("miracle") and not Jeu.usages.has("miracle"):
		Jeu.usages["miracle"] = true
		Jeu.pv = Jeu.pv_max * 0.5
		inv = 2.0
		salle.message.emit("MIRACLE")
		salle.sorts.formes.nova(position, 120.0, 40.0, "lumiere", 300.0)
		return true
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
	elif etat not in ["fente", "moulinet", "danse", "bond"] and rage <= 0.0:
		etat = "touche"
		t = 0.0
	return true


## Venin : ronge, sans jamais tuer.
func empoisonne(dur: float) -> void:
	_venin = maxf(_venin, dur)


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
	salle.message.emit("L'ORBE SE BRISE : RETOUR D'ÉCHO")
	Son.joue("barrier_break", -2.0, 1.3)
	salle.fxl.eclats(position - Vector2(0, 16), 30, [Color("c79aff"), Color("f0d0ff"), Color.WHITE], 170, 0.8, 90)
	Destin.trouve("orbe")
	Destin.compte("orbes")


func _retour(dt: float) -> void:
	retour["t"] = float(retour["t"]) + dt
	var k := clampf(float(retour["t"]) / 1.1, 0.0, 1.0)
	var img := int((1.0 - k * k) * float(retour["i"]))
	if img >= 0 and img < _hist.size():
		var h: Array = _hist[img]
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
		sp.position.y = 0.0
		if Jeu.cle("phylactere"):
			for i in 3:
				salle.allie("squelette", position + Vector2.from_angle(TAU * i / 3.0) * 26.0, 18.0)
		for e in salle.ennemis:
			e.repousse((e.position - position).normalized(), 260.0)
