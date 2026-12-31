class_name Commandes
extends Control
## Commandes tactiles : joystick flottant à gauche ; à droite attaque, esquive, deux boutons de sort et le Grimoire.
## Au clavier, les mêmes boutons servent d'indicateurs de recharge avec leur touche. Dessine aussi la roue des runes.

var salle: Salle
var actif := false
var _joy := -1 ## doigt du joystick
var _joy_o := Vector2.ZERO
var _joy_p := Vector2.ZERO
var _doigts: Dictionary = {} ## doigt -> bouton
var _debut: Dictionary = {} ## doigt -> point de départ
var _t := 0.0
const BOUTONS := {
	"attaque": [Vector2(-104, -100), 52.0, "J"], "esquive": [Vector2(-222, -58), 34.0, "Espace"],
	"sort0": [Vector2(-212, -150), 37.0, "K"], "sort1": [Vector2(-116, -212), 37.0, "L"], "grimoire": [Vector2(-312, -112), 27.0, "G"], "ultime": [Vector2(-44, -196), 30.0, "U"],
}
const SORT := {"sort0": 0, "sort1": 1, "grimoire": 2}
const RAYON := 88.0 ## roue : distance des runes au centre


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _echelle() -> float:
	return 1.0 if Entrees.tactile else 0.62


func _centre(b: String) -> Vector2:
	return size + (BOUTONS[b][0] as Vector2) * _echelle()


## Centre de la roue ouverte : le bouton tenu, ramené dans l'écran.
func _centre_roue() -> Vector2:
	var m := RAYON + 34.0
	return _centre(["sort0", "sort1", "grimoire"][salle.heros.gestes.bouton]).clamp(Vector2(m, m), size - Vector2(m, m))


func lache() -> void:
	_joy = -1
	_doigts.clear()
	_debut.clear()
	if salle != null and is_instance_valid(salle) and salle.heros != null:
		salle.heros.gestes.tenu = -1
		salle.heros.gestes.ferme()
	Entrees.vide()


func _input(ev: InputEvent) -> void:
	if not actif:
		return
	if ev is InputEventScreenTouch:
		var p: Vector2 = get_global_transform_with_canvas().affine_inverse() * ev.position
		if ev.pressed:
			if p.x < size.x * 0.45 and p.y > 90.0:
				if _joy < 0:
					_joy = ev.index
					_joy_o = p
					_joy_p = p
			elif salle.heros.gestes.verrou:
				salle.heros.gestes.pointe(p - _centre_roue())
			else:
				var best := ""
				var bd := 1.45
				for b: String in BOUTONS:
					if b == "grimoire" and Jeu.roue != 1:
						continue
					var d := p.distance_to(_centre(b)) / float(BOUTONS[b][1])
					if d < bd:
						bd = d
						best = b
				if best != "":
					_doigts[ev.index] = best
					_debut[ev.index] = p
					if SORT.has(best):
						Entrees.glisse = Vector2.ZERO
						Entrees.sort(SORT[best], true)
					else:
						Entrees.appuie(best)
					if best == "attaque":
						Entrees.attaque_tactile = true
		else:
			if ev.index == _joy:
				_joy = -1
				Entrees.joystick = Vector2.ZERO
			var b2: String = _doigts.get(ev.index, "")
			if b2 == "attaque":
				Entrees.attaque_tactile = false
			elif SORT.has(b2):
				Entrees.sort(SORT[b2], false)
			_doigts.erase(ev.index)
	elif ev is InputEventScreenDrag:
		var p2: Vector2 = get_global_transform_with_canvas().affine_inverse() * ev.position
		if SORT.has(_doigts.get(ev.index, "")):
			Entrees.glisse = p2 - (_debut[ev.index] as Vector2)
		if ev.index != _joy:
			return
		_joy_p = p2
		var v := _joy_p - _joy_o
		if v.length() > 62.0:
			_joy_o = _joy_p - v.normalized() * 62.0
			v = _joy_p - _joy_o
		Entrees.joystick = v / 50.0


func _process(dt: float) -> void:
	_t += dt
	queue_redraw()


func _icone(nom: String, c: Vector2, s: float, col: Color) -> void:
	draw_texture_rect(Icones.tex(nom, 96), Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, col)


func _mot(p: Vector2, s: String, px: int, col: Color) -> void:
	var w := Style.police().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	draw_string_outline(Style.police(), p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 6, Color(Style.ENCRE, col.a))
	draw_string(Style.police(), p - Vector2(w * 0.5, 0), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)


func _draw() -> void:
	if not actif or salle == null or not is_instance_valid(salle):
		return
	var h := salle.heros
	var g := h.gestes
	if Entrees.tactile:
		var o := _joy_o if _joy >= 0 else Vector2(136, size.y - 116)
		var a := 0.5 if _joy >= 0 else 0.25
		draw_circle(o, 58, Color(Style.NUIT, a * 0.7))
		draw_arc(o, 58, 0, TAU, 48, Color(Style.DOUX, a), 2.0, true)
		var q := o + ((_joy_p - _joy_o).limit_length(50.0) if _joy >= 0 else Vector2.ZERO)
		draw_circle(q, 25, Color(Style.TEXTE, a))
	var e := _echelle()
	for b: String in BOUTONS:
		if b == "grimoire" and Jeu.roue != 1:
			continue
		var c := _centre(b)
		var r := float(BOUTONS[b][1]) * e
		var plein := 1.0
		var n := 0
		var ico := "swords"
		var col := Color("ff9a7a")
		match b:
			"esquive":
				ico = "pas_du_vent"
				col = Color("9af0d0")
				plein = 1.0 if h.esquives >= 1.0 else h.esquives
				n = int(h.esquives) if h.max_esquives() > 1 else 0
			"sort0", "sort1":
				var ru := str(Jeu.sorts[SORT[b]])
				ico = str(Jeu.runes[ru]["icone"])
				col = Jeu.runes[ru]["c"]
				plein = 1.0 if h.pret(ru) else 1.0 - float(h.cd[ru]) / h.cd_max(ru)
				n = h.charges_fente if ru == h.el_fente and h.max_fentes() > 1 else 0
			"grimoire":
				ico = "cercle_runique"
				col = Color("c79aff")
			"ultime":
				ico = str(Jeu.cl["icone"])
				col = Color("ffc860")
				plein = Jeu.ult / 100.0
		var tenu: bool = b in _doigts.values() or (SORT.has(b) and g.tenu == int(SORT[b]))
		var f := 0.35 if g.ouverte else 1.0
		draw_circle(c, r, Color(Style.NUIT, (0.62 if not tenu else 0.9) * f))
		if SORT.has(b):
			draw_circle(c, r - 3.0, Color(col, 0.16 * f))
		draw_arc(c, r, 0, TAU, 48, Color(col, 0.35 * f), 2.5, true)
		if plein > 0.0:
			draw_arc(c, r, -PI / 2, -PI / 2 + TAU * plein, 48, Color(col, (0.95 if plein >= 1.0 else 0.6) * f), 3.5, true)
		_icone(ico, c, r * 1.05, Color(Style.TEXTE if plein >= 1.0 else Style.DOUX, (1.0 if plein >= 1.0 else 0.45) * f))
		if b == "ultime" and plein >= 1.0:
			draw_arc(c, r + 5.0 + 3.0 * sin(_t * 5.0), 0, TAU, 48, Color(col, 0.7), 2.5, true)
			draw_circle(c, r, Color(col, 0.16 + 0.1 * sin(_t * 5.0)))
		if SORT.has(b) and g.tenu == SORT[b] and g.charge(): # jauge de charge : trois crans
			var k := clampf(g.t / Gestes.PALIERS[1], 0.0, 1.0)
			var np := g.palier()
			draw_arc(c, r + 8.0, 0, TAU, 48, Color(Style.ENCRE, 0.8), 8.0, true)
			draw_arc(c, r + 8.0, -PI / 2, -PI / 2 + TAU * k, 48, col.lerp(Color.WHITE, 0.25 * np + (0.25 * sin(_t * 24.0) if np == 2 else 0.0)), 5.0, true)
			var am := -PI / 2 + TAU * float(Gestes.PALIERS[0]) / float(Gestes.PALIERS[1])
			draw_line(c + Vector2.from_angle(am) * (r + 3.0), c + Vector2.from_angle(am) * (r + 13.0), Color.WHITE, 2.0)
			_mot(c - Vector2(0, r + 18.0), ["", "Moyen", "Fort"][np], 20 + 4 * np, col.lightened(0.4))
		if n > 1:
			draw_circle(c + Vector2(r, -r) * 0.7, 10, Style.ENCRE)
			draw_string(Style.police(), c + Vector2(r, -r) * 0.7 + Vector2(-4, 6), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Style.TEXTE)
		if not Entrees.tactile:
			_mot(c + Vector2(0, r + 13), str(BOUTONS[b][2]), 14, Color(Style.DOUX, f))
	if g.ouverte:
		_roue(g)


func _roue(g: Gestes) -> void:
	var c := _centre_roue()
	var k := minf(1.0, g.t_roue * 9.0)
	k = 1.0 + 0.18 * sin(k * PI) - (1.0 - k)
	var ray := RAYON * k
	draw_circle(c, ray + 30.0, Color(Style.NUIT, 0.72))
	draw_arc(c, ray + 30.0, 0, TAU, 64, Color("c79aff"), 2.0, true)
	draw_arc(c, ray - 34.0, 0, TAU, 48, Color(Color("c79aff"), 0.5), 1.5, true)
	for i in 24:
		var u := Vector2.from_angle(TAU * i / 24.0 + _t * 0.25)
		draw_line(c + u * (ray + 24.0), c + u * (ray + (30.0 if i % 3 else 36.0)), Color(Color("c79aff"), 0.8), 1.5)
	for i in 4:
		var r: Dictionary = Jeu.runes[Jeu.roue_runes()[i]]
		var a := -PI * 0.5 + i * PI * 0.5
		var p := c + Vector2.from_angle(a) * ray * 0.78
		var vu := g.choix == i
		var col: Color = r["c"]
		if vu:
			var pts := PackedVector2Array([c])
			for j in 13:
				pts.append(c + Vector2.from_angle(a - PI * 0.25 + PI * 0.5 * j / 12.0) * (ray + 28.0))
			draw_colored_polygon(pts, Color(col, 0.30))
		var pret := salle.heros.pret(Jeu.roue_runes()[i])
		draw_circle(p, 27.0 if vu else 22.0, Color(Style.NUIT, 0.95))
		draw_circle(p, 25.0 if vu else 20.0, Color(col, 0.42 if vu else 0.2))
		draw_arc(p, 27.0 if vu else 22.0, 0, TAU, 40, Color(col, 1.0 if pret else 0.4), 3.0, true)
		_icone(str(r["icone"]), p, 32.0 if vu else 25.0, Color(1, 1, 1, 1.0 if pret else 0.4))
		if Jeu.sorts.has(Jeu.roue_runes()[i]):
			draw_circle(p + Vector2(17, -17), 5.0, Style.OR)
	if g.choix >= 0:
		var r2: Dictionary = Jeu.runes[Jeu.roue_runes()[g.choix]]
		_mot(c - Vector2(0, RAYON + 44.0), str(r2["nom"]), 24, (r2["c"] as Color).lightened(0.35))
