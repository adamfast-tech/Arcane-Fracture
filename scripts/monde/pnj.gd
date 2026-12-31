class_name Pnj
extends Node2D
## Habitant ou passant : il respire, se tourne vers le héros qui approche, et porte un signe s'il a quelque chose à dire.

var salle: Salle
var id := ""
var image := ""
var sp: Planche
var signe := "" ## "!" : une quête ; "?" : une quête à rendre ; "…" : du neuf
var erre := 0.0 ## rayon de promenade
var _phase := 0.0
var _maison := Vector2.ZERO
var _but := Vector2.ZERO
var _pause := 1.0
var _sens := Vector2.DOWN


func _ready() -> void:
	sp = Planche.de(image)
	if salle.ecl != null and ResourceLoader.exists("res://assets/images/%s_hd_n.png" % image):
		salle.ecl.acteur(sp, image)
	add_child(sp)
	_phase = randf() * 5.0
	_maison = position
	_but = position


func tick(dt: float) -> void:
	_phase += dt
	var u := salle.heros.position - position
	var a := "repos" if sp.a_anim("repos") else "marche"
	if erre > 0.0 and u.length() > 46.0:
		_pause -= dt
		if _pause <= 0.0 and position.distance_to(_but) < 3.0:
			_pause = randf_range(1.0, 4.0)
			_but = _maison + Vector2.from_angle(randf() * TAU) * erre * randf()
		if position.distance_to(_but) > 2.0 and _pause < 1.2:
			_sens = (_but - position).normalized()
			position += _sens * 30.0 * dt
			a = "marche" if sp.a_anim("marche") else a
	elif u.length() < 60.0:
		_sens = u.normalized()
	sp.montre(a, int(_phase / (0.14 if a == "marche" else 0.28)) % maxi(1, sp.nb(a)), Planche.dir_de(_sens))
	if erre <= 0.0 and a == "repos":
		sp.scale.y = 0.5 * (1.0 + 0.012 * sin(_phase * 2.4))
	z_index = 0
	queue_redraw()


func _draw() -> void:
	if signe == "":
		return
	var f := Style.police(true)
	var q := Vector2(-3 if signe != "…" else -5, -46 + roundf(sin(_phase * 3.0) * 2.0))
	draw_string_outline(f, q, signe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 5, Style.ENCRE)
	draw_string(f, q, signe, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Style.OR if signe != "?" else Color("8ff0a0"))
