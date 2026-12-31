class_name Planche
extends Sprite2D
## Personnage en planche : une ligne par direction (0 = de face, puis sens horaire), une colonne par image.

static var _meta: Dictionary = {}
static var _meta_hd: Dictionary = {}
static var _shader: Shader = null
var m: Dictionary = {}
var anim := ""
var img := 0
var dir8 := 0
var mat: ShaderMaterial


static func de(nom: String) -> Planche:
	if _meta.is_empty():
		_meta = Jeu._json("res://data/creatures.json")
		var h: Dictionary = Jeu._json("res://data/heros.json")
		h["sol"] = 2
		_meta["heros"] = h
		_meta["morvaen"] = {"w": h["w"], "h": h["h"], "dirs": 1, "sol": 2, "anims": {"repos": [0, 4]}}
	if _shader == null:
		_shader = load("res://shaders/acteur.gdshader")
	var p := Planche.new()
	p.region_enabled = true
	p.centered = false
	p.mat = ShaderMaterial.new()
	p.mat.shader = _shader
	p.material = p.mat
	if Jeu.hd or not _meta.has(nom): # les images ajoutées après le premier chapitre n'existent qu'en fin
		if _meta_hd.is_empty():
			_meta_hd = Jeu._json("res://data/personnages_hd.json")
		if _meta_hd.has(nom):
			p.m = _meta_hd[nom]
			p.texture = load("res://assets/images/%s_hd.png" % nom)
			p.scale = Vector2(0.5, 0.5)
			p.montre(str((p.m["anims"] as Dictionary).keys()[0]), 0)
			return p
	p.m = _meta[nom]
	p.texture = load("res://assets/images/%s.png" % nom)
	p.offset = Vector2(-int(p.m["w"]) / 2, -(int(p.m["h"]) - int(p.m["sol"])))
	p.montre(str((p.m["anims"] as Dictionary).keys()[0]), 0)
	return p


## Planche d'une classe ; l'Épéiste sert de secours si l'image manque.
static func classe(id: String) -> String:
	return id if id != "epeiste" and ResourceLoader.exists("res://assets/images/%s_hd.png" % id) else "heros"


## Direction (0 à 7) d'un angle à l'écran.
static func dir_de(v: Vector2) -> int:
	return posmod(int(round((v.angle() - PI * 0.5) / (PI * 0.25))), 8)


func nb(a: String) -> int:
	var d: Dictionary = m["anims"]
	return int(d[a][1]) if d.has(a) else 0


func a_anim(a: String) -> bool:
	return (m["anims"] as Dictionary).has(a)


func montre(a: String, i: int, d: int = -1) -> void:
	if d >= 0:
		dir8 = d
	anim = a
	img = clampi(i, 0, maxi(0, nb(a) - 1))
	if m.has("images"): # planche rognée : chaque image a son rectangle et son ancre
		var e: Array = m["images"][a][img][dir8 % int(m["dirs"])]
		region_rect = Rect2(e[0], e[1], e[2], e[3])
		offset = Vector2(e[4], e[5])
		return
	var w := int(m["w"])
	var h := int(m["h"])
	region_rect = Rect2((int(m["anims"][a][0]) + img) * w, (dir8 % int(m["dirs"])) * h, w, h)


func eclair(k: float) -> void:
	mat.set_shader_parameter("eclair", k)


func teinte(c: Color, k: float) -> void:
	mat.set_shader_parameter("teinte", c)
	mat.set_shader_parameter("teinte_k", k)


func dissout(k: float) -> void:
	mat.set_shader_parameter("dissout", k)
