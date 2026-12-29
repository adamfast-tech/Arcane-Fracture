extends Control
## Films de comparaison : -- --salle=3 --demo=roue1|roue2|persos|lumiere|coups|combat|fractures [--hd=1] [--lumiere=0]. De vrais doigts sont simulés (événements
## tactiles), avec leur trace et une légende à l'écran.

var jeu: Node ## Principal
var _t := 0.0
var _plan: Array = [] ## [instant, action]
var _doigts: Dictionary = {} ## doigt -> {p, but, v, bas, t}
var _mot := ""
var _tm := 0.0
var _titre := ""
var _parade: Array = []
var _fin := 20.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	Entrees.tactile = true
	var s: Salle = jeu.salle
	s.vagues.clear()
	s.finie = true
	Jeu.sorts = ["foudre", "vent"]
	call("_plan_" + str(jeu._args["demo"]))


func _a(t: float, f: Callable) -> void:
	_plan.append([t, f])


func _dit(t: float, m: String) -> void:
	_a(t, func() -> void:
		_mot = m
		_tm = 0.0)


func _touche(id: int, p: Vector2, bas: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = id
	ev.position = get_viewport().get_screen_transform() * p
	ev.pressed = bas
	Input.parse_input_event(ev)


## Doigt sur un bouton de t à t + dur ; glisse vers « vers » à partir de t + g.
func _doigt(t: float, b: String, dur: float, vers: Vector2 = Vector2.ZERO, g: float = 0.0) -> void:
	_a(t, func() -> void:
		var p: Vector2 = jeu.commandes._centre(b)
		_doigts[1] = {"p": p, "but": p, "bas": true, "t": 0.0}
		_touche(1, p, true))
	if vers != Vector2.ZERO:
		_a(t + g, func() -> void: _doigts[1]["but"] = (_doigts[1]["p"] as Vector2) + vers)
	_a(t + dur, func() -> void:
		_doigts[1]["bas"] = false
		_doigts[1]["t"] = 0.0
		_touche(1, _doigts[1]["p"], false))


func _joy(t: float, v: Vector2, dur: float) -> void:
	_a(t, func() -> void:
		_doigts[0] = {"p": Vector2(136, size.y - 116), "but": Vector2(136, size.y - 116) + v * 50.0, "bas": true, "t": 0.0}
		_touche(0, _doigts[0]["p"], true))
	_a(t + dur, func() -> void:
		_doigts[0]["bas"] = false
		_doigts[0]["t"] = 0.0
		_touche(0, _doigts[0]["p"], false))


func _bande(t: float, l: Array, d: Vector2 = Vector2.ZERO) -> void:
	_a(t, func() -> void:
		for i in l.size():
			var a := TAU * i / l.size() * 0.5 - PI * 0.25
			jeu.salle.invoque(l[i], jeu.salle.borne(jeu.salle.heros.position + d + Vector2(cos(a) * (66.0 + 16.0 * (i % 2)), sin(a) * 52.0), 10.0), 0.3))


func _plan_roue1() -> void:
	_titre = "1. Bouton grimoire à part"
	_bande(0.1, ["champignon", "lapin", "champignon", "dryade", "lapin"])
	_dit(0.7, "Appui court : sort faible")
	_doigt(1.0, "sort0", 0.09)
	_bande(2.2, ["champignon", "dryade", "lapin", "champignon"])
	_dit(2.4, "Appui long : le sort se charge")
	_doigt(2.6, "sort1", 1.15)
	_bande(4.6, ["champignon", "dryade", "champignon", "lapin", "pixie"])
	_dit(5.5, "Bouton grimoire tenu : la roue s'ouvre")
	_doigt(5.7, "grimoire", 1.35, Vector2(0, -72), 0.55)
	_dit(7.3, "Le feu est équipé, un appui le lance")
	_doigt(7.7, "sort0", 0.09)
	_dit(8.25, "Deuxième sort juste après : fusion")
	_doigt(8.35, "sort1", 0.09)
	_bande(11.4, ["champignon", "dryade", "lapin", "champignon", "champignon"])
	_dit(12.2, "On rouvre pour changer encore")
	_doigt(12.4, "grimoire", 1.1, Vector2(72, 0), 0.45)
	_doigt(13.8, "sort0", 0.09)
	_dit(14.3, "Givre + feu : fusion")
	_doigt(14.4, "sort1", 0.5)
	_fin = 18.0


func _plan_roue2() -> void:
	_titre = "2. Double appui sur le sort"
	_bande(0.1, ["champignon", "lapin", "champignon", "dryade", "lapin"])
	_dit(0.7, "Appui court : sort faible")
	_doigt(1.0, "sort0", 0.09)
	_bande(2.2, ["champignon", "dryade", "lapin", "champignon"])
	_dit(2.4, "Appui long : le sort se charge")
	_doigt(2.6, "sort1", 1.15)
	_bande(4.6, ["champignon", "dryade", "champignon", "lapin", "pixie"])
	_dit(5.5, "Un appui, puis un second tenu : la roue s'ouvre")
	_doigt(5.9, "sort0", 0.09)
	_doigt(6.12, "sort0", 1.0, Vector2(0, -72), 0.45)
	_dit(7.1, "On relâche : le feu part tout de suite, fusion")
	_bande(9.4, ["champignon", "dryade", "lapin", "champignon", "champignon"])
	_dit(11.0, "Pareil sur l'autre bouton")
	_doigt(11.4, "sort1", 0.09)
	_doigt(11.62, "sort1", 0.9, Vector2(72, 0), 0.4)
	_dit(12.5, "Vent + givre : fusion")
	_fin = 16.5


## Contacts : l'épée seule, sans musique ni sorts.
func _plan_coups() -> void:
	var s: Salle = jeu.salle
	_titre = str(jeu._args.get("titre", "")).replace("_", " ")
	jeu.commandes.visible = false
	jeu.ath.visible = false
	jeu.b_pause.visible = false
	s.loupe = 1.6
	for i in 4:
		_bande(0.1 + i * 1.9, ["champignon", "dryade", "champignon"], Vector2(-20, 0))
	_doigt(0.9, "attaque", 7.0)
	_fin = 8.4


## Long combat joué par le robot (--robot=0.85), pour écouter une musique.
func _plan_combat() -> void:
	var s: Salle = jeu.salle
	s.finie = false
	for i in 14:
		s.vagues.append([["champignon", "lapin", "champignon", "feu_follet"], ["dryade", "champignon", "pixie", "lapin"], ["lapin", "lapin", "champignon", "dryade", "champignon"]][i % 3])
	Jeu.pv_max = 500.0
	Jeu.pv = 500.0
	_fin = 46.0


## Tous les éclairs du jeu, un par un.
func _plan_eclairs() -> void:
	var s: Salle = jeu.salle
	jeu.commandes.visible = false
	jeu.ath.visible = false
	jeu.b_pause.visible = false
	s.loupe = 1.25
	Jeu.echos["tranche_orage"] = 1
	var pose := func(l: Array) -> void:
		for x: Array in l:
			s.invoque(x[0], s.borne(s.heros.position + (x[1] as Vector2), 10.0), 0.05)
	_a(0.1, func() -> void: pose.call([["champignon", Vector2(-92, -34)], ["dryade", Vector2(-78, 44)], ["champignon", Vector2(96, -30)], ["lapin", Vector2(84, 46)], ["champignon", Vector2(6, -78)]]))
	for i in 90: # des cibles qui ne bougent pas
		_a(0.5 + i * 0.1, func() -> void:
			for e in s.ennemis:
				if not e.has_meta("ici"):
					e.set_meta("ici", e.position)
					e.pv = 900.0
				e.position = e.get_meta("ici")
				e._pause = 9.0
				e._etat("sonne"))
	_a(1.0, func() -> void: s.sorts.colonne(s.heros.position + Vector2(96, -30), 5.0))
	_a(1.7, func() -> void: s.sorts.colonne(s.heros.position + Vector2(-78, 44), 5.0))
	_a(2.4, func() -> void: s.heros._orage(s.heros.position))
	_a(3.1, func() -> void: s.heros._orage(s.heros.position))
	_doigt(3.8, "sort0", 0.09)
	_doigt(4.15, "sort1", 0.09)
	for f: Array in [[7.8, "feu"], [10.2, "givre"]]: # Nova de plasma, puis Prison de cristal
		_a(f[0], func() -> void:
			s.sorts.derniere = ""
			s.sorts.rune_lancee(f[1], 2)
			s.sorts.rune_lancee("foudre", 2))
	_doigt(12.6, "sort0", 1.2)
	_fin = float(jeu._args.get("fin", 14.8))


## Embrasement des Fractures dans la salle du boss (--salle=6).
func _plan_fractures() -> void:
	jeu.commandes.visible = false
	for i in 9:
		_a(0.6 + i * 0.3, func() -> void:
			if jeu.dialogue.visible:
				jeu.dialogue._avance())
	_a(3.6, func() -> void: jeu.salle.embrase(1.3))
	_fin = 6.4


## Avant / après de l'éclairage : mêmes gestes, avec et sans --lumiere=0.
func _plan_lumiere() -> void:
	var s: Salle = jeu.salle
	Jeu.sorts = ["feu", "vent"]
	jeu.commandes.visible = false
	jeu.ath.visible = false
	jeu.b_pause.visible = false
	s.loupe = 1.3
	_joy(0.3, Vector2(1.0, 0.25), 1.0)
	_joy(1.7, Vector2(-0.9, 0.5), 1.0)
	_a(2.6, func() -> void:
		for x: Array in [["dryade", Vector2(-84, -26)], ["champignon", Vector2(-56, 34)], ["champignon", Vector2(62, 30)], ["feu_follet", Vector2(92, -20)], ["pixie", Vector2(30, -58)]]:
			s.invoque(x[0], s.borne(s.heros.position + (x[1] as Vector2), 10.0), 0.3))
	_doigt(4.0, "attaque", 1.6)
	_doigt(6.0, "sort0", 0.09)
	_doigt(6.35, "sort1", 0.09)
	_a(9.3, func() -> void: Jeu.sorts = ["givre", "foudre"])
	_bande(9.4, ["champignon", "dryade", "lapin", "champignon", "champignon"])
	_doigt(10.9, "sort0", 0.09)
	_doigt(11.25, "sort1", 0.09)
	_fin = 14.4


func _plan_persos() -> void:
	var s: Salle = jeu.salle
	_titre = "" if jeu._args.has("muet") else ("4. Graphismes améliorés" if Jeu.hd else "3. Graphismes actuels")
	s.fige = true
	jeu.commandes.visible = false
	jeu.ath.visible = false
	jeu.b_pause.visible = false
	var l := [["lapin", Vector2(-96, 34)], ["champignon", Vector2(-58, 50)], ["pixie", Vector2(58, 50)], ["feu_follet", Vector2(96, 34)], ["dryade", Vector2(-74, 6)], ["cerf", Vector2(66, 16)]]
	s.heros.position = Salle.CENTRE + Vector2(0, 40)
	for x: Array in l:
		s.invoque(x[0], Salle.CENTRE + (x[1] as Vector2), 0.01)
	s._vagues(0.1)
	_parade = s.ennemis.duplicate()
	_a(9.0, func() -> void:
		_parade.clear()
		for e in s.ennemis.duplicate():
			s.ennemis.erase(e)
			e.queue_free()
		s.fige = false)
	_bande(9.05, ["champignon", "dryade", "champignon", "pixie", "dryade"], Vector2(-14, 0))
	_doigt(9.6, "attaque", 2.4)
	_joy(12.1, Vector2(0.8, 0.5), 0.35)
	_doigt(12.2, "esquive", 0.09)
	_bande(12.0, ["dryade", "champignon", "champignon", "lapin", "feu_follet"])
	_doigt(12.8, "attaque", 1.9)
	_fin = 15.2


func _process(dt: float) -> void:
	_t += dt
	_tm += dt
	Jeu.pv = Jeu.pv_max
	for a: Array in _plan.duplicate():
		if float(a[0]) <= _t:
			_plan.erase(a)
			(a[1] as Callable).call()
	for id: int in _doigts:
		var d: Dictionary = _doigts[id]
		d["t"] = float(d["t"]) + dt
		if bool(d["bas"]) and (d["p"] as Vector2).distance_to(d["but"]) > 0.5:
			d["p"] = (d["p"] as Vector2).lerp(d["but"], minf(1.0, dt * 11.0))
			var ev := InputEventScreenDrag.new()
			ev.index = id
			ev.position = get_viewport().get_screen_transform() * (d["p"] as Vector2)
			Input.parse_input_event(ev)
	if str(jeu._args["demo"]) == "persos":
		jeu.salle.loupe = lerpf(2.0, 1.5, smoothstep(8.4, 9.2, _t))
		if not _parade.is_empty():
			jeu.salle.cam_pos = Salle.CENTRE + Vector2(0, -6)
			_defile()
	queue_redraw()
	if _t > _fin:
		get_tree().quit()


## Défilé : chacun tourne sur lui-même, puis montre son attaque.
func _defile() -> void:
	var h: Heros = jeu.salle.heros
	var tour := int(_t / 0.42) % 8
	if _t < 3.4:
		h.sp.montre("course", int(_t / 0.09) % 8, tour)
	else:
		var k := fposmod(_t - 3.4, 2.8)
		var e := int((_t - 3.4) / 2.8)
		if k < 0.5:
			h.sp.montre("repos", int(_t / 0.16) % 4, e % 2 * 2)
		else:
			var n := int((k - 0.5) / 0.55)
			var a: String = ["taille1", "taille2", "taille3", "repos"][mini(n, 3)]
			var nb: int = {"taille1": 5, "taille2": 5, "taille3": 6, "repos": 4}[a]
			h.sp.montre(a, mini(nb - 1, int(fposmod(k - 0.5, 0.55) / 0.075)) if n < 3 else int(_t / 0.16) % 4, e % 2 * 2)
	for e2: Ennemi in _parade:
		var an: Dictionary = e2.sp.m["anims"]
		var noms := an.keys()
		var nom: String = noms[0]
		if _t > 4.2 and fposmod(_t + e2.position.x * 0.01, 2.4) > 1.4:
			nom = noms[mini(1, noms.size() - 1)] if fposmod(_t + e2.position.x * 0.01, 2.4) < 2.05 else noms[mini(2, noms.size() - 1)]
		var nbi := int(an[nom][1])
		e2.sp.montre(nom, int(_t / 0.12) % nbi, (int(_t / 0.42 + e2.position.y) % 8) if _t < 3.4 else 0)


func _draw() -> void:
	for id: int in _doigts if str(jeu._args["demo"]).begins_with("roue") else {}:
		var d: Dictionary = _doigts[id]
		var t := float(d["t"])
		if bool(d["bas"]):
			draw_circle(d["p"], 24, Color(1, 1, 1, 0.42))
			draw_arc(d["p"], 24, 0, TAU, 32, Color.WHITE, 3.0, true)
			if t < 0.3:
				draw_arc(d["p"], 24 + t * 90.0, 0, TAU, 32, Color(1, 1, 1, 1.0 - t / 0.3), 3.0, true)
		elif t < 0.25:
			draw_circle(d["p"], 24, Color(1, 1, 1, 0.4 * (1.0 - t / 0.25)))
	var f := Style.police(true)
	draw_string_outline(f, Vector2(26, size.y - 24), _titre, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, 8, Style.ENCRE)
	draw_string(f, Vector2(26, size.y - 24), _titre, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, Style.OR)
	if _mot != "" and _tm < 2.6:
		var g := Style.police()
		var w := g.get_string_size(_mot, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var a := minf(1.0, _tm * 8.0) * minf(1.0, (2.6 - _tm) * 4.0)
		var r := Rect2(26, 48, w + 24, 36)
		draw_rect(r, Color(Style.NUIT, 0.82 * a))
		draw_rect(Rect2(r.position, Vector2(4, 36)), Color(Style.OR, a))
		draw_string(g, r.position + Vector2(14, 26), _mot, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(Style.TEXTE, a))
