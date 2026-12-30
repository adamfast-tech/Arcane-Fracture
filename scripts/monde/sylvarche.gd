class_name Sylvarche
extends Ennemi
## Le boss du bois, en trois phases. 1 : racines, balayage, pétales. 2 : écorce dure tant que vivent ses trois
## Fleurs-sèves. 3 : les Fractures du sol s'embrasent.

var phase := 1
var ecorce := false
var vulnerable := 0.0
var _suivant := 1.6
var _dernier := ""
var _anim := "repos"
var _ta := 0.0
var _file: Array[Dictionary] = [] ## actions à venir : {t, fait}
var _reveil := 0.0


func tick(dt: float) -> void:
	if not _effets(dt):
		return
	_phase += dt
	_ta += dt
	_reveil += dt
	vulnerable = maxf(0.0, vulnerable - dt)
	if ecorce:
		sp.teinte(Color("9a8f86"), 0.75)
	elif vulnerable > 0.0:
		sp.teinte(Color("ffe08a"), 0.35 + 0.2 * sin(_phase * 14.0))
	_joue_anim()
	var i := 0
	while i < _file.size():
		_file[i]["t"] = float(_file[i]["t"]) - dt
		if float(_file[i]["t"]) <= 0.0:
			var f: Callable = _file[i]["fait"]
			_file.remove_at(i)
			f.call()
			continue
		i += 1
	if vulnerable > 0.0:
		return
	if phase == 1 and pv < pv_max * 0.66:
		_phase2()
	elif phase == 2 and not ecorce and pv < pv_max * 0.36:
		_phase3()
	_suivant -= dt
	if _suivant <= 0.0 and salle.heros.etat != "mort":
		_choisit()


func _joue_anim() -> void:
	match _anim:
		"frappe":
			var k := 0 if _ta < 0.3 else (1 if _ta < 0.75 else (2 if _ta < 1.0 else 3))
			sp.montre("frappe", k)
			if _ta > 1.3:
				_pose("repos")
		"balaye":
			sp.montre("balaye", 0 if _ta < 0.8 else 1)
			if _ta > 1.2:
				_pose("repos")
		"cri":
			sp.montre("cri", int(_ta / 0.07) % 2)
			if _ta > 1.0:
				_pose("repos")
		_:
			sp.montre("repos", int(_phase / 0.17) % 6)


func _pose(a: String) -> void:
	_anim = a
	_ta = 0.0


func _apres(s: float, f: Callable) -> void:
	_file.append({"t": s, "fait": f})


func _choisit() -> void:
	var h := salle.heros.position
	var pres := h.distance_to(position) < 92.0
	var choix: Array[String] = ["racines", "petales", "racines_suivies"]
	if pres:
		choix = ["balayage", "balayage", "racines"]
	if salle.ennemis.size() < 3 and phase != 2:
		choix.append("sbires")
	if phase == 3:
		choix.append_array(["spirale", "fractures", "fractures"])
	choix.erase(_dernier)
	var c: String = choix[randi() % choix.size()]
	_dernier = c
	var vite: float = [1.0, 0.85, 0.72][phase - 1]
	_suivant = 2.3 * vite
	match c:
		"racines":
			_pose("frappe")
			var a := (h - position).angle()
			var n := 3 if phase == 1 else 5
			for i in n:
				_racine(a + (i - (n - 1) / 2) * 0.42, 0.8)
		"racines_suivies":
			_pose("frappe")
			for i in 4 + phase:
				_apres(0.28 * i, _sous_heros)
			_suivant += 0.7
		"balayage":
			_pose("balaye")
			var b := (h - position).angle()
			salle.alerte({"forme": "secteur", "p": position, "a": b, "r": 98.0, "ouv": 2.5, "dur": 0.85, "deg": 18.0, "src": self, "fait": _balaye.bind(b)})
			Son.joue("telegraph", -7.0, 0.7)
		"petales":
			_pose("cri")
			for i in 2 + phase:
				_apres(0.35 + 0.42 * i, _eventail.bind(i))
			_suivant += 0.5
		"sbires":
			_pose("cri")
			Son.joue("roar_tree", -4.0)
			for i in 2 + int(phase == 3):
				salle.invoque(["champignon", "lapin", "feu_follet"][randi() % 3], salle._point_libre(70.0), 0.9)
		"spirale":
			_pose("cri")
			for i in 26:
				_apres(0.3 + 0.07 * i, _spire.bind(i))
			_suivant += 1.4
		"fractures":
			_pose("cri")
			salle.embrase(1.25)
			_suivant += 0.6


func _racine(a: float, dur: float) -> void:
	var o := position + Vector2.from_angle(a) * 30.0
	salle.alerte({"forme": "ligne", "p": o, "a": a, "l": 250.0, "w": 24.0, "dur": dur, "deg": float(d["deg"]), "src": self, "fait": _jaillit.bind(o, a)})
	Son.joue("telegraph", -10.0, 0.9)


func _jaillit(o: Vector2, a: float) -> void:
	salle.tremble(5.0)
	Son.joue("nature_boom", -7.0)
	for i in 9:
		var p := o + Vector2.from_angle(a) * (14.0 + 27.0 * i)
		if Salle.bord(p) < 1.05:
			salle.epine(p, 0.012 * i)


func _sous_heros() -> void:
	var p := salle.heros.position
	salle.alerte({"forme": "cercle", "p": p, "r": 23.0, "dur": 0.72, "deg": 14.0, "src": self, "fait": _bouquet.bind(p)})


func _bouquet(p: Vector2) -> void:
	Son.joue("nature_boom", -11.0, 1.2)
	salle.tremble(2.0)
	for i in 3:
		salle.epine(p + Vector2.from_angle(i * 2.1 + 0.5) * Vector2(11, 7))


func _balaye(a: float) -> void:
	salle.fx.croissant(position - Vector2(0, 6), a, 1.0, 100.0, Color("ff9ad0"), 0.3, 2.6)
	salle.tremble(5.0)
	Son.joue("wave_swoosh", -4.0, 0.8)


func _eventail(i: int) -> void:
	var o := position + Vector2(0, 14)
	var a := (salle.heros.position - o).angle()
	var n := 7 if i % 2 == 0 else 6
	for k in n:
		salle.tir(o, Vector2.from_angle(a + (k - (n - 1) / 2.0) * 0.27) * (96.0 + 8.0 * phase), 9.0, Color("ff7ac8"), 4.5, 4.5)
	Son.joue("shot_hit", -9.0, 0.8)


func _spire(i: int) -> void:
	var o := position + Vector2(0, 10)
	for k in 2:
		salle.tir(o, Vector2.from_angle(i * 0.41 + k * PI) * 88.0, 9.0, Color("c86bff"), 4.0, 5.0)
	if i % 3 == 0:
		Son.joue("shot_hit", -14.0, 1.2)


func _phase2() -> void:
	phase = 2
	ecorce = true
	pv = maxf(pv, pv_max * 0.6)
	_file.clear()
	_pose("cri")
	_suivant = 2.4
	Son.joue("roar_tree", 0.0, 0.8)
	Son.joue("shield_up", -4.0)
	salle.tremble(8.0)
	salle.message.emit("Écorce ! Abats les Fleurs-sèves")
	for i in 3:
		var f := Fleur.new()
		f.salle = salle
		f.position = Salle.CENTRE + ([Vector2(-190, 20), Vector2(190, 20), Vector2(0, 118)][i] as Vector2)
		f.genre = "fleur"
		f.mere = self
		salle.monde.add_child(f)
		salle.ennemis.append(f)
		salle.fxl.halo(f.position, 70, Color(1.0, 0.4, 0.8), 0.6)


func fleur_morte() -> void:
	for e in salle.ennemis:
		if e.genre == "fleur" and e.pv > 0.0:
			return
	ecorce = false
	vulnerable = 5.0
	_file.clear()
	salle.alertes.clear()
	_pose("repos")
	_suivant = 0.6
	Son.joue("barrier_break", 0.0, 0.7)
	salle.tremble(9.0)
	salle.fx.eclats(position - Vector2(0, 40), 50, [Color("9a8f86"), Color("5a3f33"), Color("ffe08a")], 210, 0.9, 260)
	salle.message.emit("L'écorce cède ! Frappe !")


func _phase3() -> void:
	phase = 3
	_file.clear()
	_pose("cri")
	_dernier = "fractures"
	_suivant = 2.6
	Son.joue("roar_tree", 0.0, 0.65)
	salle.tremble(10.0)
	salle.message.emit("Les Fractures s'embrasent !")
	salle.embrase(1.7)


func subit(deg: float, dr: Vector2, recul: float) -> float:
	if ecorce:
		deg *= 0.1
		salle.fx.eclats(position - Vector2(0, 26), 4, [Color("9a8f86"), Color.WHITE], 110, 0.3, 200)
	elif vulnerable > 0.0:
		deg *= 1.5
	# Une phase ne se saute pas.
	if phase == 1:
		pv = maxf(pv, pv_max * 0.5 + deg)
	return super.subit(deg, dr, recul)


func fini() -> void:
	pv = 0.0
	salle.meurt(self)
	Son.joue("tree_fall", 0.0)
	Son.joue("roar_tree", -3.0, 0.6)
	salle.tremble(12.0)
	sp.teinte(Color.WHITE, 0.0)
	for i in 6:
		salle.fxl.halo(position + Vector2(randf_range(-50, 50), randf_range(-110, 0)), 90, Color(1.0, 0.6, 0.95), 0.6 + 0.2 * i)
	salle.fx.eclats(position - Vector2(0, 70), 120, [Color("8ff0a0"), Color("ffe08a"), Color("ff9ae8"), Color.WHITE], 170, 2.2, 30)
	sp.mat.set_shader_parameter("bord", Color("ffe9a0"))
	var tw := create_tween()
	tw.tween_method(sp.dissout, 0.0, 1.0, 2.4)
	tw.parallel().tween_method(_blanchit, eclair, 0.0, 0.3)
	tw.tween_callback(queue_free)
