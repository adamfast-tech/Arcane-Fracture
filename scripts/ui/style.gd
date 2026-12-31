class_name Style
extends RefCounted
## Couleurs, polices et éléments d'interface communs.

const NUIT := Color("0c1420")
const ENCRE := Color("0e0a1c")
const TEXTE := Color("eef2ff")
const DOUX := Color("a9b4cc")
const VIOLET := Color("c86bff")
const OR := Color("ffd98a")

static var _titre: FontFile = null
static var _texte: FontFile = null


static func police(titre: bool = false) -> FontFile:
	if _titre == null:
		_titre = load("res://assets/polices/Jersey10-Regular.ttf").duplicate()
		_titre.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		_texte = load("res://assets/polices/Jersey15-Regular.ttf")
	return _titre if titre else _texte


static func fond(c: Color, bord: Color, ep: int = 2, marge: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = bord
	s.set_border_width_all(ep)
	s.set_corner_radius_all(6)
	s.set_content_margin_all(marge)
	s.anti_aliasing = true
	return s


## « +40 % » ou « Quoi ? » ne se coupent jamais en fin de ligne.
static func insecable(t: String) -> String:
	for x: String in ["%", "!", "?", ":", ";", "»"]:
		t = t.replace(" " + x, "\u00a0" + x)
	return t.replace("« ", "«\u00a0")


static func label(t: String, px: int, c: Color = TEXTE, titre: bool = false) -> Label:
	var l := Label.new()
	l.text = insecable(t)
	l.add_theme_font_override("font", police(titre))
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", ENCRE)
	l.add_theme_constant_override("outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func bouton(t: String, px: int = 26, c: Color = VIOLET) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(190, 54)
	b.add_theme_font_override("font", police())
	b.add_theme_font_size_override("font_size", px)
	for k: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(k, TEXTE)
	b.add_theme_stylebox_override("normal", fond(Color(c.darkened(0.72), 0.94), c.darkened(0.15)))
	b.add_theme_stylebox_override("hover", fond(Color(c.darkened(0.58), 0.96), c))
	b.add_theme_stylebox_override("pressed", fond(Color(c.darkened(0.45), 1.0), Color.WHITE))
	b.pressed.connect(func() -> void: Son.joue("ui_confirm", -8.0))
	return b
