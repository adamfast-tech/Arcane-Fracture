class_name Parametres
extends Control
## Réglages du joueur, ouverts depuis l'accueil ou la Pause, et gardés dans le profil : roue du grimoire, éclairage et son.

const ROUES := {
	2: ["Double appui", "Deux appuis rapides sur un sort,\nle second tenu : la roue s'ouvre.\nRelâcher équipe la rune et la lance."],
	1: ["Bouton grimoire", "Un bouton à part, à tenir,\nouvre la roue.\nRelâcher équipe la rune."],
}
var _cartes: Dictionary = {} ## roue -> bouton
var _son: Button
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
	v.add_theme_constant_override("separation", 12)
	c.add_child(v)
	v.add_child(_centre(Style.label("Paramètres", 48, Style.OR, true)))
	v.add_child(_centre(Style.label("Roue du grimoire", 24, Style.DOUX)))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	for r: int in ROUES:
		var b := _carte(r)
		_cartes[r] = b
		h.add_child(b)
	var bas := HBoxContainer.new()
	bas.alignment = BoxContainer.ALIGNMENT_CENTER
	bas.add_theme_constant_override("separation", 16)
	v.add_child(bas)
	_son = Style.bouton("", 26, Color("6a8ad8"))
	_son.name = "Son"
	_son.pressed.connect(func() -> void:
		Son.bascule()
		_montre())
	bas.add_child(_son)
	_lum = Style.bouton("", 26, Color("6a8ad8"))
	_lum.name = "Lumiere"
	_lum.pressed.connect(func() -> void:
		Jeu.regle_lumiere(not Jeu.lumiere_voulue)
		_montre())
	bas.add_child(_lum)
	var q := Style.bouton("Retour")
	q.name = "Retour"
	q.pressed.connect(ferme)
	bas.add_child(q)
	v.add_child(_centre(Style.label("L'éclairage réaliste demande plus au téléphone. Il change à la salle suivante.", 19, Style.DOUX)))


func _centre(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l


func _carte(r: int) -> Button:
	var b := Style.bouton("")
	b.name = "Roue%d" % r
	b.custom_minimum_size = Vector2(330, 158)
	b.pressed.connect(func() -> void:
		Jeu.regle_roue(r)
		_montre())
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 12)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(v)
	v.add_child(_centre(Style.label(str(ROUES[r][0]), 28)))
	v.add_child(_centre(Style.label(str(ROUES[r][1]), 19, Style.DOUX)))
	var ch := Style.label("Choisi", 19, Style.OR)
	ch.name = "Choisi"
	v.add_child(_centre(ch))
	return b


func _montre() -> void:
	_son.text = "Son : oui" if bool(Jeu.profil["son"]) else "Son : non"
	_lum.text = "Éclairage réaliste : oui" if Jeu.lumiere_voulue else "Éclairage réaliste : non"
	for r: int in _cartes:
		var b: Button = _cartes[r]
		var on := Jeu.roue == r
		var c := Style.OR if on else Color("6a6488")
		b.add_theme_stylebox_override("normal", Style.fond(Color(c.darkened(0.72), 0.94), c, 3 if on else 2))
		b.add_theme_stylebox_override("hover", Style.fond(Color(c.darkened(0.62), 0.96), c, 3 if on else 2))
		(b.find_child("Choisi", true, false) as Label).modulate.a = 1.0 if on else 0.0


func ouvre() -> void:
	_montre()
	visible = true


func ferme() -> void:
	visible = false
