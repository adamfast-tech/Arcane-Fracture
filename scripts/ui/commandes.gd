class_name Commandes
extends Control
## Commandes tactiles : joystick flottant à gauche, quatre boutons à droite. Au clavier, les mêmes boutons servent
## d'indicateurs de recharge avec leur touche.

var salle: Salle
var actif := false
var _joy := -1 ## doigt du joystick
var _joy_o := Vector2.ZERO
var _joy_p := Vector2.ZERO
var _doigts: Dictionary = {} ## doigt -> bouton
const BOUTONS := {
	"attaque": [Vector2(-104, -100), 52.0, "swords", "J"], "esquive": [Vector2(-218, -62), 34.0, "pas_du_vent", "Espace"],
	"fente": [Vector2(-206, -152), 34.0, "fente", "K"], "moulinet": [Vector2(-116, -206), 34.0, "moulinet", "L"],
}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _echelle() -> float:
	return 1.0 if Entrees.tactile else 0.62


func _centre(b: String) -> Vector2:
	return size + (BOUTONS[b][0] as Vector2) * _echelle()


func lache() -> void:
	_joy = -1
	_doigts.clear()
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
			else:
				var best := ""
				var bd := 1.45
				for b: String in BOUTONS:
					var d := p.distance_to(_centre(b)) / float(BOUTONS[b][1])
					if d < bd:
						bd = d
						best = b
				if best != "":
					_doigts[ev.index] = best
					Entrees.appuie(best)
					if best == "attaque":
						Entrees.attaque_tactile = true
		else:
			if ev.index == _joy:
				_joy = -1
				Entrees.joystick = Vector2.ZERO
			if _doigts.get(ev.index, "") == "attaque":
				Entrees.attaque_tactile = false
			_doigts.erase(ev.index)
	elif ev is InputEventScreenDrag and ev.index == _joy:
		_joy_p = get_global_transform_with_canvas().affine_inverse() * ev.position
		var v := _joy_p - _joy_o
		if v.length() > 62.0:
			_joy_o = _joy_p - v.normalized() * 62.0
			v = _joy_p - _joy_o
		Entrees.joystick = v / 50.0


func _process(_dt: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not actif or salle == null or not is_instance_valid(salle):
		return
	var h := salle.heros
	if Entrees.tactile:
		var o := _joy_o if _joy >= 0 else Vector2(136, size.y - 116)
		var a := 0.5 if _joy >= 0 else 0.25
		draw_circle(o, 58, Color(Style.NUIT, a * 0.7))
		draw_arc(o, 58, 0, TAU, 48, Color(Style.DOUX, a), 2.0, true)
		var q := o + ((_joy_p - _joy_o).limit_length(50.0) if _joy >= 0 else Vector2.ZERO)
		draw_circle(q, 25, Color(Style.TEXTE, a))
	var e := _echelle()
	for b: String in BOUTONS:
		var c := _centre(b)
		var r := float(BOUTONS[b][1]) * e
		var plein := 1.0
		var n := 0
		match b:
			"esquive":
				plein = 1.0 if h.esquives >= 1.0 else h.esquives
				n = int(h.esquives) if h.max_esquives() > 1 else 0
			"fente":
				plein = 1.0 if h.charges_fente > 0 else 1.0 - float(h.cd["fente"]) / 4.0
				n = h.charges_fente if h.max_fentes() > 1 else 0
			"moulinet":
				plein = 1.0 - float(h.cd["moulinet"]) / h.cd_moulinet()
		var tenu := b in _doigts.values()
		var col := Color("ff9a7a") if b == "attaque" else (Color("9af0d0") if b == "esquive" else Style.VIOLET)
		draw_circle(c, r, Color(Style.NUIT, 0.62 if not tenu else 0.9))
		draw_arc(c, r, 0, TAU, 48, Color(col, 0.35), 2.5, true)
		if plein > 0.0:
			draw_arc(c, r, -PI / 2, -PI / 2 + TAU * plein, 48, Color(col, 0.95 if plein >= 1.0 else 0.6), 3.5, true)
		var s := r * 1.05
		draw_texture_rect(Icones.tex(str(BOUTONS[b][2]), 96), Rect2(c - Vector2(s, s) * 0.5, Vector2(s, s)), false, Color(Style.TEXTE if plein >= 1.0 else Style.DOUX, 1.0 if plein >= 1.0 else 0.45))
		if n > 1:
			draw_circle(c + Vector2(r, -r) * 0.7, 10, Style.ENCRE)
			draw_string(Style.police(), c + Vector2(r, -r) * 0.7 + Vector2(-4, 6), str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Style.TEXTE)
		if not Entrees.tactile:
			var t := str(BOUTONS[b][3])
			var w := Style.police().get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x
			draw_string_outline(Style.police(), c + Vector2(-w * 0.5, r + 13), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 5, Style.ENCRE)
			draw_string(Style.police(), c + Vector2(-w * 0.5, r + 13), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Style.DOUX)
