class_name Boss
extends Ennemi
## Base des boss : actions à retardement, phases, pose tenue, barre de vie, et la défaite à genoux
## quand le héros doit choisir ce qu'il fait du vaincu.

var nom := ""
var phase := 1
var ecorce := false ## presque invulnérable
var vulnerable := 0.0
var seuils: Array[float] = [] ## repères sur la barre de vie
var couleur := Color("d8408a")
var _suivant := 1.6
var _dernier := ""
var _anim := "repos"
var _ta := 0.0
var _file: Array[Dictionary] = [] ## actions à venir : {t, fait}


## Une stèle brisée en route : les Fractures s'embrasent pendant tout le combat.
var _stele := -1.0


func _deroule(dt: float) -> void:
	if _stele < 0.0:
		_stele = 9.0 if Destin.a("stele_brisee") else 1e9
	_stele -= dt
	if _stele <= 0.0:
		_stele = 11.0
		if salle.fracture.is_empty():
			salle.embrase(1.4)
	var i := 0
	while i < _file.size():
		_file[i]["t"] = float(_file[i]["t"]) - dt
		if float(_file[i]["t"]) <= 0.0:
			var f: Callable = _file[i]["fait"]
			_file.remove_at(i)
			f.call()
			continue
		i += 1


func _apres(s: float, f: Callable) -> void:
	_file.append({"t": s, "fait": f})


func _pose(a: String) -> void:
	_anim = a
	_ta = 0.0


## Une attaque au hasard, jamais deux fois la même de suite.
func _tire_au_sort(choix: Array[String]) -> String:
	choix.erase(_dernier)
	_dernier = choix[randi() % choix.size()]
	return _dernier


## Tir en éventail vers le héros.
func _eventail_tirs(n: int, ecart: float, vit: float, deg: float, c: Color, r: float = 4.5, dec: float = 0.0) -> void:
	var a := (salle.heros.position - position).angle() + dec
	for k in n:
		salle.tir(position, Vector2.from_angle(a + (k - (n - 1) / 2.0) * ecart) * vit, deg, c, r, 4.5)


func _couronne(p: Vector2, n: int, vit: float, deg: float, c: Color, dec: float = 0.0) -> void:
	for k in n:
		salle.tir(p, Vector2.from_angle(TAU * k / n + dec) * vit, deg, c, 4.5, 4.0)


func _cercle(p: Vector2, r: float, dur: float, deg: float, c: Color, fait: Callable = Callable()) -> void:
	salle.alerte({"forme": "cercle", "p": p, "r": r, "dur": dur, "deg": deg, "src": self, "c": c, "fait": fait if fait.is_valid() else salle.impact.bind(p, r, c)})


func _ligne(p: Vector2, a: float, l: float, w: float, dur: float, deg: float, c: Color, fait: Callable = Callable()) -> void:
	var d2 := {"forme": "ligne", "p": p, "a": a, "l": l, "w": w, "dur": dur, "deg": deg, "src": self, "c": c}
	if fait.is_valid():
		d2["fait"] = fait
	salle.alerte(d2)


## Vaincu, mais debout ou à genoux : la suite se décide en paroles.
func _a_genoux(cri: String) -> void:
	pv = 0.0
	_file.clear()
	salle.meurt(self)
	Son.joue(cri, -3.0, 0.7)
	salle.tremble(10.0)
	sp.teinte(Color.WHITE, 0.0)
	_blanchit(0.0)
	salle.fx.eclats(position - Vector2(0, 20), 60, [couleur, Color("ffe08a"), Color.WHITE], 180, 1.4, 60)


## Après le choix : il s'efface.
func disparait(c: Color) -> void:
	salle.fxl.halo(position - Vector2(0, 16), 110, c, 0.9)
	salle.fx.eclats(position - Vector2(0, 20), 50, [c, Color.WHITE], 120, 1.6, -30)
	var tw := create_tween()
	tw.tween_method(sp.dissout, 0.0, 1.0, 1.4)
	tw.tween_callback(queue_free)
