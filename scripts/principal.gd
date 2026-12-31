extends Control
## Enchaîne les écrans : titre, prologue, salles, choix d'Écho, portails, fin. Le monde est rendu
## dans un SubViewport (vrais pixels), l'interface en pleine définition par-dessus.

const ZOOM := 2
const DEBORD := 4.0 ## marge du monde hors écran, pour un défilement plus fin que le pixel

var vue: SubViewportContainer
var sv: SubViewport
var salle: Salle
var filtre: ShaderMaterial
var ath: Ath
var commandes: Commandes
var dialogue: Dialogue
var choix: ChoixEcho
var voile: ShaderMaterial
var titre: Control
var pause: Control
var b_pause: Button
var fin_ecran: Control
var parametres: Parametres
var tourne: Label
var en_jeu := false
var en_pause := false
var _occupe := false ## transition en cours : les boutons ne répondent plus
var _t := 0.0
var _douleur := 0.0
var _retour := 0.0
var _pv_avant := 100.0
var _args: Dictionary = {}
var _ondes: Array[Dictionary] = [] ## ondes de choc en cours : {p, t, f}
var _eclair := 0.0
var ips: Label ## images par seconde, avec ?ips=1


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_lit_args()
	Jeu.roue = int(_args.get("roue", Jeu.roue))
	if _args.has("lumiere"):
		Jeu.lumiere_voulue = str(_args["lumiere"]) == "1"
	Jeu.coupe = str(_args.get("coupe", ""))
	if _args.has("contact"):
		Jeu.profil["contact"] = clampi(int(_args["contact"]), 1, 4)
	if _args.has("morceau"):
		Jeu.profil["morceau"] = clampi(int(_args["morceau"]), 0, 3)
	if _args.has("sansmusique"):
		Jeu.profil["vol_musique"] = 0.0
	Jeu.hd = str(_args.get("hd", "1")) == "1"
	vue = SubViewportContainer.new()
	vue.stretch = true
	vue.stretch_shrink = 1 if Jeu.hd else ZOOM
	vue.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	vue.mouse_filter = MOUSE_FILTER_IGNORE
	vue.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	vue.offset_left = -DEBORD
	vue.offset_top = -DEBORD
	vue.offset_right = DEBORD
	vue.offset_bottom = DEBORD
	add_child(vue)
	sv = SubViewport.new()
	sv.handle_input_locally = false
	sv.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.snap_2d_transforms_to_pixel = Jeu.hd
	vue.add_child(sv)
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.mouse_filter = MOUSE_FILTER_IGNORE
	filtre = ShaderMaterial.new()
	filtre.shader = load("res://shaders/ecran.gdshader")
	f.material = filtre
	filtre.set_shader_parameter("lueur", 0.34 if Jeu.hd else 0.0)
	add_child(f)
	ath = Ath.new()
	ath.vers_ecran = vers_ecran
	add_child(ath)
	commandes = Commandes.new()
	add_child(commandes)
	b_pause = Button.new()
	b_pause.focus_mode = FOCUS_NONE
	b_pause.icon = Icones.tex("pause", 48)
	b_pause.expand_icon = true
	b_pause.flat = true
	b_pause.anchor_left = 1.0
	b_pause.anchor_right = 1.0
	b_pause.offset_left = -72
	b_pause.offset_right = -22
	b_pause.offset_top = 12
	b_pause.offset_bottom = 62
	b_pause.pressed.connect(_pause.bind(true))
	add_child(b_pause)
	choix = ChoixEcho.new()
	choix.choisi.connect(_echo_choisi)
	add_child(choix)
	dialogue = Dialogue.new()
	add_child(dialogue)
	_construit_titre()
	_construit_pause()
	fin_ecran = Control.new()
	fin_ecran.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fin_ecran.visible = false
	add_child(fin_ecran)
	parametres = Parametres.new()
	add_child(parametres)
	var vo := ColorRect.new()
	vo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	vo.mouse_filter = MOUSE_FILTER_IGNORE
	voile = ShaderMaterial.new()
	voile.shader = load("res://shaders/voile.gdshader")
	vo.material = voile
	add_child(vo)
	if _args.has("ips"):
		ips = Style.label("", 26, Style.OR)
		ips.position = Vector2(26, 64)
		add_child(ips)
	tourne = Style.label("Tourne ton téléphone", 64, Style.OR, true)
	tourne.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tourne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tourne.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var ft := ColorRect.new()
	ft.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ft.color = Style.NUIT
	ft.show_behind_parent = true
	tourne.add_child(ft)
	add_child(tourne)
	if _args.has("vitrine") and ResourceLoader.exists("res://tools/vitrine.gd"):
		var v: Node = load("res://tools/vitrine.gd").new()
		v.jeu = self
		add_child(v)
	if _args.has("robot") and ResourceLoader.exists("res://tools/robot.gd"):
		var r: Node = load("res://tools/robot.gd").new()
		r.jeu = self
		r.adresse = float(_args["robot"])
		Entrees.robot = true
		seed(int(_args.get("graine", 1)))
		add_child(r)
	if _args.has("salle"):
		_partie(int(_args["salle"]))
		if _args.has("demo") and ResourceLoader.exists("res://tools/demo.gd"):
			var dm: Control = load("res://tools/demo.gd").new()
			dm.jeu = self
			add_child(dm)
	else:
		_accueil()


## Essais : ?salle=6&echos=echo_jumeau,riposte&graine=3 (navigateur) ou -- --salle=6 (ligne de commande).
func _lit_args() -> void:
	var brut := PackedStringArray()
	if OS.has_feature("web"):
		brut = str(JavaScriptBridge.eval("window.location.search", true)).trim_prefix("?").split("&", false)
	else:
		for a in OS.get_cmdline_user_args():
			brut.append(a.trim_prefix("--"))
	for a in brut:
		var kv := a.split("=")
		if kv.size() == 2:
			_args[kv[0]] = kv[1]


func vers_ecran(p: Vector2) -> Vector2:
	return (p - salle.cam.position) * ZOOM * salle.loupe + Vector2(sv.size) * 0.5 * vue.stretch_shrink + vue.position


# ---------------------------------------------------------------- écrans

func _construit_titre() -> void:
	titre = Control.new()
	titre.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	titre.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(titre)
	var a := Style.label("ARCANE", 64, Color("cfe0ff"), true)
	var b := Style.label("FRACTURE", 118, Color("f0a8ff"), true)
	for l: Label in [a, b]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.anchor_right = 1.0
		l.add_theme_constant_override("outline_size", 14)
		titre.add_child(l)
	a.offset_top = 52
	b.offset_top = 92
	var j := Style.bouton("Entrer dans le bois", 30)
	j.name = "Jouer"
	j.anchor_left = 0.5
	j.anchor_right = 0.5
	j.anchor_top = 1.0
	j.anchor_bottom = 1.0
	j.offset_left = -140
	j.offset_right = 140
	j.offset_top = -118
	j.offset_bottom = -58
	j.pressed.connect(_joue)
	titre.add_child(j)
	var g := Style.bouton("Paramètres", 22, Color("6a8ad8"))
	g.name = "Parametres"
	g.custom_minimum_size = Vector2(150, 46)
	g.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	g.offset_left = -176
	g.offset_right = -26
	g.offset_top = -72
	g.offset_bottom = -26
	g.pressed.connect(func() -> void: parametres.ouvre())
	titre.add_child(g)
	var s := Style.label("", 20, Style.DOUX)
	s.name = "Bilan"
	s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	s.anchor_right = 1.0
	s.anchor_top = 1.0
	s.anchor_bottom = 1.0
	s.offset_top = -46
	titre.add_child(s)


func _construit_pause() -> void:
	pause = Control.new()
	pause.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pause.visible = false
	add_child(pause)
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.03, 0.03, 0.09, 0.72)
	pause.add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pause.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	var t := Style.label("Pause", 48, Style.OR, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var r := Style.bouton("Reprendre")
	r.pressed.connect(_pause.bind(false))
	v.add_child(r)
	var s := Style.bouton("Paramètres", 26, Color("6a8ad8"))
	s.pressed.connect(func() -> void: parametres.ouvre())
	v.add_child(s)
	var q := Style.bouton("Abandonner", 26, Color("d8506a"))
	q.pressed.connect(func() -> void:
		_pause(false)
		_vers_accueil())
	v.add_child(q)


func _pause(on: bool) -> void:
	if on and (_occupe or not en_jeu or choix.visible or dialogue.visible):
		return
	en_pause = on
	pause.visible = on
	parametres.ferme()
	commandes.lache()


func _accueil() -> void:
	Jeu.nouvelle()
	en_jeu = false
	fin_ecran.visible = false
	_salle()
	salle.vagues.clear()
	salle.finie = true
	salle.fige = true
	salle.heros.position = Salle.CENTRE + Vector2(0, 44)
	salle.heros.sp.montre("repos", 0, 0)
	salle.cam_pos = Salle.CENTRE
	ath.visible = false
	commandes.actif = false
	b_pause.visible = false
	titre.visible = true
	var p := Jeu.profil
	var bilan: Label = titre.get_node("Bilan")
	bilan.text = "" if int(p["parties"]) == 0 else "Parties : %d     Victoires : %d%s" % [p["parties"], p["victoires"], ("     Record : " + Jeu.chrono(float(p["record"]))) if float(p["record"]) > 0.0 else ""]
	Son.musique("titre")
	_ouvre()


func _joue() -> void:
	if _occupe or en_jeu:
		return
	_occupe = true
	await _ferme()
	_occupe = false
	_partie(int(_args.get("salle", 1)))


func _vers_accueil() -> void:
	if _occupe:
		return
	_occupe = true
	en_jeu = false
	await _ferme()
	_occupe = false
	_accueil()


## Réglages d'essai : ?classe=mage&niveau=12&comp=0_c,1_3
func _essai_classe() -> void:
	if _args.has("classe"):
		Jeu.choisit_classe(str(_args["classe"]))
	if _args.has("niveau"):
		Jeu.prog()["niv"] = int(_args["niveau"])
	for id in str(_args.get("comp", "")).split(",", false):
		Jeu.prog()["comp"][id] = 1
	if _args.has("roue4"):
		Jeu.prog()["roue"] = Array(str(_args["roue4"]).split(","))
		Jeu.prog()["boutons"] = (Jeu.prog()["roue"] as Array).slice(0, 2)


func _partie(n: int) -> void:
	_essai_classe()
	Jeu.nouvelle(int(_args.get("graine", -1)))
	for id in str(_args.get("echos", "")).split(",", false):
		if Jeu.echos_db.has(id):
			Jeu.prend(id)
	Jeu.salle = n
	Jeu.genre = str(_args.get("genre", "boss" if n > Jeu.SALLES else "echo"))
	en_jeu = true
	titre.visible = false
	fin_ecran.visible = false
	_salle()
	_pv_avant = Jeu.pv
	ath._pv = Jeu.pv
	_ouvre()
	if n == 1:
		salle.fige = true
		await _attend(0.7)
		if int(Jeu.profil["parties"]) == 0:
			await _parle(Jeu.textes["prologue"])
		else:
			var r: Array = Jeu.textes["retours"]
			await _parle([["morvaen", r[(int(Jeu.profil["parties"]) - 1) % r.size()][0]]])
		salle.fige = false
		commandes.actif = true
		ath.annonce("Le Bois des Lucioles")


func _parle(l: Array) -> void:
	commandes.lache()
	commandes.visible = false
	b_pause.visible = false
	dialogue.lance(l)
	await dialogue.fini
	commandes.visible = true
	b_pause.visible = en_jeu
	Entrees.vide()


func _attend(s: float) -> void:
	await get_tree().create_timer(s).timeout


## Construit la salle en cours (Jeu.salle, Jeu.genre).
func _salle() -> void:
	if salle != null:
		sv.remove_child(salle)
		salle.queue_free()
	Jeu.lumiere = Jeu.lumiere_voulue and Jeu.hd
	filtre.set_shader_parameter("cinema", 1.0 if Jeu.lumiere else 0.0)
	salle = Salle.new()
	sv.add_child(salle)
	salle.cristal_touche.connect(_cristal)
	salle.portail_pris.connect(_portail)
	salle.heros_mort.connect(_mort)
	salle.boss_vaincu.connect(_victoire)
	salle.message.connect(ath.annonce)
	salle.onde.connect(_onde)
	salle.fusion.connect(ath.fusion)
	_ondes.clear()
	ath.salle = salle
	ath.visible = true
	commandes.salle = salle
	commandes.lache()
	commandes.actif = true
	b_pause.visible = true
	if en_jeu and Jeu.genre == "boss":
		Son.musique("boss")
	elif en_jeu:
		Son.combat()
	if Jeu.genre == "boss" and en_jeu:
		_entree_boss()


func _onde(p: Vector2, f: float, c: Color) -> void:
	if _ondes.size() >= 3:
		_ondes.pop_front()
	_ondes.append({"p": p, "t": 0.0, "f": f})
	_eclair = maxf(_eclair, f)
	filtre.set_shader_parameter("eclair_c", c)


func _entree_boss() -> void:
	salle.fige = true
	salle.cam_pos = salle.boss.position - Vector2(0, 30)
	await _attend(0.8)
	Son.joue("roar_tree", -2.0)
	salle.tremble(8.0)
	await _parle(Jeu.textes["boss" if int(Jeu.profil["salle_max"]) <= Jeu.SALLES else "boss_retour"])
	salle.fige = false


func _cristal(rang_min: int, combien: int) -> void:
	salle.fige = true
	commandes.lache()
	var s := salle
	await _attend(0.35)
	if salle != s or not en_jeu:
		return
	choix.ouvre(Jeu.tirage(combien, rang_min))


func _echo_choisi(id: String) -> void:
	Jeu.prend(id)
	Entrees.vide()
	salle.fige = false
	salle.fxl.halo(salle.heros.position - Vector2(0, 10), 80, Jeu.ECOLES[Jeu.echos_db[id]["ecole"]], 0.6)
	salle.ouvre_portails()


func _portail(g: String) -> void:
	var s := salle
	_occupe = true
	await _ferme()
	_occupe = false
	if salle != s or not en_jeu:
		return
	Jeu.salle += 1
	Jeu.genre = g
	_salle()
	_ouvre()
	if g != "boss":
		ath.annonce("Salle %d : %s" % [Jeu.salle, Salle.PORTAILS[g][0]])


func _mort() -> void:
	commandes.lache()
	commandes.actif = false
	Son.musique("")
	Jeu.fin(false)
	var s := salle
	await _attend(1.9)
	if salle == s and en_jeu:
		_fin(false)


func _victoire() -> void:
	commandes.lache()
	Son.musique("titre")
	Jeu.fin(true)
	var s := salle
	await _attend(3.4)
	if salle != s or not en_jeu:
		return
	salle.fige = true
	await _parle(Jeu.textes["victoire"])
	Son.joue("victory", -3.0)
	_fin(true)


func _fin(gagne: bool) -> void:
	en_jeu = false
	commandes.actif = false
	b_pause.visible = false
	for c in fin_ecran.get_children():
		c.queue_free()
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.03, 0.03, 0.09, 0.78)
	fin_ecran.add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fin_ecran.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	var ou := "La Sylvarche" if Jeu.salle > Jeu.SALLES else "Salle %d sur %d" % [Jeu.salle, Jeu.SALLES]
	for l: Array in [["Premier éclat retrouvé" if gagne else "Le temps se referme", 60, Style.OR if gagne else Color("ff7a8a"), true],
			["%s     Temps : %s     Ennemis vaincus : %d" % [ou, Jeu.chrono(Jeu.temps), Jeu.tues], 24, Style.TEXTE, false]]:
		var lb := Style.label(l[0], l[1], l[2], l[3])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(lb)
	if not Jeu.echos.is_empty():
		var noms := PackedStringArray()
		for id: String in Jeu.echos:
			noms.append(str(Jeu.echos_db[id]["nom"]) + (" ×%d" % Jeu.n(id) if Jeu.n(id) > 1 else ""))
		var le := Style.label("Échos : " + ", ".join(noms), 20, Style.DOUX)
		le.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		le.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		le.custom_minimum_size.x = 640
		v.add_child(le)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	var r := Style.bouton("Recommencer")
	r.pressed.connect(func() -> void:
		_args.erase("salle")
		_joue())
	h.add_child(r)
	var a := Style.bouton("Accueil", 26, Color("6a8ad8"))
	a.pressed.connect(_vers_accueil)
	h.add_child(a)
	fin_ecran.modulate.a = 0.0
	fin_ecran.visible = true
	create_tween().tween_property(fin_ecran, "modulate:a", 1.0, 0.5)


# ---------------------------------------------------------------- transitions et temps

func _voile(k: float) -> void:
	voile.set_shader_parameter("k", k)


func _ferme() -> void:
	Son.joue("arcane_hit", -10.0, 0.7)
	voile.set_shader_parameter("taille", size)
	var tw := create_tween()
	tw.tween_method(_voile, 0.0, 1.0, 0.42)
	await tw.finished


func _ouvre() -> void:
	voile.set_shader_parameter("taille", size)
	create_tween().tween_method(_voile, 1.0, 0.0, 0.5)


func _process(dt: float) -> void:
	_t += dt
	tourne.visible = size.y > size.x * 1.05
	if ips != null:
		ips.text = "%d i/s" % Engine.get_frames_per_second()
	if salle == null:
		return
	salle.taille_vue(Vector2(sv.size) * vue.stretch_shrink / ZOOM - Vector2(DEBORD, DEBORD))
	if not en_pause and not tourne.visible:
		salle.tick(dt)
	if en_jeu and salle.finie and Jeu.genre != "boss":
		Son.musique("calme")
	vue.position = Vector2(-DEBORD, -DEBORD) + ((salle.cam.position - salle.cam_vue) * ZOOM).clamp(Vector2(-DEBORD, -DEBORD), Vector2(DEBORD, DEBORD))
	if Jeu.pv < _pv_avant:
		_douleur = 1.0
	_pv_avant = Jeu.pv
	_douleur = maxf(_douleur - dt * 1.8, 0.35 + 0.15 * sin(_t * 5.0) if en_jeu and Jeu.pv < Jeu.pv_max * 0.3 else 0.0)
	_retour = move_toward(_retour, 1.0 if not salle.heros.retour.is_empty() else 0.0, dt * 4.0)
	filtre.set_shader_parameter("douleur", _douleur)
	filtre.set_shader_parameter("retour", _retour)
	filtre.set_shader_parameter("temps", _t)
	_eclair = maxf(0.0, _eclair - dt * 3.6)
	filtre.set_shader_parameter("eclair", _eclair)
	filtre.set_shader_parameter("ratio", size.x / maxf(1.0, size.y))
	var os: Array[Vector4] = []
	for o in _ondes.duplicate():
		o["t"] = float(o["t"]) + dt / 0.55
		if float(o["t"]) >= 1.0:
			_ondes.erase(o)
			continue
		var q := vers_ecran(o["p"]) / size
		os.append(Vector4(q.x, q.y, float(o["t"]), float(o["f"])))
	while os.size() < 3:
		os.append(Vector4(0, 0, -1, 0))
	filtre.set_shader_parameter("ondes", os)
	if titre.visible:
		(titre.get_child(1) as Label).modulate = Color.WHITE.lerp(Color(1.25, 1.1, 1.3), 0.5 + 0.5 * sin(_t * 2.2))


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if parametres.visible:
			if ev.physical_keycode == KEY_ESCAPE:
				parametres.retour()
		elif ev.physical_keycode in [KEY_ESCAPE, KEY_P]:
			_pause(not en_pause)
		elif titre.visible and ev.physical_keycode in [KEY_ENTER, KEY_SPACE]:
			_joue()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT and en_jeu and is_node_ready() and not Entrees.robot:
		_pause(true)
