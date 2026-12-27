class_name Ath
extends Control
## Affichage de la partie : vie, bouclier, Sceaux, salles, Échos, barre du boss, noms des portails, annonces.

var salle: Salle
var vers_ecran: Callable
var _pv := 100.0
var _annonce := ""
var _ta := 9.0
var _t := 0.0
var _fus: Array = ["", Color.WHITE, Color.WHITE] ## dernière fusion : nom et couleurs
var _tf := 9.0
const MARGE := 26.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func annonce(t: String) -> void:
	_annonce = t
	_ta = 0.0


func fusion(nom: String, a: String, b: String) -> void:
	_fus = [nom, Sorts.RUNES[a]["c"], Sorts.RUNES[b]["c"]]
	_tf = 0.0


func _process(dt: float) -> void:
	_t += dt
	_tf += dt
	_ta += dt
	_pv = move_toward(_pv, Jeu.pv, dt * maxf(20.0, absf(_pv - Jeu.pv) * 4.0))
	queue_redraw()


func _txt(p: Vector2, s: String, px: int, c: Color, al: int = HORIZONTAL_ALIGNMENT_LEFT, titre: bool = false) -> void:
	var f := Style.police(titre)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var q := p - Vector2(0 if al == HORIZONTAL_ALIGNMENT_LEFT else (w * 0.5 if al == HORIZONTAL_ALIGNMENT_CENTER else w), 0)
	draw_string_outline(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(Style.ENCRE, c.a))
	draw_string(f, q, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _barre(r: Rect2, k: float, k2: float, c: Color) -> void:
	draw_rect(r.grow(3), Style.ENCRE)
	draw_rect(r, Color("261a30"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k2, 0, 1), r.size.y)), Color("ffe0e0"))
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y)), c)
	draw_rect(Rect2(r.position, Vector2(r.size.x * clampf(k, 0, 1), r.size.y * 0.35)), c.lightened(0.28))


func _draw() -> void:
	if salle == null or not is_instance_valid(salle):
		return
	# Vie et bouclier.
	var w := 150.0 + (Jeu.pv_max - 100.0) * 0.9
	var r := Rect2(MARGE, 22, w, 18)
	_barre(r, Jeu.pv / Jeu.pv_max, _pv / Jeu.pv_max, Color("e0405a") if Jeu.pv > Jeu.pv_max * 0.3 else Color("ff6a4a").lerp(Color.WHITE, 0.3 + 0.3 * sin(_t * 9.0)))
	_txt(r.position + Vector2(8, 15), "%d / %d" % [ceili(Jeu.pv), roundi(Jeu.pv_max)], 17, Style.TEXTE)
	if salle.heros.bouclier > 0.0:
		draw_rect(Rect2(MARGE, 42, w * minf(1.0, salle.heros.bouclier / Jeu.pv_max), 5), Style.OR)
	for i in Jeu.sceaux:
		var p := Vector2(MARGE + w + 20 + i * 24, 31)
		draw_circle(p, 10, Style.ENCRE)
		draw_arc(p, 7.5, _t * 1.5, _t * 1.5 + 5.0, 20, Style.VIOLET, 2.5)
		draw_circle(p, 3.0, Color("f0d0ff"))
	# Échos portés.
	var x := MARGE + 11.0
	for id: String in Jeu.echos:
		var e: Dictionary = Jeu.echos_db[id]
		var c: Color = Jeu.ECOLES[e["ecole"]]
		var p := Vector2(x, 66)
		draw_circle(p, 12.0, Color(Style.ENCRE, 0.85))
		draw_arc(p, 12.0, 0, TAU, 20, c, 1.5)
		draw_texture_rect(Icones.tex(str(e["icone"]), 32), Rect2(p - Vector2(8, 8), Vector2(16, 16)), false, c)
		if Jeu.n(id) > 1:
			_txt(p + Vector2(5, 15), str(Jeu.n(id)), 14, Style.TEXTE)
		x += 29.0
	# Salles.
	var cx := size.x * 0.5
	if salle.boss == null and Jeu.genre != "boss":
		for i in Jeu.SALLES + 1:
			var p := Vector2(cx + (i - Jeu.SALLES * 0.5) * 24.0, 30)
			var s := 5.0 if i < Jeu.SALLES else 7.5
			var pts := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)])
			var c2 := Style.VIOLET if i + 1 < Jeu.salle else (Color.WHITE if i + 1 == Jeu.salle else Color("4a4462"))
			draw_circle(p, s + 3.0, Color(Style.ENCRE, 0.7))
			draw_colored_polygon(pts, c2 if i < Jeu.SALLES or Jeu.salle > Jeu.SALLES else Color("8a3a5a"))
	elif salle.boss != null:
		var b := salle.boss as Sylvarche
		var rb := Rect2(cx - 180, 34, 360, 12)
		_barre(rb, b.pv / b.pv_max, b.pv / b.pv_max, Color("9a8f86") if b.ecorce else (Style.OR if b.vulnerable > 0.0 else Color("d8408a")))
		for m: float in [0.36, 0.66]:
			draw_rect(Rect2(rb.position + Vector2(rb.size.x * m, 0), Vector2(2, 12)), Style.ENCRE)
		_txt(Vector2(cx, 28), "La Sylvarche", 22, Style.TEXTE, HORIZONTAL_ALIGNMENT_CENTER, true)
	# Vie des ennemis blessés.
	for e in salle.ennemis:
		if e == salle.boss or e.pv >= e.pv_max or e.pv <= 0.0:
			continue
		var gros := e.genre in ["cerf", "fleur"]
		var q: Vector2 = vers_ecran.call(e.position - Vector2(0, 88 if e.genre == "cerf" else (32 if e.genre != "dryade" else 50)))
		var l := 80.0 if gros else 34.0
		draw_rect(Rect2(q - Vector2(l * 0.5 + 2, 2), Vector2(l + 4, 8 if gros else 7)), Style.ENCRE)
		draw_rect(Rect2(q - Vector2(l * 0.5, 0), Vector2(l * e.pv / e.pv_max, 4 if gros else 3)), Color("ff6a7a"))
	# Flèches vers les ennemis hors de l'écran.
	var cadre := Rect2(Vector2.ZERO, size).grow(-34)
	for e in salle.ennemis:
		var q: Vector2 = vers_ecran.call(e.position - Vector2(0, 10))
		if e.pv <= 0.0 or Rect2(Vector2.ZERO, size).grow(6).has_point(q):
			continue
		var c3 := size * 0.5
		var u := (q - c3).normalized()
		var k := minf(cadre.size.x * 0.5 / maxf(0.001, absf(u.x)), cadre.size.y * 0.5 / maxf(0.001, absf(u.y)))
		var o := c3 + u * k
		var n := u.orthogonal()
		draw_colored_polygon(PackedVector2Array([o + u * 14, o - u * 7 + n * 11, o - u * 7 - n * 11]), Style.ENCRE)
		draw_colored_polygon(PackedVector2Array([o + u * 9, o - u * 4 + n * 7, o - u * 4 - n * 7]), Color("ff6a7a"))
	# Rune en attente : la suivante, si elle est différente, fusionnera.
	var so := salle.sorts
	if so.derniere != "" and so.der_t < Sorts.FENETRE and salle.heros.etat != "mort":
		var cr: Color = Sorts.RUNES[so.derniere]["c"]
		var qr: Vector2 = vers_ecran.call(salle.heros.position - Vector2(0, 46))
		draw_circle(qr, 14, Color(Style.ENCRE, 0.8))
		draw_arc(qr, 14, -PI / 2, -PI / 2 + TAU * (1.0 - so.der_t / Sorts.FENETRE), 28, cr, 3.0, true)
		draw_texture_rect(Icones.tex(str(Sorts.RUNES[so.derniere]["icone"]), 48), Rect2(qr - Vector2(9, 9), Vector2(18, 18)), false, cr.lightened(0.4))
	# Nom de la fusion.
	if _tf < 1.9:
		var kf := minf(1.0, _tf / 0.14)
		var px := roundi(lerpf(84.0, 48.0, kf))
		var af := minf(1.0, _tf * 9.0) * minf(1.0, (1.9 - _tf) * 3.0)
		var pf := Vector2(cx, size.y * 0.24)
		var larg := (170.0 + 90.0 * kf) * af
		for s0: float in [-1.0, 1.0]:
			var cf: Color = _fus[1] if s0 < 0 else _fus[2]
			draw_polygon(PackedVector2Array([pf + Vector2(0, -44), pf + Vector2(s0 * larg, -15), pf + Vector2(0, 14)]), PackedColorArray([Color(cf, 0.55 * af), Color(cf, 0.0), Color(cf, 0.55 * af)]))
		_txt(pf, str(_fus[0]), px, Color(Color.WHITE.lerp((_fus[1] as Color).lerp(_fus[2], 0.5), 0.25), af), HORIZONTAL_ALIGNMENT_CENTER, true)
	# Portails.
	for p2 in salle.portails:
		var inf: Array = Salle.PORTAILS[str(p2["genre"])]
		var q2: Vector2 = vers_ecran.call((p2["p"] as Vector2) - Vector2(0, 88))
		var a := minf(1.0, float(p2["t"]) * 2.0)
		_txt(q2, str(inf[0]), 24, Color((inf[1] as Color).lightened(0.4), a), HORIZONTAL_ALIGNMENT_CENTER, true)
		if salle.heros.position.distance_to(p2["p"]) < 90.0:
			_txt(q2 + Vector2(0, 17), str(inf[2]), 16, Color(Style.TEXTE, a), HORIZONTAL_ALIGNMENT_CENTER)
	# Annonce.
	if _ta < 2.4:
		var a2 := minf(1.0, _ta * 6.0) * minf(1.0, (2.4 - _ta) * 3.0)
		_txt(Vector2(cx, size.y * 0.27), _annonce, 34, Color(Style.OR, a2), HORIZONTAL_ALIGNMENT_CENTER, true)
