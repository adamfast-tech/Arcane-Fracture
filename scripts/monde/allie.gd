class_name Allie
extends Node2D
## Compagnon invoqué : squelette, loup… Il court vers l'ennemi le plus proche, frappe, et se dissipe au bout de son temps.

const GENRES := {
	"squelette": {"vit": 96.0, "deg": 8.0, "cad": 0.75, "r": 7.0, "c": Color("c890ff"), "el": "ombre"},
	"loup": {"vit": 158.0, "deg": 9.0, "cad": 0.62, "r": 8.0, "c": Color("a8e88a"), "el": "nature"},
}
var salle: Salle
var genre := "squelette"
var g: Dictionary = {}
var sp: Planche
var reste := 12.0
var sens := Vector2.DOWN
var _cd := 0.3
var _phase := 0.0
var _coup := 0.0


func _ready() -> void:
	g = GENRES[genre]
	sp = Planche.de(genre if ResourceLoader.exists("res://assets/images/%s_hd.png" % genre) else "heros")
	if salle.ecl != null and sp.m.has("images") and ResourceLoader.exists("res://assets/images/%s_hd_n.png" % genre):
		salle.ecl.acteur(sp, genre)
	add_child(sp)
	_phase = randf() * 3.0
	salle.fx.eclats(position, 10, [Color("6e5e52"), g["c"]], 100, 0.5, 200)
	salle.fxl.halo(position - Vector2(0, 8), 46, g["c"], 0.35)


func tick(dt: float) -> bool:
	reste -= dt
	_cd -= dt
	_coup = maxf(0.0, _coup - dt)
	_phase += dt
	if reste <= 0.0:
		salle.fxl.halo(position - Vector2(0, 8), 34, g["c"], 0.3)
		salle.fx.eclats(position - Vector2(0, 8), 10, [g["c"], Color.WHITE], 80, 0.5, 60)
		return false
	var e := salle.vise(position, Vector2.ZERO, 400.0)
	var but := e.position if e != null else salle.heros.position - salle.heros.sens * 26.0
	var v := but - position
	var l := v.length()
	var arret := e.r + 13.0 if e != null else 24.0
	if l > arret:
		sens = v / l
		position = salle.borne(position + sens * float(g["vit"]) * dt * (1.0 if e != null else minf(1.0, l / 60.0)), 6.0)
		for a in salle.allies: # ils ne se marchent pas dessus
			if a != self and a.position.distance_to(position) < 12.0:
				position += (position - a.position + Vector2(0.01, 0)).normalized() * 40.0 * dt
		_montre("course", 0.085)
	else:
		sens = v.normalized() if l > 1.0 else sens
		if e != null and _cd <= 0.0:
			_cd = float(g["cad"])
			_coup = 0.26
			salle.fx.croissant(position + sens * 6.0 - Vector2(0, 8), sens.angle(), 1.0, 22.0, (g["c"] as Color).lightened(0.4), 0.18, 2.4)
			var o := Formes.effet(str(g["el"]), 0.5)
			o.merge({"allie": true, "doux": true})
			salle.heros.frappe(e, float(g["deg"]), sens, 34.0, o)
		if _coup > 0.0:
			sp.montre("taille" if sp.a_anim("taille") else ("bond" if sp.a_anim("bond") else "taille1"), int((0.26 - _coup) / 0.09), Planche.dir_de(sens))
		else:
			_montre("repos", 0.25)
	return true


func _montre(a: String, pas: float) -> void:
	if not sp.a_anim(a): # les bêtes n'ont que la marche ; à l'arrêt, sa première image
		sp.montre("marche", int(_phase / pas) % maxi(1, sp.nb("marche")) if a == "course" else 0, Planche.dir_de(sens))
		return
	sp.montre(a, int(_phase / pas) % maxi(1, sp.nb(a)), Planche.dir_de(sens))
