class_name Parametres
extends Control
## Réglages du joueur, ouverts depuis l'accueil ou la Pause, et gardés dans le profil : volumes, contact de l'épée,
## musique de combat, roue du grimoire, éclairage.

const ROUES := {
	2: ["Double appui", "Deux appuis rapides sur\nun sort, le second tenu."],
	1: ["Bouton grimoire", "Un bouton à part,\nà tenir."],
}
const VOLUMES := {"vol": "Général", "vol_musique": "Musique", "vol_sons": "Effets"}
var _cartes: Dictionary = {} ## roue -> bouton
var _reglettes: Dictionary = {} ## volume -> [curseur, pourcentage]
var _lum: Button
var _essai: Tween
var _conf: Dictionary = {} ## confort : réglage -> boutons
var _diff: Label
var _pages: Array[Control] = [] ## réglages, options avancées du son
var _choix: Dictionary = {} ## réglage du son -> {valeur -> bouton}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.03, 0.03, 0.09, 0.9)
	add_child(f)
	var v := _page("Paramètres")
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	v.add_child(h)
	var g := _colonne(h, "Son")
	for cle: String in VOLUMES:
		g.add_child(_volume(cle))
	var av := Style.bouton("Options avancées", 24, Color("6a8ad8"))
	av.name = "Avance"
	av.pressed.connect(_ouvre_page.bind(1))
	g.add_child(av)
	var d := _colonne(h, "Jeu")
	d.add_child(_centre(Style.label("Roue du grimoire", 20, Style.DOUX)))
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 12)
	d.add_child(r2)
	for r: int in ROUES:
		var b := _carte(r)
		_cartes[r] = b
		r2.add_child(b)
	_lum = Style.bouton("", 26, Color("6a8ad8"))
	_lum.name = "Lumiere"
	_lum.pressed.connect(func() -> void:
		Jeu.regle_lumiere(not Jeu.lumiere_voulue)
		_montre())
	d.add_child(_lum)
	var cf := Style.bouton("Difficulté et confort", 24, Color("6a8ad8"))
	cf.name = "Confort"
	cf.pressed.connect(_ouvre_page.bind(2))
	d.add_child(cf)
	_retour(v)
	v = _page("Options avancées du son")
	_ligne(v, "Contact de l'épée", "contact", Son.CONTACTS, 1)
	_ligne(v, "Musique de combat", "morceau", ["Playlist"] + Son.MORCEAUX, 0)
	v.add_child(_centre(Style.label("Playlist : les trois morceaux se relaient de salle en salle.", 19, Style.DOUX)))
	_retour(v)
	v = _page("Difficulté et confort")
	var nd: Array = Jeu.DIFFICULTES.map(func(x: Array) -> String: return str(x[0]))
	_rangee(v, "Difficulté", "difficulte", nd, func(n: int) -> void: Jeu.profil["difficulte"] = n)
	_diff = _centre(Style.label("", 19, Style.DOUX))
	v.add_child(_diff)
	_rangee(v, "Secousses de l'écran", "secousses", ["Aucune", "Légères", "Fortes"], func(n: int) -> void:
		Jeu.secousses = n * 0.5
		Jeu.profil["secousses"] = Jeu.secousses)
	_rangee(v, "Chiffres des dégâts", "chiffres", ["Cachés", "Montrés"], func(n: int) -> void:
		Jeu.chiffres = n == 1
		Jeu.profil["chiffres"] = Jeu.chiffres)
	v.add_child(_centre(Style.label("L'éclairage réaliste change à la salle suivante.", 19, Style.DOUX)))
	_retour(v)


func _rangee(v: Control, t: String, cle: String, noms: Array, fait: Callable) -> void:
	v.add_child(_centre(Style.label(t, 24)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	_conf[cle] = []
	for i in noms.size():
		var b := Style.bouton(str(noms[i]), 23)
		b.name = "%s%d" % [cle, i]
		b.custom_minimum_size = Vector2(180, 50)
		b.pressed.connect(func() -> void:
			fait.call(i)
			Jeu.sauve()
			_montre())
		h.add_child(b)
		(_conf[cle] as Array).append(b)


func _page(t: String) -> VBoxContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(c)
	_pages.append(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	v.add_child(_centre(Style.label(t, 48, Style.OR, true)))
	return v


func _retour(v: Control) -> void:
	var q := Style.bouton("Retour")
	q.name = "Retour"
	q.size_flags_horizontal = SIZE_SHRINK_CENTER
	q.pressed.connect(retour)
	v.add_child(q)


## Une rangée de choix ; toucher un choix le garde et le fait entendre.
func _ligne(v: Control, t: String, cle: String, noms: Array, debut: int) -> void:
	v.add_child(_centre(Style.label(t, 26)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	_choix[cle] = {}
	for i in noms.size():
		var n: int = i + debut
		var b := Style.bouton(str(noms[i]), 24)
		b.name = "%s%d" % [cle, n]
		b.custom_minimum_size = Vector2(196, 62)
		for d: Dictionary in b.pressed.get_connections(): # le son du bouton couvrirait l'essai
			b.pressed.disconnect(d["callable"])
		b.pressed.connect(func() -> void:
			Jeu.regle_son(cle, n)
			_montre()
			if cle == "contact":
				_essaie_contact()
			else:
				Son.ecoute(n))
		h.add_child(b)
		_choix[cle][n] = b


## Deux coups, un coup lourd, un critique : on entend les variantes.
func _essaie_contact() -> void:
	if _essai != null:
		_essai.kill()
	_essai = create_tween()
	for x: Array in [["coup", -4.5], ["coup", -4.5], ["coup_lourd", -2.5], ["coup_crit", -1.5]]:
		_essai.tween_callback(Son.coup.bind(x[0], x[1]))
		_essai.tween_interval(0.32)


func _ouvre_page(n: int) -> void:
	for i in _pages.size():
		_pages[i].visible = i == n
	if n == 0:
		Son.ecoute(0)


func _colonne(h: Control, t: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	h.add_child(v)
	v.add_child(_centre(Style.label(t, 28)))
	return v


func _centre(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _volume(cle: String) -> Control:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	var l := Style.label(VOLUMES[cle], 24)
	l.custom_minimum_size.x = 92
	h.add_child(l)
	var r := Reglette.new()
	r.name = cle
	h.add_child(r)
	var p := Style.label("", 24, Style.OR)
	p.custom_minimum_size.x = 62
	h.add_child(p)
	_reglettes[cle] = [r, p]
	r.bouge.connect(func(x: float, fini: bool) -> void:
		Son.volume(cle, x, fini)
		p.text = "%d %%" % roundi(x * 100.0)
		if fini and cle != "vol_musique":
			Son.coup("coup", -4.5))
	return h


func _carte(r: int) -> Button:
	var b := Style.bouton("")
	b.name = "Roue%d" % r
	b.custom_minimum_size = Vector2(222, 122)
	b.pressed.connect(func() -> void:
		Jeu.regle_roue(r)
		_montre())
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 8)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 2)
	v.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(_centre(Style.label(str(ROUES[r][0]), 26)))
	v.add_child(_centre(Style.label(str(ROUES[r][1]), 19, Style.DOUX)))
	return b


func _montre() -> void:
	_lum.text = "Éclairage réaliste : oui" if Jeu.lumiere_voulue else "Éclairage réaliste : non"
	for cle: String in _reglettes:
		var x := float(Jeu.profil[cle])
		(_reglettes[cle][0] as Reglette).valeur = x
		(_reglettes[cle][0] as Reglette).queue_redraw()
		(_reglettes[cle][1] as Label).text = "%d %%" % roundi(x * 100.0)
	_diff.text = str(Jeu.DIFFICULTES[int(Jeu.profil.get("difficulte", 1))][2])
	var val := {"difficulte": int(Jeu.profil.get("difficulte", 1)), "secousses": roundi(Jeu.secousses * 2.0), "chiffres": int(Jeu.chiffres)}
	for cle: String in _conf:
		for i in (_conf[cle] as Array).size():
			_marque(_conf[cle][i], i == int(val[cle]))
	for r: int in _cartes:
		_marque(_cartes[r], Jeu.roue == r)
	for cle: String in _choix:
		for n: int in _choix[cle]:
			_marque(_choix[cle][n], int(Jeu.profil[cle]) == n)


func _marque(b: Button, on: bool) -> void:
	var c := Style.OR if on else Color("6a6488")
	b.add_theme_stylebox_override("normal", Style.fond(Color(c.darkened(0.72), 0.94), c, 3 if on else 2))
	b.add_theme_stylebox_override("hover", Style.fond(Color(c.darkened(0.62), 0.96), c, 3 if on else 2))


func ouvre() -> void:
	_ouvre_page(0)
	_montre()
	visible = true


func ferme() -> void:
	if visible:
		_ouvre_page(0)
	visible = false


## Bouton Retour ou Échap : des options avancées aux réglages, puis dehors.
func retour() -> void:
	if _pages[1].visible or _pages[2].visible:
		_ouvre_page(0)
	else:
		ferme()
