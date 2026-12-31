class_name HydreTete
extends Ennemi
## Une tête de l'Hydre au bout de son cou. Son point au sol (position) sert de cible ; elle flotte au-dessus.

const ANNEAUX := 9
var mere: Hydre
var rang := 0
var vie := 700.0 ## avant de replonger
var _cou: Array[Planche] = []
var _z := 46.0
var _vz := 46.0 ## hauteur voulue
var _base := Vector2.ZERO
var _dur := 0.0
var _an := 0.0


func _ready() -> void:
	super._ready()
	vie = pv_max
	_base = position
	for i in ANNEAUX:
		var a := Planche.de("hydre_cou")
		a.show_behind_parent = true
		if salle.ecl != null:
			salle.ecl.acteur(a, "hydre_cou")
		_cou.append(a)
		add_child(a)
	_etat("repos")


func libre() -> bool:
	return pv > 0.0 and etat == "repos"


func tick(dt: float) -> void:
	if not _effets(dt):
		return
	if pv < pv_max and mere.pv > 0.0: # feu et poison : la bête entière saigne
		mere.blesse(pv_max - pv)
		pv = pv_max
	_phase += dt
	t += dt
	var h := salle.heros.position
	var but := _base + Vector2(sin(_phase * 0.8 + rang * 2.0) * 22.0, cos(_phase * 0.6 + rang) * 10.0)
	_vz = 40.0 + 6.0 * sin(_phase * 1.7 + rang)
	var vit := 3.0
	match etat:
		"repos":
			sens = (h - position).normalized()
			sp.montre("repos", int(_phase / 0.5) % 2, Planche.dir_de(sens))
		"mord_arme":
			sens = (_but - position).normalized()
			sp.montre("charge", int(t / _dur * 2.0), Planche.dir_de(sens))
			but = _base - sens * 14.0
			_vz = 66.0
			if t > _dur - 0.16:
				_etat("mord")
		"mord":
			sp.montre("gueule", 0, Planche.dir_de(sens))
			but = _but - sens * 16.0
			_vz = 8.0
			vit = 17.0
			if t > 1.35: # la tête reste au sol : le moment de frapper
				_etat("repos")
		"crache":
			sens = (h - position).normalized()
			sp.montre("charge" if t < 0.5 else "gueule", int(t / 0.26), Planche.dir_de(sens))
			if t > 1.0 + 0.24 * _dur:
				_etat("repos")
		"souffle":
			sp.montre("charge" if t < 0.8 else "gueule", int(t / 0.4), Planche.dir_de(sens))
			but = _base - sens * 8.0
			_vz = 22.0
			if t > 0.8:
				_an -= dt
				if _an <= 0.0:
					_an = 0.03
					var a := sens.angle() + randf_range(-0.42, 0.42)
					salle.fxl.trait_(position + sens * 20.0 - Vector2(0, 16), position + Vector2.from_angle(a) * 220.0 - Vector2(0, 6), Color("8ff0ff"), 0.18, 12.0)
			if t > 1.7:
				_etat("repos")
		"plonge":
			_vz = -40.0
			but = position
			if t > 0.7:
				if _n > 0:
					_n -= 1
					_but = salle.borne(h, r)
					position = _but
					_etat("surgit")
					_dur = 0.8
					mere._cercle(_but, 34.0, _dur, float(d["deg"]), Hydre.EAU)
				else:
					position = _base
					_etat("repos")
		"surgit":
			but = _but
			_vz = -40.0 if t < _dur else 20.0
			vit = 14.0
			sp.montre("gueule", 0, 0)
			if t > _dur + 0.75:
				_etat("plonge")
		"coule":
			_vz = -60.0
			but = _base
			if t > _dur and mere.coeur <= 0.0:
				vie = pv_max * (0.75 if mere.phase < 3 else 0.6)
				salle.fx.eclats(position, 16, [Hydre.EAU, Color.WHITE], 130, 0.6, 240, -PI / 2, 0.9)
				Son.joue("roar_small", -8.0, 0.6)
				_etat("repos")
		"echoue":
			_vz = 6.0
			but = Salle.CENTRE + Vector2((rang - 1) * 92.0, -34.0)
			sp.montre("repos", 0, rang + 7)
			sp.teinte(Color("ffe08a"), 0.35 + 0.2 * sin(_phase * 14.0))
			if mere.coeur <= 0.0:
				vie = pv_max * 0.8
				_etat("repos")
		"mort":
			_vz = -70.0
	position = position.lerp(but, 1.0 - exp(-dt * vit))
	_z = lerpf(_z, _vz, 1.0 - exp(-dt * maxf(vit, 5.0)))
	_dessine_cou()


func _dessine_cou() -> void:
	var sous := clampf((-_z) / 40.0, 0.0, 1.0)
	sp.position.y = -_z
	sp.modulate.a = 1.0 - sous
	var pied := mere.position + Vector2((rang - 1) * 46.0, -6.0) - position
	if etat in ["surgit", "plonge"] and _but != Vector2.ZERO and position.distance_to(_base) > 40.0:
		pied = Vector2(0, -4)
	var tete := Vector2(0, -_z - 14.0) - Vector2(sens.x * 9.0, sens.y * 3.0)
	for i in ANNEAUX:
		var k := (i + 0.5) / ANNEAUX
		var q := pied.lerp(tete, k)
		q.y -= sin(k * PI) * (34.0 if etat != "mord" else 16.0) + sin(_phase * 2.0 + k * 4.0 + rang) * 2.0
		_cou[i].position = q + Vector2(0, 7)
		_cou[i].scale = Vector2(0.5, 0.5) * (1.25 - 0.45 * k)
		_cou[i].modulate.a = 1.0 - sous
		_cou[i].mat.set_shader_parameter("eclair", minf(0.8, eclair))


func mord(p: Vector2, dur: float) -> void:
	_but = salle.borne(p, 10.0)
	_dur = dur
	_etat("mord_arme")
	mere._cercle(_but, 34.0, dur, float(d["deg"]) + 3.0, Color("ff5a8a"))
	Son.joue("roar_small", -7.0, 0.7)


func crache(n: int) -> void:
	_dur = n
	_etat("crache")
	for i in 1 + n:
		mere._apres(0.55 + 0.24 * i, func() -> void:
			if etat != "crache":
				return
			if i % 2 == 0:
				var a := (salle.heros.position - position).angle()
				for k in 5:
					salle.tir(position, Vector2.from_angle(a + (k - 2) * 0.24) * 108.0, 11.0, Hydre.EAU, 5.0, 4.0)
				Son.joue("shot_hit", -9.0, 0.7)
			else:
				salle.lance_fiole(position, salle.heros.position, 0.8, self, 12.0))


func souffle() -> void:
	sens = (salle.heros.position - position).normalized()
	_etat("souffle")
	salle.alerte({"forme": "secteur", "p": position, "a": sens.angle(), "r": 230.0, "ouv": 0.95, "dur": 0.85, "deg": 18.0, "src": self, "c": Hydre.EAU, "fait": _jet.bind(sens.angle())})
	Son.joue("telegraph", -7.0, 0.7)


func _jet(a: float) -> void:
	Son.joue("wave_swoosh", -3.0, 0.7)
	salle.tremble(5.0)
	for i in 3:
		salle.flaque(salle.borne(position + Vector2.from_angle(a + (i - 1) * 0.3) * (90.0 + 40.0 * i), 8.0), 22.0, 4.5, 8.0, Color("50b8d8"))


func plonge(n: int) -> void:
	_n = 1 + n
	_etat("plonge")
	salle.fx.eclats(position, 18, [Hydre.EAU, Color.WHITE], 140, 0.6, 260, -PI / 2, 0.9)


func crie() -> void:
	_dur = 1.0
	_etat("crache")


func echoue() -> void:
	_etat("echoue")


func sombre() -> void:
	pv = 0.0
	salle.ennemis.erase(self)
	_etat("mort")
	var tw := create_tween()
	tw.tween_method(sp.dissout, 0.0, 1.0, 1.6)
	for a in _cou:
		tw.parallel().tween_method(a.dissout, 0.0, 1.0, 1.4)
	tw.tween_callback(queue_free)


func subit(deg: float, _dr: Vector2, _recul: float) -> float:
	eclair = 1.0
	if etat in ["coule", "plonge", "mort"]:
		return 0.0
	if etat == "echoue":
		deg *= 1.35
	mere.blesse(deg)
	pv = pv_max # sa vie propre ne compte pas : voir « vie »
	if mere.pv <= 0.0 or etat == "echoue":
		return deg
	vie -= deg
	if vie <= 0.0:
		_dur = 16.0 if feu > 0.0 else 8.0
		salle.message.emit("Cautérisée !" if feu > 0.0 else "Une tête sombre !")
		feu = 0.0
		_etat("coule")
		salle.fx.eclats(position - Vector2(0, 20), 26, [Hydre.EAU, Color("ff5a8a"), Color.WHITE], 160, 0.7, 240)
		Son.joue("mort_2", -2.0, 0.6)
		mere.tete_tombee()
	return deg


func fini() -> void: # le feu, le poison : la bête saigne, la tête ne meurt pas seule
	if mere.pv > 0.0:
		pv = pv_max
		return
