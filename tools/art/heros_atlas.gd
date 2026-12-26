## À lancer dans une copie d'Arcane Surge (utilise HeroModel), avec W = 60 et H = 56 dans hero_model.gd :
## godot --headless --path . --script res://tmp_probe/hero_atlas.gd -- <dossier de sortie>
extends SceneTree
## Planches de l'Épéiste : une ligne par direction (0 = de face, puis sens horaire à l'écran), une colonne par image.
const V := Vector3.ZERO
static func leg(a: float, b: float) -> Dictionary:
	return {"legR": [Vector3(a, 0, 0), V], "legL": [Vector3(b, 0, 0), V]}
static func swing(arm_x: float, arm_y: float, wrist: float, body_y: float, lean: float, la: float, lb: float, glow := 0.0, jump := 0.0) -> Dictionary:
	var d := leg(la, lb)
	d["armR"] = [Vector3(arm_x, arm_y, 0), V]
	d["wpnR"] = [Vector3(wrist, 0, 0), V]
	d["armL"] = [Vector3(-20.0 - arm_y * 0.15, 0, -28), V]
	d["body"] = [Vector3(lean, body_y, 0), V]
	d["head"] = [Vector3(-lean * 0.6, -body_y * 0.7, 0), V]
	d["cape"] = [Vector3(-22.0 - absf(body_y) * 0.5, 0, body_y * 0.4), V]
	d["root"] = [V, Vector3(0, jump, 0)]
	d["_glow"] = glow
	return d
func anims() -> Array:
	var a: Array = []
	var idle := []
	for f in 4:
		var p := HeroModel.pose("idle", f)
		p["armR"] = [Vector3(28, 0, 14), V]
		p["wpnR"] = [Vector3(-72 - (3 if f == 2 else 0), 0, 0), V]
		idle.append(p)
	a.append(["repos", idle])
	var walk := []
	for f in 8:
		var p2 := HeroModel.pose("walk", f)
		var sw := sin(float(f) / 8.0 * TAU)
		p2["legR"] = [Vector3(42.0 * sw, 0, 0), V]
		p2["legL"] = [Vector3(-42.0 * sw, 0, 0), V]
		p2["armR"] = [Vector3(-18 - 10.0 * sw, 0, 16), V]
		p2["wpnR"] = [Vector3(-95, 0, 0), V]
		p2["body"] = [Vector3(-12, 5.0 * sw, 0), V]
		p2["head"] = [Vector3(8, -4.0 * sw, 0), V]
		p2["cape"] = [Vector3(-32.0 - 10.0 * absf(sw), 0, 0), V]
		walk.append(p2)
	a.append(["course", walk])
	a.append(["taille1", [swing(70, -115, -140, -32, 2, -18, 14), swing(86, -70, -172, -18, -8, 24, -20, 0.9), swing(88, 0, -178, 8, -12, 34, -30, 1.0), swing(84, 62, -178, 26, -10, 34, -30, 0.5), swing(70, 84, -160, 30, -6, 26, -22)]])
	a.append(["taille2", [swing(74, 92, -160, 34, 0, 26, -22), swing(86, 58, -176, 20, -8, -22, 26, 0.9), swing(88, -10, -178, -6, -12, -30, 34, 1.0), swing(86, -78, -178, -26, -10, -30, 34, 0.5), swing(70, -104, -160, -32, -4, -22, 24)]])
	a.append(["taille3", [swing(150, 0, -60, -10, 12, -20, 20, 0.0, 1), swing(172, 0, -70, -6, 14, -30, 34, 0.6, 5), swing(150, 0, -130, 0, 2, -10, 40, 1.0, 5), swing(80, 0, -178, 6, -22, 46, -34, 1.0, 0), swing(52, 0, -170, 8, -26, 50, -38, 0.6, 0), swing(48, 0, -165, 6, -20, 40, -32, 0.0, 0)]])
	a.append(["fente", [swing(-10, 0, -100, -30, 6, -20, 30, 0.4), swing(90, 0, -181, 24, -24, 58, -52, 1.0)]])
	a.append(["moulinet", [swing(90, -84, -180, -14, -6, 24, -22, 1.0)]])
	var ds := []
	for f in 2:
		var p3 := swing(-40, 0, -70, 0, -34, 52.0 if f == 0 else -20.0, -46.0 if f == 0 else 36.0)
		p3["cape"] = [Vector3(-66 - 8 * f, 0, 0), V]
		p3["root"] = [V, Vector3(0, -1, 0)]
		ds.append(p3)
	a.append(["esquive", ds])
	a.append(["touche", [HeroModel.pose("hit", 1), HeroModel.pose("hit", 3)]])
	var de := []
	for f in 7: de.append(HeroModel.pose("defeat", f))
	a.append(["defaite", de])
	var vi := []
	for f in 7: vi.append(HeroModel.pose("victory", f))
	a.append(["victoire", vi])
	return a
func _init() -> void:
	var dst: String = OS.get_cmdline_user_args()[0]
	var look := PlayerLook.of({"sil": 1, "head": "longs", "hair": "blanc", "outfit": "cramoisi", "eyes": "cyan"})
	var m := HeroModel.of(look, "humain", "epeiste", {}, {}, false)
	var A := anims()
	var n := 0
	for x in A: n += (x[1] as Array).size()
	var W := m.iw()
	var H := m.ih()
	var out := Image.create(n * W, 8 * H, false, Image.FORMAT_RGBA8)
	var meta := {"w": W, "h": H, "dirs": 8, "anims": {}}
	var c := 0
	for x in A:
		meta["anims"][x[0]] = [c, (x[1] as Array).size()]
		for f in (x[1] as Array).size():
			for k in 8:
				var im := m.frame_pose(PI + k * TAU / 8.0, "%s%d" % [x[0], f], x[1][f], "jour")
				out.blit_rect(im, Rect2i(0, 0, W, H), Vector2i(c * W, k * H))
			c += 1
	out.save_png(dst + "/heros.png")
	FileAccess.open(dst + "/heros.json", FileAccess.WRITE).store_string(JSON.stringify(meta))
	# Morvaen, le guide : mage encapuchonné, au repos.
	var mm := HeroModel.of(PlayerLook.of({"sil": 0, "head": "longs", "hair": "noir", "outfit": "violet", "eyes": "violet"}), "humain", "mage", {}, {}, false)
	var o2 := Image.create(4 * W, H, false, Image.FORMAT_RGBA8)
	for f in 4:
		o2.blit_rect(mm.frame_at(PI, "idle", f, "jour"), Rect2i(0, 0, W, H), Vector2i(f * W, 0))
	o2.save_png(dst + "/morvaen.png")
	print("ok ", n, " images ", W, "x", H)
	quit()
