extends Node
## Joueur automatique pour les essais : godot --headless --fixed-fps 60 --path . -- --robot=0.6 --graine=3
## La valeur est son adresse (0 à 1). Il joue une partie entière, écrit un bilan, puis quitte.

var jeu: Node ## Principal
var adresse := 0.6
var _t := 0.0
var _salle := 0
var _pv0 := 100.0
var _reflexe := 0.0
var _cote := 1.0
var _journal: Array[String] = []
var _fini := false
var _bloque := 0.0
var _lit := 0.0
var _parties := 1
var _fus := 0
var _s: Salle = null
var _visites := 0 ## lieux déjà vus dans la salle paisible en cours
var _choix: Array[String] = []
var _au_village := false
var _pos := Vector2.ZERO


## Accepte les mêmes états de départ que les photos : --fils, --batit, --vus, --compteurs…
func _ready() -> void:
	var c: Node = load("res://tools/capture.gd").new()
	c.jeu = jeu
	c.prepare()
	c.free()


func _process(dt: float) -> void:
	_t += dt
	if _fini:
		return
	if _t > float(jeu._args.get("duree", 1e9)): # films courts
		_bilan("COUPE")
		return
	if _t > float(jeu._args.get("limite", 1500.0)):
		_bilan("BLOQUE")
		return
	if jeu.fin_ecran.visible and jeu.fin_ecran.modulate.a > 0.9:
		if jeu._occupe:
			return
		if _parties < int(jeu._args.get("parties", 1)):
			# Enchaîne : une fois en repartant tout de suite, une fois par le village.
			_parties += 1
			_note()
			_journal.append("|| partie %d" % _parties)
			_salle = 0
			_visites = 0
			(jeu.fin_ecran.find_child("Repartir" if _parties % 2 else "Village", true, false) as Button).pressed.emit()
			return
		_bilan("VICTOIRE" if Jeu.pv > 0.0 else "DEFAITE")
		return
	# Films : il laisse le temps de lire les écrans (--lit=1).
	if jeu._args.has("lit") and (jeu.dialogue.visible or jeu.choix.visible):
		_lit += dt
		if _lit < 1.6:
			return
	_lit = 0.0
	if jeu.titre.visible:
		jeu._joue()
		return
	if jeu.voies.visible:
		jeu.voies.choisie.emit(Jeu.classe)
		return
	if jeu.carnet.visible:
		jeu.carnet.ferme()
		return
	if jeu.dialogue.visible:
		if jeu.dialogue.en_choix():
			_choisit()
		else:
			jeu.dialogue._avance()
		return
	if jeu.choix.visible:
		jeu.choix._prend(randi() % jeu.choix._ids.size())
		return
	var s: Salle = jeu.salle
	if s != _s:
		if _salle > 0:
			_note()
		_s = s
		_salle = Jeu.salle
		if Jeu.genre != "village" or not _au_village: # changer de classe ou bâtir reconstruit le village
			_visites = 0
		_au_village = Jeu.genre == "village"
		_depense()
	if s.fige:
		Entrees.robot_dir = Vector2.ZERO
		Entrees.robot_attaque = false
		return
	var h := s.heros
	_reflexe -= dt
	var but := Vector2.ZERO
	Entrees.robot_attaque = false
	if s.paisible and s.portails.all(func(p: Dictionary) -> bool: return str(p["genre"]) == "fracture"):
		but = _flane(s)
	elif s.finie and s.recompense.is_empty() and s.portails.is_empty():
		pass
	elif s.finie:
		var cible := Salle.CENTRE
		if not s.portails.is_empty():
			cible = s.portails[0]["p"] if s.portails.size() == 1 or int(jeu._args.get("graine", 0)) % 2 == 0 else s.portails[1]["p"]
			if absf(h.position.x - cible.x) > 5.0 and h.position.y < cible.y + 26.0:
				cible.y += 44.0
				if absf(h.position.x - cible.x) < 14.0:
					cible = h.position + Vector2(signf(cible.x - h.position.x) * 8, 0)
		but = cible - h.position
	else:
		var e: Ennemi = null
		var bd := INF
		for x in s.ennemis:
			var d := x.position.distance_to(h.position) - x.r - (60.0 if x.genre == "fleur" else 0.0) + (80.0 if x == s.boss and (x as Boss).ecorce else 0.0)
			if d < bd:
				bd = d
				e = x
		if e != null:
			var v := e.position - h.position
			var tireur := str(h.coups[0][0]) == "tir"
			if tireur:
				if v.length() > 165.0:
					but = v
				elif v.length() < 85.0:
					but = -v + v.orthogonal() * 0.8 * _cote
					if Salle.bord(h.position) > 0.86:
						but = v.orthogonal() * _cote
				elif randf() < 0.02:
					_cote = -_cote
				Entrees.robot_attaque = v.length() < 215.0
			elif v.length() > e.r + 24.0:
				but = v
			elif randf() < 0.03:
				_cote = -_cote
			if not tireur and v.length() < e.r + 42.0:
				Entrees.robot_attaque = true
			var b0 := _butin(s, h)
			if b0 != Vector2.ZERO:
				but = b0
			if Jeu.ult >= 100.0 and v.length() < 170.0 and randf() < 0.05:
				Entrees.appuie("ultime")
			if h.gestes.ouverte:
				Entrees.glisse = Vector2.from_angle(randi() % 4 * PI * 0.5) * 60.0
			elif v.length() < 150.0 and h.gestes.tenu < 0 and Entrees._releve.is_empty():
				var b := randi() % 2
				if Jeu.roue == 1 and randf() < 0.004:
					Entrees.tape(2, 0.3)
				elif randf() < 0.05 and h.pret(str(Jeu.sorts[b])):
					Entrees.tape(b, [0.08, 0.08, 0.45, 0.95][randi() % 4])
				elif Jeu.roue == 2 and float(h.gestes.depuis.min()) < 0.2 and randf() < 0.3:
					Entrees.tape(h.gestes.depuis.find(h.gestes.depuis.min()), 0.4)
		# Danger : zones d'alerte et projectiles.
		if _reflexe <= 0.0:
			for a in s.alertes:
				if float(a.get("deg", 14.0)) > 0.0 and float(a["t"]) / float(a["dur"]) > 0.55 and s.dans_alerte(a, h.position):
					_reflexe = 0.3
					if randf() < adresse:
						var p: Vector2 = a["p"]
						var w := h.position - p
						if a["forme"] == "ligne":
							w = Vector2.from_angle(float(a["a"]) + PI / 2) * signf(w.rotated(-float(a["a"])).y + 0.01)
						Entrees.robot_dir = w.normalized() if w.length() > 1.0 else Vector2.RIGHT
						Entrees.appuie("esquive")
						return
			for q in s.tirs:
				if not bool(q["ami"]) and (q["p"] as Vector2).distance_to(h.position) < 26.0:
					_reflexe = 0.35
					if randf() < adresse:
						Entrees.robot_dir = (q["v"] as Vector2).orthogonal().normalized() * _cote
						Entrees.appuie("esquive")
						return
			for x in s.ennemis:
				if x.etat == "frappe" and (x.genre in ["champignon", "lapin", "cerf"] or str(x.d.get("mode", "")) in ["bond", "brute", "saut"]) and x.position.distance_to(h.position) < 46.0:
					_reflexe = 0.35
					if randf() < adresse:
						Entrees.robot_dir = x.sens.orthogonal() * _cote
						Entrees.appuie("esquive")
						return
	if but != Vector2.ZERO:
		if h.position.distance_to(_pos) < 0.2:
			_bloque += dt
		else:
			_bloque = maxf(0.0, _bloque - dt * 2.0)
		_pos = h.position
		but = but.normalized()
		if _bloque > 0.25:
			but = but.rotated(1.2 * _cote)
			if _bloque > 1.0:
				_cote = -_cote
				_bloque = 0.0
	Entrees.robot_dir = but


## Un cœur s'il est blessé, une plaque si elle est tout près.
func _butin(s: Salle, h: Heros) -> Vector2:
	var m := INF
	var o := Vector2.ZERO
	for d in s.butins.sol:
		var v := (d["sp"] as Sprite2D).position - h.position
		var loin := (170.0 if Jeu.pv < Jeu.pv_max * 0.75 else 0.0) if str(d["g"]) == "vie" else 90.0
		if s.butins._utile(d) and v.length() < minf(loin, m):
			m = v.length()
			o = v
	return o


## Choisit au hasard, sauf dans une boucle de bavardage dont il finit par sortir. --choix=0 : toujours le premier.
func _choisit() -> void:
	var l: Array = jeu.dialogue._boutons.filter(func(b: Button) -> bool: return not b.disabled)
	if jeu.dialogue._garde > 0.0 or l.is_empty():
		return
	var i: int = randi() % l.size() if randf() < 0.7 else l.size() - 1
	if jeu._args.has("choix"):
		i = mini(int(jeu._args["choix"]), l.size() - 1)
	var b: Button = l[i]
	_choix.append((b.get_child(0).get_child(0) as Label).text.left(26))
	b.pressed.emit()


## Salle paisible : il va voir les lieux l'un après l'autre, puis repart.
func _flane(s: Salle) -> Vector2:
	var h := s.heros
	var max_v := int(jeu._args.get("visites", 3)) if Jeu.genre == "village" else 99
	if _visites >= mini(max_v, s.lieux.size()):
		if s.portails.is_empty():
			return Vector2.ZERO
		var c: Vector2 = s.portails[0]["p"]
		if absf(h.position.x - c.x) > 5.0:
			c.y += 44.0
		return _contourne(s, c - h.position)
	var l: Dictionary = s.lieux[_visites if Jeu.genre != "village" else (_visites * 7 + int(Jeu.profil["parties"])) % s.lieux.size()]
	_attente += get_process_delta_time()
	if h.position.distance_to(l["p"]) < float(l["r"]) * 0.85 and not s.proche.is_empty() or _attente > 14.0:
		if _attente < 14.0:
			Entrees.appuie("attaque")
		_visites += 1
		_attente = 0.0
		return Vector2.ZERO
	return _contourne(s, (l["p"] as Vector2) - h.position)


var _attente := 0.0


## Écarte la marche des obstacles.
func _contourne(s: Salle, v: Vector2) -> Vector2:
	var u := v.normalized()
	for o in s.obstacles:
		var d: Vector2 = s.heros.position - (o["p"] as Vector2)
		if d.length() < float(o["r"]) + 22.0 and d.dot(u) < 0.0:
			u += d.normalized().orthogonal() * signf(d.orthogonal().dot(u) + 0.01) * 1.4
	return u.normalized() * 20.0


func _note() -> void:
	_fus = jeu.salle.sorts.fusions if jeu.salle == _s else _fus
	_journal.append("%d.%d %s %ds pv%d/%d" % [Jeu.zone, Jeu.salle, Jeu.rencontre if Jeu.genre == "rencontre" else Jeu.genre, int(Jeu.temps), int(Jeu.pv), int(Jeu.pv_max)])


## Dépense les points au hasard, comme un joueur pressé.
func _depense() -> void:
	while Jeu.points_attr() > 0:
		Jeu.prend_attr(Jeu.ATTRIBUTS.keys()[randi() % 5])
	for essai in 60:
		if Jeu.points_comp() <= 0:
			return
		Jeu.prend_comp("%d_%s" % [randi() % 3, ["0", "1", "2", "3", "4", "5", "6", "c"][randi() % 8]])


func _bilan(r: String) -> void:
	_fini = true
	_note()
	print("ESSAI %s %s niv=%d fusions=%d graine=%s salle=%d.%d temps=%s tues=%d sceaux=%d | %s | %s" % [r, Jeu.classe, int(Jeu.prog()["niv"]), _fus, jeu._args.get("graine", "?"), Jeu.zone, Jeu.salle, Jeu.chrono(Jeu.temps), Jeu.tues, Jeu.sceaux, " > ".join(_journal), ",".join(Jeu.echos.keys())])
	if jeu._args.has("paroles"):
		print("CHOIX ", " / ".join(_choix), "\nFILS ", Destin.d()["fils"].keys(), " ", Destin.d()["compteurs"])
	get_tree().quit(1 if r == "BLOQUE" else 0)
