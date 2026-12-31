class_name Eclairage
extends RefCounted
## Éclairage réaliste (Jeu.lumiere) : choisit les huit lampes les plus fortes, les donne aux shaders, et dessine ombres
## portées et reflets. Chaque halo lancé par un sort devient une vraie lampe : rien à déclarer ailleurs.

const LUNE := Vector2(0.62, -0.36) ## ombre portée par unité de hauteur
const SOUPLES := {"arbre_0": 0.010, "arbre_1": 0.010, "arbre_2": 0.010, "sapin_0": 0.013, "sapin_1": 0.013, "buisson_0": 0.022, "buisson_1": 0.022,
	"erable_0": 0.010, "erable_1": 0.010, "erable_2": 0.010, "saule_0": 0.014, "saule_1": 0.014, "roseaux": 0.03, "ble": 0.03, "fleurs": 0.02, "buisson_a": 0.022, "buisson_m": 0.022}

var salle: Salle
var ombres := Node2D.new() ## personnages, redessinées à chaque image
var fixes := Node2D.new() ## décor, dessinées une fois
var reflets := Node2D.new()
var brume := MeshInstance2D.new()
var fortes: Array = [] ## lampes de l'image : {p, h, r, c, f}
var _mats: Array[ShaderMaterial] = []
var _decor: Dictionary = {}
var _props: Array[Sprite2D] = []
var _eau: Image
var _miroir := false


func _init(s: Salle, i: int, miroir: bool) -> void:
	salle = s
	_miroir = miroir
	var eau: Texture2D = load("res://assets/images/sol_%d_eau.png" % i)
	_eau = eau.get_image()
	var bruit: Texture2D = load("res://assets/images/bruit.png")
	var m := _mat("sol")
	m.set_shader_parameter("eau", eau)
	m.set_shader_parameter("bruit", bruit)
	if not Jeu.coupe.contains("sol"):
		var terrain := MeshInstance2D.new()
		terrain.mesh = _grille()
		terrain.scale = Vector2.ONE / s.fond.scale
		terrain.position = Salle.TAILLE * 0.5 / s.fond.scale
		terrain.texture = s.fond.texture
		s.fond.texture = null
		terrain.material = m
		m.set_shader_parameter("miroir", miroir)
		s.fond.add_child(terrain)
	var mr := ShaderMaterial.new()
	mr.shader = load("res://shaders/reflet.gdshader")
	mr.set_shader_parameter("eau", eau)
	mr.set_shader_parameter("miroir", miroir)
	reflets.material = mr
	brume.visible = not Jeu.coupe.contains("brume")
	reflets.visible = not Jeu.coupe.contains("reflets")
	ombres.visible = not Jeu.coupe.contains("ombres")
	reflets.draw.connect(_dessine_reflets)
	ombres.draw.connect(_dessine_ombres)
	fixes.draw.connect(_dessine_fixes)
	for n: Node2D in [ombres, fixes]:
		n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brume.mesh = _grille()
	brume.position = Salle.TAILLE * 0.5
	brume.material = _mat("brume")
	(brume.material as ShaderMaterial).set_shader_parameter("bruit", bruit)


## Grille fine : les lampes se calculent à ses nœuds, bien moins nombreux que les pixels.
static func _grille() -> PlaneMesh:
	var g := PlaneMesh.new()
	g.orientation = PlaneMesh.FACE_Z
	g.size = Salle.TAILLE
	g.subdivide_width = 87
	g.subdivide_depth = 59
	return g


func _mat(nom: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % nom)
	_mats.append(m)
	return m


## Personnage : son propre matériau reçoit les lampes.
func acteur(sp: Planche, nom: String) -> void:
	if not sp.m.has("images") or Jeu.coupe.contains("acteurs"):
		return
	sp.mat.set_shader_parameter("realiste", true)
	sp.mat.set_shader_parameter("relief", load("res://assets/images/%s_hd_n.png" % nom))
	_mats.append(sp.mat)
	sp.tree_exiting.connect(func() -> void: _mats.erase(sp.mat))


func decor(s: Sprite2D, nom: String) -> void:
	if Jeu.coupe.contains("acteurs"):
		return
	if not _decor.has(nom):
		var m := _mat("acteur")
		m.set_shader_parameter("realiste", true)
		m.set_shader_parameter("relief", load("res://assets/images/decor_%s_hd_n.png" % nom))
		m.set_shader_parameter("souplesse", float(SOUPLES.get(nom, 0.0)))
		_decor[nom] = m
	s.material = _decor[nom]
	_props.append(s)
	s.tree_exiting.connect(func() -> void:
		_props.erase(s)
		fixes.queue_redraw())
	fixes.queue_redraw()


func _lampe(l: Array, p: Vector2, h: float, r: float, c: Color, f: float) -> void:
	l.append({"p": p, "h": h, "r": r, "c": c, "f": f, "s": f * r - p.distance_to(salle.cam.position) * 0.35})


func tick() -> void:
	var l: Array = []
	var t := salle.temps
	for h in salle._halos:
		var c: Color = h["c"]
		_lampe(l, (h["p"] as Vector2) + Vector2(0, 16), 20.0, float(h["r"]) * 1.9, Color(c.r, c.g, c.b).lightened(0.12), (1.05 if Jeu.genre == "village" else 1.7) + 0.2 * sin(t * 2.0 + (h["p"] as Vector2).x))
	for d in salle.fxl._p:
		if str(d["k"]) == "halo":
			var c: Color = d["c"]
			_lampe(l, (d["p"] as Vector2) + Vector2(0, 8), 16.0, float(d["r"]) * 1.7, c, 1.35 * c.a * (1.0 - float(d["t"]) / float(d["dur"])))
	for d in salle.fxl._p:
		if str(d["k"]) == "foudre":
			var o: Foudre = d["o"]
			_lampe(l, o.b + Vector2(0, 6 if o.ciel else 16), 40.0, 230.0 if o.ciel else 110.0, o.c.lerp(Color(0.8, 0.78, 1.0), 0.5), (1.25 if o.ciel else 0.6) * o.force(float(d["t"])))
	for d in salle.sorts.z:
		if float(d.get("retard", 0.0)) > 0.0:
			continue
		var fin := clampf((float(d["dur"]) - float(d["t"])) / 0.35, 0.0, 1.0)
		var p: Vector2 = d["p"]
		match str(d["k"]):
			"vague":
				_lampe(l, p, 12.0, 60.0 + float(d["r"]) * 2.2, Color(1.0, 0.52, 0.18), 1.5 * fin)
			"eclat":
				_lampe(l, p, 10.0, 62.0, Color(0.4, 0.8, 1.0), 1.1)
			"tornade":
				_lampe(l, p, 44.0, 230.0, Color(1.0, 0.48, 0.14), (1.7 + 0.35 * sin(t * 23.0)) * fin)
			"blizzard":
				_lampe(l, p, 40.0, 220.0, Color(0.42, 0.74, 1.0), 1.1 * fin)
			"oeil":
				_lampe(l, p, 60.0, 210.0, Color(0.85, 0.85, 0.45), (1.0 + 1.3 * float(fmod(t * 9.0, 1.0) > 0.7)) * fin)
			"prison":
				_lampe(l, p, 24.0, 170.0, Color(0.5, 0.82, 1.0), 1.8 * fin)
			"plasma":
				_lampe(l, p, 30.0, 120.0 + 160.0 * minf(1.0, float(d["t"]) * 2.4), Color(1.0, 0.45, 0.62), 1.4 * fin)
	var g := salle.heros.gestes
	var ph := salle.heros.position
	if g.tenu >= 0 and g.t > 0.1:
		_lampe(l, ph + Vector2(0, 6), 10.0, 90.0 + 50.0 * g.palier(), Jeu.runes[Jeu.sorts[g.tenu]]["c"], 0.9 + 0.7 * g.palier())
	_lampe(l, ph + Vector2(-10, 18), 46.0, 150.0, Color(1.0, 0.84, 0.62), 0.78)
	for s in salle.tirs:
		_lampe(l, s["p"], 9.0, 46.0, s["c"], 1.3)
	for e in salle.ennemis:
		if e.genre == "feu_follet":
			_lampe(l, e.position + Vector2(0, 4), 14.0, 92.0, Color(1.0, 0.68, 0.25), 1.35 + 0.2 * sin(t * 13.0 + e.position.x))
	if not salle.recompense.is_empty() and not bool(salle.recompense["pris"]):
		_lampe(l, salle.recompense["p"], 18.0, 130.0, Color(0.72, 0.42, 1.0) if str(salle.recompense["type"]) == "cristal" else Color(0.3, 0.9, 0.86), 1.8)
	for q in salle.portails:
		_lampe(l, q["p"], 30.0, 130.0, Salle.PORTAILS[str(q["genre"])][1], 1.7 * minf(1.0, float(q["t"])))
	l.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["s"]) > float(b["s"]))
	fortes = l.slice(0, 8)
	var a1: Array[Vector4] = []
	var a2: Array[Vector4] = []
	for i in 8:
		if i < fortes.size():
			var d: Dictionary = fortes[i]
			var p: Vector2 = d["p"]
			var c := (d["c"] as Color) * float(d["f"])
			a1.append(Vector4(p.x, p.y, float(d["h"]), float(d["r"])))
			a2.append(Vector4(c.r, c.g, c.b, 1.0))
		else:
			a1.append(Vector4(0, 0, 0, 1))
			a2.append(Vector4.ZERO)
	var nu: Array = salle.region["nuit"]
	var am := Vector3(float(nu[0]), float(nu[1]), float(nu[2])) * (1.0 - 0.52 * salle._sombre)
	for m in _mats:
		m.set_shader_parameter("lampes", a1)
		m.set_shader_parameter("teintes", a2)
		m.set_shader_parameter("nb_lampes", fortes.size())
		m.set_shader_parameter("ambiante", am)
	(brume.material as ShaderMaterial).set_shader_parameter("heros", ph)
	ombres.queue_redraw()
	reflets.queue_redraw()


func _silhouette(o: Node2D, s: Sprite2D, p: Vector2, u: Vector2, a: float) -> void:
	var l := u.length()
	var v := u / maxf(0.001, l)
	var w := Vector2(maxf(0.35, absf(v.y)), v.x * 0.5) # l'image se couche dans la direction de l'ombre
	o.draw_set_transform_matrix(Transform2D(w, -u, p))
	var k := s.scale.x
	var reg := s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, s.texture.get_size())
	var d := Rect2(s.offset * k, reg.size * k)
	if s.flip_h:
		reg = Rect2(reg.position.x + reg.size.x, reg.position.y, -reg.size.x, reg.size.y)
	o.draw_texture_rect_region(s.texture, d, reg, Color(0, 0, 0.02, a))


func _acteurs() -> Array:
	var l: Array = [[salle.heros.sp, salle.heros.position]]
	for e in salle.ennemis:
		if e.genre != "sylvarche" and e.sp.visible:
			l.append([e.sp, e.position])
	for g in salle.gens:
		l.append([g.sp, g.position])
	for a in salle.allies:
		l.append([a.sp, a.position])
	if salle.vaincu != null and is_instance_valid(salle.vaincu) and salle.vaincu.genre in ["gharok", "porteur"]:
		l.append([salle.vaincu.sp, salle.vaincu.position])
	return l


func _dessine_ombres() -> void:
	for x: Array in _acteurs():
		var p: Vector2 = x[1]
		_silhouette(ombres, x[0], p, LUNE, 0.50)
		# Une seconde ombre fuit la lampe la plus forte.
		var bk := 0.35
		var bu := Vector2.ZERO
		for d: Dictionary in fortes:
			var u: Vector2 = p - (d["p"] as Vector2)
			var di := u.length()
			var k := float(d["f"]) * pow(maxf(0.0, 1.0 - di / float(d["r"])), 1.4)
			if di > 14.0 and k > bk:
				bk = k
				bu = u / di * clampf(di / (float(d["h"]) + 14.0), 0.5, 1.5)
		if bu != Vector2.ZERO:
			_silhouette(ombres, x[0], p, Vector2(bu.x, bu.y * 0.75), minf(0.5, bk * 0.42))
	ombres.draw_set_transform(Vector2.ZERO)


func _dessine_fixes() -> void:
	for s in _props:
		if is_instance_valid(s) and not s.is_queued_for_deletion():
			_silhouette(fixes, s, s.position, LUNE * 0.9, 0.46)
	fixes.draw_set_transform(Vector2.ZERO)


func _mouille(p: Vector2) -> bool:
	for d: Vector2 in [Vector2(0, 4), Vector2(0, 16), Vector2(0, 32), Vector2(-12, 12), Vector2(12, 12)]:
		var q := p + d
		if _miroir:
			q.x = Salle.TAILLE.x - q.x
		if q.x >= 0 and q.y >= 0 and q.x < _eau.get_width() and q.y < _eau.get_height() and _eau.get_pixelv(Vector2i(q)).b > 0.45:
			return true
	return false


func _dessine_reflets() -> void:
	var l := _acteurs()
	for s in _props:
		l.append([s, s.position])
	for x: Array in l:
		var s: Sprite2D = x[0]
		if not is_instance_valid(s) or not _mouille(x[1]):
			continue
		reflets.draw_set_transform(x[1], 0.0, Vector2(1, -1))
		var k := s.scale.x
		var reg := s.region_rect if s.region_enabled else Rect2(Vector2.ZERO, s.texture.get_size())
		var d := Rect2(s.offset * k, reg.size * k)
		if s.flip_h:
			reg = Rect2(reg.position.x + reg.size.x, reg.position.y, -reg.size.x, reg.size.y)
		reflets.draw_texture_rect_region(s.texture, d, reg)
	reflets.draw_set_transform(Vector2.ZERO)
