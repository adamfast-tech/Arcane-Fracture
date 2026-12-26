class_name Dialogue
extends Control
## Boîte de dialogue : portrait, nom, texte qui s'écrit. Un appui complète la phrase, puis passe à la suivante.

signal fini
const NOMS := {"morvaen": ["Morvaen", Color("c79aff")], "sylvarche": ["La Sylvarche", Color("ff8af0")], "porteur": ["???", Color("8fc8ff")]}
var _l: Array = []
var _i := 0
var _n := 0.0
var _portrait: TextureRect
var _nom: Label
var _txt: Label
var _garde := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	visible = false
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Style.fond(Color(Style.NUIT, 0.93), Color("5a4a86"), 2, 14))
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.offset_left = -350
	p.offset_right = 350
	p.offset_top = -160
	p.offset_bottom = -22
	add_child(p)
	var h := HBoxContainer.new()
	h.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 18)
	p.add_child(h)
	_portrait = TextureRect.new()
	_portrait.custom_minimum_size = Vector2(110, 110)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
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


func lance(lignes: Array) -> void:
	_l = lignes
	_i = -1
	visible = true
	_garde = 0.25
	_suivante()


func _suivante() -> void:
	_i += 1
	if _i >= _l.size():
		visible = false
		fini.emit()
		return
	var qui := str(_l[_i][0])
	_portrait.texture = load("res://assets/images/portrait_%s.png" % qui)
	_nom.text = NOMS[qui][0]
	_nom.add_theme_color_override("font_color", NOMS[qui][1])
	_txt.text = str(_l[_i][1])
	_txt.visible_characters = 0
	_n = 0.0


func _process(dt: float) -> void:
	if not visible:
		return
	_garde -= dt
	if _txt.visible_characters < _txt.text.length():
		var a := int(_n)
		_n += dt * 46.0
		_txt.visible_characters = int(_n)
		if int(_n) / 3 != a / 3:
			Son.joue("ui_text", -20.0, 0.9)


func _avance() -> void:
	if _garde > 0.0:
		return
	_garde = 0.12
	if _txt.visible_characters < _txt.text.length():
		_txt.visible_characters = _txt.text.length()
		return
	Son.joue("ui_click", -12.0)
	_suivante()


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed:
		_avance()


func _unhandled_key_input(ev: InputEvent) -> void:
	if visible and ev is InputEventKey and ev.pressed and not ev.echo:
		_avance()
