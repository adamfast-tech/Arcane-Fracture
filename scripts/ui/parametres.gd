class_name Parametres
extends Control
## Réglages du joueur, ouverts depuis l'accueil ou la Pause, et gardés dans le profil : volumes, roue du grimoire, éclairage.

const ROUES := {
	2: ["Double appui", "Deux appuis rapides sur\nun sort, le second tenu."],
	1: ["Bouton grimoire", "Un bouton à part,\nà tenir."],
}
const VOLUMES := {"vol": "Général", "vol_musique": "Musique", "vol_sons": "Effets"}
var _cartes: Dictionary = {} ## roue -> bouton
var _reglettes: Dictionary = {} ## volume -> [curseur, pourcentage]
var _lum: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	visible = false
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.03, 0.03, 0.09, 0.9)
	add_child(f)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	c.add_child(v)
	v.add_child(_centre(Style.label("Paramètres", 48, Style.OR, true)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	v.add_child(h)
	var g := _colonne(h, "Son")
	for cle: String in VOLUMES:
		g.add_child(_volume(cle))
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
	d.add_child(_centre(Style.label("L'éclairage change à la salle suivante.", 19, Style.DOUX)))
	var q := Style.bouton("Retour")
	q.name = "Retour"
	q.size_flags_horizontal = SIZE_SHRINK_CENTER
	q.pressed.connect(ferme)
	v.add_child(q)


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
			Son.varie("coup", 6, -5.0))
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
	for r: int in _cartes:
		var b: Button = _cartes[r]
		var on := Jeu.roue == r
		var c := Style.OR if on else Color("6a6488")
		b.add_theme_stylebox_override("normal", Style.fond(Color(c.darkened(0.72), 0.94), c, 3 if on else 2))
		b.add_theme_stylebox_override("hover", Style.fond(Color(c.darkened(0.62), 0.96), c, 3 if on else 2))


func ouvre() -> void:
	_montre()
	visible = true


func ferme() -> void:
	visible = false
