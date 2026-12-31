class_name Lieux
extends RefCounted
## Salles sans combat : le village de Havre-Aube, les haltes au feu et les rencontres.

## Bâtiments : décor, place, rayon qu'on ne traverse pas, habitant, sa place.
const BATIMENTS := {
	"forge": ["forge", Vector2(-206, -62), 34.0, "brann", Vector2(-170, -40)],
	"chapelle": ["chapelle", Vector2(-108, -118), 24.0, "maelle", Vector2(-74, -98)],
	"college": ["college", Vector2(110, -118), 24.0, "ignara", Vector2(78, -98)],
	"atelier": ["atelier", Vector2(208, -62), 29.0, "ssareth", Vector2(168, -44)],
	"serre": ["serre", Vector2(-236, 30), 28.0, "sylwen", Vector2(-196, 44)],
	"tour": ["tour", Vector2(246, 22), 15.0, "morvaen", Vector2(34, 22)],
	"arene": ["", Vector2(176, 74), 0.0, "krag", Vector2(150, 62)],
}


## Qui vit déjà au village.
static func present(qui: String) -> bool:
	match qui:
		"morvaen", "brann", "maelle", "ancien":
			return true
		"sylwen":
			return Destin.a("eclat_hier")
		"krag":
			return Destin.a("krag_vu") or Destin.a("eclat_auj")
		"ignara":
			return Destin.valeur("fusions_vues") > 4 or Destin.valeur("parties") > 2
		"ssareth":
			return Destin.a("eclat_auj") or Destin.valeur("parties") > 4
		"nyx":
			return Destin.valeur("morts") > 0
		"marchand":
			return Destin.a("marchand_vu")
		"enfant":
			return Destin.a("enfant_sauve")
		"gharok":
			return Destin.a("gharok_epargne")
		"lapin":
			return Destin.a("lapin_sauve")
	return false


static func plante(s: Salle) -> void:
	match Jeu.genre:
		"village":
			_village(s)
		"halte":
			_halte(s)
		_:
			_rencontre(s)


static func pnj(s: Salle, id: String, image: String, p: Vector2, erre: float = 0.0) -> Pnj:
	var g := Pnj.new()
	g.salle = s
	g.id = id
	g.image = image
	g.position = p
	g.erre = erre
	s.monde.add_child(g)
	s.gens.append(g)
	if erre <= 0.0:
		s.obstacles.append({"p": p, "r": 7.0})
	return g


static func _lieu(s: Salle, id: String, verbe: String, nom: String, p: Vector2, r: float, o: Node2D = null) -> void:
	s.lieux.append({"id": id, "verbe": verbe, "nom": nom, "p": p, "r": r, "o": o})


static func _village(s: Salle) -> void:
	var c := Salle.CENTRE
	for id: String in BATIMENTS:
		var b: Array = BATIMENTS[id]
		var qui: String = b[3]
		var niv := Destin.maison(id)
		if str(b[0]) != "" and present(qui):
			var p: Vector2 = c + (b[1] as Vector2)
			s._prop(str(b[0]) if niv > 0 else "chantier", p, float(b[2]) if niv > 0 else 26.0)
			for k in niv: # chaque niveau se voit : une lampe de plus
				if k > 0 and k < 4:
					s._halos.append({"p": p + Vector2(-24 + 16 * k, 8), "r": 26.0, "c": Color(0.5, 0.36, 0.14, 0.5)})
		if present(qui):
			_habitant(s, qui, c + (b[4] as Vector2))
	_habitant(s, "ancien", c + Vector2(-78, 34))
	_habitant(s, "marchand", c + Vector2(108, -8))
	_habitant(s, "nyx", c + Vector2(-60, 116))
	_habitant(s, "enfant", c + Vector2(-20, 70), 44.0)
	_habitant(s, "gharok", c + Vector2(206, 40))
	if present("lapin"):
		_lieu(s, "pnj:lapin", "Caresser", "Lapin de lumière", Vector2.ZERO, 26.0, pnj(s, "lapin", "lapin_lumiere", c + Vector2(-170, 92), 40.0))
	for i in 4 + int(Destin.a("roi_poule")) * 3:
		_lieu(s, "poule", "Aborder", "Poule", Vector2.ZERO, 22.0, pnj(s, "poule", "poule", c + Vector2(-130 + 12 * i, 60 + 9 * (i % 3)), 46.0))
	# Le mobilier.
	s._prop("horloge", c + Vector2(0, -22), 24.0)
	_lieu(s, "objet:o_horloge", "Regarder", "L'Horloge du monde", c + Vector2(0, -14), 42.0)
	s._prop("puits", c + Vector2(-112, 6), 13.0)
	_lieu(s, "objet:o_puits", "Se pencher", "Puits", c + Vector2(-112, 10), 28.0)
	s._prop("sablier", c + Vector2(66, 44), 11.0)
	_lieu(s, "classe", "Retourner", "Sablier des vies : changer de classe", c + Vector2(66, 48), 30.0)
	s._prop("borne", c + Vector2(-32, -108), 8.0)
	_lieu(s, "borne", "Jouer", "Machine tombée d'ailleurs", c + Vector2(-32, -102), 24.0)
	s._prop("panneau", c + Vector2(-262, 78), 6.0)
	_lieu(s, "objet:o_panneau", "Lire", "Panneau", c + Vector2(-258, 80), 28.0)
	s._prop("tuyau", c + Vector2(262, 62), 11.0)
	_lieu(s, "objet:o_tuyau", "Écouter", "Tuyau vert", c + Vector2(258, 66), 28.0)
	s._prop("stele", c + Vector2(136, 136), 8.0)
	_lieu(s, "objet:o_arche", "Écouter", "Porte éteinte", c + Vector2(136, 140), 28.0)
	if present("krag"):
		var m := Mannequin.new()
		m.salle = s
		m.genre = "mannequin"
		m.position = c + Vector2(186, 88)
		m.bois = s._prop("mannequin", m.position, 7.0)
		s.monde.add_child(m)
		s.ennemis.append(m)
	if present("marchand"):
		s._prop("etal_0", c + Vector2(108, -30), 16.0)
	for q: Vector2 in [Vector2(-58, 60), Vector2(58, -58), Vector2(-58, -58), Vector2(-26, 104)]:
		s._prop("lampadaire", c + q, 4.0)
	for q: Array in [["maison_0", Vector2(-196, 118)], ["maison_1", Vector2(214, 122)]]:
		s._prop(str(q[0]), c + (q[1] as Vector2), 27.0)
	for i in 10:
		s._prop("fleurs", c + Vector2.from_angle(i * 0.63 + 0.3) * Vector2(206, 118) * (0.8 + 0.2 * sin(i * 5.0)))
	if Destin.a("graine_plantee"):
		var t := mini(3, int(Destin.valeur("arbre_age")))
		var a := s._prop(["buisson_0", "sapin_1", "arbre_0", "arbre_2"][t], c + Vector2(74, 104), 6.0)
		a.modulate = Color(1.05, 0.95, 1.1)
		s._halos.append({"p": c + Vector2(74, 74), "r": 26.0 + 7.0 * t, "c": Color(0.3, 0.14, 0.3, 0.35)})
		_lieu(s, "objet:o_arbre", "Toucher", "L'arbre de la Sylvarche", c + Vector2(74, 108), 28.0)
	# Les tombes : chacune raconte une de tes morts.
	var morts: Array = Jeu.profil.get("morts", [])
	for i in mini(5, morts.size()):
		var m: Dictionary = morts[morts.size() - 1 - i]
		var p := c + Vector2(-108 + 22 * i, 142 + 5 * (i % 2))
		s._prop("epitaphe", p, 6.0)
		_lieu(s, "tombe:%d" % (morts.size() - 1 - i), "Lire", "Ci-gît toi", p + Vector2(0, 4), 16.0)
	# La Fracture, au nord.
	var pf := c + Vector2(0, -150)
	s._prop("portail", pf)
	s.portails.append({"p": pf, "genre": "fracture", "t": 0.0})
	for x: float in [-27.0, 27.0]:
		s.obstacles.append({"p": pf + Vector2(x, -2), "r": 9.0})
	s.heros.position = c + Vector2(4, 122)


static func _habitant(s: Salle, qui: String, p: Vector2, erre: float = 0.0) -> void:
	if not present(qui):
		return
	var g := pnj(s, qui, {"morvaen": "marchand", "marchand": "morvaen_"}.get(qui, qui), p, erre)
	g.signe = Recit.signe(qui)
	_lieu(s, "pnj:" + qui, "Parler", str(Dialogue.NOMS[qui][0]), p, 32.0, g)


static func _halte(s: Salle) -> void:
	var c := Salle.CENTRE
	s._prop("feu_epee", c + Vector2(0, -6), 12.0)
	s._prop("souche", c + Vector2(44, 10), 10.0)
	s._prop("tonneaux", c + Vector2(-52, -18), 12.0)
	_lieu(s, "scene:halte", "S'approcher", "Le feu à l'épée", c, 40.0)
	s.heros.position = c + Vector2(0, 96)


static func _rencontre(s: Salle) -> void:
	var c := Salle.CENTRE + Vector2(0, -14)
	var r: Dictionary = Jeu._json("res://data/rencontres.json")[Jeu.rencontre]
	for x: Array in r["decor"]:
		var p := c + Vector2(float(x[1]), float(x[2]))
		s._prop(str(x[0]), p, 0.0 if str(x[0]) in ["fleurs", "ble", "epine"] else 9.0)
	for x: Array in r["gens"]:
		pnj(s, str(x[0]), str(x[1]), c + Vector2(float(x[2]), float(x[3])))
	_lieu(s, "scene:" + str(r["scene"]), str(r["verbe"]), "", c, 46.0)
	s.heros.position = Salle.CENTRE + Vector2(0, 110)


## Tire une rencontre qui convient à la région et aux fils du temps, jamais deux fois la même dans une partie.
static func tire() -> String:
	var db: Dictionary = Jeu._json("res://data/rencontres.json")
	var l: Array = []
	for id: String in db:
		var r: Dictionary = db[id]
		if not (r["zones"] as Array).any(func(z: Variant) -> bool: return int(z) == Jeu.zone) or id in Jeu.usages.get("rencontres", []) or not Destin.vrai(str(r["si"])):
			continue
		for i in int(r["poids"]):
			l.append(id)
	var q: String = l[Jeu.rng.randi() % l.size()] if not l.is_empty() else "marchand"
	if not Jeu.usages.has("rencontres"):
		Jeu.usages["rencontres"] = []
	(Jeu.usages["rencontres"] as Array).append(q)
	return q
