class_name RoiPoule
extends Boss
## Le Roi-Poule. Personne ne sait ce qu'il fait là. Lui non plus.

const OR := Color("ffd870")
var _charge: Dictionary = {}


func _ready() -> void:
	super._ready()
	nom = "Sa Majesté le Roi-Poule"
	seuils = [0.5]
	couleur = Color("f0b030")
	salle.colere = true


func tick(dt: float) -> void:
	if not _effets(dt):
		return
	_phase += dt
	_ta += dt
	_deroule(dt)
	var h := salle.heros.position
	if phase == 1 and pv < pv_max * 0.5:
		phase = 2
		_pose("cri")
		salle.message.emit("COCORICOOO !")
		Son.joue("mort_1", 0.0, 0.5)
		salle.tremble(9.0)
		_couronne(position, 18, 110.0, 8.0, OR)
	if not _charge.is_empty():
		_charge["t"] = float(_charge["t"]) + dt
		var k := clampf((float(_charge["t"]) - 0.7) / 0.5, 0.0, 1.0)
		sp.montre("charge" if k <= 0.0 else "marche", int(_phase / 0.05) % 4, Planche.dir_de(sens))
		if k > 0.0:
			position = (_charge["de"] as Vector2).lerp(_charge["vers"], k)
			if randf() < 0.5:
				salle.fx.eclats(position, 2, [OR, Color.WHITE], 60, 0.5, 80)
		if k >= 1.0:
			_charge = {}
		return
	match _anim:
		"cri":
			sp.montre("charge", 1, Planche.dir_de(sens))
			if _ta > 0.8:
				_pose("repos")
		"pique":
			sp.montre("pique", int(_ta / 0.14) % 2, Planche.dir_de(sens))
			if _ta > 1.5:
				_pose("repos")
		_:
			var u := h - position
			sens = u.normalized()
			if u.length() > 60.0:
				position = salle.borne(position + sens * float(d["vit"]) * dt, r)
			sp.montre("marche", int(_phase / 0.1) % 4, Planche.dir_de(sens))
	_suivant -= dt
	if _suivant > 0.0 or salle.heros.etat == "mort":
		return
	_suivant = 2.1 if phase == 1 else 1.5
	var choix: Array[String] = ["charge", "picore", "oeufs"]
	if salle.ennemis.size() < 5:
		choix.append("cour")
	match _tire_au_sort(choix):
		"charge":
			for i in phase:
				_apres(1.3 * i, _fonce)
			_suivant += 1.3 * phase
		"picore":
			_pose("pique")
			for i in 5 + 2 * phase:
				_apres(0.2 * i, func() -> void:
					var q := salle.borne(salle.heros.position + Vector2(randf_range(-36, 36), randf_range(-26, 26)), 4.0)
					_cercle(q, 17.0, 0.55, 12.0, OR))
			_suivant += 0.8
		"oeufs":
			_pose("cri")
			for i in 4 + 2 * phase: # des œufs, qui éclosent mal
				var q := salle.borne(salle.heros.position + Vector2.from_angle(randf() * TAU) * randf_range(0, 90), 4.0)
				salle.lance_fiole(position, q, 0.9 + 0.12 * i, self, 10.0)
		"cour":
			_pose("cri")
			Son.joue("mort_1", -3.0, 1.4)
			for i in 3 + phase:
				salle.invoque("poule", salle._point_libre(60.0), 0.6)


func _fonce() -> void:
	var h := salle.heros.position
	sens = (h - position).normalized()
	var vers := salle.borne(h + sens * 90.0, r)
	_charge = {"de": position, "vers": vers, "t": 0.0}
	_ligne(position, sens.angle(), position.distance_to(vers), 40.0, 0.85, 17.0, OR)
	Son.joue("telegraph", -6.0, 1.4)


func fini() -> void:
	salle.colere = false
	_a_genoux("mort_1")
	disparait(OR)
