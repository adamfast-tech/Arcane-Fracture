class_name Titre
extends Control
## Écran titre, posé sur le village vivant : logo brisé, reprise de la partie, grimoire, réglages.
## Certains doigts connaissent un vieux chemin (haut, haut, bas, bas…).

signal joue
signal village
signal grimoire
signal options
signal code
var _logo: TextureRect
var _lueur: TextureRect
var _bilan: Label
var _phrase: Label
var _jouer: Button
var _abandon: Button
var _t := 0.0
var _touches: Array[int] = []
const CODE: Array[int] = [KEY_UP, KEY_UP, KEY_DOWN, KEY_DOWN, KEY_LEFT, KEY_RIGHT, KEY_LEFT, KEY_RIGHT]
const GESTES := {KEY_UP: "haut", KEY_DOWN: "bas"}
const PHRASES := ["Il est 5 h 59. Encore.", "Les poules sont au courant.", "Presque esquivé !", "Sept vies, une seule soupe.", "Contient des morceaux de temps.", "Le gâteau existe.", "Appuie sur tout, ça finit par marcher.",
	"Ne pas nourrir la Fracture.", "Il est dangereux d'y aller seul. Vas-y quand même.", "Aucun lapin n'a été maltraité. Enfin, si.", "Garanti sans boss dans le tuyau.", "Tu as déjà lu cette phrase.", "Tu as déjà lu cette phrase."]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in 2: # la nuit s'épaissit en haut et en bas : le logo et les boutons restent lisibles
		var g := Gradient.new()
		g.set_color(0, Color(0.03, 0.02, 0.09, 0.86 if i == 0 else 0.0))
		g.set_color(1, Color(0.03, 0.02, 0.09, 0.0 if i == 0 else 0.9))
		var gt := GradientTexture2D.new()
		gt.gradient = g
		gt.fill_from = Vector2(0, 0)
		gt.fill_to = Vector2(0, 1)
		gt.width = 4
		gt.height = 64
		var r := TextureRect.new()
		r.texture = gt
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.mouse_filter = MOUSE_FILTER_IGNORE
		r.set_anchors_and_offsets_preset(PRESET_TOP_WIDE if i == 0 else PRESET_BOTTOM_WIDE)
		r.offset_top = 0 if i == 0 else -250
		r.offset_bottom = 330 if i == 0 else 0
		add_child(r)
	for k in 2:
		var t := TextureRect.new()
		t.texture = load("res://assets/images/titre%s.png" % ("" if k == 0 else "_lueur"))
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		t.mouse_filter = MOUSE_FILTER_IGNORE
		t.anchor_left = 0.5
		t.anchor_right = 0.5
		t.offset_left = -330
		t.offset_right = 330
		t.offset_top = 34
		t.offset_bottom = 282
		add_child(t)
		if k == 0:
			_logo = t
		else:
			_lueur = t
			var add := CanvasItemMaterial.new()
			add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			t.material = add
	_phrase = Style.label("", 24, Color("f0d0ff"))
	_phrase.anchor_right = 1.0
	_phrase.offset_top = 262
	_phrase.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_phrase)
	_jouer = Style.bouton("Entrer", 30)
	_jouer.name = "Jouer"
	_place(_jouer, 0.5, -150, 150, -150, -90)
	_jouer.pressed.connect(func() -> void: joue.emit())
	_abandon = Style.bouton("Retour au village", 22, Color("6a8ad8"))
	_abandon.name = "Village"
	_place(_abandon, 0.5, -115, 115, -82, -40)
	_abandon.pressed.connect(func() -> void: village.emit())
	var p := Style.bouton("Paramètres", 22, Color("6a8ad8"))
	p.name = "Parametres"
	_place(p, 1.0, -176, -26, -72, -26)
	p.pressed.connect(func() -> void: options.emit())
	var g2 := Style.bouton("Grimoire", 22, Color("6a8ad8"))
	g2.name = "Grimoire"
	_place(g2, 0.0, 26, 176, -72, -26)
	g2.pressed.connect(func() -> void: grimoire.emit())
	_bilan = Style.label("", 19, Style.DOUX)
	_bilan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bilan.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	_bilan.offset_top = -32
	_bilan.offset_bottom = -8
	add_child(_bilan)


func _place(b: Button, x: float, g: float, d: float, h: float, bas: float) -> void:
	b.custom_minimum_size = Vector2(d - g, bas - h)
	b.anchor_left = x
	b.anchor_right = x
	b.anchor_top = 1.0
	b.anchor_bottom = 1.0
	b.offset_left = g
	b.offset_right = d
	b.offset_top = h
	b.offset_bottom = bas
	add_child(b)


func montre() -> void:
	var p: Dictionary = Jeu.profil
	var garde := not (p.get("partie", {}) as Dictionary).is_empty()
	_jouer.text = "Reprendre" if garde else ("Tomber" if int(p["parties"]) == 0 else "Havre-Aube")
	_abandon.visible = garde and int(p["parties"]) > 0
	var l := PackedStringArray()
	if garde:
		l.append("%s, %s, salle %d" % [Jeu.classes_db[p["partie"]["classe"]]["nom"], Jeu.regions[int(p["partie"]["zone"]) - 1]["nom"], int(p["partie"]["salle"])])
	if int(p["parties"]) > 0:
		l.append("Parties : %d" % int(p["parties"]))
		l.append("Fins vues : %d sur 4" % int(Destin.valeur("fins")))
		if float(p["record"]) > 0.0:
			l.append("Record : %s" % Jeu.chrono(float(p["record"])))
	_bilan.text = "      ".join(l)
	_phrase.text = PHRASES[randi() % PHRASES.size()]
	if garde and _abandon.visible:
		_jouer.offset_top = -150
		_jouer.offset_bottom = -90
	else:
		_jouer.offset_top = -122
		_jouer.offset_bottom = -62


func _process(dt: float) -> void:
	if not visible:
		return
	_t += dt
	var bat := pow(0.5 + 0.5 * sin(_t * 1.7), 3.0)
	var saute := 0.35 if fmod(_t * 7.0, 11.0) < 0.5 else 0.0
	_lueur.modulate.a = 0.62 + 0.38 * bat - saute
	var y := roundf(sin(_t * 0.9) * 2.0) * 2.0
	_logo.offset_top = 30 + y
	_logo.offset_bottom = 278 + y
	_lueur.offset_top = _logo.offset_top
	_lueur.offset_bottom = _logo.offset_bottom
	_phrase.modulate.a = minf(1.0, _t * 0.8)


func _unhandled_key_input(ev: InputEvent) -> void:
	if not visible or not ev is InputEventKey or not ev.pressed or ev.echo:
		return
	_touches.append(ev.physical_keycode)
	if _touches.size() > CODE.size():
		_touches.pop_front()
	if _touches == CODE:
		_touches.clear()
		code.emit()
