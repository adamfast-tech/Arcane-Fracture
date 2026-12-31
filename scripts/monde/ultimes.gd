class_name Ultimes
## L'ultime de chaque classe, repris d'Arcane Surge.

static func lance(h: Heros) -> void:
	var salle := h.salle
	var s := salle.sorts
	var c := Color(str(Jeu.cl["c"]))
	var e := salle.vise(h.position, h.sens, 260.0)
	var q := salle.borne(e.position if e != null else h.position + h.sens * 90.0, 8.0, true)
	salle.assombrit(0.9, 1.4)
	salle.ralentit(0.45)
	salle.tremble(7.0)
	salle.onde.emit(h.position, 1.0, c)
	salle.ultime.emit(str(Jeu.cl["ultime"][0]), c)
	Son.joue("ultimate", 0.0, 0.85)
	salle.fxl.halo(h.position - Vector2(0, 10), 150, c, 0.6)
	salle.fxl.etoile(h.position - Vector2(0, 12), 120, c.lightened(0.5), 0.5)
	for i in 30:
		salle.fxl.braise(h.position - Vector2(0, 8), Vector2.from_angle(TAU * i / 30.0) * randf_range(120, 260), c, 0.8)
	var viv: Array = s.formes.proches(h.position, 330.0)
	match Jeu.classe:
		"epeiste":
			for i in 20:
				var p := (viv[i % viv.size()] as Ennemi).position + Vector2(randf_range(-22, 22), randf_range(-14, 14)) if not viv.is_empty() else q + Vector2.from_angle(i * 2.4) * 12.0 * sqrt(i)
				s.formes.chute(p, "epee", 24.0, 26.0, "vent", 0.35 + 0.055 * i, 1.7, 230.0)
				s.z[-1]["ult"] = true
			for i in 8:
				s.ajoute({"k": "spectrale", "p": h.position, "a": PI * i / 8.0, "retard": 1.45 + 0.03 * i, "dur": 0.3, "deg": 20.0, "l": 170.0, "ult": true})
		"mage":
			s.ajoute({"k": "meteore", "p": q, "deg": 210.0, "r": 118.0, "retard": 0.35, "dur": 1.9, "ult": true})
		"archer":
			for i in 16:
				var p := (viv[i % viv.size()] as Ennemi).position + Vector2(randf_range(-14, 14), randf_range(-10, 10)) if not viv.is_empty() else q + Vector2.from_angle(i * 2.4) * 16.0 * sqrt(i)
				s.formes.chute(p, "etoile", 34.0, 32.0, "lumiere", 0.35 + 0.08 * i, 1.6, 230.0)
				s.z[-1]["ult"] = true
		"clerc":
			s.ajoute({"k": "jugement", "p": q, "f": 2.1, "retard": 0.3, "dur": 2.0, "g": 0.0, "s": h.sens, "ult": true})
			h.soigne(35.0)
		"necromancien":
			s.formes.nova(h.position, 190.0, 85.0, "ombre", 160.0)
			s.z[-1]["ult"] = true
			for i in 6:
				salle.allie("squelette", h.position + Vector2.from_angle(TAU * i / 6.0) * Vector2(48, 34), 20.0, true)
		"chevalier":
			s.formes.nova(h.position, 190.0, 95.0, "lumiere", 520.0)
			s.z[-1]["ult"] = true
			h.bouclier = maxf(h.bouclier, 60.0)
			for i in 14:
				var a := TAU * i / 14.0
				s.ajoute({"k": "pic", "m": "lumiere", "p": salle.borne(h.position + Vector2(cos(a), sin(a) * 0.7) * 58.0, 3.0, true), "r": 20.0, "h": 40.0, "deg": 34.0, "retard": 0.2 + 0.02 * i, "dur": 2.6, "inc": 0.0, "el": "lumiere", "muet": i > 0})
		"berserker":
			for j in 9:
				s.formes.crete(h.position, Vector2.from_angle(TAU * j / 9.0), 8, 46.0, "roche", "terre", 0.2)
			s.formes.nova(h.position, 150.0, 70.0, "feu", 320.0)
			s.z[-1]["ult"] = true
			h.rage = 8.0
			Son.joue("roar_small", 0.0, 0.6)
