class_name ChoixClasse
extends Control
## Le Sablier des vies : sept voies, chacune avec son niveau, ses runes et sa façon de frapper.

signal choisie(id: String)
var _id := "epeiste"
var _onglets: Dictionary = {}
var _scene: Control
var _sp: Planche
var _t := 0.0
var _ph := 0.0
var _info: VBoxContainer
var _nom: Label
var _ordre: Label
const PORTEE := {"epeiste": "Courte", "mage": "Longue", "archer": "Très longue", "clerc": "Courte", "necromancien": "Moyenne", "chevalier": "Courte", "berserker": "Moyenne"}
const DANSE := [["repos", 4, 0.22, 2], ["course", 8, 0.09, 1], ["charge", 4, 0.12, 1], ["taille1", 5, 0.06, 1], ["taille2", 5, 0.06, 1], ["taille3", 6, 0.07, 1]]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false


func demande() -> void:
	_id = Jeu.classe
	_monte()
	visible = true
	Son.joue("ui_open", -6.0)
	var id: String = await choisie
	Jeu.choisit_classe(id)
	Jeu.sauve()
	visible = false


func _monte() -> void:
	for c in get_children():
		c.queue_free()
	_onglets.clear()
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.035, 0.03, 0.09, 0.96)
	f.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(f)
	var ti := Style.label("Quelle vie retournes-tu ?", 40, Style.OR, true)
	ti.anchor_right = 1.0
	ti.offset_top = 12
	ti.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(ti)
	var rang := HBoxContainer.new()
	rang.anchor_left = 0.5
	rang.anchor_right = 0.5
	rang.offset_left = -448
	rang.offset_right = 448
	rang.offset_top = 66
	rang.offset_bottom = 126
	rang.add_theme_constant_override("separation", 8)
	add_child(rang)
	for id: String in Jeu.classes_db:
		var c: Dictionary = Jeu.classes_db[id]
		var b := Style.bouton("%s\nniv. %d" % [c["nom"], int(Jeu.prog(id)["niv"])], 19, Color(str(c["c"])))
		b.name = id
		b.custom_minimum_size = Vector2(121, 58)
		b.pressed.connect(_montre.bind(id))
		rang.add_child(b)
		_onglets[id] = b
	_scene = Control.new()
	_scene.anchor_left = 0.5
	_scene.anchor_right = 0.5
	_scene.offset_left = -440
	_scene.offset_top = 140
	_scene.offset_right = -130
	_scene.offset_bottom = 530
	_scene.mouse_filter = MOUSE_FILTER_IGNORE
	_scene.draw.connect(_dessine_scene)
	add_child(_scene)
	_info = VBoxContainer.new()
	_info.anchor_left = 0.5
	_info.anchor_right = 0.5
	_info.offset_left = -112
	_info.offset_right = 440
	_info.offset_top = 138
	_info.offset_bottom = 524
	_info.add_theme_constant_override("separation", 5)
	add_child(_info)
	_montre(_id)


func _montre(id: String) -> void:
	_id = id
	for k: String in _onglets:
		(_onglets[k] as Button).modulate = Color.WHITE if k == id else Color(0.62, 0.62, 0.72)
	if _sp != null:
		_sp.queue_free()
	_sp = Planche.de(Planche.classe(id))
	_sp.scale = Vector2(3.0, 3.0) if Jeu.hd or id != "epeiste" else Vector2(6, 6)
	_sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sp.position = Vector2(155, 262)
	_scene.add_child(_sp)
	_t = 0.0
	for c in _info.get_children():
		c.queue_free()
	var d: Dictionary = Jeu.classes_db[id]
	var col := Color(str(d["c"]))
	var tete := HBoxContainer.new()
	tete.add_theme_constant_override("separation", 14)
	_info.add_child(tete)
	tete.add_child(Style.label(str(d["nom"]), 44, col.lightened(0.3), true))
	var o := Style.label(str(d["ordre"]), 22, Style.DOUX)
	o.size_flags_vertical = SIZE_SHRINK_END
	tete.add_child(o)
	_texte("« %s »" % d["desc"], 20, Color("cfc4ea"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 22)
	_info.add_child(h)
	for x: Array in [["PV", str(int(d["pv"]))], ["Vitesse", str(int(d["vitesse"]))], ["Armure", "%d %%" % int(d["armure"])], ["Portée", PORTEE[id]]]:
		var p := HBoxContainer.new()
		p.add_theme_constant_override("separation", 6)
		p.add_child(Style.label(str(x[0]), 19, Style.DOUX))
		p.add_child(Style.label(str(x[1]), 21, Style.OR))
		h.add_child(p)
	_texte("%s. %s" % [d["don"][0], d["don"][1]], 20, Style.TEXTE)
	_texte("Ultime : %s. %s" % [d["ultime"][0], d["ultime"][1]], 20, Color("ffd98a"))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 6)
	_info.add_child(g)
	var i := 0
	for e: String in d["ordre_runes"]:
		var ru := Jeu.fiche_rune(id, e)
		var su: bool = e in Jeu.connues(id)
		var pn := PanelContainer.new()
		pn.add_theme_stylebox_override("panel", Style.fond(Color(0.08, 0.07, 0.16, 0.95), (ru["c"] as Color).darkened(0.1 if su else 0.65), 1, 5))
		pn.custom_minimum_size = Vector2(130, 44)
		pn.mouse_filter = MOUSE_FILTER_IGNORE
		var hh := HBoxContainer.new()
		pn.add_child(hh)
		var ic := TextureRect.new()
		ic.texture = Icones.tex(str(ru["icone"]), 64)
		ic.custom_minimum_size = Vector2(28, 28)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.modulate = ru["c"] if su else Color(0.5, 0.5, 0.6)
		hh.add_child(ic)
		var l := Style.label(str(ru["nom"]) if su else "Niveau %d" % (3 * (i - 3)), 16, Style.TEXTE if su else Style.DOUX)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = SIZE_EXPAND_FILL
		l.size_flags_vertical = SIZE_EXPAND_FILL
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hh.add_child(l)
		g.add_child(pn)
		i += 1
	var esp := Control.new()
	esp.size_flags_vertical = SIZE_EXPAND_FILL
	_info.add_child(esp)
	var b := Style.bouton("Devenir %s" % d["nom"], 28, col)
	b.name = "Choisir"
	b.size_flags_horizontal = SIZE_SHRINK_BEGIN
	b.custom_minimum_size = Vector2(300, 56)
	b.pressed.connect(func() -> void: choisie.emit(_id))
	_info.add_child(b)


func _texte(t: String, px: int, c: Color) -> void:
	var l := Style.label(t, px, c)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 540
	_info.add_child(l)


func _dessine_scene() -> void:
	var col := Color(str(Jeu.classes_db[_id]["c"]))
	var c := Vector2(155, 262)
	for i in 5:
		_scene.draw_set_transform(c, 0.0, Vector2(1.0, 0.42))
		_scene.draw_circle(Vector2.ZERO, 130 - i * 22, Color(col, 0.05 + 0.02 * i))
	for i in 12:
		var a := i * TAU / 12.0 + _ph * 0.15
		_scene.draw_line(Vector2.from_angle(a) * 112, Vector2.from_angle(a) * (124 if i % 3 else 132), Color(col, 0.7), 2.0)
	_scene.draw_arc(Vector2.ZERO, 118, 0, TAU, 64, Color(col, 0.45), 1.5, true)
	_scene.draw_set_transform(Vector2.ZERO)


func _process(dt: float) -> void:
	if not visible or _sp == null:
		return
	_t += dt
	_ph += dt
	_scene.queue_redraw()
	var tot := 0.0
	for x: Array in DANSE:
		tot += float(x[1]) * float(x[2]) * float(x[3])
	var q := fmod(_t, tot + 0.4)
	for x: Array in DANSE:
		var dur := float(x[1]) * float(x[2]) * float(x[3])
		if q < dur:
			_sp.montre(str(x[0]), int(q / float(x[2])) % int(x[1]), 7 if str(x[0]) != "course" else 6)
			return
		q -= dur


func _unhandled_key_input(ev: InputEvent) -> void:
	if not visible or not ev is InputEventKey or not ev.pressed or ev.echo:
		return
	var l: Array = Jeu.classes_db.keys()
	match ev.physical_keycode:
		KEY_LEFT, KEY_A:
			_montre(l[posmod(l.find(_id) - 1, l.size())])
		KEY_RIGHT, KEY_D:
			_montre(l[posmod(l.find(_id) + 1, l.size())])
		KEY_ENTER, KEY_SPACE, KEY_J:
			choisie.emit(_id)
	get_viewport().set_input_as_handled()
