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
var titre: Titre
var pause: Control
var b_pause: Button
var b_livre: Button
var fin_ecran: Control
var parametres: Parametres
var recit: Recit
var carnet: Carnet
var voies: ChoixClasse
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
	b_livre = Button.new()
	b_livre.name = "Livre"
	b_livre.focus_mode = FOCUS_NONE
	b_livre.icon = Icones.tex("grimoire", 48)
	b_livre.expand_icon = true
	b_livre.flat = true
	b_livre.anchor_left = 1.0
	b_livre.anchor_right = 1.0
	b_livre.offset_left = -130
	b_livre.offset_right = -80
	b_livre.offset_top = 12
	b_livre.offset_bottom = 62
	b_livre.pressed.connect(_grimoire)
	add_child(b_livre)
	choix = ChoixEcho.new()
	choix.choisi.connect(_echo_choisi)
	add_child(choix)
	dialogue = Dialogue.new()
	add_child(dialogue)
	recit = Recit.new()
	recit.dialogue = dialogue
	add_child(recit)
	Destin.fil_noue.connect(ath.noue)
	Destin.quete_finie.connect(func(n: String) -> void: ath.noue("Quête accomplie : " + n))
	Jeu.niveau_gagne.connect(_niveau)
	_construit_titre()
	_construit_pause()
	fin_ecran = Control.new()
	fin_ecran.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fin_ecran.visible = false
	add_child(fin_ecran)
	voies = ChoixClasse.new()
	add_child(voies)
	carnet = Carnet.new()
	add_child(carnet)
	carnet.referme.connect(func() -> void:
		if en_pause and not pause.visible:
			_pause(false))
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
	if _args.has("capture") and ResourceLoader.exists("res://tools/capture.gd"):
		var ca: Node = load("res://tools/capture.gd").new()
		ca.jeu = self
		ca.prepare()
		add_child(ca)
	if _args.has("robot") and ResourceLoader.exists("res://tools/robot.gd"):
		var r: Node = load("res://tools/robot.gd").new()
		r.jeu = self
		r.adresse = float(_args["robot"])
		Entrees.robot = true
		seed(int(_args.get("graine", 1)))
		if _args.has("boucle"): # essais : --boucle=3
			Jeu.profil["boucle"] = int(_args["boucle"])
			Jeu.profil["tour"] = int(_args["boucle"])
		add_child(r)
	if _args.has("village"):
		_essai_classe()
		_village()
	elif _args.has("salle"):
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
	titre = Titre.new()
	add_child(titre)
	titre.joue.connect(_joue)
	titre.options.connect(func() -> void: parametres.ouvre())
	titre.grimoire.connect(func() -> void: carnet.ouvre())
	titre.village.connect(func() -> void:
		Jeu.profil.erase("partie")
		_joue())
	titre.code.connect(func() -> void:
		if not Destin.a("code"):
			await recit.joue("code")
			Jeu.sauve())


func _construit_pause() -> void:
	pause = Control.new()
	pause.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pause.visible = false
	add_child(pause)


## Reconstruit à chaque ouverture : ce qu'on peut faire dépend du lieu.
func _remplit_pause() -> void:
	for x in pause.get_children():
		x.queue_free()
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.03, 0.03, 0.09, 0.78)
	pause.add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pause.add_child(c)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 46)
	c.add_child(h)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(v)
	var t := Style.label("Pause", 48, Style.OR, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var au_village := Jeu.genre == "village"
	var pts := Jeu.points_attr() + Jeu.points_comp()
	var l: Array = [["Reprendre", Style.VIOLET, _pause.bind(false)],
		["Grimoire" + (" (%d)" % pts if pts > 0 else ""), Style.OR if pts > 0 else Style.VIOLET, func() -> void: carnet.ouvre()],
		["Paramètres", Color("6a8ad8"), func() -> void: parametres.ouvre()]]
	if au_village:
		l.append(["Écran titre", Color("6a8ad8"), func() -> void:
			_pause(false)
			_vers_accueil()])
	else:
		l.append(["Quitter et garder", Color("6a8ad8"), func() -> void:
			_pause(false)
			_vers_accueil()])
		l.append(["Abandonner", Color("d8506a"), func() -> void:
			_pause(false)
			Jeu.fin(false)
			_occupe = true
			await _ferme()
			_occupe = false
			_village()])
	for x: Array in l:
		var b := Style.bouton(str(x[0]), 25, x[1])
		b.custom_minimum_size = Vector2(240, 50)
		b.pressed.connect(x[2])
		v.add_child(b)
	if not au_village and not Jeu.echos.is_empty():
		var d := VBoxContainer.new()
		d.add_theme_constant_override("separation", 5)
		d.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_child(d)
		d.add_child(Style.label("Tes Échos", 28, Style.OR, true))
		for id: String in Jeu.echos.keys().slice(-9):
			var e: Dictionary = Jeu.echos_db[id]
			var li := Style.label("%s%s : %s" % [e["nom"], " ×%d" % Jeu.n(id) if Jeu.n(id) > 1 else "", e["desc"]], 18, (Jeu.ECOLES[e["ecole"]] as Color).lerp(Style.TEXTE, 0.4))
			li.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			li.custom_minimum_size.x = 420
			d.add_child(li)


## Le grimoire en pleine partie : le temps s'arrête le temps de lire.
func _grimoire() -> void:
	if _occupe or not en_jeu or choix.visible or dialogue.visible or voies.visible or en_pause:
		return
	en_pause = true
	commandes.lache()
	carnet.ouvre()


func _pause(on: bool) -> void:
	if on and (_occupe or not en_jeu or choix.visible or dialogue.visible or voies.visible or carnet.visible):
		return
	en_pause = on
	if on:
		_remplit_pause()
	else:
		carnet.ferme()
	pause.visible = on
	parametres.ferme()
	commandes.lache()


func _accueil() -> void:
	en_jeu = false
	fin_ecran.visible = false
	var garde: Variant = Jeu.profil.get("partie") # le décor du titre est le village : on ne touche pas à la partie gardée
	Jeu.nouvelle()
	Jeu.genre = "village"
	_salle()
	if garde != null:
		Jeu.profil["partie"] = garde
	salle.fige = true
	salle.vitrine = true
	salle.lieux.clear()
	salle.heros.position = Salle.CENTRE + Vector2(0, 40)
	salle.heros.sp.montre("repos", 0, 0)
	salle.cam_pos = Salle.CENTRE
	ath.visible = false
	commandes.actif = false
	b_pause.visible = false
	titre.visible = true
	titre.montre()
	Son.musique("titre")
	_ouvre()


func _joue() -> void:
	if _occupe or en_jeu:
		return
	if (Jeu.profil.get("partie", {}) as Dictionary).size() > 0:
		_occupe = true
		await _ferme()
		_occupe = false
		if Jeu.reprend():
			_entre_salle()
			return
	if int(Jeu.profil["parties"]) == 0:
		if not bool(Jeu.profil.get("voie_choisie", false)) and not _args.has("robot") and not _args.has("vitrine"):
			titre.visible = false
			await voies.demande()
			Jeu.profil["voie_choisie"] = true
			Jeu.sauve()
		_occupe = true
		await _ferme()
		_occupe = false
		_partie(int(_args.get("salle", 1)))
		return
	_occupe = true
	await _ferme()
	_occupe = false
	_village()


## Le village : entre deux parties, on y parle, on y bâtit, on y change de classe.
func _village() -> void:
	Jeu.nouvelle()
	Jeu.genre = "village"
	en_jeu = true
	titre.visible = false
	fin_ecran.visible = false
	_salle()
	_ouvre()
	Son.musique("havre")
	if not Destin.d()["vus"].has("village_1"):
		salle.fige = true
		await _attend(1.0)
		await _dialogue(func() -> void: await recit.habitant("morvaen"))
	ath.lieu("Havre-Aube", str(Jeu.region()["sous"]))


## Lance une scène en arrêtant le monde, puis le rend au joueur.
func _dialogue(f: Callable) -> void:
	var s := salle
	s.fige = true
	commandes.lache()
	commandes.visible = false
	b_pause.visible = false
	ath._ta = 9.0
	ath._tl = 9.0
	await f.call()
	commandes.visible = true
	b_pause.visible = en_jeu
	Entrees.vide()
	if is_instance_valid(s) and s == salle:
		s.fige = false
		for g in s.gens:
			g.signe = Recit.signe(g.id) if Jeu.genre == "village" else ""
	Jeu.sauve()


func _interagit(l: Dictionary) -> void:
	if _occupe or dialogue.visible:
		return
	var s := salle
	var id := str(l["id"])
	var arg := id.get_slice(":", 1)
	match id.get_slice(":", 0):
		"pnj":
			await _dialogue(func() -> void: await recit.habitant(arg))
		"objet":
			await _dialogue(func() -> void: await recit.joue(arg))
		"poule":
			await _dialogue(func() -> void: await recit.joue("poule_menu"))
		"tombe":
			var m: Dictionary = Jeu.profil["morts"][int(arg)]
			await _dialogue(func() -> void: await recit.joue([["", "« Ci-gît %s de niveau %d. %s, %s. %s »" % [_article(str(m["classe"])), int(m["niv"]), "Vaincu par " + str(m["par"]), str(m["ou"]), EPITAPHES[int(arg) * 7 % EPITAPHES.size()]]]]))
		"classe":
			s.fige = true
			ath.visible = false
			commandes.visible = false
			await voies.demande()
			commandes.visible = true
			_transition(_village)
			return
		"borne":
			await _dialogue(func() -> void: await recit.joue("o_borne"))
			var i := -1
			await _dialogue(func() -> void:
				i = await dialogue.demande([{"t": "Insérer une pièce : le défi du jour", "n": "Même classe, même bois pour tout le monde"}, {"t": "Garder sa pièce"}])
				dialogue.ferme())
			if i == 0:
				_transition(_defi)
				return
		"scene":
			s.lieux.clear()
			s.proche = {}
			await _dialogue(func() -> void: await recit.joue(arg))
			if salle == s:
				s.ouvre_portails()
				_pv_avant = Jeu.pv
	if salle != s:
		return
	match recit.suite:
		"poules":
			_transition(func() -> void:
				Jeu.nouvelle()
				Jeu.genre = "poules"
				Jeu.pv_max += 60.0
				Jeu.pv = Jeu.pv_max
				_entre_salle())
		"rebatir": # le chantier devient un bâtiment
			var p := s.heros.position
			_transition(func() -> void:
				Jeu.genre = "village"
				_salle()
				salle.heros.position = p
				salle.cam_pos = p
				_ouvre())
		"carnet":
			carnet.ouvre()
	recit.suite = ""


const EPITAPHES := ["Au moins, il était mignon.", "Il avait presque esquivé.", "Il disait : « je gère ».", "Le bouton d'esquive marchait très bien.", "Repose en pièces.", "Encore une petite salle, qu'il disait.", "Il a appuyé sur tout.", "Mort comme il a vécu : de travers.", "C'était la manette."]


func _article(c: String) -> String:
	var n := str(Jeu.classes_db.get(c, {"nom": c})["nom"])
	return ("un " if c not in [] else "") + n


## Rideau, changement de décor, rideau.
func _transition(f: Callable) -> void:
	if _occupe:
		return
	_occupe = true
	await _ferme()
	_occupe = false
	f.call()


func _vers_accueil() -> void:
	if _occupe:
		return
	_occupe = true
	en_jeu = false
	await _ferme()
	_occupe = false
	_accueil()


## Le défi du jour : graine et classe tirées de la date.
func _defi() -> void:
	var j := Time.get_date_dict_from_system()
	var g := int(j["year"]) * 10000 + int(j["month"]) * 100 + int(j["day"])
	Jeu.choisit_classe(Jeu.classes_db.keys()[g % 7])
	_partie(1, g)
	ath.noue("Défi du %02d/%02d : %s" % [j["day"], j["month"], Jeu.cl["nom"]])


## La Fracture du village : par quelle région commencer ?
func _depart() -> void:
	var z := 1
	var b := int(Jeu.profil.get("boucle", 0))
	if b > 0 and not _args.has("robot"):
		var tours: Array = range(b, maxi(-1, b - 3), -1)
		if 0 not in tours:
			tours.append(0)
		var ot: Array = tours.map(func(n: int) -> Dictionary: return {"t": "Boucle %d" % n if n > 0 else "En surface", "n": "Ennemis +%d %%, XP et éclats +%d %%" % [30 * n, 25 * n] if n > 0 else "La seconde telle que tu l'as trouvée"})
		await _dialogue(func() -> void:
			Jeu.profil["tour"] = tours[await dialogue.demande(ot)]
			dialogue.ferme())
	var max_z := clampi(int(Jeu.profil.get("avancee", 0)) / (Jeu.SALLES + 1) + 1, 1, 3)
	if max_z > 1 and not _args.has("robot"):
		var o: Array = []
		for i in max_z:
			o.append({"t": str(Jeu.regions[i]["nom"]) if not Jeu.regions.is_empty() else "Région %d" % (i + 1), "n": "Depuis le début" if i == 0 else "%d Échos offerts, record non compté" % (4 * i)})
		o.append({"t": "Rester encore un peu"})
		var c := [0]
		await _dialogue(func() -> void:
			c[0] = await dialogue.demande(o)
			dialogue.ferme())
		if c[0] >= max_z:
			salle.heros.position = Salle.CENTRE + Vector2(0, -104)
			for p in salle.portails:
				p["t"] = -0.6
			return
		z = c[0] + 1
		salle.fige = true
	_transition(func() -> void: _partie(1, -1, z))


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


func _partie(n: int, graine: int = -1, z: int = 1) -> void:
	_essai_classe()
	Jeu.nouvelle(int(_args.get("graine", graine)))
	for id in str(_args.get("echos", "")).split(",", false):
		if Jeu.echos_db.has(id):
			Jeu.prend(id)
	Jeu.zone = clampi(int(_args.get("zone", z)), 1, 4)
	if z > 1 or _args.has("dote"):
		for i in 4 * (Jeu.zone - 1):
			Jeu.prend(Jeu.tirage(1, int(i % 4 == 3))[0])
		Jeu.usages["raccourci"] = true
	Jeu.salle = n
	Jeu.genre = str(_args.get("genre", "boss" if n > Jeu.SALLES else "echo"))
	Jeu.rencontre = str(_args.get("rencontre", ""))
	if Jeu.genre == "rencontre" and Jeu.rencontre == "":
		Jeu.rencontre = Lieux.tire()
	if Jeu.genre == "echo" and n == 1:
		Jeu.photo()
	_entre_salle()


## Met en place la salle de Jeu (zone, salle, genre) et annonce le lieu.
func _entre_salle() -> void:
	en_jeu = true
	titre.visible = false
	fin_ecran.visible = false
	_salle()
	_pv_avant = Jeu.pv
	ath._pv = Jeu.pv
	_ouvre()
	if Jeu.genre in ["boss", "poules"]:
		return
	if Jeu.salle == 1 and Jeu.genre == "echo":
		if int(Jeu.profil["parties"]) == 0 and Jeu.zone == 1 and not Destin.a("arrivee"):
			salle.fige = true
			await _attend(0.7)
			Destin.noue("arrivee")
			await _dialogue(func() -> void: await recit.joue("prologue"))
		ath.lieu(str(Jeu.region()["nom"]), str(Jeu.region()["sous"]) + ("  (boucle %d)" % Jeu.tour() if Jeu.tour() > 0 else ""))
	elif Jeu.genre == "halte":
		ath.lieu(str(Jeu.region()["nom"]), "Une halte")
	elif Jeu.genre == "rencontre":
		ath.annonce("Quelqu'un est là")
	else:
		ath.annonce("Salle %d : %s" % [Jeu.salle, Salle.PORTAILS[Jeu.genre][0] if Jeu.genre != "elite" else Jeu.region()["elite_nom"]])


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
	salle.interagit.connect(_interagit)
	salle.videe.connect(_videe)
	salle.voix.connect(ath.radio)
	salle.ultime.connect(ath.ultime)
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
	if not en_jeu:
		return
	if Jeu.n("de_sept") > 0 and not salle.paisible:
		_de()
	if Jeu.genre in ["boss", "poules"]:
		Son.musique("final" if Jeu.zone == 4 and Jeu.genre == "boss" else "boss")
		_entree_boss()
	elif salle.paisible:
		Son.musique("havre" if Jeu.genre == "village" else "calme")
	else:
		Son.combat()


## Dé à sept faces : une faveur à chaque combat.
func _de() -> void:
	var h := salle.heros
	var t := ""
	match randi() % 7:
		0, 1:
			Jeu.pv = minf(Jeu.pv_max, Jeu.pv + Jeu.pv_max * 0.15)
			t = "de la vie"
		2, 3:
			h.protege(roundf(Jeu.pv_max * 0.2))
			t = "un bouclier"
		4:
			Jeu.ult = minf(100.0, Jeu.ult + 35.0)
			t = "de l'ultime"
		5:
			Jeu.gagne_eclats(5.0)
			t = "des éclats"
		_:
			Jeu.boni += 0.03
			t = "+3 % de dégâts"
	ath.noue("Le dé : " + t)


func _onde(p: Vector2, f: float, c: Color) -> void:
	if _ondes.size() >= 3:
		_ondes.pop_front()
	_ondes.append({"p": p, "t": 0.0, "f": f})
	_eclair = maxf(_eclair, f)
	filtre.set_shader_parameter("eclair_c", c)


func _entree_boss() -> void:
	salle.fige = true
	var b := salle.boss as Boss
	salle.cam_pos = b.position - Vector2(0, 30)
	var qui := b.genre
	await _attend(0.8)
	Son.joue("mort_1" if qui == "roi_poule" else ("roar_tree" if qui == "sylvarche" else "roar_stag"), -2.0, 0.6 if qui != "sylvarche" else 1.0)
	salle.tremble(8.0)
	var sc: Variant = [["poule", "COT."], ["", "L'ombre d'une couronne s'étend sur la paille."]]
	var vus: Dictionary = Destin.d()["vus"]
	match qui:
		"sylvarche":
			sc = "b_sylvarche_p" if Destin.a("sylvarche_partage") else ("b_sylvarche_x" if Destin.a("eclat_pris") else ("b_sylvarche_r" if vus.has("b_sylvarche") else "b_sylvarche"))
		"gharok":
			sc = "b_gharok_h" if Destin.a("hache_volee") else ("b_gharok_a" if Destin.a("gharok_averti") and not vus.has("b_gharok_a") else ("b_gharok_r" if vus.has("b_gharok") else "b_gharok"))
		"hydre", "porteur":
			sc = "b_%s_r" % qui if vus.has("b_" + qui) else "b_" + qui
	if sc is String:
		vus[sc] = true
		vus["b_" + qui] = true
	ath.presente(b.nom)
	await _dialogue(func() -> void: await recit.joue(sc))


## Salle nettoyée : soin de la serre, compteurs, pari de Krag.
func _videe() -> void:
	Destin.compte("salles")
	if Jeu.genre == "elite":
		Destin.compte("gardiens")
	if salle.coups_recus == 0:
		Destin.compte("parfaites")
		ath.noue("Sans une égratignure")
		Jeu.gagne_xp(8.0)
	if Jeu.st("regen") > 0.0:
		salle.heros.soigne(Jeu.st("regen"))
	if Destin.a("pari"):
		var ok := salle.coups_recus == 0
		await _attend(0.9)
		if en_jeu and salle.finie:
			await _dialogue(func() -> void: await recit.joue("pari_gagne" if ok else "pari_perdu"))


func _niveau(n: int) -> void:
	ath.niveau(n)
	Son.joue("level_up", -1.0)
	if salle != null and en_jeu:
		salle.fxl.halo(salle.heros.position - Vector2(0, 12), 100, Color(1.0, 0.85, 0.45), 0.7)
		salle.fxl.anneau(salle.heros.position, 8, 90, Style.OR, 0.6, 8)
		salle.heros.soigne(Jeu.pv_max * 0.15)


func _cristal(rang_min: int, combien: int) -> void:
	salle.fige = true
	commandes.lache()
	var s := salle
	await _attend(0.35)
	if salle != s or not en_jeu:
		return
	combien += int(Jeu.st("carte"))
	choix.ouvre(Jeu.tirage(combien, rang_min), rang_min)


func _echo_choisi(id: String) -> void:
	Jeu.prend(id)
	Entrees.vide()
	salle.fige = false
	salle.fxl.halo(salle.heros.position - Vector2(0, 10), 80, Jeu.ECOLES[Jeu.echos_db[id]["ecole"]], 0.6)
	salle.ouvre_portails()


func _portail(g: String) -> void:
	if g == "fracture":
		_depart()
		return
	var s := salle
	_occupe = true
	await _ferme()
	_occupe = false
	if salle != s or not en_jeu:
		return
	if g == "village":
		_village()
		return
	if g == "halte":
		Jeu.zone += 1
		Jeu.salle = 0
		Jeu.elite_vue = false
	else:
		Jeu.salle = clampi(Jeu.salle + 1 + Jeu.saut, 1, Jeu.SALLES + 1 if g == "boss" else Jeu.SALLES)
		Jeu.saut = 0
	Jeu.genre = g
	if g == "elite":
		Jeu.elite_vue = true
	if g == "rencontre":
		Jeu.rencontre = Lieux.tire()
	Jeu.photo()
	_entre_salle()


func _mort() -> void:
	commandes.lache()
	commandes.actif = false
	Son.musique("")
	if Jeu.genre == "poules":
		await _attend(2.0)
		_transition(_village)
		return
	var pres: Ennemi = salle.boss
	for e in salle.ennemis:
		if pres == null or salle.boss == null and e.position.distance_to(salle.heros.position) < pres.position.distance_to(salle.heros.position):
			pres = e
	Jeu.tombe(str(pres.d["nom"]) if pres != null else "le temps qui passe")
	Jeu.fin(false)
	var s := salle
	await _attend(1.9)
	if salle == s and en_jeu:
		_fin(false)


func _victoire() -> void:
	commandes.lache()
	Son.musique("titre" if Jeu.genre != "poules" else "havre")
	var s := salle
	var qui := s.vaincu.genre
	await _attend(3.0 if qui in ["sylvarche", "hydre"] else 1.8)
	if salle != s or not en_jeu:
		return
	Destin.compte("boss")
	if qui == "roi_poule":
		await _dialogue(func() -> void: await recit.joue("poules_vaincu"))
		Jeu.sauve()
		s.ouvre_portails(["village"] as Array[String])
		return
	Jeu.profil["avancee"] = maxi(int(Jeu.profil.get("avancee", 0)), Jeu.zone * (Jeu.SALLES + 1))
	await _dialogue(func() -> void: await recit.joue("v_" + qui))
	Destin.denoue("stele_brisee")
	if qui == "gharok" and is_instance_valid(s.vaincu):
		if Destin.a("gharok_mort"):
			Jeu.boni += 0.1
		s.vaincu.disparait(Color("ffb050"))
	if qui == "porteur":
		_epilogue()
		return
	s.heros.soigne(Jeu.pv_max * 0.3)
	Jeu.sauve()
	s.ouvre_portails(["halte"] as Array[String])


## Une des quatre fins : l'horloge sonne, ou pas. Puis tout recommence, un peu plus dur.
func _epilogue() -> void:
	var f := "fin_refermer"
	for x: String in ["fin_aube", "fin_couronne", "fin_rester", "fin_refermer"]:
		if recit.dialogue != null and str(Destin.fil("derniere_fin")) == x:
			f = x
	Destin.noue("finie")
	Destin.compte_unique("fins", f)
	if Jeu.tour() == int(Jeu.profil.get("boucle", 0)):
		Jeu.profil["boucle"] = mini(9, Jeu.tour() + 1)
	Jeu.profil["tour"] = Jeu.tour() + 1
	Jeu.fin(true)
	salle.fxl.halo(Salle.CENTRE, 400, {"fin_aube": Color(1.0, 0.8, 0.45), "fin_couronne": Color(0.6, 0.1, 0.8), "fin_rester": Color(0.4, 0.6, 1.0)}.get(f, Color(0.9, 0.9, 1.0)), 3.0)
	Son.joue("victory", -3.0)
	await _attend(1.6)
	_fin(true, f)


const FINS := {"fin_refermer": ["La dernière seconde", Color("cfe0ff")], "fin_rester": ["La soupe reste chaude", Color("ffd98a")], "fin_couronne": ["Le Roi Éclipsé", Color("d060ff")], "fin_aube": ["6 h 00", Color("ffb870")]}


func _fin(gagne: bool, laquelle: String = "") -> void:
	en_jeu = false
	commandes.actif = false
	b_pause.visible = false
	for c in fin_ecran.get_children():
		c.queue_free()
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.03, 0.03, 0.09, 0.82)
	fin_ecran.add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fin_ecran.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	c.add_child(v)
	var ou := "%s, %s" % [Jeu.region()["nom"], "face à " + str(Jeu.region()["boss_nom"]).replace("L'", "l'") if Jeu.genre == "boss" else "salle %d" % Jeu.salle]
	var t: Array = FINS[laquelle] if gagne else ["Le temps se referme", Color("ff7a8a")]
	var l: Array = [[t[0], 64, t[1], true], ["%s     %s     %d ennemis vaincus" % [ou, Jeu.chrono(Jeu.temps), Jeu.tues], 23, Style.TEXTE, false]]
	if gagne:
		l.append(["Fins vues : %d sur 4. La boucle %d s'ouvre : plus dure, plus généreuse." % [int(Destin.valeur("fins")), Jeu.tour()], 21, Style.DOUX, false])
	else:
		var r: Array = Jeu.textes["retours"]
		l.append(["« %s »" % r[int(Jeu.profil["parties"]) % r.size()][0], 21, Color("c79aff"), false])
	l.append(["+%d XP     +%d éclats%s" % [int(Jeu.gains["xp"]), int(Jeu.gains["eclats"]), "     %d niveau%s gagné%s" % [Jeu.gains["niveaux"], "x" if int(Jeu.gains["niveaux"]) > 1 else "", "s" if int(Jeu.gains["niveaux"]) > 1 else ""] if int(Jeu.gains["niveaux"]) > 0 else ""], 28, Style.OR, true])
	for x: Array in l:
		var lb := Style.label(str(x[0]), x[1], x[2], x[3])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lb.custom_minimum_size.x = 760
		v.add_child(lb)
	if not Jeu.echos.is_empty():
		var noms := PackedStringArray()
		for id: String in Jeu.echos:
			noms.append(str(Jeu.echos_db[id]["nom"]) + (" ×%d" % Jeu.n(id) if Jeu.n(id) > 1 else ""))
		var le := Style.label("Échos : " + ", ".join(noms), 18, Style.DOUX)
		le.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		le.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		le.custom_minimum_size.x = 700
		v.add_child(le)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 14)
	v.add_child(h)
	var r2 := Style.bouton("Havre-Aube")
	r2.name = "Village"
	r2.pressed.connect(func() -> void: _transition(_village))
	h.add_child(r2)
	var pts := Jeu.points_attr() + Jeu.points_comp()
	var g := Style.bouton("Grimoire" + (" (%d)" % pts if pts > 0 else ""), 26, Style.OR if pts > 0 else Color("6a8ad8"))
	g.pressed.connect(func() -> void: carnet.ouvre())
	h.add_child(g)
	var a := Style.bouton("Repartir", 26, Color("6a8ad8"))
	a.name = "Repartir"
	a.pressed.connect(func() -> void:
		_args.erase("salle")
		_transition(func() -> void: _partie(1)))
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
	if en_jeu and salle.finie and not salle.paisible and Jeu.genre not in ["boss", "poules"]:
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
	b_livre.visible = b_pause.visible
	ath.modulate.a = 0.0 if en_pause else 1.0
	commandes.modulate.a = ath.modulate.a
	b_livre.modulate = Color.WHITE.lerp(Color(1.0, 0.8, 0.3), 0.5 + 0.5 * sin(_t * 4.0)) if Jeu.points_comp() + Jeu.points_attr() > 0 else Color(1, 1, 1, 0.75)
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


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo:
		if parametres.visible:
			if ev.physical_keycode == KEY_ESCAPE:
				parametres.retour()
		elif ev.physical_keycode == KEY_C and en_jeu:
			_grimoire()
		elif ev.physical_keycode in [KEY_ESCAPE, KEY_P]:
			_pause(not en_pause)
		elif titre.visible and not dialogue.visible and not carnet.visible and not voies.visible and ev.physical_keycode in [KEY_ENTER, KEY_SPACE]:
			_joue()


func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_APPLICATION_FOCUS_OUT and en_jeu and is_node_ready() and not Entrees.robot:
		_pause(true)
