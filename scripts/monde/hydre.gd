class_name Hydre
extends Boss
## Trois têtes hors de l'eau, un seul souffle de vie. Une tête abattue replonge puis repousse ; brûlée, elle
## tarde deux fois plus. Les trois à terre : le cœur affleure et tout le corps devient vulnérable.

const EAU := Color("60e0f0")
const VASE := Color("a8e05a")
var tetes: Array[HydreTete] = []
var coeur := 0.0


func _ready() -> void:
	super._ready()
	nom = "L'Hydre des Brumes"
	seuils = [0.33, 0.66]
	couleur = Color("30a8c8")
	sp.visible = false
	position = Salle.CENTRE + Vector2(0, -150)
	for i in 3:
		var t2 := HydreTete.new()
		t2.salle = salle
		t2.genre = "hydre_tete"
		t2.mere = self
		t2.rang = i
		t2.position = position + Vector2((i - 1) * 110.0, 62.0 if i == 1 else 34.0)
		tetes.append(t2)
		salle.monde.add_child(t2)
		salle.ennemis.append(t2)


func tick(dt: float) -> void:
	_phase += dt
	_deroule(dt)
	coeur = maxf(0.0, coeur - dt)
	if phase == 1 and pv < pv_max * 0.66:
		_change(2, "Le marais monte !")
	elif phase == 2 and pv < pv_max * 0.33:
		_change(3, "La brume hurle !")
	if coeur > 0.0:
		return
	_suivant -= dt
	if _suivant > 0.0 or salle.heros.etat == "mort":
		return
	var pretes: Array[HydreTete] = []
	for t2 in tetes:
		if t2.libre():
			pretes.append(t2)
	if pretes.is_empty():
		_suivant = 0.4
		return
	pretes.shuffle()
	var choix: Array[String] = ["morsure", "crachat", "souffle"]
	if pretes.size() >= 2:
		choix.append_array(["morsures", "vagues"])
	if phase >= 2:
		choix.append("plongeon")
	_suivant = [2.1, 1.75, 1.4][phase - 1]
	match _tire_au_sort(choix):
		"morsure":
			pretes[0].mord(salle.heros.position, 0.75)
		"morsures":
			for i in pretes.size():
				_apres(0.42 * i, func() -> void:
					if pretes[i].libre():
						pretes[i].mord(salle.heros.position, 0.7))
			_suivant += 1.0
		"crachat":
			for i in mini(pretes.size(), phase):
				pretes[i].crache(phase)
		"souffle":
			pretes[0].souffle()
			_suivant += 0.8
		"vagues":
			_vagues_eau()
			_suivant += 1.2
		"plongeon":
			pretes[0].plonge(phase)
			_suivant += 1.4


## Des lames d'eau traversent l'arène ; une bande sur deux reste sèche, puis on inverse.
func _vagues_eau() -> void:
	Son.joue("roar_small", -4.0, 0.5)
	for t2 in tetes:
		if t2.libre():
			t2.crie()
	for vague in 2:
		_apres(0.1 + 1.05 * vague, func() -> void:
			for k in 5:
				var y := Salle.CENTRE.y - 128.0 + (k * 2 + vague) * 32.0
				_ligne(Vector2(Salle.CENTRE.x - 300.0, y), 0.0, 600.0, 26.0, 0.95, 15.0, EAU, _lame.bind(y)))


func _lame(y: float) -> void:
	Son.joue("wave_swoosh", -12.0, 1.1)
	for i in 12:
		var q := Vector2(Salle.CENTRE.x - 270.0 + 49.0 * i, y)
		if Salle.bord(q) < 1.05:
			salle.fxl.trait_(q - Vector2(24, 4), q + Vector2(24, -4), EAU, 0.3, 9.0)
			salle.fx.eclats(q, 3, [EAU, Color.WHITE], 90, 0.45, 240, -PI / 2, 0.8)


func _change(n: int, t2: String) -> void:
	phase = n
	_suivant = 1.8
	Son.joue("roar_stag", 0.0, 0.5)
	salle.tremble(10.0)
	salle.message.emit(t2)
	for i in 3 + n:
		salle.flaque(salle._point_libre(40.0), 26.0 + 4.0 * n, 12.0, 8.0, VASE)
	if n == 3:
		salle.embrase(1.8)


## Une tête encaisse : la bête entière saigne.
func blesse(deg: float) -> void:
	pv -= deg
	if phase == 1:
		pv = maxf(pv, pv_max * 0.5)
	if pv <= 0.0:
		pv = 0.0
		_meurt()


func tete_tombee() -> void:
	for t2 in tetes:
		if t2.etat != "coule":
			return
	coeur = 5.0
	vulnerable = 5.0
	_suivant = 5.6
	salle.alertes.clear()
	salle.message.emit("Le cœur affleure ! Frappe !")
	Son.joue("barrier_break", 0.0, 0.6)
	for t2 in tetes:
		t2.echoue()


func _meurt() -> void:
	for t2 in tetes:
		if is_instance_valid(t2) and t2.pv > 0.0:
			t2.sombre()
	_file.clear()
	salle.meurt(self)
	Son.joue("roar_stag", 0.0, 0.42)
	salle.tremble(12.0)
	for i in 8:
		salle.fxl.halo(position + Vector2(randf_range(-150, 150), randf_range(-10, 90)), 90, Color(0.4, 0.95, 1.0), 0.6 + 0.2 * i)
	salle.fx.eclats(position + Vector2(0, 30), 120, [EAU, Color("ffe08a"), Color.WHITE], 190, 2.0, 60)


func fini() -> void:
	pass
