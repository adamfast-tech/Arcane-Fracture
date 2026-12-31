class_name Mannequin
extends Ennemi
## Le mannequin de Krag : il encaisse tout et compte les dégâts par seconde.

var bois: Sprite2D
var _somme := 0.0
var _debut := 0.0
var _repos := 9.0
var _bat := 0.0


func _ready() -> void:
	super._ready()
	sp.visible = false


func tick(dt: float) -> void:
	_phase += dt
	_repos += dt
	_bat = maxf(0.0, _bat - dt * 3.0)
	pv = pv_max
	feu = 0.0
	venin = 0.0
	givre = 0.0
	if bois != null:
		bois.rotation = sin(_phase * 26.0) * 0.16 * _bat
	if _repos > 2.0 and _somme > 0.0:
		var s := maxf(0.6, _phase - _debut - 2.0)
		salle.fx.texte(position - Vector2(0, 52), "%d par seconde" % roundi(_somme / s), Style.OR, true)
		_somme = 0.0


func subit(deg: float, _dr: Vector2, _recul: float) -> float:
	if _somme <= 0.0:
		_debut = _phase
	_somme += deg
	_repos = 0.0
	_bat = 1.0
	return deg


func fini() -> void:
	pv = pv_max
