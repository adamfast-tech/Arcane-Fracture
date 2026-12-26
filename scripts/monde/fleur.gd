class_name Fleur
extends Ennemi
## Fleur-sève : immobile, elle nourrit l'écorce de la Sylvarche et la soigne.

var mere: Sylvarche


func tick(dt: float) -> void:
	if not _effets(dt):
		return
	_phase += dt
	sp.montre("marche", int(_phase / 0.2) % 4)
	t += dt
	if t > 2.0 and mere != null and is_instance_valid(mere):
		t = 0.0
		mere.pv = minf(mere.pv_max * 0.66, mere.pv + 9.0)
		salle.fxl.trait_(position - Vector2(0, 20), mere.position - Vector2(0, 40), Color("ff9ad0"), 0.5, 3.0)


func fini() -> void:
	super.fini()
	if mere != null and is_instance_valid(mere) and mere.pv > 0.0:
		mere.fleur_morte()
