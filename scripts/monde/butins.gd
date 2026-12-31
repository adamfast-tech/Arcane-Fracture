class_name Butins
extends RefCounted
## Ce que laissent les ennemis en tombant : des cœurs, qui rendent de la vie, et des plaques d'acier, qui font un bouclier.
## Plus le héros est blessé, plus les cœurs sont fréquents ; une série sans rien fait monter les chances.
## Rien ne se perd : ce qui ne sert pas reste au sol, puis tout vient au héros quand la salle est vide.

const IMAGE := preload("res://assets/images/butin.png")
const VIE := 0.12 ## part de la vie max rendue par un petit cœur
const VIE_G := 0.3
const PLAQUE := 0.15 ## bouclier d'une petite plaque, en part de la vie max
const PLAQUE_G := 0.32
const AIMANT := 46.0
const ROUGE := Color("ff5a72")
const ACIER := Color("cfd9e8")

var salle: Salle
var sol: Array[Dictionary] = [] ## {g: vie ou plaque, gros, sp, de, a, t, v}
var _paliers := 0 ## repères du boss déjà payés


## Un ennemi vient de tomber.
func tombe(e: Ennemi) -> void:
	var cout := int(e.d["cout"])
	if e == salle.boss or salle.vaincu != null or cout <= 0:
		return
	if e.genre == str(salle.region["elite"]) or cout >= 99:
		lache("vie", e.position, true)
		lache("plaque", e.position, true)
		return
	var manque := 1.0 - Jeu.pv / Jeu.pv_max
	if randf() > (0.1 + 0.14 * manque + 0.025 * Jeu.disette) * clampf(0.55 + 0.15 * cout, 0.6, 1.3):
		Jeu.disette += 1
		return
	Jeu.disette = 0
	lache("vie" if randf() < 0.3 + 0.6 * manque else "plaque", e.position, false)


func lache(g: String, p: Vector2, gros: bool) -> void:
	if sol.size() >= 14:
		return
	var sp := Sprite2D.new()
	sp.texture = IMAGE
	sp.region_enabled = true
	sp.centered = false
	sp.scale = Vector2(0.5, 0.5)
	sp.position = p
	var d := {"g": g, "gros": gros, "sp": sp, "de": p, "a": salle.borne(p + Vector2.from_angle(randf() * TAU) * Vector2(1.0, 0.7) * randf_range(14.0, 26.0), 7.0), "t": 0.0, "v": 0.0}
	_pose(d)
	salle.monde.add_child(sp)
	sol.append(d)


func _pose(d: Dictionary) -> void:
	var sp: Sprite2D = d["sp"]
	var t := float(d["t"])
	var rang := (0 if str(d["g"]) == "vie" else 2) + int(bool(d["gros"]))
	var u := fmod(t, 2.2)
	sp.region_rect = Rect2(48 * clampi(int((u - 1.4) * 14.0), 0, 7), 48 * rang, 48, 48)
	var h := sin(minf(1.0, t / 0.42) * PI) * 22.0 if t < 0.42 else 2.0 + 1.6 * sin((t - 0.42) * 3.6)
	sp.offset = Vector2(-24, -46 - roundf(h * 2.0))


## Vrai si le héros en a l'usage tout de suite.
func _utile(d: Dictionary) -> bool:
	return Jeu.pv < Jeu.pv_max - 0.5 if str(d["g"]) == "vie" else salle.heros.bouclier < salle.heros.bouclier_max() - 0.5


func tick(dt: float) -> void:
	_boss()
	var h := salle.heros
	if h.etat == "mort" or not h.retour.is_empty():
		return
	for d in sol.duplicate():
		d["t"] = float(d["t"]) + dt
		var sp: Sprite2D = d["sp"]
		var t := float(d["t"])
		if t < 0.42:
			sp.position = (d["de"] as Vector2).lerp(d["a"], t / 0.42)
		elif t > 1.0: # le temps de le voir
			var l := sp.position.distance_to(h.position)
			if salle.finie or l < AIMANT and _utile(d):
				d["v"] = minf(340.0, float(d["v"]) + 620.0 * dt)
				sp.position = sp.position.move_toward(h.position, float(d["v"]) * dt)
				if l < 11.0:
					_ramasse(d)
					continue
			else:
				d["v"] = 0.0
		_pose(d)


func _ramasse(d: Dictionary) -> void:
	var h := salle.heros
	var p := h.position - Vector2(0, 12)
	var gros := bool(d["gros"])
	var c := ROUGE if str(d["g"]) == "vie" else ACIER
	if not _utile(d):
		Jeu.gagne_eclats(3.0 if gros else 1.0)
		c = Color("c79aff")
		Son.joue("rune_glow", -14.0, 1.6)
	elif str(d["g"]) == "vie":
		h.soigne(Jeu.pv_max * (VIE_G if gros else VIE))
		Son.joue("soin_cast", -7.0 if gros else -11.0, 1.0 if gros else 1.35)
	else:
		var a := h.bouclier
		h.protege(roundf(Jeu.pv_max * (PLAQUE_G if gros else PLAQUE)))
		salle.fx.texte(h.position - Vector2(0, 30), "+%d" % roundi(h.bouclier - a), ACIER)
		Son.joue("shield_up", -5.0 if gros else -9.0, 1.0 if gros else 1.25)
	salle.fxl.halo(p, 60.0 if gros else 40.0, Color(c, 0.8), 0.3)
	salle.fxl.anneau(h.position, 5, 40 if gros else 26, c, 0.3, 5)
	salle.fx.eclats(p, 14 if gros else 8, [c, c.lightened(0.5), Color.WHITE], 80, 0.4, -40)
	(d["sp"] as Sprite2D).queue_free()
	sol.erase(d)


## À chaque repère de sa barre de vie, un boss perd un grand cœur et une plaque : le combat est long.
func _boss() -> void:
	var b := salle.boss as Boss
	if b == null or b.pv <= 0.0:
		return
	var n := b.seuils.filter(func(s: float) -> bool: return b.pv / b.pv_max < s).size()
	if n > _paliers:
		_paliers = n
		var p := salle.borne(b.position.lerp(salle.heros.position, 0.55), 12.0)
		lache("vie", p, true)
		lache("plaque", p, false)


func ombres() -> void:
	for d in sol:
		salle._ombre((d["sp"] as Sprite2D).position, 7.0 if bool(d["gros"]) else 5.0, 0.3)


func lueurs(o: Node2D, tex: Texture2D) -> void:
	for d in sol:
		var r := (30.0 if bool(d["gros"]) else 21.0) * (1.0 + 0.12 * sin(float(d["t"]) * 3.6))
		var p := (d["sp"] as Sprite2D).position - Vector2(0, 9)
		o.draw_texture_rect(tex, Rect2(p - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(0.75, 0.14, 0.22, 0.45) if str(d["g"]) == "vie" else Color(0.24, 0.34, 0.56, 0.3))
