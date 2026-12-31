class_name Carnet
extends Control
## Le grimoire du héros : compétences, attributs, runes, fusions, quêtes, fils du temps, chroniques.

signal referme
const ONGLETS := ["Compétences", "Attributs", "Runes", "Fusions", "Quêtes", "Fils du temps", "Chroniques"]
var _i := 0
var _tetes: Array[Button] = []
var _corps: Control
var _place := 0 ## emplacement de rune choisi
var _lu := ""
var _fils: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	_fils = Jeu._json("res://data/fils.json")
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.035, 0.03, 0.09, 1.0)
	f.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(f)
	var h := HBoxContainer.new()
	h.anchor_left = 0.5
	h.anchor_right = 0.5
	h.offset_left = -462
	h.offset_right = 462
	h.offset_top = 10
	h.offset_bottom = 54
	h.add_theme_constant_override("separation", 5)
	add_child(h)
	for i in ONGLETS.size():
		var b := Style.bouton(ONGLETS[i], 19)
		b.name = "onglet%d" % i
		b.custom_minimum_size = Vector2(106, 44)
		b.pressed.connect(func() -> void:
			_i = i
			_montre())
		h.add_child(b)
		_tetes.append(b)
	var x := Style.bouton("Fermer", 19, Color("d8506a"))
	x.name = "Fermer"
	x.custom_minimum_size = Vector2(90, 44)
	x.pressed.connect(ferme)
	h.add_child(x)
	_corps = Control.new()
	_corps.anchor_left = 0.5
	_corps.anchor_right = 0.5
	_corps.anchor_bottom = 1.0
	_corps.offset_left = -462
	_corps.offset_right = 462
	_corps.offset_top = 64
	_corps.offset_bottom = -8
	_corps.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_corps)


func ouvre(i: int = -1) -> void:
	if i >= 0:
		_i = i
	visible = true
	Son.joue("ui_open", -6.0)
	_montre()


func ferme() -> void:
	if visible:
		visible = false
		Jeu.sauve()
		referme.emit()


func _montre() -> void:
	for c in _corps.get_children():
		c.queue_free()
	var pts: Array = [Jeu.points_comp(), Jeu.points_attr()]
	for k in _tetes.size():
		_tetes[k].modulate = Color.WHITE if k == _i else Color(0.6, 0.6, 0.72)
		_tetes[k].text = ONGLETS[k] + (" %d" % pts[k] if k < 2 and pts[k] > 0 else "")
	match _i:
		0:
			_competences()
		1:
			_attributs()
		2:
			_runes()
		3:
			_fusions()
		4:
			_quetes()
		5:
			_montre_fils()
		6:
			_chroniques()


func _pose(c: Control, r: Rect2) -> Control:
	c.custom_minimum_size = Vector2.ZERO
	c.position = r.position
	c.size = r.size
	_corps.add_child(c)
	return c


func _mot(t: String, px: int, c: Color, r: Rect2, titre: bool = false, al: int = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Style.label(t, px, c, titre)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = al
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_pose(l, r)
	return l


func _ligne(nom: String, sous: String, droite: String, ic: String, c: Color, r: Rect2, vif: bool, f: Callable) -> Button:
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.add_theme_stylebox_override("normal", Style.fond(Color(c.darkened(0.78), 0.95), c.darkened(0.1 if vif else 0.6), 1, 4))
	b.add_theme_stylebox_override("hover", Style.fond(Color(c.darkened(0.66), 1.0), c, 1, 4))
	b.add_theme_stylebox_override("pressed", Style.fond(Color(c.darkened(0.5), 1.0), Color.WHITE, 1, 4))
	b.pressed.connect(f)
	var x := 6.0
	if ic != "":
		var t := TextureRect.new()
		t.texture = Icones.tex(ic, 64)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.position = Vector2(6, (r.size.y - 30) * 0.5)
		t.size = Vector2(30, 30)
		t.modulate = c if vif else Color(0.5, 0.5, 0.6)
		t.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(t)
		x = 42.0
	for q: Array in [[nom, 20, Style.TEXTE if vif else Style.DOUX, 0.0 if sous != "" else r.size.y * 0.5 - 12.0], [sous, 17, Color(Style.DOUX.lightened(0.15 if vif else 0.0)), 19.0]]:
		if str(q[0]) == "":
			continue
		var l := Style.label(str(q[0]), q[1], q[2])
		l.clip_text = true
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l.position = Vector2(x, q[3])
		l.size = Vector2(r.size.x - x - (56.0 if droite != "" and float(q[3]) < 5.0 else 4.0), 22)
		b.add_child(l)
	if droite != "":
		var d := Style.label(droite, 19, Style.OR if vif else Style.DOUX)
		d.position = Vector2(r.size.x - 52, 0 if sous != "" else r.size.y * 0.5 - 12.0)
		d.size = Vector2(46, 24)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		b.add_child(d)
	_pose(b, r)
	return b


# ---------------------------------------------------------------- compétences

func _competences() -> void:
	var c0 := Color(str(Jeu.cl["c"]))
	_mot("%s, niveau %d     Points : %d     Deux clés de voûte au plus" % [Jeu.cl["nom"], int(Jeu.prog()["niv"]), Jeu.points_comp()], 22, Style.OR if Jeu.points_comp() > 0 else Style.DOUX, Rect2(0, 0, 600, 26))
	var o := Style.bouton("Tout oublier", 18, Color("d8506a"))
	o.name = "Oublier"
	o.pressed.connect(func() -> void:
		Jeu.oublie()
		_montre())
	o.disabled = Jeu.genre != "village" and get_parent().en_jeu
	for k: String in ["normal", "hover", "pressed", "disabled"]:
		o.add_theme_stylebox_override(k, Style.fond(Color("3a1420"), Color("d8506a") if k != "disabled" else Color("5a3040"), 2, 3))
	_pose(o, Rect2(774, -4, 150, 30))
	for b in 3:
		var br: Dictionary = Jeu.comp_db[Jeu.classe][b]
		var x := b * 310.0
		var n := Jeu.dans_branche(b)
		_mot("%s  %d" % [br["nom"], n], 27, c0.lightened(0.25), Rect2(x, 30, 304, 30), true, HORIZONTAL_ALIGNMENT_CENTER)
		for k in 7:
			var nd: Array = br["noeuds"][k]
			var id := "%d_%d" % [b, k]
			var rg := Jeu.rang_comp(id)
			var refus := Jeu.refus_comp(id)
			var vif := rg > 0 or refus == ""
			var ferme_ := n < int(Jeu.SEUILS[k]) # il faut assez de points dans la branche
			var lg := _ligne(str(nd[0]), Jeu.phrase(nd[2]), "dès %d" % Jeu.SEUILS[k] if ferme_ and rg == 0 else "%d/%d" % [rg, int(nd[1])], "", c0 if rg == 0 else c0.lightened(0.25), Rect2(x, 64 + k * 45.5, 304, 42), vif, func() -> void:
				if Jeu.prend_comp(id):
					Son.joue("level_up", -8.0, 1.2)
				else:
					Son.joue("ui_click", -10.0, 0.7)
				_montre())
			lg.name = "comp_" + id
			if rg >= int(nd[1]):
				lg.modulate = Color(1.15, 1.1, 0.9)
		var idc := "%d_c" % b
		var refc := Jeu.refus_comp(idc)
		var ac := Jeu.rang_comp(idc) > 0
		var bc := _ligne("Clé : " + str(br["cle"][0]), "", "" if ac or n >= Jeu.SEUIL_CLE else "dès %d" % Jeu.SEUIL_CLE, str(br["icone"]), Style.OR if ac or refc == "" else Color("7a7058"), Rect2(x, 64 + 7 * 45.5 + 2, 304, 34), ac or refc == "", func() -> void:
			if Jeu.prend_comp(idc):
				Son.joue("ultimate", -8.0, 1.2)
			_montre())
		bc.name = "comp_" + idc
		_mot(str(br["cle"][1]), 17, Style.OR if ac else Style.DOUX, Rect2(x + 2, 64 + 7 * 45.5 + 38, 300, 42))


# ---------------------------------------------------------------- attributs

func _attributs() -> void:
	var p := Jeu.prog()
	var pt := Jeu.points_attr()
	_mot("%s, niveau %d" % [Jeu.cl["nom"], int(p["niv"])], 34, Color(str(Jeu.cl["c"])).lightened(0.3), Rect2(0, 0, 460, 36), true)
	var v := Jeu.xp_voulue(int(p["niv"]))
	var bar := ColorRect.new()
	bar.color = Color("261a30")
	_pose(bar, Rect2(0, 42, 440, 12))
	var bar2 := ColorRect.new()
	bar2.color = Color("c79aff")
	_pose(bar2, Rect2(0, 42, 440.0 * clampf(float(p["xp"]) / maxf(1.0, v), 0.0, 1.0), 12))
	_mot("Expérience : %d / %d     Points à placer : %d" % [int(p["xp"]), v, pt], 19, Style.OR if pt > 0 else Style.DOUX, Rect2(0, 58, 460, 24))
	var i := 0
	for a: String in Jeu.ATTRIBUTS:
		var at: Array = Jeu.ATTRIBUTS[a]
		var b := _ligne(str(at[0]), str(at[1]), str(int(p["attr"].get(a, 0))), "", Color("8a6ad8"), Rect2(0, 94 + i * 56, 380, 48), true, _prend_attr.bind(a))
		b.name = "attr_" + a
		var pl := Style.bouton("+", 30, Style.OR if pt > 0 else Color("55506a"))
		pl.name = "plus_" + a
		pl.disabled = pt <= 0
		pl.pressed.connect(_prend_attr.bind(a))
		_pose(pl, Rect2(388, 94 + i * 56, 52, 48))
		i += 1
	_mot("Fiche", 30, Style.OR, Rect2(490, 0, 200, 34), true)
	var l: Array = [["PV au départ", str(int(float(Jeu.cl["pv"]) + Jeu.st("pv")))], ["Armure", "%d %%" % int(float(Jeu.cl["armure"]) + Jeu.st("arm"))]]
	for k: String in Jeu.STATS:
		if k not in ["pv", "arm"] and Jeu.st(k) != 0.0:
			l.append([Jeu.phrase({k: Jeu.st(k)}), ""])
	for k in mini(28, l.size()):
		_mot(str(l[k][0]) + ("  " + str(l[k][1]) if str(l[k][1]) != "" else ""), 18, Style.TEXTE, Rect2(490 + (k / 14) * 220, 42 + (k % 14) * 26, 216, 24))
	_mot("Éclats : %d" % int(Jeu.profil["eclats"]), 22, Color("c79aff"), Rect2(0, 390, 300, 28))


func _prend_attr(a: String) -> void:
	if Jeu.prend_attr(a):
		Son.joue("level_up", -8.0, 1.3)
	_montre()


# ---------------------------------------------------------------- runes et fusions

func _runes() -> void:
	_mot("Ta roue : touche un emplacement, puis une rune. En combat, les deux premières sont sur tes boutons.", 19, Style.DOUX, Rect2(0, 0, 924, 24))
	var roue := Jeu.roue_runes()
	for i in 4:
		var ru: Dictionary = Jeu.runes[roue[i]]
		var b := _ligne(str(ru["nom"]), "Bouton %d" % (i + 1) if i < 2 else "Roue", "", str(ru["icone"]), ru["c"], Rect2(i * 232, 30, 226, 54), true, func() -> void:
			_place = i
			_montre())
		b.name = "place%d" % i
		if i != _place:
			b.modulate = Color(0.66, 0.66, 0.75)
	var k := 0
	var sues := Jeu.connues()
	for e: String in Jeu.cl["ordre_runes"]:
		var ru: Dictionary = Jeu.runes[e]
		var su := e in sues
		var r := Rect2((k % 2) * 464, 98 + (k / 2) * 90, 458, 84)
		var b := _ligne(str(ru["nom"]) + ("" if su else "  (niveau %d)" % (3 * (k - 3))), "", "", str(ru["icone"]), ru["c"], r, su, func() -> void:
			if su:
				Jeu.equipe(e, _place)
				_place = (_place + 1) % 4
				Son.joue("rune_glow", -8.0)
			_montre())
		b.name = "rune_" + e
		if e in roue:
			b.add_theme_stylebox_override("normal", Style.fond(Color((ru["c"] as Color).darkened(0.72), 1.0), ru["c"], 2, 4))
		for c in b.get_children():
			if c is Label:
				c.position.y = 2
		var d := Style.label("%s, recharge %s s. %s" % [Jeu.ELEMENTS[e]["nom"], str(ru["cd"]).replace(".", ","), ru["desc"]], 16, Style.DOUX)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.position = Vector2(42, 26)
		d.size = Vector2(410, 54)
		b.add_child(d)
		k += 1


func _fusions() -> void:
	var vues: Dictionary = Destin.d()["uniques"].get("fusions_vues", {})
	_mot("Deux runes en moins d'une seconde fusionnent. Découvertes : %d sur %d. En doré, les signatures de ta voie." % [vues.size(), Jeu.fusions_db.size()], 19, Style.DOUX, Rect2(0, 0, 924, 24))
	var i := 0
	for f: String in Jeu.fusions_db:
		var e: PackedStringArray = f.split("+")
		if e.size() < 2:
			e = f.split("_")
		var vu := vues.has(f)
		var r := Rect2((i % 4) * 232, 30 + (i / 4) * 62, 226, 56)
		var p := Panel.new()
		p.mouse_filter = MOUSE_FILTER_IGNORE
		var ca: Color = Jeu.ELEMENTS[e[0]]["c"]
		var cb: Color = Jeu.ELEMENTS[e[1]]["c"]
		p.add_theme_stylebox_override("panel", Style.fond(Color(ca.lerp(cb, 0.5).darkened(0.8), 0.95), ca.lerp(cb, 0.5).darkened(0.0 if vu else 0.6), 1, 4))
		_pose(p, r)
		_mot(Jeu.nom_fusion(f) if vu else "?", 20, (Style.OR if Jeu.fusion_signature(f) else Style.TEXTE) if vu else Style.DOUX, Rect2(r.position + Vector2(8, 3), Vector2(212, 26)))
		_mot("%s + %s" % [Jeu.ELEMENTS[e[0]]["nom"], Jeu.ELEMENTS[e[1]]["nom"]], 16, ca.lerp(cb, 0.5).lightened(0.2) if vu else Style.DOUX, Rect2(r.position + Vector2(8, 28), Vector2(212, 24)))
		i += 1


# ---------------------------------------------------------------- journal

func _liste(r: Rect2) -> VBoxContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pose(s, r)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 6)
	v.mouse_filter = MOUSE_FILTER_PASS
	s.add_child(v)
	return v


func _bloc(v: Control, t: String, sous: String, droite: String, c: Color, larg: float) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_PASS
	p.add_theme_stylebox_override("panel", Style.fond(Color(c.darkened(0.82), 0.95), c.darkened(0.35), 1, 8))
	v.add_child(p)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_child(h)
	var w := VBoxContainer.new()
	w.mouse_filter = MOUSE_FILTER_IGNORE
	w.size_flags_horizontal = SIZE_EXPAND_FILL
	w.add_theme_constant_override("separation", 0)
	h.add_child(w)
	w.add_child(Style.label(t, 22, c.lightened(0.35)))
	if sous != "":
		var l := Style.label(sous, 18, Style.DOUX)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = larg
		w.add_child(l)
	if droite != "":
		var d := Style.label(droite, 22, Style.OR)
		d.size_flags_vertical = SIZE_SHRINK_CENTER
		h.add_child(d)


func _quetes() -> void:
	var v := _liste(Rect2(0, 0, 924, 460))
	var vide := true
	for etat: String in ["prise", "finie"]:
		for id: String in Destin.quetes_db:
			if Destin.quete(id) != etat:
				continue
			vide = false
			var q: Dictionary = Destin.quetes_db[id]
			var a := Destin.avancee(id)
			var prime := ""
			if q.has("bonus"):
				prime = " Pour toujours : " + Jeu.phrase(q["bonus"]) + "."
			_bloc(v, str(q["nom"]), "%s (%s)%s" % [q["desc"], Dialogue.NOMS[q["qui"]][0], prime], "Accomplie" if etat == "finie" else ("À rendre" if Destin.quete_prete(id) else "%d / %d" % [a[0], a[1]]), Color("7ae0a0") if etat == "finie" else Color("c79aff"), 700)
	if vide:
		_mot("Aucune quête. Les gens de Havre-Aube en ont sûrement une ou deux.", 22, Style.DOUX, Rect2(0, 150, 924, 40), false, HORIZONTAL_ALIGNMENT_CENTER)


func _montre_fils() -> void:
	_mot("Ce que tu as choisi, et ce que ça a changé. Certains fils peuvent se renouer autrement.", 19, Style.DOUX, Rect2(0, 0, 924, 24))
	var v := _liste(Rect2(0, 30, 924, 430))
	var vide := true
	for f: String in _fils:
		if Destin.a(f):
			vide = false
			_bloc(v, str(_fils[f][0]), str(_fils[f][1]), "", Color(str(_fils[f][2])) if (_fils[f] as Array).size() > 2 else Color("8fc8ff"), 860)
	if vide:
		_mot("Le fil est encore lisse.", 22, Style.DOUX, Rect2(0, 150, 924, 40), false, HORIZONTAL_ALIGNMENT_CENTER)


func _chroniques() -> void:
	var su: Dictionary = Destin.d()["codex"]
	var v := _liste(Rect2(0, 0, 330, 460))
	if _lu == "" and not su.is_empty():
		_lu = su.keys()[0]
	for id: String in Destin.codex_db:
		var c: Dictionary = Destin.codex_db[id]
		var b := Style.bouton(str(c["nom"]) if su.has(id) else "?", 19, Color("c79aff") if id == _lu else Color("6a8ad8"))
		b.mouse_filter = MOUSE_FILTER_PASS
		b.custom_minimum_size = Vector2(310, 38)
		b.disabled = not su.has(id)
		b.pressed.connect(func() -> void:
			_lu = id
			_montre())
		v.add_child(b)
	_mot("%d sur %d" % [su.size(), Destin.codex_db.size()], 18, Style.DOUX, Rect2(740, 0, 184, 24), false, HORIZONTAL_ALIGNMENT_RIGHT)
	if su.has(_lu):
		var c: Dictionary = Destin.codex_db[_lu]
		_mot(str(c["cat"]), 19, Style.DOUX, Rect2(360, 20, 540, 24))
		_mot(str(c["nom"]), 42, Style.OR, Rect2(360, 44, 560, 46), true)
		var t := _mot(str(c["txt"]), 24, Style.TEXTE, Rect2(360, 100, 540, 320))
		t.vertical_alignment = VERTICAL_ALIGNMENT_TOP


func _unhandled_key_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo:
		if ev.physical_keycode in [KEY_ESCAPE, KEY_C]:
			ferme()
			get_viewport().set_input_as_handled()
