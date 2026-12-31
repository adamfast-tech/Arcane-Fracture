class_name Dialogue
extends Control
## Boîte de dialogue : portrait, nom, texte qui s'écrit, choix. Un appui complète la phrase, puis passe à la suivante.
## Sans nom, c'est le récit : texte au centre, en italique d'esprit.

signal suite
signal choisi(i: int)
signal fini
const NOMS := {"morvaen": ["Morvaen", Color("c79aff")], "sylvarche": ["La Sylvarche", Color("ff8af0")], "porteur": ["L'Autre Porteur", Color("8fc8ff")], "brann": ["Brann Forgecœur", Color("ffa860")],
	"maelle": ["Maëlle", Color("ffe0a0"), "prevote"], "ancien": ["L'Ancien Tobin", Color("d8c8a0")], "enfant": ["Tobin", Color("ffd070"), "", "enfant"], "sylwen": ["Sylwen", Color("a0e880")],
	"krag": ["Krag", Color("9ae06a")], "nyx": ["Nyx", Color("d0a0ff")], "ignara": ["Ignara", Color("ff8a5a")], "ssareth": ["Ssareth", Color("70e0c0")], "marchand": ["Marchand des Heures", Color("a0b8d8"), "", "morvaen_"],
	"gharok": ["Gharok", Color("ff9a5a")], "hydre": ["Les trois sœurs", Color("60d8f0"), "leviathan"], "voix": ["La Voix", Color("e060ff")], "poule": ["Poule", Color("fff0d0"), "", "poule"], "lapin": ["Lapin", Color("c0d8ff"), "", "lapin_lumiere"]}
var _n := 0.0
var _boite: PanelContainer
var _portrait: TextureRect
var _nom: Label
var _txt: Label
var _fleche: Label
var _menu: VBoxContainer
var _boutons: Array[Button] = []
var _garde := 0.0
var _attend := false
var _file: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	var ombre := ColorRect.new()
	ombre.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ombre.color = Color(0.03, 0.02, 0.08, 0.34)
	ombre.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ombre)
	var p := PanelContainer.new()
	_boite = p
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Style.fond(Color(Style.NUIT, 0.94), Color("5a4a86"), 2, 14))
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -370
	p.offset_right = 370
	p.offset_top = -166
	p.offset_bottom = -20
	add_child(p)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(112, 112)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_portrait.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(_portrait)
	var v := VBoxContainer.new()
	v.mouse_filter = MOUSE_FILTER_IGNORE
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(v)
	_nom = Style.label("", 28, Style.OR, true)
	v.add_child(_nom)
	_txt = Style.label("", 24)
	_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_txt.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(_txt)
	_fleche = Style.label("v", 26, Style.OR, true)
	_fleche.anchor_left = 0.5
	_fleche.anchor_top = 1.0
	_fleche.offset_left = 340
	_fleche.offset_top = -56
	add_child(_fleche)
	_menu = VBoxContainer.new()
	_menu.anchor_left = 0.5
	_menu.anchor_right = 0.5
	_menu.anchor_top = 1.0
	_menu.anchor_bottom = 1.0
	_menu.offset_left = -370
	_menu.offset_right = 370
	_menu.offset_top = -180
	_menu.offset_bottom = -180
	_menu.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_menu.add_theme_constant_override("separation", 7)
	_menu.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_menu)


static func image(qui: String) -> Texture2D:
	var f: Array = NOMS.get(qui, [qui, Color.WHITE])
	var n: String = str(f[2]) if f.size() > 2 and str(f[2]) != "" else qui
	var ch := "res://assets/images/portrait_%s.png" % n
	if f.size() < 4 and ResourceLoader.exists(ch):
		return load(ch)
	if f.size() < 4:
		return null
	# Pas de portrait : la tête du personnage, agrandie.
	var p := Planche.de(str(f[3]))
	var a := AtlasTexture.new()
	a.atlas = p.texture
	var r := p.region_rect
	var c := minf(r.size.x, 40.0)
	a.region = Rect2(r.position + Vector2((r.size.x - c) * 0.5, 0), Vector2(c, minf(r.size.y, c)))
	p.free()
	return a


## Une suite de répliques sans choix : fini est émis à la fin.
func lance(lignes: Array) -> void:
	for l: Array in lignes:
		await dit(str(l[0]), str(l[1]))
	ferme()


func ferme() -> void:
	visible = false
	_vide_menu()
	fini.emit()


func dit(qui: String, texte: String) -> void:
	_vide_menu()
	visible = true
	_boite.visible = true
	_garde = 0.18
	var recit := qui == ""
	_portrait.visible = not recit
	_nom.visible = not recit
	if not recit:
		_portrait.texture = image(qui)
		_portrait.visible = _portrait.texture != null
		_nom.text = NOMS[qui][0] if NOMS.has(qui) else qui
		if qui == "porteur" and not Destin.a("eclat_demain"):
			_nom.text = "???"
		_nom.add_theme_color_override("font_color", NOMS[qui][1] if NOMS.has(qui) else Style.OR)
	_txt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if recit else HORIZONTAL_ALIGNMENT_LEFT
	_txt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER if recit else VERTICAL_ALIGNMENT_TOP
	_txt.add_theme_color_override("font_color", Color("cfc4ea") if recit else Style.TEXTE)
	_txt.text = texte
	_txt.visible_characters = 0
	_n = 0.0
	_attend = true
	await suite
	_attend = false


## Montre des choix [{t, n, grise}] et renvoie le rang choisi.
func demande(l: Array) -> int:
	_vide_menu()
	visible = true
	_garde = 0.3
	if not _boite.visible or _txt.text == "":
		_boite.visible = false
		_menu.offset_top = -30
		_menu.offset_bottom = -30
	for i in l.size():
		var o: Dictionary = l[i]
		var b := Style.bouton("", 23, Color("8a6ad8") if not bool(o.get("grise", false)) else Color("55506a"))
		b.custom_minimum_size = Vector2(740, 48)
		var h := HBoxContainer.new()
		h.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		h.offset_left = 14
		h.offset_right = -14
		h.mouse_filter = MOUSE_FILTER_IGNORE
		b.add_child(h)
		var a := Style.label(("%d.  " % (i + 1) if not Entrees.tactile else "") + str(o["t"]), 23)
		a.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		a.size_flags_vertical = SIZE_EXPAND_FILL
		h.add_child(a)
		var n := Style.label(str(o.get("n", "")), 18, Style.OR)
		n.size_flags_horizontal = SIZE_EXPAND_FILL
		n.size_flags_vertical = SIZE_EXPAND_FILL
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		n.clip_text = true
		n.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		h.add_child(n)
		b.disabled = bool(o.get("grise", false))
		b.pressed.connect(prend.bind(i))
		_menu.add_child(b)
		_boutons.append(b)
		b.modulate.a = 0.0
		create_tween().tween_property(b, "modulate:a", 0.55 if b.disabled else 1.0, 0.16).set_delay(0.05 * i)
	var i: int = await choisi
	_vide_menu()
	return i


func en_choix() -> bool:
	return not _boutons.is_empty()


func prend(i: int) -> void:
	if _garde > 0.0 or i >= _boutons.size() or _boutons[i].disabled:
		return
	choisi.emit(i)


func _vide_menu() -> void:
	for b in _boutons:
		b.queue_free()
	_boutons.clear()
	_menu.offset_top = -180
	_menu.offset_bottom = -180


func _process(dt: float) -> void:
	if not visible:
		_txt.text = ""
		return
	_garde -= dt
	_fleche.visible = _attend and _txt.visible_characters >= _txt.text.length() and fmod(Time.get_ticks_msec() / 500.0, 2.0) < 1.3
	if _txt.visible_characters < _txt.text.length():
		var a := int(_n)
		_n += dt * 52.0
		_txt.visible_characters = int(_n)
		if int(_n) / 3 != a / 3:
			Son.joue("ui_text", -20.0, 0.9)


func _avance() -> void:
	if _garde > 0.0 or en_choix():
		return
	_garde = 0.1
	if _txt.visible_characters < _txt.text.length():
		_txt.visible_characters = _txt.text.length()
		return
	if _attend:
		Son.joue("ui_click", -12.0)
		suite.emit()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		_avance()


func _unhandled_key_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo:
		var k: int = ev.physical_keycode - KEY_1
		if en_choix():
			if k >= 0 and k < _boutons.size():
				prend(k)
		else:
			_avance()
