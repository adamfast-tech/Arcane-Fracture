class_name ChoixEcho
extends Control
## Choix d'un Écho parmi 3 ou 4 cartes (clic, doigt, ou touches 1 à 4).

signal choisi(id: String)
var _ids: Array[String] = []
var _cartes: Array[Button] = []
var _garde := 0.0
var _titre: Label
var _relance: Button
var _rang := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	var f := ColorRect.new()
	f.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	f.color = Color(0.03, 0.03, 0.09, 0.66)
	f.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(f)
	_titre = Style.label("Choisis un Écho", 42, Style.OR, true)
	_titre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titre.anchor_right = 1.0
	_titre.offset_top = 52
	add_child(_titre)
	_relance = Style.bouton("", 22, Color("6a8ad8"))
	_relance.name = "Relancer"
	_relance.anchor_left = 0.5
	_relance.anchor_right = 0.5
	_relance.anchor_top = 1.0
	_relance.anchor_bottom = 1.0
	_relance.offset_left = -130
	_relance.offset_right = 130
	_relance.offset_top = -84
	_relance.offset_bottom = -36
	_relance.pressed.connect(func() -> void:
		if visible and Jeu.relances > 0:
			Jeu.relances -= 1
			ouvre(Jeu.tirage(_ids.size(), _rang), _rang))
	add_child(_relance)


func ouvre(ids: Array[String], rang: int = 0) -> void:
	_rang = rang
	_relance.visible = Jeu.relances > 0
	_relance.text = "Retourner le sablier (%d)" % Jeu.relances
	for c in _cartes:
		c.queue_free()
	_cartes.clear()
	_ids = ids
	_garde = 0.45
	visible = true
	Son.joue("ui_open", -6.0)
	var n := ids.size()
	var w := minf(214.0 if n <= 3 else 200.0, (size.x - 40.0) / n - 14.0)
	for i in n:
		var c := _carte(ids[i], w, i)
		add_child(c)
		_cartes.append(c)
		var x := size.x * 0.5 + (i - (n - 1) * 0.5) * (w + 14.0) - w * 0.5
		c.position = Vector2(x, size.y * 0.5 - 90)
		c.modulate.a = 0.0
		var tw := create_tween()
		tw.tween_interval(0.07 * i)
		tw.tween_property(c, "position:y", size.y * 0.5 - 130, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(c, "modulate:a", 1.0, 0.2)


func _carte(id: String, w: float, i: int) -> Button:
	var e: Dictionary = Jeu.echos_db[id]
	var c: Color = Jeu.ECOLES[e["ecole"]]
	var rang: Array = Jeu.RANGS[int(e["rang"])]
	var b := Button.new()
	b.focus_mode = FOCUS_NONE
	b.size = Vector2(w, 268)
	b.add_theme_stylebox_override("normal", Style.fond(Color(0.07, 0.07, 0.15, 0.97), rang[1] if int(e["rang"]) > 0 else Color("4a5578")))
	b.add_theme_stylebox_override("hover", Style.fond(Color(0.12, 0.1, 0.23, 1.0), Color.WHITE))
	b.add_theme_stylebox_override("pressed", Style.fond(Color(0.2, 0.15, 0.34, 1.0), Color.WHITE))
	b.pressed.connect(_prend.bind(i))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.offset_left = 14
	v.offset_right = -14
	v.offset_top = 16
	v.offset_bottom = -12
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	b.add_child(v)
	var ic := TextureRect.new()
	ic.texture = Icones.tex(str(e["icone"]), 128)
	ic.custom_minimum_size = Vector2(64, 64)
	ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic.modulate = c
	ic.mouse_filter = MOUSE_FILTER_IGNORE
	v.add_child(ic)
	var nv := "" if Jeu.n(id) == 0 else "  %d → %d" % [Jeu.n(id), Jeu.n(id) + 1]
	for l: Array in [[str(e["nom"]), 27, Style.TEXTE, true], [str(rang[0]) + nv, 17, rang[1], false], [str(e["desc"]), 20, Style.DOUX, false]]:
		var lb := Style.label(l[0], l[1], l[2], l[3])
		lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v.add_child(lb)
	return b


func _process(dt: float) -> void:
	_garde -= dt


func _prend(i: int) -> void:
	if _garde > 0.0 or not visible or i >= _ids.size():
		return
	visible = false
	Son.joue("level_up", -5.0)
	choisi.emit(_ids[i])


func _unhandled_key_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed:
		var k: int = ev.physical_keycode - KEY_1
		if k >= 0 and k < 6:
			_prend(k)
