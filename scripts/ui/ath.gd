class_name Ath
extends Control
## Affichage de la partie : vie, bouclier, Orbes d'Écho, niveau, région, Échos, barre du boss, lieux, portails, annonces,
## fils du temps qui se nouent, répliques qui n'arrêtent pas le combat.

var salle: Salle
var vers_ecran: Callable
var _pv := 100.0
var _annonce := ""
var _ta := 9.0
var _t := 0.0
var _fus: Array = ["", Color.WHITE, Color.WHITE] ## dernière fusion : nom et couleurs
var _tf := 9.0
const MARGE := 26.0
var _bouc := 0.0 ## bouclier affiché, qui rejoint le vrai
var _bvu := 0.0
var _brise := 0.0
var _gagne := 0.0
var _large := 0.0
const HAUT := {"cerf": 88, "dryade": 50, "ogre": 74, "brute": 56, "hydre_tete": 70, "fleur": 34, "sorciere": 46, "noye": 42, "reflet": 42, "chaman": 40}
var _lieu: Array = ["", ""] ## nom et sous-titre de la région
var _tl := 9.0
var _boss := "" ## nom du boss qui entre
var _tb := 9.0
var _ult: Array = ["", Color.WHITE]
var _tu := 9.0
var _niv := 0
var _tn := 9.0
var _noues: Array[Dictionary] = [] ## fils, chroniques, quêtes : {txt, t}
var _dit: Array = ["", ""] ## réplique en plein combat
var _td := 9.0
var _dites: Array = []


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func annonce(t: String) -> void:
	_annonce = t
	_ta = 0.0


func fusion(nom: String, a: String, b: String) -> void:
	_fus = [nom, Jeu.ELEMENTS[a]["c"], Jeu.ELEMENTS[b]["c"]]
	_tf = 0.0


## Un papier glisse sur le côté : un fil se noue, une chronique s'écrit, une quête avance.
func noue(t: String) -> void:
	_noues.append({"txt": t, "t": 0.0})
	if _noues.size() > 5:
		_noues.pop_front()
	Son.joue("rune_glow", -10.0, 1.4)


func lieu(nom: String, sous: String) -> void:
	_lieu = [nom, sous]
	_tl = 0.0


func presente(nom: String) -> void:
	_boss = nom
	_tb = 0.0


func ultime(nom: String, c: Color) -> void:
	_ult = [nom, c]
	_tu = 0.0


func niveau(n: int) -> void:
	_niv = n
	_tn = 0.0


func radio(qui: String, texte: String) -> void:
	_dites.append([qui, texte])


func efface() -> void:
	_dites.clear()
	_td = 9.0
	_tb = 9.0
	_ta = 9.0
	_tl = 9.0


func _process(dt: float) -> void:
	_t += dt
	_tl += dt
	_tb += dt
	_tu += dt
	_tn += dt
	_td += dt
	if _td > 4.6 and not _dites.is_empty():
		_dit = _dites.pop_front()
		_td = 0.0
		Son.joue("ui_open", -10.0, 0.8)
	for n in _noues.duplicate():
		n["t"] = float(n["t"]) + dt
		if float(n["t"]) > 5.0:
			_noues.erase(n)
	_tf += dt
	_ta += dt
	_brise = maxf(0.0, _brise - dt * 1.7)
	_gagne = maxf(0.0, _gagne - dt * 3.0)
	if Jeu.bouclier > _bvu + 0.5:
		_gagne = 1.0
	elif Jeu.bouclier <= 0.0 and _bvu > 0.0:
		_brise = 1.0
		_large = maxf(40.0, _bouc * 1.5)
	_bvu = Jeu.bouclier
	_bouc = move_toward(_bouc, Jeu.bouclier, dt * maxf(40.0, absf(_bouc - Jeu.bouclier) * 10.0))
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


## Le bouclier : une barre d'acier au-dessus de la vie, à la même échelle qu'elle. Elle vole en éclats quand il cède.
func _acier(px: float) -> void:
	var l := roundf(_bouc * px)
	if l >= 2.0:
		draw_rect(Rect2(MARGE - 3, 4, l + 6, 16), Style.ENCRE)
		var y := 7.0
		for b: Array in [[2, Color("e6ecf4")], [3, Color("a9b4c5")], [4, Color("7d899d")], [2, Color("4d576b")]]:
			draw_rect(Rect2(MARGE, y, l, float(b[0])), b[1])
			y += float(b[0])
		var x := 10.0 * px
		while x < l - 3.0: # une rainure tous les 10 points
			draw_rect(Rect2(MARGE + x, 7, 1, 11), Color("3b4458"))
			draw_rect(Rect2(MARGE + x + 1, 8, 1, 9), Color(1, 1, 1, 0.35))
			x += 10.0 * px
		var g := fmod(_t * 150.0, 520.0) # un reflet passe
		if g < l + 14.0:
			var a := maxf(0.0, g - 14.0)
			draw_rect(Rect2(MARGE + a, 7, minf(g, l) - a, 11), Color(1, 1, 1, 0.4))
		if _gagne > 0.0:
			draw_rect(Rect2(MARGE, 7, l, 11), Color(1, 1, 1, 0.85 * _gagne))
		_txt(Vector2(MARGE + l + 8, 18), str(ceili(salle.heros.bouclier)), 15, Color("dfe7f2"))
	if _brise > 0.0:
		var u := 1.0 - _brise
		for i in 9:
			var q := Vector2(MARGE + _large * (i + 0.5) / 9.0 + (i - 4) * 9.0 * u, 13.0 - 16.0 * u + 60.0 * u * u + (i % 3) * 5.0 * u)
			var v := Vector2.from_angle(i * 1.3 + u * 7.0) * 5.0
			draw_colored_polygon(PackedVector2Array([q + v, q + v.rotated(2.2) * 0.8, q + v.rotated(4.0)]), Color(Color("cfd9e8") if i % 2 else Color("8b97ab"), _brise))


func _draw() -> void:
	if salle == null or not is_instance_valid(salle):
		return
	# Vie et bouclier.
	var w := 150.0 + (Jeu.pv_max - 100.0) * 0.9
	var r := Rect2(MARGE, 22, w, 18)
	_barre(r, Jeu.pv / Jeu.pv_max, _pv / Jeu.pv_max, Color("e0405a") if Jeu.pv > Jeu.pv_max * 0.3 else Color("ff6a4a").lerp(Color.WHITE, 0.3 + 0.3 * sin(_t * 9.0)))
	_txt(r.position + Vector2(8, 15), "%d / %d" % [ceili(Jeu.pv), roundi(Jeu.pv_max)], 17, Style.TEXTE)
	_acier(w / Jeu.pv_max)
	for i in Jeu.sceaux:
		var p := Vector2(MARGE + w + 20 + i * 24, 31)
		draw_circle(p, 11, Style.ENCRE)
		draw_circle(p, 8.0, Color("4a2a8a"))
		draw_arc(p, 8.0, _t * 1.5 + i, _t * 1.5 + i + 4.4, 20, Style.VIOLET, 2.5, true)
		draw_circle(p, 3.4 + 0.6 * sin(_t * 3.0 + i), Color("f0d0ff"))
	# Niveau et éclats, sous la vie.
	var v := Jeu.xp_voulue(int(Jeu.prog()["niv"]))
	var kx := clampf(float(Jeu.prog()["xp"]) / maxf(1.0, v), 0.0, 1.0)
	draw_rect(Rect2(MARGE - 1, 50, w + 2, 6), Style.ENCRE)
	draw_rect(Rect2(MARGE, 51, w * kx, 4), Color("a77aff"))
	_txt(Vector2(MARGE, 74), "Niv. %d" % int(Jeu.prog()["niv"]), 18, Color(str(Jeu.cl["c"])).lightened(0.3))
	var xe := MARGE + 66.0
	draw_colored_polygon(PackedVector2Array([Vector2(xe, 60), Vector2(xe + 6, 68), Vector2(xe, 77), Vector2(xe - 6, 68)]), Style.ENCRE)
	draw_colored_polygon(PackedVector2Array([Vector2(xe, 62), Vector2(xe + 4, 68), Vector2(xe, 75), Vector2(xe - 4, 68)]), Color("c79aff"))
	_txt(Vector2(xe + 11, 74), str(int(Jeu.profil["eclats"])), 18, Color("e0c8ff"))
	var libres := Jeu.points_attr() + Jeu.points_comp()
	if libres > 0:
		_txt(Vector2(xe + 60, 74), "%d point%s à placer" % [libres, "s" if libres > 1 else ""], 17, Color(Style.OR, 0.65 + 0.35 * sin(_t * 4.0)))
	# Échos portés.
	var x := MARGE + 11.0
	for id: String in Jeu.echos:
		var e: Dictionary = Jeu.echos_db[id]
		var c: Color = Jeu.ECOLES[e["ecole"]]
		var p := Vector2(x, 98)
		draw_circle(p, 12.0, Color(Style.ENCRE, 0.85))
		draw_arc(p, 12.0, 0, TAU, 20, c, 1.5)
		draw_texture_rect(Icones.tex(str(e["icone"]), 32), Rect2(p - Vector2(8, 8), Vector2(16, 16)), false, c)
		if Jeu.n(id) > 1:
			_txt(p + Vector2(5, 15), str(Jeu.n(id)), 14, Style.TEXTE)
		x += 29.0
		if x > size.x * 0.42:
			break
	# Salles.
	var cx := size.x * 0.5
	if Jeu.genre in ["village", "poules"] and salle.boss == null:
		pass
	elif salle.boss == null and Jeu.genre != "boss" and not salle.finie or salle.boss == null and Jeu.genre in ["echo", "source", "tumulte", "elite", "rencontre", "halte"]:
		for i in Jeu.SALLES + 1:
			var p := Vector2(cx + (i - Jeu.SALLES * 0.5) * 24.0, 30)
			var s := 5.0 if i < Jeu.SALLES else 7.5
			var pts := PackedVector2Array([p + Vector2(0, -s), p + Vector2(s, 0), p + Vector2(0, s), p + Vector2(-s, 0)])
			var c2 := Style.VIOLET if i + 1 < Jeu.salle else (Color.WHITE if i + 1 == Jeu.salle else Color("4a4462"))
			draw_circle(p, s + 3.0, Color(Style.ENCRE, 0.7))
			draw_colored_polygon(pts, c2 if i < Jeu.SALLES or Jeu.salle > Jeu.SALLES else Color("8a3a5a"))
	elif salle.boss != null:
		var b := salle.boss as Boss
		var rb := Rect2(cx - 180, 34, 360, 12)
		_barre(rb, b.pv / b.pv_max, b.pv / b.pv_max, Color("9a8f86") if b.ecorce else (Style.OR if b.vulnerable > 0.0 else b.couleur))
		for m in b.seuils:
			draw_rect(Rect2(rb.position + Vector2(rb.size.x * m, 0), Vector2(2, 12)), Style.ENCRE)
		_txt(Vector2(cx, 28), b.nom, 22, Style.TEXTE, HORIZONTAL_ALIGNMENT_CENTER, true)
		if b.vulnerable > 0.0:
			_txt(Vector2(cx, 62), "Vulnérable !", 18, Color(Style.OR, 0.7 + 0.3 * sin(_t * 12.0)), HORIZONTAL_ALIGNMENT_CENTER)
	# Vie des ennemis blessés.
	for e in salle.ennemis:
		if e == salle.boss or e.pv >= e.pv_max or e.pv <= 0.0 or e is Mannequin:
			continue
		var gros := e.genre in ["cerf", "fleur", "hydre_tete"] or e.genre == str(salle.region["elite"])
		var q: Vector2 = vers_ecran.call(e.position - Vector2(0, HAUT.get(e.genre, 34)))
		var l := 80.0 if gros else 34.0
		draw_rect(Rect2(q - Vector2(l * 0.5 + 2, 2), Vector2(l + 4, 8 if gros else 7)), Style.ENCRE)
		draw_rect(Rect2(q - Vector2(l * 0.5, 0), Vector2(l * e.pv / e.pv_max, 4 if gros else 3)), Color("ff6a7a"))
	# Flèches vers les ennemis hors de l'écran.
	var cadre := Rect2(Vector2.ZERO, size).grow(-34)
	for e in salle.ennemis:
		var q: Vector2 = vers_ecran.call(e.position - Vector2(0, 10))
		if e.pv <= 0.0 or e is Mannequin or Rect2(Vector2.ZERO, size).grow(6).has_point(q):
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
		var cr: Color = Jeu.runes[so.derniere]["c"]
		var qr: Vector2 = vers_ecran.call(salle.heros.position - Vector2(0, 46))
		draw_circle(qr, 14, Color(Style.ENCRE, 0.8))
		draw_arc(qr, 14, -PI / 2, -PI / 2 + TAU * (1.0 - so.der_t / Sorts.FENETRE), 28, cr, 3.0, true)
		draw_texture_rect(Icones.tex(str(Jeu.runes[so.derniere]["icone"]), 48), Rect2(qr - Vector2(9, 9), Vector2(18, 18)), false, cr.lightened(0.4))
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
		_txt(q2, str(salle.region["elite_nom"]) if str(p2["genre"]) == "elite" else (str(salle.region["boss_nom"]) if str(p2["genre"]) == "boss" else str(inf[0])), 24, Color((inf[1] as Color).lightened(0.4), a), HORIZONTAL_ALIGNMENT_CENTER, true)
		if salle.heros.position.distance_to(p2["p"]) < 90.0:
			_txt(q2 + Vector2(0, 17), str(inf[2]), 16, Color(Style.TEXTE, a), HORIZONTAL_ALIGNMENT_CENTER)
	if not salle.fige:
		for g in salle.gens: # « ! » du neuf, « ? » une quête à rendre
			if g.signe != "" and (salle.proche.is_empty() or salle.proche["o"] != g):
				_txt(vers_ecran.call(g.position - Vector2(0, 46)) + Vector2(0, roundf(sin(_t * 3.0 + g.position.x) * 4.0)), g.signe, 44, Color("ffd23a") if g.signe == "!" else Color("7df58a"), HORIZONTAL_ALIGNMENT_CENTER, true)
	_lieu_proche()
	_papiers()
	_grands_mots(cx)


## Ce qu'on peut faire ici : « [J] Parler, Brann ».
func _lieu_proche() -> void:
	if salle.proche.is_empty() or salle.fige or _tl < 4.0:
		return
	var l := salle.proche
	var q: Vector2 = vers_ecran.call((l["p"] as Vector2) - Vector2(0, 56 if l["o"] != null else 40))
	q.x = clampf(q.x, 120.0, size.x - 120.0)
	q.y = clampf(q.y, 90.0, size.y - 160.0)
	var t := str(l["verbe"])
	if str(l["nom"]) != "":
		_txt(q - Vector2(0, 20), str(l["nom"]), 22, Style.TEXTE, HORIZONTAL_ALIGNMENT_CENTER, true)
	if not Entrees.tactile:
		var lt := Style.police().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x
		var rt := Rect2(q + Vector2(-lt * 0.5 - 26, -15), Vector2(20, 20))
		draw_rect(rt.grow(2), Style.ENCRE)
		draw_rect(rt, Style.OR)
		draw_string(Style.police(), rt.position + Vector2(6, 16), "J", HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Style.ENCRE)
	_txt(q, t, 20, Color(Style.OR, 0.8 + 0.2 * sin(_t * 5.0)), HORIZONTAL_ALIGNMENT_CENTER)


func _papiers() -> void:
	var y := 92.0
	for n: Dictionary in _noues:
		var t := float(n["t"])
		var a := minf(1.0, t * 5.0) * minf(1.0, (5.0 - t) * 2.0)
		var f := Style.police()
		var l := PackedStringArray([""])
		for m in str(n["txt"]).split(" "): # coupe en lignes de 300 pixels
			var essai := (l[-1] + " " + m).strip_edges()
			if f.get_string_size(essai, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x > 290.0:
				l.append(m)
			else:
				l[-1] = essai
		var h := 12.0 + 20.0 * l.size()
		var x := size.x - 22.0 - 318.0 * (1.0 - pow(1.0 - minf(1.0, t * 4.0), 3.0))
		draw_rect(Rect2(x, y, 322, h), Color(0.06, 0.04, 0.13, 0.86 * a))
		draw_rect(Rect2(x, y, 3, h), Color(Style.VIOLET, a))
		for i in l.size():
			_txt(Vector2(x + 14, y + 20 + 20 * i), l[i], 19, Color(Color("f0dcff"), a))
		y += h + 6.0
	if _td < 4.4 and str(_dit[1]) != "":
		var a2 := minf(1.0, _td * 5.0) * minf(1.0, (4.4 - _td) * 2.0)
		var im := Dialogue.image(str(_dit[0]))
		var r := Rect2(size.x * 0.5 - 250, size.y - 92, 500, 64)
		draw_rect(r, Color(0.06, 0.04, 0.13, 0.86 * a2))
		draw_rect(Rect2(r.position, Vector2(500, 2)), Color(Dialogue.NOMS[_dit[0]][1], a2))
		if im != null:
			draw_texture_rect(im, Rect2(r.position + Vector2(6, 4), Vector2(56, 56)), false, Color(1, 1, 1, a2))
		_txt(r.position + Vector2(74, 22), str(Dialogue.NOMS[_dit[0]][0]), 21, Color(Dialogue.NOMS[_dit[0]][1], a2), HORIZONTAL_ALIGNMENT_LEFT, true)
		draw_multiline_string(Style.police(), r.position + Vector2(74, 41), str(_dit[1]), HORIZONTAL_ALIGNMENT_LEFT, 418, 18, 2, Color(Style.TEXTE, a2))


func _bandeau(y: float, h: float, a: float, c: Color) -> void:
	var m := size.x * 0.5
	for s: float in [-1.0, 1.0]:
		draw_polygon(PackedVector2Array([Vector2(m, y), Vector2(m + s * 430, y), Vector2(m + s * 430, y + h), Vector2(m, y + h)]), PackedColorArray([Color(0.03, 0.02, 0.08, 0.72 * a), Color(0.03, 0.02, 0.08, 0), Color(0.03, 0.02, 0.08, 0), Color(0.03, 0.02, 0.08, 0.72 * a)]))
		for yy: float in [y, y + h - 2]:
			draw_polygon(PackedVector2Array([Vector2(m, yy), Vector2(m + s * 360, yy), Vector2(m + s * 360, yy + 2), Vector2(m, yy + 2)]), PackedColorArray([Color(c, a), Color(c, 0), Color(c, 0), Color(c, a)]))


func _grands_mots(cx: float) -> void:
	if _tl < 4.0: # entrée dans une région
		var a := minf(1.0, _tl * 2.0) * minf(1.0, (4.0 - _tl) * 1.4)
		_bandeau(size.y * 0.2, 96, a, Style.OR)
		_txt(Vector2(cx, size.y * 0.2 + 52), str(_lieu[0]), 54, Color(Style.OR, a), HORIZONTAL_ALIGNMENT_CENTER, true)
		_txt(Vector2(cx, size.y * 0.2 + 80), str(_lieu[1]), 21, Color(Style.TEXTE, a), HORIZONTAL_ALIGNMENT_CENTER)
	elif _tn < 2.6: # niveau gagné
		var a := minf(1.0, _tn * 6.0) * minf(1.0, (2.6 - _tn) * 2.0)
		_txt(Vector2(cx, size.y * 0.3), "Niveau %d" % _niv, roundi(lerpf(76, 52, minf(1.0, _tn * 5.0))), Color(Style.OR, a), HORIZONTAL_ALIGNMENT_CENTER, true)
		_txt(Vector2(cx, size.y * 0.3 + 26), "+1 compétence, +2 attributs", 20, Color(Style.TEXTE, a), HORIZONTAL_ALIGNMENT_CENTER)
	elif _tu < 1.6: # ultime
		var a := minf(1.0, _tu * 8.0) * minf(1.0, (1.6 - _tu) * 3.0)
		var c: Color = _ult[1]
		_bandeau(size.y * 0.24 - 46, 66, a, c)
		_txt(Vector2(cx, size.y * 0.24), str(_ult[0]), roundi(lerpf(92, 54, minf(1.0, _tu * 7.0))), Color(c.lightened(0.55), a), HORIZONTAL_ALIGNMENT_CENTER, true)
	elif _ta < 2.4:
		var a2 := minf(1.0, _ta * 6.0) * minf(1.0, (2.4 - _ta) * 3.0)
		_txt(Vector2(cx, size.y * 0.27), _annonce, 34, Color(Style.OR, a2), HORIZONTAL_ALIGNMENT_CENTER, true)
	if _tb < 3.4 and salle.boss != null: # entrée d'un boss
		var a := minf(1.0, _tb * 3.0) * minf(1.0, (3.4 - _tb) * 2.0)
		var c := (salle.boss as Boss).couleur
		_bandeau(size.y * 0.2, 84, a, c)
		_txt(Vector2(cx + (1.0 - minf(1.0, _tb * 3.0)) * 60.0, size.y * 0.2 + 58), _boss, 62, Color(c.lightened(0.6), a), HORIZONTAL_ALIGNMENT_CENTER, true)
