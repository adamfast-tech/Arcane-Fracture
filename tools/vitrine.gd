extends Node
## Vitrine des sorts : --vitrine=feu+vent,vent (fusions, éléments, « ultime », « coups ») --classe=mage. Un sort toutes les 4 s
## sur des cibles immobiles et increvables ; avec --photo=dossier, enregistre des images à des instants choisis.

var jeu: Node
var _t := -1.2
var _i := -1
var _l: PackedStringArray
var _photos: Array = []
var _pret := false


func _process(dt: float) -> void:
	if jeu.titre.visible and not jeu._occupe:
		jeu._joue()
		return
	if jeu.dialogue.visible:
		if jeu.dialogue.en_choix():
			if jeu.dialogue._garde <= 0.0:
				(jeu.dialogue._boutons[0] as Button).pressed.emit()
		else:
			jeu.dialogue._avance()
		return
	if jeu.salle == null or not jeu.en_jeu:
		return
	var s: Salle = jeu.salle
	if not _pret:
		if s.fige:
			return
		_pret = true
		_l = str(jeu._args["vitrine"]).split(",")
		if _l[0] == "tout":
			_l = PackedStringArray(Jeu.fusions_db.keys())
		elif _l[0] == "runes":
			_l = PackedStringArray(Jeu.cl["ordre_runes"]) + PackedStringArray(["ultime"])
		s.vagues.clear()
		s.heros.position = Salle.CENTRE + Vector2(-60, 40)
		s.heros.sens = Vector2(1, -0.3).normalized()
		for p: Vector2 in [Vector2(35, 5), Vector2(75, -40), Vector2(90, 45), Vector2(-10, -60)]:
			var e := Ennemi.new()
			e.salle = s
			e.genre = "champignon"
			e.position = Salle.CENTRE + p
			s.monde.add_child(e)
			s.ennemis.append(e)
			e.pv_max = 99999.0
	for e in s.ennemis:
		e.pv = e.pv_max
		e.etat = "repos"
		e.t = 0.0
		e.position = e.position.lerp(Salle.CENTRE + [Vector2(35, 5), Vector2(75, -40), Vector2(90, 45), Vector2(-10, -60)][s.ennemis.find(e) % 4], 0.02)
	Jeu.pv = Jeu.pv_max
	var pas := float(jeu._args.get("pas", 4.0))
	_t += dt
	if _t >= 0.0 and int(_t / pas) != _i:
		_i = int(_t / pas)
		if _i >= _l.size():
			get_tree().quit()
			return
		s.heros.position = Salle.CENTRE + Vector2(-60, 40)
		s.heros.sens = Vector2(1, -0.3).normalized()
		s.heros.allege(99.0)
		var k := _l[_i]
		if k.contains("+"):
			s.sorts.fusionne(k, k.get_slice("+", 0), k.get_slice("+", 1), 1.4)
		elif k == "ultime":
			Jeu.ult = 100.0
			Entrees.appuie("ultime")
		elif k != "coups":
			s.heros.charges_fente = 1
			s.heros.lance(k, int(jeu._args.get("force", 2)))
		_photos = Array(str(jeu._args.get("instants", "0.55,1.5")).split(","))
	Entrees.robot_attaque = _i >= 0 and _i < _l.size() and _l[_i] == "coups"
	Entrees.robot = true
	# Demande --fixed-fps 60 : on ne dessine que les dernières images avant chaque photo. À retirer si le jeu utilise un jour des particules GPU.
	if jeu._args.has("photo"):
		RenderingServer.render_loop_enabled = not _photos.is_empty() and _i >= 0 and fmod(_t, pas) >= float(_photos[0]) - 0.12
	if jeu._args.has("photo") and not _photos.is_empty() and _i >= 0 and fmod(_t, pas) >= float(_photos[0]):
		var n := "%s/%s_%s_%s.png" % [jeu._args["photo"], Jeu.classe, _l[_i].replace("+", "-"), _photos[0]]
		_photos.pop_front()
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(n)
