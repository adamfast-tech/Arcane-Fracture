class_name Salle
extends Node2D
## Une salle du bois : décor tiré au hasard, vagues d'ennemis, projectiles, zones d'alerte, récompense, portails.
## Tout avance par tick() : pause, arrêt sur image et ralenti sont gérés ici.

signal cristal_touche(rang_min: int, combien: int)
signal portail_pris(genre: String)
signal heros_mort
const FLAQUE := preload("res://assets/images/flaque.png") ## gardée ici : une image chargée le temps d'un dessin est libérée avant l'affichage

signal boss_vaincu
signal interagit(lieu: Dictionary) ## le joueur parle à quelqu'un ou touche quelque chose
signal videe ## plus un ennemi : la récompense apparaît
signal voix(qui: String, texte: String) ## une réplique qui n'arrête pas le combat
signal message(texte: String)
signal onde(p: Vector2, force: float, c: Color) ## onde de choc à l'écran
signal fusion(nom: String, a: String, b: String)
signal ultime(nom: String, c: Color)

const TAILLE := Vector2(880, 600)
const CENTRE := Vector2(440, 300)
const RX := 288.0
const RY := 172.0
const VIOLET := Color("c86bff")

var heros: Heros
var ennemis: Array[Ennemi] = []
var boss: Ennemi = null
var allies: Array[Allie] = []
var region: Dictionary = {}
var paisible := false ## village, halte, rencontre : pas de combat
var lieux: Array[Dictionary] = [] ## ce avec quoi on peut parler ou agir : {p, r, nom, id, verbe}
var proche: Dictionary = {} ## le lieu à portée de main
var gens: Array[Pnj] = []
var flaques: Array[Dictionary] = [] ## zones nocives : {p, r, t, dur, deg, c}
var fioles: Array[Dictionary] = []
var colere := false ## les poules
var vitrine := false ## écran titre : la caméra se promène
var vaincu: Boss = null ## le boss à terre, en attendant la décision du héros
var coups_recus := 0 ## depuis l'entrée dans la salle
var tirs: Array[Dictionary] = []
var butins := Butins.new() ## cœurs et plaques au sol
var alertes: Array[Dictionary] = []
var obstacles: Array[Dictionary] = []
var fx: Effets
var fxl: Effets
var bas: Node2D
var monde: Node2D
var sorts: Sorts
var ecl: Eclairage = null
var fond: Sprite2D
var loupe := 1.0
var _sombre := 0.0 ## le monde s'assombrit, la magie reste vive
var _sombre_t := 0.0
var _brul: Array[Dictionary] = [] ## traces de brûlure
var lueur: Sprite2D
var cam: Camera2D
var lueur_img: Image

var vagues: Array = []
var _attente: Array[Dictionary] = [] ## ennemis en train d'apparaître
var _entre := 0.8
var finie := false
var recompense: Dictionary = {} ## cristal ou source : {p, type, sp, pris}
var portails: Array[Dictionary] = []
var fige := false ## dialogue, choix : le monde s'arrête, les effets continuent
var temps := 0.0
var arret := 0.0 ## arrêt sur image
var lent := 0.0 ## ralenti (temps réel restant)
var secousse := 0.0 ## ce qu'il en reste, en pixels ; voir force_secousse()
var _crete := 1.0 ## force au départ de la secousse en cours
var _axe := Vector2.ZERO ## sens du coup qui l'a lancée ; nul : dans tous les sens
var _sec_t := 0.0 ## heure du coup
var cam_pos := CENTRE
var cam_vue := CENTRE ## cam_pos avec la secousse, avant l'arrondi au pixel
var fracture := {} ## embrasement des fractures : {t, dur}
var _vue := Vector2(480, 270)
var _halos: Array[Dictionary] = []
var _lucioles: Array[Dictionary] = []
var _braise := 0.0
var _epines: Array[Dictionary] = []
var rng: RandomNumberGenerator


func _ready() -> void:
	rng = Jeu.rng
	region = Jeu.region()
	butins.salle = self
	paisible = Jeu.genre in ["village", "halte", "rencontre"]
	var boss_ici := Jeu.genre in ["boss", "poules"]
	var i := int(region["sol_boss"]) if boss_ici else int(region["sols"][rng.randi() % (region["sols"] as Array).size()])
	var fin := Jeu.hd or i > 3
	var sfx := "_hd" if fin else ""
	var ech := Vector2(0.5, 0.5) if fin else Vector2.ONE
	var sol := Sprite2D.new()
	fond = sol
	sol.scale = ech
	sol.texture = load("res://assets/images/sol_%d%s.png" % [i, sfx])
	sol.centered = false
	add_child(sol)
	if not boss_ici and rng.randf() < 0.5:
		sol.flip_h = true
	lueur = Sprite2D.new()
	lueur.scale = ech
	lueur.texture = load("res://assets/images/sol_%d_lueur%s.png" % [i, sfx])
	lueur.centered = false
	lueur.flip_h = sol.flip_h
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	var coule := ShaderMaterial.new()
	coule.shader = load("res://shaders/fracture.gdshader")
	coule.set_shader_parameter("bruit", load("res://assets/images/bruit.png"))
	lueur.material = coule
	add_child(lueur)
	lueur_img = (load("res://assets/images/sol_%d_lueur.png" % i) as Texture2D).get_image()
	if lueur_img.is_compressed():
		lueur_img.decompress()
	if Jeu.lumiere:
		ecl = Eclairage.new(self, i, sol.flip_h)
		for n: Node2D in [ecl.reflets, ecl.fixes, ecl.ombres]:
			add_child(n)
	bas = Node2D.new()
	bas.draw.connect(_dessine_bas)
	add_child(bas)
	sorts = Sorts.new()
	sorts.salle = self
	add_child(sorts.sol)
	monde = Node2D.new()
	monde.y_sort_enabled = true
	add_child(monde)
	if ecl != null:
		add_child(ecl.brume)
	var lum := Node2D.new()
	lum.material = add
	lum.draw.connect(_dessine_lum.bind(lum))
	lum.name = "Lum"
	add_child(lum)
	add_child(sorts.matiere)
	fxl = Effets.new(true)
	add_child(fxl)
	add_child(sorts)
	fx = Effets.new()
	fx.police = load("res://assets/polices/Jersey10-Regular.ttf")
	fx.police.antialiasing = TextServer.FONT_ANTIALIASING_NONE
	add_child(fx)
	cam = Camera2D.new()
	add_child(cam)
	cam.make_current()
	_plante(boss_ici)
	heros = Heros.new()
	heros.salle = self
	heros.position = CENTRE + Vector2(0, RY - 26)
	monde.add_child(heros)
	cam_pos = heros.position
	for k in 26:
		_lucioles.append({"p": Vector2(randf() * TAILLE.x, randf() * TAILLE.y), "f": randf() * TAU, "v": randf_range(0.4, 1.1), "c": Color(str(region["lucioles"][k % 3]))})
	_prepare(boss_ici)
	cam_pos = heros.position


# ---------------------------------------------------------------- décor

func _prop(nom: String, p: Vector2, r: float = 0.0, miroir: bool = false) -> Sprite2D:
	var fin := Jeu.hd or not _decor().has(nom)
	var md: Array = _decor()[nom] if not fin or Jeu.hd else _decor_fin()[nom]
	var s := Sprite2D.new()
	s.texture = load("res://assets/images/decor_%s%s.png" % [nom, "_hd" if fin else ""])
	if fin:
		s.scale = Vector2(0.5, 0.5)
	s.centered = false
	s.offset = Vector2(-int(md[2]), -int(md[3]))
	if miroir:
		s.flip_h = true
		s.offset.x = -(int(md[0]) - int(md[2]))
	s.position = p.round()
	monde.add_child(s)
	if ecl != null:
		ecl.decor(s, nom)
	if r > 0.0:
		obstacles.append({"p": p, "r": r})
	match nom:
		"lumignon_0":
			_halos.append({"p": p - Vector2(0, 16), "r": 54.0, "c": Color(0.16, 0.5, 0.56, 0.5)})
		"lumignon_1":
			_halos.append({"p": p - Vector2(0, 16), "r": 54.0, "c": Color(0.42, 0.18, 0.6, 0.5)})
		"stele":
			_halos.append({"p": p - Vector2(0, 16), "r": 34.0, "c": Color(0.12, 0.45, 0.42, 0.45)})
		_:
			if LUEURS.has(nom):
				var l: Array = LUEURS[nom]
				_halos.append({"p": p - Vector2(0, float(l[1])), "r": float(l[0]), "c": l[2]})
	return s


## Braises violettes qui montent des Fractures, plus nombreuses quand elles s'embrasent.
func _fume(dt: float) -> void:
	_braise -= dt * (1.0 if fracture.is_empty() else 6.0)
	if _braise > 0.0:
		return
	_braise = 0.16
	for essai in 12:
		var p := cam.position + Vector2(randf_range(-240, 240), randf_range(-135, 135))
		if _dans_faille(p):
			fxl.eclats(p, 1, [Color("c79aff"), Color("8a44e8"), Color("f0d8ff")], 14, 1.5, -34, -PI / 2, 0.5)
			return


static var _dec: Dictionary = {}
static var _dec_fin: Dictionary = {}
static func _decor_fin() -> Dictionary:
	if _dec_fin.is_empty():
		_dec_fin = Jeu._json("res://data/decor_hd.json")
	return _dec_fin


## Décors qui éclairent : rayon, hauteur, couleur.
const LUEURS := {
	"brasero": [70.0, 16.0, Color(0.62, 0.34, 0.10, 0.55)], "totem": [34.0, 20.0, Color(0.5, 0.15, 0.5, 0.4)], "lanterne_m": [66.0, 14.0, Color(0.10, 0.5, 0.46, 0.55)], "champi_m": [54.0, 16.0, Color(0.14, 0.5, 0.3, 0.5)], "nenuphar": [26.0, 4.0, Color(0.3, 0.3, 0.5, 0.4)], "idole": [36.0, 14.0, Color(0.1, 0.45, 0.42, 0.45)],
	"cristal_g": [64.0, 18.0, Color(0.36, 0.22, 0.7, 0.55)], "cristal_c": [64.0, 18.0, Color(0.1, 0.42, 0.62, 0.55)], "sablier": [50.0, 20.0, Color(0.4, 0.25, 0.6, 0.5)], "horloge": [110.0, 36.0, Color(0.36, 0.3, 0.62, 0.5)],
	"lampadaire": [84.0, 20.0, Color(0.6, 0.44, 0.18, 0.6)], "feu_epee": [90.0, 10.0, Color(0.7, 0.36, 0.12, 0.6)], "forge": [90.0, 14.0, Color(0.7, 0.32, 0.1, 0.55)], "chapelle": [80.0, 40.0, Color(0.55, 0.46, 0.2, 0.5)], "college": [80.0, 40.0, Color(0.34, 0.2, 0.62, 0.5)], "atelier": [80.0, 34.0, Color(0.1, 0.46, 0.56, 0.5)], "serre": [64.0, 14.0, Color(0.2, 0.46, 0.24, 0.45)], "tour": [100.0, 58.0, Color(0.56, 0.5, 0.26, 0.55)], "borne": [44.0, 12.0, Color(0.46, 0.16, 0.5, 0.55)], "puits": [50.0, 8.0, Color(0.1, 0.42, 0.42, 0.45)],
}


static func _decor() -> Dictionary:
	if _dec.is_empty():
		_dec = Jeu._json("res://data/decor%s.json" % ("_hd" if Jeu.hd else ""))
	return _dec


static func bord(p: Vector2) -> float:
	return pow(pow(absf(p.x - CENTRE.x) / RX, 3.4) + pow(absf(p.y - CENTRE.y) / RY, 3.4), 1.0 / 3.4)


## Vrai si un obstacle posé là tomberait dans une Fracture.
func _pres_faille(p: Vector2) -> bool:
	for v: Vector2 in [Vector2.ZERO, Vector2(12, 0), Vector2(-12, 0), Vector2(0, 7), Vector2(0, -10)]:
		if _dans_faille(p + v):
			return true
	return false


func _dans_faille(p: Vector2) -> bool:
	var q := Vector2i(p)
	if fond.flip_h:
		q.x = int(TAILLE.x) - 1 - q.x
	return Rect2i(0, 0, 880, 600).has_point(q) and lueur_img.get_pixelv(q).a > 0.85


func _plante(boss_ici: bool) -> void:
	# Lisière : arbres serrés autour du terrain, plus loin en bas pour ne pas cacher le combat.
	var pos: Array[Vector2] = []
	for essai in 900:
		if pos.size() >= 74:
			break
		var p := Vector2(rng.randf() * TAILLE.x, rng.randf_range(20, TAILLE.y + 60))
		var d := bord(p)
		var bas_ := p.y > CENTRE.y + 60
		if d < (1.32 if bas_ else 1.1) or d > 1.75:
			continue
		var ok := true
		for q in pos:
			if (q - p).length() < 31.0:
				ok = false
				break
		if not ok:
			continue
		pos.append(p)
		var x := rng.randf()
		for a: Array in region["arbres"]:
			if x <= float(a[1]):
				_prop(str(a[0]), p, 0.0, rng.randf() < 0.5)
				break
	for k in 26:
		var a := rng.randf() * TAU
		var p := CENTRE + Vector2(cos(a) * RX, sin(a) * RY) * rng.randf_range(1.02, 1.16)
		if bord(p) > 1.03:
			_prop(str(region["lisiere"][rng.randi() % (region["lisiere"] as Array).size()]), p, 0.0, rng.randf() < 0.5)
	if paisible:
		return
	for k in 14 * int(not (region["semis"] as Array).is_empty()): # herbes et fleurs qu'on traverse
		var p := CENTRE + Vector2(rng.randf_range(-RX, RX), rng.randf_range(-RY, RY)) * 0.92
		if bord(p) < 0.95 and not _pres_faille(p):
			_prop(str(region["semis"][rng.randi() % (region["semis"] as Array).size()]), p, 0.0, rng.randf() < 0.5)
	# Obstacles du terrain.
	var reserve: Array[Vector2] = [CENTRE, CENTRE + Vector2(0, RY - 26), CENTRE + Vector2(-92, -118), CENTRE + Vector2(92, -118), CENTRE + Vector2(0, -118)]
	var n := (4 if str(region["boss"]) != "porteur" else 0) if boss_ici else rng.randi_range(5, 8)
	for essai in 200:
		if n <= 0:
			break
		var p := CENTRE + Vector2(rng.randf_range(-RX, RX), rng.randf_range(-RY, RY)) * 0.9
		if bord(p) > 0.88 or (boss_ici and absf(p.x - CENTRE.x) < 170.0):
			continue
		var ok := not _pres_faille(p)
		for q in reserve:
			if (q - p).length() < 58.0:
				ok = false
				break
		if not ok:
			continue
		reserve.append(p)
		n -= 1
		if (region["obstacles"] as Array).is_empty():
			break
		var c: Array = region["obstacles"][rng.randi() % (region["obstacles"] as Array).size()]
		_prop(str(c[0]), p, float(c[1]), rng.randf() < 0.5)


# ---------------------------------------------------------------- vagues

func _prepare(boss_ici: bool) -> void:
	if paisible:
		finie = true
		Lieux.plante(self)
		return
	if boss_ici:
		var qui := "roi_poule" if Jeu.genre == "poules" else str(region["boss"])
		match qui:
			"sylvarche":
				boss = Sylvarche.new()
			"gharok":
				boss = Gharok.new()
			"hydre":
				boss = Hydre.new()
			"porteur":
				boss = AutrePorteur.new()
			_:
				boss = RoiPoule.new()
		boss.salle = self
		boss.genre = qui
		boss.position = CENTRE + Vector2(0, -92)
		monde.add_child(boss)
		if qui != "hydre":
			ennemis.append(boss)
		if qui == "sylvarche":
			obstacles.append({"p": boss.position + Vector2(0, -6), "r": 30.0, "boss": true})
		return
	var s := Jeu.salle
	var especes: Array = region["especes"][clampi(s - 1, 0, (region["especes"] as Array).size() - 1)]
	var nb := 2 if s <= 2 else 3
	var budget := 6 + s * 2 + 2 * (Jeu.zone - 1)
	match Jeu.genre:
		"tumulte":
			nb += 1
			budget += 2
		"elite":
			Jeu.elite_vue = true
			vagues = [[str(region["elite"])]]
			return
	for v in nb:
		var reste := budget + v
		var liste: Array[String] = []
		while reste >= 2 and liste.size() < 8:
			var e: String = especes[rng.randi() % especes.size()]
			var c := int(Jeu.ennemis_db[e]["cout"])
			if c > reste or (c >= 4 and liste.count(e) >= 1 + int(s >= 5)):
				e = str(region["petit"])
				if e not in especes and Jeu.zone == 1:
					e = "lapin"
				c = int(Jeu.ennemis_db[e]["cout"])
				if c > reste:
					break
			liste.append(e)
			reste -= c
		vagues.append(liste)


func _point_libre(loin: float = 80.0) -> Vector2:
	var p := CENTRE
	for i in 40:
		p = CENTRE + Vector2(rng.randf_range(-RX, RX), rng.randf_range(-RY, RY)) * 0.88
		if bord(p) > 0.86 or p.distance_to(heros.position) < loin:
			continue
		var ok := true
		for o in obstacles:
			if (o["p"] as Vector2).distance_to(p) < float(o["r"]) + 16.0:
				ok = false
				break
		if ok:
			return p
	return p


func invoque(g: String, p: Vector2, delai: float = 0.7) -> void:
	_attente.append({"g": g, "p": p, "t": 0.0, "dur": delai})
	Son.joue("summon_spirit", -20.0, 1.2)


## Appelle un compagnon. force : dépasse la limite habituelle (ultime).
func allie(g: String, p: Vector2, dur: float, force: bool = false) -> void:
	if allies.size() >= (10 if force else 5 + int(Jeu.st("invn")) + Jeu.n("os_frais") + (2 if Jeu.cle("legion") else 0)):
		if not force:
			for a in allies: # la limite est atteinte : le plus proche de sa fin repart pour un tour
				if a.genre == g:
					a.reste = maxf(a.reste, dur)
					break
			return
	var a := Allie.new()
	a.salle = self
	a.genre = g
	a.reste = dur
	a.position = borne(p, 6.0)
	allies.append(a)
	monde.add_child(a)
	Son.joue("summon_spirit", -9.0)


## L'image d'un Reflet : la classe du héros tombé la dernière fois, sinon une autre que la sienne.
func reflet() -> String:
	var d := str(Jeu.profil.get("dernier", ""))
	return d if d != "" else ("mage" if Jeu.classe != "mage" else "epeiste")


## Fracas : poussière, anneau, secousse légère.
func impact(p: Vector2, r: float, c: Color) -> void:
	fxl.anneau(p, 6, r * 1.15, c, 0.35, 7)
	fxl.halo(p, r * 1.3, c, 0.25)
	fx.eclats(p, 12, [Color("6e5e52"), c, Color.WHITE], 130, 0.45, 220)
	fx.fumee(p, Vector2(0, -14), r * 0.4, 0.7)
	tremble(3.0)
	Son.joue("quake", -10.0, 1.3)


## Une crête de pierre qui file au sol.
func crevasse(p: Vector2, a: float, l: float) -> void:
	for i in int(l / 22.0):
		epine(p + Vector2.from_angle(a) * (16.0 + 22.0 * i), 0.02 * i)
	Son.joue("quake", -8.0, 1.5)
	tremble(3.0)


func lance_fiole(de: Vector2, p: Vector2, dur: float, src: Ennemi, deg: float) -> void:
	p = borne(p, 4.0, true)
	fioles.append({"de": de, "p": p, "t": 0.0, "dur": dur})
	alerte({"forme": "cercle", "p": p, "r": 24.0, "dur": dur, "deg": deg, "src": src, "c": Color("9ae06a"), "fait": _fiole_casse.bind(p, deg)})


func _fiole_casse(p: Vector2, deg: float) -> void:
	Son.joue("barrier_break", -14.0, 1.6)
	fx.eclats(p, 12, [Color("c8f090"), Color("58b89c"), Color.WHITE], 110, 0.45, 200)
	flaque(p, 26.0, 4.2, deg * 0.5, Color("8ae05a"))


func flaque(p: Vector2, r: float, dur: float, deg: float, c: Color) -> void:
	if flaques.size() < 24:
		flaques.append({"p": p, "r": r, "t": 0.0, "dur": dur, "deg": deg, "c": c})


func _flaques(dt: float) -> void:
	for f in flaques.duplicate():
		f["t"] = float(f["t"]) + dt
		if float(f["t"]) > float(f["dur"]):
			flaques.erase(f)
	for f in fioles.duplicate():
		f["t"] = float(f["t"]) + dt
		if float(f["t"]) > float(f["dur"]):
			fioles.erase(f)
	_brule -= dt
	if _brule <= 0.0:
		for f in flaques:
			var v := heros.position - (f["p"] as Vector2)
			v.y /= 0.6
			if v.length() < float(f["r"]) and heros.recoit(float(f["deg"]), heros.position + Vector2(0, 4)):
				_brule = 0.6
				break


var _brule := 0.0


func _vagues(dt: float) -> void:
	var i := 0
	while i < _attente.size():
		var a := _attente[i]
		a["t"] = float(a["t"]) + dt
		if float(a["t"]) >= float(a["dur"]):
			var e := Ennemi.new()
			e.salle = self
			e.genre = str(a["g"])
			e.position = a["p"]
			monde.add_child(e)
			ennemis.append(e)
			fxl.halo(e.position - Vector2(0, 10), 40, Color(0.7, 0.35, 1.0), 0.35)
			fx.eclats(e.position - Vector2(0, 8), 10, [VIOLET, Color.WHITE], 90, 0.4, 0)
			_attente.remove_at(i)
			continue
		i += 1
	if finie or Jeu.genre in ["boss", "poules"]:
		return
	if ennemis.is_empty() and _attente.is_empty():
		_entre -= dt
		if _entre > 0.0:
			return
		if vagues.is_empty():
			_nettoyee()
			return
		_entre = 0.7
		for g: String in vagues.pop_front():
			invoque(g, CENTRE - Vector2(0, 60) if g == str(region["elite"]) and Jeu.genre == "elite" else _point_libre(), rng.randf_range(0.6, 1.2))


func _nettoyee() -> void:
	finie = true
	tirs.clear()
	flaques.clear()
	videe.emit()
	Son.joue("rune_glow", -4.0)
	var p := CENTRE
	if Jeu.genre == "source":
		recompense = {"type": "source", "p": p, "sp": _prop("source", p), "pris": false}
		obstacles.append({"p": p - Vector2(0, 2), "r": 20.0})
		message.emit("Une source coule encore")
	else:
		recompense = {"type": "cristal", "p": p, "sp": _prop("cristal", p), "pris": false}
		message.emit("Un Écho se cristallise")
	fxl.halo(p, 90, Color(0.6, 0.4, 1.0), 0.6)
	fxl.anneau(p, 6, 90, VIOLET, 0.6, 8)


func ouvre_portails(g: Array[String] = []) -> void:
	if g.is_empty():
		g = Jeu.portails()
	for i in g.size():
		var p := CENTRE + Vector2(0 if g.size() == 1 else (-92 + 184 * i), -118)
		var s := _prop("portail", p)
		s.modulate.a = 0.0
		create_tween().tween_property(s, "modulate:a", 1.0, 0.5)
		portails.append({"p": p, "genre": g[i], "t": 0.0})
		for x in [-27.0, 27.0]:
			obstacles.append({"p": p + Vector2(x, -2), "r": 9.0})
		fxl.halo(p - Vector2(0, 30), 80, Color(0.3, 0.9, 0.85), 0.6)
	Son.joue("portal", -5.0)
	message.emit("Les portails runiques s'ouvrent" if g.size() > 1 else str(region["vers"]))


# ---------------------------------------------------------------- déplacements et combat

func borne(p: Vector2, r: float, vole: bool = false) -> Vector2:
	if not vole:
		for o in obstacles:
			var q: Vector2 = o["p"]
			var d := p - q
			d.y *= 1.35
			var m := float(o["r"]) + r * 0.7
			var l := d.length()
			if l < m:
				d = (d / l if l > 0.01 else Vector2.DOWN) * m
				d.y /= 1.35
				p = q + d
	var b := bord(p)
	var lim := 1.0 - r / RY * 0.5
	if b > lim:
		p = CENTRE + (p - CENTRE) * (lim / b)
	return p


## Ennemi le plus intéressant à viser : proche, et plutôt dans la direction du mouvement.
func vise(p: Vector2, sens: Vector2, portee: float) -> Ennemi:
	var best: Ennemi = null
	var bs := INF
	for e in ennemis:
		if e.pv <= 0.0:
			continue
		var d := e.position - p
		var l := maxf(0.0, d.length() - e.r)
		if l > portee:
			continue
		var s := l
		if sens != Vector2.ZERO:
			s *= 1.6 - 0.6 * sens.dot(d.normalized())
		if s < bs:
			bs = s
			best = e
	return best


## Dégâts dans un cercle allié. Renvoie le nombre d'ennemis touchés.
func zone(p: Vector2, r: float, deg: float, recul: float, opts: Dictionary = {}) -> int:
	var n := 0
	for e in ennemis.duplicate():
		if e.pv > 0.0 and e.position.distance_to(p) < r + e.r:
			heros.frappe(e, deg, (e.position - p).normalized(), recul, opts)
			n += 1
	return n


func tir(p: Vector2, v: Vector2, deg: float, c: Color, r: float = 4.0, dur: float = 3.5, ami: bool = false) -> void:
	if tirs.size() < 160:
		tirs.append({"p": p, "v": v, "deg": deg, "c": c, "r": r, "t": 0.0, "dur": dur, "ami": ami})


## Zone d'alerte au sol. forme : cercle (r), ligne (a, l, w), secteur (a, r, ouv). fait : appelé à l'impact.
func alerte(d: Dictionary) -> void:
	d["t"] = 0.0
	alertes.append(d)


func dans_alerte(d: Dictionary, q: Vector2) -> bool:
	var v := q - (d["p"] as Vector2)
	match str(d["forme"]):
		"cercle":
			v.y /= 0.72
			return v.length() < float(d["r"]) + 3.0
		"ligne":
			v = v.rotated(-float(d["a"]))
			return v.x > -4.0 and v.x < float(d["l"]) and absf(v.y) < float(d["w"]) * 0.5 + 3.0
		"secteur":
			v.y /= 0.72
			return v.length() < float(d["r"]) + 3.0 and absf(angle_difference(v.angle(), float(d["a"]))) < float(d["ouv"]) * 0.5
	return false


func _alertes(dt: float) -> void:
	var i := 0
	while i < alertes.size():
		var d := alertes[i]
		var src: Variant = d.get("src")
		if src != null and (not is_instance_valid(src) or (src as Ennemi).pv <= 0.0):
			alertes.remove_at(i)
			continue
		d["t"] = float(d["t"]) + dt
		if float(d["t"]) >= float(d["dur"]):
			alertes.remove_at(i)
			if float(d.get("deg", 0.0)) > 0.0 and dans_alerte(d, heros.position):
				heros.recoit(float(d["deg"]), d["p"])
			if d.has("fait"):
				(d["fait"] as Callable).call()
			continue
		i += 1


## Racines qui jaillissent (image d'épine) à un endroit.
func epine(p: Vector2, retard: float = 0.0) -> void:
	var s := _prop("epine", p, 0.0, randf() < 0.5)
	s.scale.y = 0.0
	_epines.append({"sp": s, "t": -retard})


func _epines_tick(dt: float) -> void:
	var i := 0
	while i < _epines.size():
		var e := _epines[i]
		var t0 := float(e["t"])
		var t := t0 + dt
		e["t"] = t
		var s: Sprite2D = e["sp"]
		if t0 <= 0.0 and t > 0.0:
			fx.eclats(s.position, 5, [Color("5e4c43"), Color("8a6a50"), VIOLET], 80, 0.4, 220)
		s.scale.y = (clampf(t / 0.07, 0.0, 1.0) if t < 0.45 else maxf(0.0, 1.0 - (t - 0.45) / 0.15)) * (0.5 if Jeu.hd else 1.0)
		if t > 0.6:
			s.queue_free()
			_epines.remove_at(i)
			continue
		i += 1


func _tirs(dt: float) -> void:
	var i := 0
	while i < tirs.size():
		var s := tirs[i]
		s["t"] = float(s["t"]) + dt
		var v: Vector2 = s["v"]
		if s.has("chasse"):
			v = v.lerp((heros.position - (s["p"] as Vector2)).normalized() * v.length(), minf(1.0, dt * float(s["chasse"])))
			s["v"] = v.normalized() * 78.0
			v = s["v"]
		if s.has("tourne"):
			v = v.rotated(float(s["tourne"]) * dt)
			s["v"] = v
		var p: Vector2 = (s["p"] as Vector2) + v * dt
		s["p"] = p
		var fini := float(s["t"]) > float(s["dur"]) or bord(p) > 1.12
		if not fini:
			for o in obstacles:
				if boss == null and (o["p"] as Vector2).distance_to(p) < float(o["r"]) * 0.8:
					fini = true
					break
		if not fini:
			if bool(s["ami"]):
				for e in ennemis:
					if e.pv > 0.0 and e.position.distance_to(p) < e.r + float(s["r"]) + 2.0:
						heros.frappe(e, float(s["deg"]), v.normalized(), 60.0, {"doux": true})
						fini = true
						break
			elif heros.bouclier > 0.0 and Jeu.cle("miroirs") and heros.position.distance_to(p) < 18.0:
				s["ami"] = true
				s["v"] = -v * 1.5
				s["deg"] = 18.0
				s["t"] = 0.0
				s.erase("tourne")
				Son.joue("barrier_hit", -10.0, 1.4)
			elif heros.position.distance_to(p) < 6.5 + float(s["r"]) * 0.7:
				if heros.recoit(float(s["deg"]), p - v):
					fini = true
		# Un Retour d'Écho ou la mort du boss a pu vider la liste pendant ce tir.
		if i >= tirs.size() or not is_same(tirs[i], s):
			return
		if fini:
			fx.eclats(p - Vector2(0, 9), 4, [s["c"], Color.WHITE], 60, 0.25, 0)
			tirs[i] = tirs[-1]
			tirs.pop_back()
			continue
		i += 1


func embrase(dur: float = 1.3) -> void:
	fracture = {"t": 0.0, "dur": dur, "touche": 0.0}
	Son.joue("arcane_cast", -5.0, 0.7)


func _fracture(dt: float) -> void:
	if fracture.is_empty():
		return
	var t := float(fracture["t"]) + dt
	var dur := float(fracture["dur"])
	if float(fracture["t"]) < dur and t >= dur:
		tremble(5.0)
		Son.joue("thunder", -6.0, 1.2)
	fracture["t"] = t
	if t > dur + 0.7:
		fracture = {}
		return
	if t > dur:
		fracture["touche"] = float(fracture["touche"]) - dt
		for k in 3:
			var q := Vector2(randf_range(150, 730), randf_range(120, 480))
			if _sur_fracture(q, 0):
				fxl.eclats(q, 3, [Color("f0a8ff"), Color("9a4cf0")], 70, 0.4, -120, -PI / 2, 0.4)
		if float(fracture["touche"]) <= 0.0 and _sur_fracture(heros.position, 4):
			fracture["touche"] = 0.4
			heros.recoit(12.0, heros.position + Vector2(0, 4))


func _sur_fracture(p: Vector2, r: int) -> bool:
	for v: Vector2i in [Vector2i.ZERO, Vector2i(r, 0), Vector2i(-r, 0), Vector2i(0, r), Vector2i(0, -r)]:
		if _dans_faille(p + Vector2(v)):
			return true
	return false


func meurt(e: Ennemi) -> void:
	ennemis.erase(e)
	if e.genre == "fleur":
		return
	Jeu.tues += 1
	Destin.compte("tues")
	Destin.compte("tue_" + e.genre)
	Jeu.gagne_xp(float(e.d.get("xp", 4.0 + e.pv_max * 0.09)))
	var ec := Jeu.gagne_eclats(float(e.d.get("eclats", 1.0 if randf() < 0.6 else 0.0)))
	for i in mini(8, ec):
		fxl.braise(e.position - Vector2(0, 10), Vector2(randf_range(-50, 50), -randf_range(60, 130)), Color("c79aff"), 1.0)
	butins.tombe(e)
	if Jeu.classe == "berserker":
		heros.soigne(2.0)
	if Jeu.classe == "necromancien" and e != boss and (Jeu.cle("legion") or Jeu.rng.randf() < 0.25) and allies.size() < 3 + int(Jeu.st("invn")) + Jeu.n("os_frais") + (2 if Jeu.cle("legion") else 0):
		allie("squelette", e.position, 14.0)
	if e.feu > 0.0 and Jeu.cle("pyromanie") and e != boss:
		sorts.formes.explose(e.position, 50.0, 20.0, "feu", 1)
	if e.venin > 0.0 and e != boss:
		if Jeu.cle("traque"):
			sorts.formes.explose(e.position, 48.0, 20.0, "nature", 1)
		if Jeu.cle("pandemie"):
			for x: Ennemi in sorts.formes.proches(e.position, 90.0):
				x.poison(4.0, 8.0)
				fxl.trait_(e.position - Vector2(0, 8), x.position - Vector2(0, 8), Color("9ae06a"), 0.35, 4.0)
	if Jeu.n("soif") > 0:
		heros.soigne(3.0 * Jeu.n("soif"))
	if Jeu.n("cendres_vives") > 0 and e != boss:
		var p := e.position
		fxl.halo(p - Vector2(0, 8), 62, Color(1.0, 0.5, 0.15), 0.35)
		fx.anneau(p - Vector2(0, 4), 8, 46, Color("ff9a4a"), 0.35, 9)
		fx.eclats(p - Vector2(0, 8), 14, [Color("ff9a4a"), Color("ffe08a"), Color("d8402a")], 130, 0.5, 60)
		Son.joue("feu_boom", -9.0)
		zone(p, 46, 18.0 * Jeu.n("cendres_vives"), 120, {"echo": true, "c": Color("ff9a4a")})
	if e == boss:
		vaincu = boss as Boss
		boss = null
		obstacles = obstacles.filter(func(o: Dictionary) -> bool: return not o.has("boss")) # son tronc barrait le portail
		for x in ennemis.duplicate():
			x.pv = 0.0
			x.fini()
		tirs.clear()
		sorts.vide()
		alertes.clear()
		fracture = {}
		finie = true
		ralentit(1.6)
		boss_vaincu.emit()
	elif ennemis.is_empty() and _attente.is_empty() and vagues.is_empty():
		ralentit(0.5)


## Secousse de k pixels. Avec un axe, la caméra part d'abord dans le sens du coup. Une secousse plus faible que celle en cours est ignorée.
func tremble(k: float, axe: Vector2 = Vector2.ZERO) -> void:
	k *= Jeu.secousses
	if k < force_secousse():
		return
	secousse = k
	_crete = maxf(k, 0.01)
	_axe = axe.normalized()
	if _axe != Vector2.ZERO:
		_sec_t = temps


## La force suit le carré de ce qui reste : pleine au contact, puis elle s'éteint en douceur au lieu de s'arrêter net.
func force_secousse() -> float:
	return secousse * secousse / _crete


## Décalage de la caméra : des ondes et non un tirage à chaque image, donc le même mouvement à 60 et à 120 images par seconde.
func _decalage() -> Vector2:
	var f := force_secousse()
	if f <= 0.0:
		return Vector2.ZERO
	var u := (temps - _sec_t) * TAU
	var a := 0.65 * cos(u * 13.0) + 0.35 * cos(u * 23.0)
	var b := 0.65 * sin(u * 11.0) + 0.35 * sin(u * 19.0)
	return (_axe * a + _axe.orthogonal() * b * 0.4 if _axe != Vector2.ZERO else Vector2(a, b)) * f


func assombrit(k: float, dur: float) -> void:
	_sombre = maxf(_sombre, k)
	_sombre_t = maxf(_sombre_t, dur)


func brulure(p: Vector2, r: float) -> void:
	if _brul.size() < 70:
		_brul.append({"p": p, "r": r * randf_range(0.8, 1.2), "t": 0.0})


func fige_un_peu(t: float) -> void:
	arret = maxf(arret, t)


func ralentit(t: float) -> void:
	lent = maxf(lent, t)


# ---------------------------------------------------------------- avancée du temps

func tick(reel: float) -> void:
	temps += reel
	var dt := minf(reel, 1.0 / 30.0)
	if not fige and heros.etat != "mort" and heros.retour.is_empty():
		heros.gestes.tick(reel)
		if heros.gestes.ouverte:
			dt *= 0.10
	elif heros.gestes.ouverte:
		heros.gestes.ferme()
	if lent > 0.0:
		lent -= reel
		dt *= 0.3
	if arret > 0.0:
		arret -= reel
		dt = 0.0
	if not fige and dt > 0.0:
		if heros.retour.is_empty():
			if not finie:
				Jeu.temps += dt
			_vagues(dt)
			for e in ennemis.duplicate():
				if is_instance_valid(e) and e.pv > 0.0:
					e.tick(dt)
			if boss is Hydre:
				boss.tick(dt)
			_flaques(dt)
			_ecarte()
			_tirs(dt)
			_alertes(dt)
			_fracture(dt)
			_epines_tick(dt)
			sorts.tick(dt)
		if not lieux.is_empty():
			_lieux()
		heros.tick(dt)
		for g in gens:
			g.tick(dt)
		for a in allies.duplicate():
			if not a.tick(dt):
				allies.erase(a)
				a.queue_free()
		butins.tick(dt)
		_recompense()
	elif fige:
		heros.pose_repos(reel)
	var de := maxf(dt, reel * 0.4) if not heros.gestes.ouverte else dt
	fx.tick(de)
	fxl.tick(de)
	sorts.redessine()
	_ambiance(reel)
	bas.queue_redraw()
	get_node("Lum").queue_redraw()


## Le lieu à portée de main ; le bouton d'attaque sert à parler.
func _lieux() -> void:
	proche = {}
	var m := INF
	for l in lieux:
		if l["o"] != null:
			l["p"] = (l["o"] as Node2D).position
		var d := heros.position.distance_to(l["p"])
		if d < float(l.get("r", 30.0)) and d < m:
			m = d
			proche = l
	if not proche.is_empty() and heros.etat in ["libre", "attaque"] and (Entrees.prend("attaque") or Entrees.prend("parle")):
		Entrees.vide()
		heros.etat = "libre"
		interagit.emit(proche)


func _ecarte() -> void:
	for i in ennemis.size():
		var a := ennemis[i]
		for j in range(i + 1, ennemis.size()):
			var b := ennemis[j]
			var d := b.position - a.position
			var m := (a.r + b.r) * 0.95
			var l := d.length()
			if l < m and l > 0.01:
				var q := d / l * (m - l) * 0.5
				if a.vit_max > 0.0:
					a.position -= q
				if b.vit_max > 0.0:
					b.position += q


func _recompense() -> void:
	if not recompense.is_empty() and not bool(recompense["pris"]) and heros.position.distance_to(recompense["p"]) < 30.0:
		recompense["pris"] = true
		if str(recompense["type"]) == "source":
			heros.soigne(Jeu.pv_max * 0.45)
			fxl.halo(recompense["p"], 110, Color(0.3, 1.0, 0.9), 0.7)
			fx.eclats(heros.position - Vector2(0, 10), 24, [Color("a8fff4"), Color("3fd6d0")], 70, 0.9, -60)
			Son.joue("soin_cast", -3.0)
			ouvre_portails()
		else:
			var g := Jeu.genre
			if g == "elite":
				Jeu.pv_max += 15.0
				heros.soigne(15.0)
			(recompense["sp"] as Sprite2D).queue_free()
			fxl.halo(recompense["p"], 100, Color(0.7, 0.4, 1.0), 0.6)
			fx.eclats((recompense["p"] as Vector2) - Vector2(0, 14), 26, [Color("c79aff"), Color("f2e2ff")], 140, 0.6, 120)
			Son.joue("loot_rare", -4.0)
			cristal_touche.emit(1 if g in ["elite", "tumulte"] else 0, 4 if g == "tumulte" else 3)
	for p in portails:
		if (p["p"] as Vector2).distance_to(heros.position + Vector2(0, 2)) < 13.0 and float(p["t"]) > 0.8:
			fige = true
			Son.joue("portal", -2.0, 1.2)
			portail_pris.emit(str(p["genre"]))
			return


func _ambiance(dt: float) -> void:
	var k := (0.34 if Jeu.genre != "boss" else 0.42) + 0.12 * sin(temps * 1.7)
	if not fracture.is_empty():
		var t := float(fracture["t"])
		var d := float(fracture["dur"])
		k = 2.6 if t > d else 0.7 + 1.1 * absf(sin(t * 11.0)) * (t / d)
	lueur.modulate = Color(k, k, k, minf(1.0, k + 0.1))
	_fume(dt)
	_sombre_t -= dt
	var g := heros.gestes
	var vise_s := maxf(0.42 if g.ouverte else 0.0, 0.18 * g.palier() if g.charge() else 0.0)
	if _sombre_t <= 0.0 or vise_s > _sombre:
		_sombre = move_toward(_sombre, vise_s, dt * 3.2)
	var o := 1.0 - 0.62 * _sombre
	if ecl == null:
		fond.modulate = Color(o, o, minf(1.0, o * 1.18))
		monde.modulate = Color(1, 1, 1).lerp(Color(0.62, 0.62, 0.78), _sombre)
	var ib := 0
	while ib < _brul.size():
		_brul[ib]["t"] = float(_brul[ib]["t"]) + dt
		if float(_brul[ib]["t"]) > 2.6:
			_brul.remove_at(ib)
			continue
		ib += 1
	for l in _lucioles:
		l["f"] = float(l["f"]) + dt * float(l["v"])
		l["p"] = (l["p"] as Vector2) + Vector2(cos(float(l["f"]) * 1.3), sin(float(l["f"]) * 0.9)) * dt * 14.0
	# Caméra : suit le héros, un peu vers l'action.
	var but := heros.position - Vector2(0, 12)
	if vitrine:
		but = CENTRE + Vector2(sin(temps * 0.13) * 120.0, -30.0 + cos(temps * 0.19) * 26.0)
	if boss != null:
		but = but.lerp(boss.position + Vector2(0, -30), 1.0 if fige else 0.3)
	cam_pos = cam_pos.lerp(but, 1.0 - exp(-dt * 6.0))
	var m := _vue * 0.5
	cam_pos = Vector2(clampf(cam_pos.x, m.x, TAILLE.x - m.x) if m.x * 2 < TAILLE.x else CENTRE.x, clampf(cam_pos.y, m.y, TAILLE.y - m.y))
	cam_vue = cam_pos + _decalage()
	secousse = maxf(0.0, secousse - dt * 10.7)
	cam.position = cam_vue.round() if not Jeu.hd else (cam_vue * 2.0).round() * 0.5
	cam.zoom = Vector2.ONE * loupe * (2.0 if Jeu.hd else 1.0)
	if ecl != null:
		ecl.tick()


func taille_vue(v: Vector2) -> void:
	_vue = v


# ---------------------------------------------------------------- dessin

func _ombre(p: Vector2, r: float, a: float = 0.36) -> void:
	bas.draw_set_transform(p.round(), 0.0, Vector2(1.0, 0.45))
	bas.draw_circle(Vector2.ZERO, r, Color(0.02, 0.03, 0.08, a))
	bas.draw_set_transform(Vector2.ZERO)


func _dessine_bas() -> void:
	for b0 in _brul:
		var kb := 1.0 - float(b0["t"]) / 2.6
		bas.draw_set_transform((b0["p"] as Vector2).round(), 0.0, Vector2(1.0, 0.55))
		bas.draw_circle(Vector2.ZERO, float(b0["r"]), Color(0.06, 0.03, 0.05, 0.42 * kb))
		bas.draw_circle(Vector2.ZERO, float(b0["r"]) * 0.6 * kb, Color(1.0, 0.42, 0.12, 0.5 * kb * kb))
		bas.draw_set_transform(Vector2.ZERO)
	for d in alertes:
		var k := clampf(float(d["t"]) / float(d["dur"]), 0.0, 1.0)
		var c: Color = d.get("c", Color("ff4d8d"))
		var fond := Color(c, 0.2 + 0.1 * sin(temps * 22.0) * k)
		var plein := Color(c, 0.38)
		var b := Color(c.lightened(0.35), 0.9)
		var p: Vector2 = d["p"]
		match str(d["forme"]):
			"cercle":
				bas.draw_set_transform(p.round(), 0.0, Vector2(1.0, 0.72))
				bas.draw_circle(Vector2.ZERO, float(d["r"]), fond)
				bas.draw_circle(Vector2.ZERO, float(d["r"]) * k, plein)
				bas.draw_arc(Vector2.ZERO, float(d["r"]), 0, TAU, 32, b, 1.5)
			"ligne":
				var w := float(d["w"])
				bas.draw_set_transform(p.round(), float(d["a"]))
				bas.draw_rect(Rect2(0, -w * 0.5, float(d["l"]), w), fond)
				bas.draw_rect(Rect2(0, -w * 0.5, float(d["l"]) * k, w), plein)
				bas.draw_rect(Rect2(0, -w * 0.5, float(d["l"]), w), b, false, 1.0)
			"secteur":
				var a := float(d["a"])
				var o := float(d["ouv"])
				Effets.arc_plat(bas, p, 0.0, float(d["r"]), a - o * 0.5, a + o * 0.5, fond, 20)
				Effets.arc_plat(bas, p, 0.0, float(d["r"]) * k, a - o * 0.5, a + o * 0.5, plein, 20)
				Effets.arc_plat(bas, p, float(d["r"]) - 1.5, float(d["r"]), a - o * 0.5, a + o * 0.5, b, 20)
		bas.draw_set_transform(Vector2.ZERO)
	for f in flaques:
		var kf := minf(1.0, float(f["t"]) * 5.0) * clampf((float(f["dur"]) - float(f["t"])) * 2.0, 0.0, 1.0)
		var cf: Color = f["c"]
		var v: int = absi(int((f["p"] as Vector2).x * 7.0)) % 3
		var rf := Vector2(1.12, 0.7) * float(f["r"]) * (0.4 + 0.6 * kf)
		var pf := (f["p"] as Vector2).round()
		bas.draw_texture_rect_region(FLAQUE, Rect2(pf - rf, rf * 2.0), Rect2(v * 144, 0, 144, 90), Color(cf.r * 1.6, cf.g * 1.6, cf.b * 1.6, 0.94 * kf))
		bas.draw_set_transform(pf, 0.0, Vector2(1.0, 0.6))
		for b1 in 3:
			var u := fmod(temps * 0.9 + b1 * 0.33, 1.0)
			bas.draw_arc(Vector2.from_angle(b1 * 1.9 + floorf(temps * 0.9 + b1 * 0.33)) * float(f["r"]) * 0.5, 4.0 * u, 0, TAU, 10, Color(cf.lightened(0.5), (1.0 - u) * kf), 1.2)
		bas.draw_set_transform(Vector2.ZERO)
	for a in _attente:
		var k2 := float(a["t"]) / float(a["dur"])
		var p2: Vector2 = a["p"]
		bas.draw_set_transform(p2.round(), 0.0, Vector2(1.0, 0.5))
		bas.draw_circle(Vector2.ZERO, 14.0 * minf(1.0, k2 * 2.0), Color(0.25, 0.08, 0.4, 0.7))
		bas.draw_arc(Vector2.ZERO, 14.0, temps * 6.0, temps * 6.0 + TAU * k2, 20, VIOLET, 2.0)
		bas.draw_set_transform(Vector2.ZERO)
	for e in ennemis:
		_ombre(e.position, e.r * (1.0 if e.genre != "sylvarche" else 1.5))
	for a1 in allies:
		_ombre(a1.position, 7.0)
	for g in gens:
		_ombre(g.position, 8.0)
	_ombre(heros.position, 8.0)
	butins.ombres()
	for s in tirs:
		_ombre(s["p"], float(s["r"]), 0.3)
	if not recompense.is_empty() and not bool(recompense["pris"]):
		_ombre(recompense["p"], 15.0)


func _dessine_lum(lum: Node2D) -> void:
	var tex: Texture2D = preload("res://assets/images/halo.png")
	for h in _halos:
		var r := float(h["r"]) * (1.0 + 0.06 * sin(temps * 2.0 + (h["p"] as Vector2).x))
		lum.draw_texture_rect(tex, Rect2((h["p"] as Vector2) - Vector2(r, r), Vector2(r, r) * 2.0), false, h["c"])
	lum.draw_texture_rect(tex, Rect2(heros.position - Vector2(70, 80), Vector2(140, 140)), false, Color(0.34, 0.26, 0.2, 0.42 if ecl == null else 0.12))
	butins.lueurs(lum, tex)
	for l in _lucioles:
		var a := 0.5 + 0.5 * sin(float(l["f"]) * 3.0)
		var c: Color = l["c"]
		var p: Vector2 = (l["p"] as Vector2).round()
		lum.draw_texture_rect(tex, Rect2(p - Vector2(5, 5), Vector2(11, 11)), false, Color(c, a * 0.4))
		lum.draw_rect(Rect2(p, Vector2.ONE), Color(c, a))
	for s in tirs:
		var p: Vector2 = ((s["p"] as Vector2) - Vector2(0, 9)).round()
		var r := float(s["r"])
		var c: Color = s["c"]
		lum.draw_texture_rect(tex, Rect2(p - Vector2(r, r) * 3.0, Vector2(r, r) * 6.0), false, Color(c, 0.55))
		lum.draw_circle(p - (s["v"] as Vector2).normalized() * r * 0.9, r * 0.7, Color(c, 0.6))
		lum.draw_circle(p, r, c)
		lum.draw_circle(p, r * 0.55, Color.WHITE)
	for f in fioles:
		var kf := float(f["t"]) / float(f["dur"])
		var pf := (f["de"] as Vector2).lerp(f["p"], kf) - Vector2(0, 14.0 + sin(kf * PI) * 60.0)
		lum.draw_texture_rect(tex, Rect2(pf - Vector2(12, 12), Vector2(24, 24)), false, Color(0.5, 0.9, 0.3, 0.7))
		lum.draw_circle(pf, 3.4, Color("d8ff9a"))
	if not recompense.is_empty() and not bool(recompense["pris"]):
		var p: Vector2 = recompense["p"]
		var c := Color(0.5, 0.25, 0.8, 0.6) if str(recompense["type"]) == "cristal" else Color(0.1, 0.55, 0.52, 0.6)
		var r := 50.0 + 5.0 * sin(temps * 3.0)
		lum.draw_texture_rect(tex, Rect2(p - Vector2(r, r + 14), Vector2(r, r) * 2.0), false, c)
	for q in portails:
		q["t"] = float(q["t"]) + 0.016
		var p: Vector2 = q["p"]
		var c: Color = PORTAILS[str(q["genre"])][1]
		var o := minf(1.0, float(q["t"]) * 1.6)
		for i in 9:
			var u := fmod(float(i) / 9.0 + temps * 0.22, 1.0)
			var rr := Vector2(19, 27) * (1.0 - u) * o
			lum.draw_set_transform((p - Vector2(0, 30)).round(), sin(temps + i) * 0.15, Vector2(1, rr.y / maxf(0.1, rr.x)))
			lum.draw_arc(Vector2.ZERO, rr.x, temps * 2.0 + i * 0.9, temps * 2.0 + i * 0.9 + 4.4, 22, Color(c, 0.25 + 0.5 * u), 2.0)
		lum.draw_set_transform(Vector2.ZERO)
		lum.draw_texture_rect(tex, Rect2(p - Vector2(44, 78), Vector2(88, 96)), false, Color(c, 0.5 * o))


const PORTAILS := {
	"echo": ["Écho", Color("9a6cff"), "Un combat. Un Écho au choix."],
	"source": ["Source", Color("3fd6d0"), "Un combat. Rend 45 % des PV, sans Écho."],
	"tumulte": ["Tumulte", Color("ff7a4a"), "Plus d'ennemis. Écho rare, 4 choix."],
	"elite": ["Gardien", Color("ff5fd0"), "Un gardien. Écho rare et +15 PV max."],
	"boss": ["Boss", Color("ff4d6a"), "Celui qui garde l'éclat."],
	"rencontre": ["Rencontre", Color("ffd98a"), "Pas de combat. Un choix, et ses conséquences."],
	"halte": ["Halte", Color("ff9a4a"), "Un feu, un peu de repos."],
	"poules": ["???", Color("f4f0e4"), "Cot."],
	"fracture": ["La Fracture", Color("c86bff"), "Repartir."],
	"village": ["Havre-Aube", Color("ffd98a"), "Rentrer."],
}
