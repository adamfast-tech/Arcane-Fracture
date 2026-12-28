class_name Effets
extends Node2D
## Effets dessinés au pixel : éclats, anneaux, croissants d'épée, éclairs, textes de dégâts, images rémanentes.
## Deux exemplaires dans la salle : un normal, un additif (lumières).

var _p: Array[Dictionary] = []
var police: FontFile
var jumeau: Effets ## l'autre couche (normale pour l'additive)
const MAX := 900


func _init(additif: bool = false) -> void:
	if additif:
		var mt := CanvasItemMaterial.new()
		mt.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = mt


func vide() -> void:
	_p.clear()
	queue_redraw()


func _ajoute(d: Dictionary) -> void:
	d["t"] = 0.0
	if _p.size() < MAX:
		_p.append(d)


func tick(dt: float) -> void:
	var i := 0
	while i < _p.size():
		var d := _p[i]
		d["t"] = float(d["t"]) + dt
		if float(d["t"]) >= float(d["dur"]):
			_p[i] = _p[-1]
			_p.pop_back()
			continue
		if d.has("v"):
			var v: Vector2 = d["v"]
			d["p"] = (d["p"] as Vector2) + v * dt
			d["v"] = v * maxf(0.0, 1.0 - float(d.get("frein", 0.0)) * dt) + Vector2(0, float(d.get("g", 0.0)) * dt)
		i += 1
	queue_redraw()


func eclats(p: Vector2, n: int, cols: Array, vit: float = 90.0, dur: float = 0.4, g: float = 160.0, a: float = INF, ouv: float = PI) -> void:
	for i in n:
		var an := randf() * TAU if a == INF else a + randf_range(-ouv, ouv)
		_ajoute({"k": "px", "p": p + Vector2(randf_range(-3, 3), randf_range(-3, 3)), "v": Vector2.from_angle(an) * vit * randf_range(0.35, 1.0), "g": g, "frein": 2.5,
			"dur": dur * randf_range(0.6, 1.2), "c": cols[randi() % cols.size()], "s": randi_range(1, 3)})


func anneau(p: Vector2, r0: float, r1: float, c: Color, dur: float = 0.35, ep: float = 4.0) -> void:
	_ajoute({"k": "anneau", "p": p, "r0": r0, "r1": r1, "c": c, "dur": dur, "ep": ep})


## Croissant laissé par la lame : centre, angle visé, sens (1 ou -1), rayon, ouverture totale.
func croissant(p: Vector2, a: float, sens: float, r: float, c: Color, dur: float = 0.2, ouv: float = 2.6) -> void:
	_ajoute({"k": "croissant", "p": p, "a": a, "sens": sens, "r": r, "c": c, "dur": dur, "ouv": ouv})


func trait_(a: Vector2, b: Vector2, c: Color, dur: float = 0.22, ep: float = 7.0) -> void:
	_ajoute({"k": "trait", "p": a, "b": b, "c": c, "dur": dur, "ep": ep})


## ciel : l'éclair tombe du ciel sur le dernier point.
func foudre(pts: Array, c: Color, dur: float = 0.22, ciel: bool = false) -> void:
	var st := int(Jeu.profil["eclair"])
	if st > 0:
		for i in (1 if ciel else pts.size() - 1):
			var f := Foudre.new(st, pts[i] if not ciel else (pts[-1] as Vector2) + Vector2(randf_range(-46, 46), -270), pts[-1] if ciel else pts[i + 1], c, ciel)
			_ajoute({"k": "eclair", "p": f.b, "o": f, "c": c, "dur": f.dur})
			if st == 3 and jumeau != null:
				jumeau._ajoute({"k": "eclair", "p": f.b, "o": f, "c": c, "dur": f.dur})
		return
	var l := PackedVector2Array()
	for i in pts.size() - 1:
		var u: Vector2 = pts[i]
		var w: Vector2 = pts[i + 1]
		var n := maxi(2, int(u.distance_to(w) / 9.0))
		for j in n:
			l.append(u.lerp(w, float(j) / n) + (Vector2(randf_range(-5, 5), randf_range(-5, 5)) if j > 0 else Vector2.ZERO))
	l.append(pts[-1])
	_ajoute({"k": "foudre", "p": Vector2.ZERO, "l": l, "c": c, "dur": dur})


func halo(p: Vector2, r: float, c: Color, dur: float = 0.25) -> void:
	_ajoute({"k": "halo", "p": p, "r": r, "c": c, "dur": dur})


func texte(p: Vector2, s: String, c: Color, gros: bool = false) -> void:
	_ajoute({"k": "texte", "p": p + Vector2(randf_range(-5, 5), 0), "v": Vector2(randf_range(-12, 12), -52 if gros else -38), "g": 90.0, "dur": 0.85 if gros else 0.6, "s": s, "c": c, "gros": gros})


## Image rémanente d'un personnage (esquive, Écho).
func fantome(sp: Planche, p: Vector2, c: Color, dur: float = 0.28) -> void:
	_ajoute({"k": "fantome", "p": p, "tex": sp.texture, "reg": sp.region_rect, "off": sp.offset, "ech": sp.scale.x, "c": c, "dur": dur})


## Braise : point lumineux qui laisse une courte traînée.
func braise(p: Vector2, v: Vector2, c: Color, dur: float = 0.6) -> void:
	_ajoute({"k": "braise", "p": p, "v": v, "g": -30.0, "frein": 2.2, "dur": dur * randf_range(0.6, 1.2), "c": c, "s": randi_range(1, 2)})


## Éclat en étoile à quatre branches.
func etoile(p: Vector2, r: float, c: Color, dur: float = 0.18) -> void:
	_ajoute({"k": "etoile", "p": p, "r": r, "c": c, "dur": dur, "a": randf_range(-0.25, 0.25)})


func fumee(p: Vector2, v: Vector2, r: float, dur: float) -> void:
	_ajoute({"k": "fumee", "p": p, "v": v, "frein": 3.4, "g": -14.0, "r": r, "c": Color("eaf4ff"), "dur": dur})


static func arc_plat(o: Node2D, c: Vector2, r0: float, r1: float, a0: float, a1: float, col: Color, pas: int = 14, eff: float = 0.0) -> void:
	for i in pas:
		var u := float(i) / pas
		var w := float(i + 1) / pas
		var au := lerpf(a0, a1, u)
		var aw := lerpf(a0, a1, w)
		var iu := lerpf(r1, r0, u) if eff > 0.0 else r0
		var iw := lerpf(r1, r0, w) if eff > 0.0 else r0
		var pts := PackedVector2Array([c + Vector2(cos(au), sin(au) * 0.72) * iu, c + Vector2(cos(au), sin(au) * 0.72) * r1, c + Vector2(cos(aw), sin(aw) * 0.72) * r1, c + Vector2(cos(aw), sin(aw) * 0.72) * iw])
		o.draw_primitive(pts, PackedColorArray([col, col, col, col]), PackedVector2Array())


## Croissant plein, pointe effilée : la vague de feu.
static func lune(o: Node2D, c: Vector2, r: float, a: float, ouv: float, ep: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in 15:
		var b := a + lerpf(-ouv, ouv, i / 14.0)
		pts.append(c + Vector2(cos(b), sin(b) * 0.8) * r)
	for i in range(13, 0, -1):
		var u := i / 14.0
		var b := a + lerpf(-ouv, ouv, u)
		pts.append(c + Vector2(cos(b), sin(b) * 0.8) * (r - ep * sin(PI * u)))
	o.draw_colored_polygon(pts, col)


func _draw() -> void:
	if Jeu.hd and material != null:
		texture_filter = TEXTURE_FILTER_LINEAR
	for d in _p:
		var k := float(d["t"]) / float(d["dur"])
		var p: Vector2 = (d["p"] as Vector2).round() if not Jeu.hd else ((d["p"] as Vector2) * 2.0).round() * 0.5
		var c: Color = d["c"]
		match str(d["k"]):
			"px":
				var s := maxf(1.0, round(float(d["s"]) * (1.0 - k * 0.6)))
				draw_rect(Rect2(p, Vector2(s, s)), c)
			"braise":
				var vb: Vector2 = d["v"]
				var sb := float(d["s"]) * (1.0 - k * 0.5)
				c.a *= 1.0 - k * k
				draw_line(p - vb * 0.035, p, Color(c, c.a * 0.45), maxf(1.0, sb))
				draw_rect(Rect2(p - Vector2(sb, sb) * 0.5, Vector2(sb, sb)), Color(c.lightened(0.35), c.a))
			"etoile":
				var re := float(d["r"]) * (0.45 + 0.55 * sin(minf(1.0, k * 2.4) * PI * 0.5))
				var le := re * 0.10 * (1.0 - k)
				for q0 in 4:
					var ue := Vector2.from_angle(float(d["a"]) + q0 * PI * 0.5)
					var ne := ue.orthogonal() * le
					draw_primitive(PackedVector2Array([p - ne, p + ue * re * (1.0 if q0 % 2 == 0 else 0.6), p + ne]), PackedColorArray([Color(c, 1.0 - k), Color(c, 0.0), Color(c, 1.0 - k)]), PackedVector2Array())
				draw_circle(p, le * 1.6, Color(1, 1, 1, 1.0 - k))
			"fumee":
				var rf := float(d["r"]) * (0.7 + 0.9 * k)
				var af := (1.0 - k) * minf(1.0, k * 12.0)
				draw_circle(p + Vector2(0, 2), rf, Color(0.52, 0.60, 0.78, 0.30 * af))
				draw_circle(p, rf * 0.86, Color(0.80, 0.87, 0.98, 0.34 * af))
				draw_circle(p - Vector2(rf, rf) * 0.22, rf * 0.5, Color(1, 1, 1, 0.42 * af))
			"anneau":
				var r := lerpf(float(d["r0"]), float(d["r1"]), 1.0 - pow(1.0 - k, 3.0))
				var e := float(d["ep"]) * (1.0 - k)
				c.a *= 1.0 - k * 0.5
				arc_plat(self, p, maxf(0.0, r - e), r, 0.0, TAU, c, 28)
			"croissant":
				var o := float(d["ouv"])
				var s2 := float(d["sens"])
				var tete := minf(1.0, k * 2.6)
				var queue := clampf(k * 1.7 - 0.7, 0.0, 1.0)
				var a := float(d["a"])
				var a0 := a - s2 * o * 0.5 + s2 * o * queue
				var a1 := a - s2 * o * 0.5 + s2 * o * tete
				var r2 := float(d["r"])
				var som := c
				som.a = 0.35 * (1.0 - k)
				arc_plat(self, p, r2 * 0.45, r2 * 1.04, a0, a1, som, 12, 1.0)
				som.a = 0.85 * (1.0 - k * 0.6)
				arc_plat(self, p, r2 * 0.68, r2, a0, a1, som, 12, 1.0)
				arc_plat(self, p, r2 * 0.86, r2 * 0.98, a0, a1, Color(1, 1, 1, 0.95 * (1.0 - k)), 12, 1.0)
			"trait":
				var b: Vector2 = d["b"]
				var nrm := (b - p).orthogonal().normalized() * float(d["ep"]) * (1.0 - k)
				var q := p.lerp(b, k * 0.6)
				draw_primitive(PackedVector2Array([q, b + nrm, b + (b - p).normalized() * 12.0, b - nrm]), PackedColorArray([Color(c, 0.0), c, Color.WHITE, c]), PackedVector2Array())
			"foudre":
				if fmod(float(d["t"]), 0.07) < 0.05:
					draw_polyline(d["l"], Color(c, 0.6), 4.0)
					draw_polyline(d["l"], Color.WHITE, 1.0)
			"eclair":
				(d["o"] as Foudre).trace(self, float(d["t"]), material != null)
			"halo":
				c.a *= (1.0 - k) * (0.55 if Jeu.lumiere else 1.0)
				var r3 := float(d["r"]) * (0.7 + 0.5 * k)
				draw_texture_rect(preload("res://assets/images/halo.png"), Rect2(p - Vector2(r3, r3), Vector2(r3, r3) * 2.0), false, c)
			"texte":
				if police != null:
					var ts := 20 if bool(d["gros"]) else 10
					c.a = 1.0 - maxf(0.0, k - 0.6) * 2.5
					var st := str(d["s"])
					var w := police.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
					var o2 := (p - Vector2(w * 0.5, 0)).round()
					draw_string_outline(police, o2, st, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, 3, Color(0.05, 0.03, 0.1, c.a))
					draw_string(police, o2, st, HORIZONTAL_ALIGNMENT_LEFT, -1, ts, c)
			"fantome":
				c.a *= 1.0 - k
				var ech := float(d.get("ech", 1.0))
				draw_texture_rect_region(d["tex"], Rect2(p + (d["off"] as Vector2) * ech, (d["reg"] as Rect2).size * ech), d["reg"], c)
