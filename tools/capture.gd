extends Node
## Photos de l'écran à des instants donnés, dans n'importe quel état du jeu :
## godot --path . -- --capture=/dossier/nom --a=2,5 --village=1 --fils=krag_vu,eclat_hier --batit=forge:3,serre:1 --eclats=500
## --ouvre=2:fin_aube montre une fin, 2:mort l'écran de mort, 2:echo le choix d'un Écho.
## --touches=3:C,4:Escape appuie sur des touches ; --clics=2:Jouer appuie sur un bouton par son nom.

var jeu: Node
var _t := 0.0
var _a: Array[float] = []
var _touches: Array = []
var _clics: Array = []
var _i := 0


## Avant le premier écran : pose les fils, bâtiments et compteurs demandés.
func prepare() -> void:
	var a: Dictionary = jeu._args
	for x in str(a.get("fils", "")).split(",", false):
		Destin.noue(x)
	for x in str(a.get("vus", "")).split(",", false):
		Destin.d()["vus"][x] = true
	for x in str(a.get("batit", "")).split(",", false):
		Destin.d()["village"][x.get_slice(":", 0)] = int(x.get_slice(":", 1))
	for x in str(a.get("compteurs", "")).split(",", false):
		Destin.d()["compteurs"][x.get_slice(":", 0)] = int(x.get_slice(":", 1))
	for x in str(a.get("profil", "")).split(",", false):
		Jeu.profil[x.get_slice(":", 0)] = int(x.get_slice(":", 1))
	for x in str(a.get("quetes", "")).split(",", false):
		Destin.d()["quetes"][x.get_slice(":", 0)] = x.get_slice(":", 1)
	if a.has("eclats"):
		Jeu.profil["eclats"] = int(a["eclats"])
	if a.has("tombes"):
		for c in str(a["tombes"]).split(","):
			Jeu.profil.get_or_add("morts", []).append({"classe": c, "niv": 4, "par": "Gobelin", "ou": "Collines d'Ambre"})
			Jeu.profil["nb_morts"] = 1
	Jeu.calcule()
	for x in str(a.get("a", "2")).split(","):
		_a.append(float(x))
	for x in str(a.get("touches", "")).split(",", false):
		_touches.append([float(x.get_slice(":", 0)), x.get_slice(":", 1)])
	for x in str(a.get("clics", "")).split(",", false):
		_clics.append([float(x.get_slice(":", 0)), x.get_slice(":", 1)])


func _process(dt: float) -> void:
	_t += dt
	# Rien n'est dessiné loin d'une photo : bien plus rapide sans carte graphique. Demande --fixed-fps 60.
	RenderingServer.render_loop_enabled = _i >= _a.size() or _a[_i] - _t < 0.12
	if jeu._args.has("place") and jeu.salle != null and _t > 0.1 and _t < 0.2:
		var p := str(jeu._args["place"]).split(";")
		jeu.salle.heros.position = Salle.CENTRE + Vector2(float(p[0]), float(p[1]))
		jeu.salle.cam_pos = jeu.salle.heros.position
	if jeu._args.has("butin") and jeu.salle != null and _t > float(jeu._args["butin"]): # --butin=2 --pv=40 --bouclier=35
		jeu._args.erase("butin")
		for i in 6:
			jeu.salle.butins.lache("plaque" if i % 2 else "vie", jeu.salle.heros.position + Vector2.from_angle(TAU * i / 6.0 + 0.4) * Vector2(88, 62), i > 3)
	if jeu._args.has("bouclier") and jeu.salle != null and _t > 0.3:
		Jeu.bouclier = float(jeu._args["bouclier"])
		Jeu.pv = float(jeu._args.get("pv", Jeu.pv))
		jeu._args.erase("bouclier")
	while not _touches.is_empty() and _t >= float(_touches[0][0]):
		var k: String = _touches.pop_front()[1]
		for bas in [true, false]:
			var e := InputEventKey.new()
			e.physical_keycode = OS.find_keycode_from_string(k)
			e.keycode = e.physical_keycode
			e.pressed = bas
			Input.parse_input_event(e)
	while not _clics.is_empty() and _t >= float(_clics[0][0]):
		var n: String = _clics.pop_front()[1]
		var l: Array = jeu.find_children(n, "Button", true, false).filter(func(b: Button) -> bool: return b.is_visible_in_tree())
		if l.is_empty():
			print("PAS DE BOUTON ", n)
		else:
			(l[0] as Button).pressed.emit()
	if jeu._args.has("ouvre") and _t >= float(str(jeu._args["ouvre"]).get_slice(":", 0)):
		var q := str(jeu._args["ouvre"]).get_slice(":", 1)
		jeu._args.erase("ouvre")
		Jeu.tues = 187
		Jeu.temps = 1104.0
		match q:
			"echo":
				Jeu.relances = 1
				jeu._cristal(0, 4)
			"depart":
				jeu._depart()
			"mort":
				Jeu.fin(false)
				jeu._fin(false)
			_:
				Destin.compte_unique("fins", q)
				Jeu.fin(true)
				jeu._fin(true, q)
	if _i < _a.size() and _t >= _a[_i]:
		_i += 1
		var n := _i
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [jeu._args["capture"], n])
		if n == _a.size():
			get_tree().quit()
