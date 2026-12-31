extends Node
## État de la partie (« run ») et données du jeu. Autoload « Jeu ».

const SALLES := 5 ## salles avant la Sylvarche
const FICHIER := "user://fracture.json"
const ECOLES := {"acier": Color("d8dce8"), "lumiere": Color("ffe9a0"), "vent": Color("9af0d0"), "feu": Color("ff9a4a"), "givre": Color("8fe0ff"),
	"sang": Color("ff5a6e"), "foudre": Color("fff06a"), "arcane": Color("c79aff"), "terre": Color("d0a878"), "ombre": Color("b07aff"), "nature": Color("8fe06a")}
const ELEMENTS := {
	"feu": {"nom": "Feu", "c": Color("ff8a3a"), "c2": Color("ffe08a")}, "givre": {"nom": "Givre", "c": Color("7fd0ff"), "c2": Color("e8fbff")},
	"foudre": {"nom": "Foudre", "c": Color("ffe25a"), "c2": Color("fffbd0")}, "vent": {"nom": "Vent", "c": Color("7af0c0"), "c2": Color("e0fff2")},
	"lumiere": {"nom": "Lumière", "c": Color("ffd98a"), "c2": Color("fffbe8")}, "ombre": {"nom": "Ombre", "c": Color("a060ff"), "c2": Color("e8c8ff")},
	"nature": {"nom": "Nature", "c": Color("86e05a"), "c2": Color("e8ffc0")}, "terre": {"nom": "Terre", "c": Color("d09a5e"), "c2": Color("ffe6c0")},
}
const ATTRIBUTS := {
	"force": ["Force", "+3 % de dégâts d'attaque", {"att": 3.0}], "esprit": ["Esprit", "+3 % de dégâts des runes, +1 % des fusions", {"rune": 3.0, "fusion": 1.0}],
	"vigueur": ["Vigueur", "+5 PV", {"pv": 5.0}], "celerite": ["Célérité", "+1,5 % de cadence, +0,8 % de vitesse", {"cad": 1.5, "vit": 0.8}],
	"destin": ["Destin", "+1 % de critique, +4 % d'éclats", {"crit": 1.0, "ecl": 4.0}],
}
## Statistiques modifiables : phrase montrée au joueur.
const STATS := {"att": "+%s %% de dégâts d'attaque", "rune": "+%s %% de dégâts des runes", "fusion": "+%s %% de dégâts des fusions", "crit": "+%s %% de critique", "critd": "+%s %% de dégâts critiques",
	"cad": "+%s %% de cadence", "vit": "+%s %% de vitesse", "pv": "+%s PV", "arm": "+%s %% d'armure", "cd": "−%s %% de recharge", "vol": "%s %% de vol de vie", "esq": "+%s charge d'esquive",
	"regen": "+%s PV à chaque salle vidée", "bouc": "+%s de bouclier au début de chaque salle", "inv": "+%s %% de dégâts des alliés", "invn": "+%s allié", "ult": "+%s %% de charge d'ultime",
	"ultd": "+%s %% de dégâts d'ultime", "zone": "+%s %% d'étendue des sorts", "proj": "+%s projectile", "ecl": "+%s %% d'éclats", "xp": "+%s %% d'expérience", "e_feu": "+%s %% de dégâts de feu",
	"e_givre": "+%s %% de dégâts de givre", "e_foudre": "+%s %% de dégâts de foudre", "e_vent": "+%s %% de dégâts de vent", "e_lumiere": "+%s %% de dégâts de lumière",
	"e_ombre": "+%s %% de dégâts d'ombre", "e_nature": "+%s %% de dégâts de nature", "e_terre": "+%s %% de dégâts de terre",
	"orbe": "+%s Orbe d'Écho au départ", "relance": "+%s relance des Échos par partie", "carte": "+%s Écho proposé"}
const NIVEAU_MAX := 30
const SEUILS := [0, 0, 3, 3, 6, 6, 10] ## points à avoir dans la branche pour chaque nœud ; la clé en demande 13
const SEUIL_CLE := 13
const CLES_MAX := 2
const RANGS := [["Commun", Color("9fb0c8")], ["Rare", Color("7fc8ff")], ["Légendaire", Color("ffc860")]]

var echos_db: Dictionary = {}
var ennemis_db: Dictionary = {}
var textes: Dictionary = {}
var classes_db: Dictionary = {}
var fusions_db: Dictionary = {}
var accents_db: Dictionary = {}
var _runes_db: Dictionary = {}
var comp_db: Dictionary = {}
var classe := "epeiste"
var cl: Dictionary = {} ## fiche de la classe en cours
var runes: Dictionary = {} ## élément -> {nom, forme, cd, icone, desc, o, c, c2, el}
var ult := 0.0 ## jauge de l'ultime, 0 à 100
var gains: Dictionary = {"xp": 0, "eclats": 0, "niveaux": 0} ## de la partie en cours
var _st: Dictionary = {} ## statistiques cumulées : compétences, attributs, village
var _cles: Array[String] = []
signal niveau_gagne(niv: int)

var zone := 1 ## 1 : bois, 2 : collines, 3 : marais, 4 : Cœur de l'Écho
var salle := 1 ## 1 à SALLES, puis SALLES + 1 : le boss
var regions: Array = []
var genre := "echo" ## genre de la salle en cours : voir Salle.PORTAILS, plus « village »
var pv := 100.0
var pv_max := 100.0
var bouclier := 0.0 ## gardé de salle en salle ; voir Heros.protege()
var disette := 0 ## ennemis tombés depuis le dernier butin
const ORBES_MAX := 3
var sceaux := 1 ## Retours d'Écho restants
var echos: Dictionary = {}
var elite_vue := false
var rencontre := "" ## la rencontre de la salle en cours
var boni := 0.0 ## bonus de dégâts gagné en route, jusqu'à la fin de la partie
var relances := 0
var pari := false
var saut := 0 ## salles à sauter (ou à refaire) au prochain portail
var usages: Dictionary = {} ## ce qui ne sert qu'une fois par partie
var temps := 0.0
var tues := 0
var sorts: Array = ["foudre", "vent"] ## runes équipées sur les deux boutons
var roue := 2 ## ouverture du grimoire : 1, bouton à part ; 2, deux appuis rapides
var lumiere_voulue := true ## choix du joueur, appliqué à la salle suivante
var lumiere := false ## éclairage réaliste dans la salle en cours : lampes, ombres portées, flaques, brume (avec hd)
var coupe := "" ## mesure : morceaux de l'éclairage à couper (?coupe=brume+sol+acteurs+reflets+ombres)
var hd := true ## graphismes deux fois plus fins
var secousses := 1.0 ## force des secousses d'écran, réglage du joueur
var chiffres := true ## montrer les dégâts
var rng := RandomNumberGenerator.new()
var profil: Dictionary = {"parties": 0, "victoires": 0, "record": 0.0, "salle_max": 0, "vol": 1.0, "vol_musique": 0.8, "vol_sons": 1.0, "contact": 1, "morceau": 0, "roue": 2, "eclairage": true,
	"classe": "epeiste", "classes": {}, "eclats": 0, "secousses": 1.0, "chiffres": true, "difficulte": 1}


func _ready() -> void:
	echos_db = _json("res://data/echos.json")
	ennemis_db = _json("res://data/ennemis.json")
	textes = _json("res://data/textes.json")
	var c0: Dictionary = _json("res://data/classes.json")
	classes_db = c0["classes"]
	fusions_db = c0["fusions"]
	accents_db = c0["accents"]
	_runes_db = c0["runes"]
	comp_db = _json("res://data/competences.json")
	if FileAccess.file_exists(FICHIER):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
		if d is Dictionary:
			profil.merge(d, true)
			if not (d as Dictionary).has("classes"): # d'avant l'histoire et les classes : tout commence, réglages gardés
				profil.merge({"parties": 0, "victoires": 0, "record": 0.0, "salle_max": 0}, true)
			if not bool(profil.get("son", true)): # ancien bouton « Son : non »
				profil["vol"] = 0.0
			profil.erase("son")
			profil.erase("musique")
			profil.erase("lumiere") # ancien réglage, enregistré « non » sans que le joueur l'ait choisi
	roue = clampi(int(profil["roue"]), 1, 2)
	profil["contact"] = clampi(int(profil["contact"]), 1, 4)
	profil["morceau"] = clampi(int(profil["morceau"]), 0, 3)
	lumiere_voulue = bool(profil["eclairage"])
	secousses = clampf(float(profil["secousses"]), 0.0, 1.5)
	chiffres = bool(profil["chiffres"])
	choisit_classe(str(profil["classe"]))


func _json(chemin: String) -> Dictionary:
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(chemin))
	return d if d is Dictionary else {}


func regle_roue(r: int) -> void:
	roue = r
	profil["roue"] = r
	sauve()


## Options du son : « contact » (1 à 4) ou « morceau » (0, playlist ; 1 à 3).
func regle_son(cle: String, n: int) -> void:
	profil[cle] = n
	sauve()


func regle_lumiere(oui: bool) -> void:
	lumiere_voulue = oui
	profil["eclairage"] = oui
	sauve()


const DIFFICULTES := [["Récit", 0.6, "Les ennemis frappent bien moins fort."], ["Normal", 1.0, "Le jeu tel qu'il est pensé."], ["Fracturé", 1.35, "Les coups font très mal, et +40 % d'éclats."]]


## Multiplicateur des dégâts reçus.
func difficulte() -> float:
	return float(DIFFICULTES[clampi(int(profil["difficulte"]), 0, 2)][1])


func sauve() -> void:
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(profil))


func nouvelle(graine: int = -1) -> void:
	if graine >= 0:
		rng.seed = graine
	else:
		rng.randomize()
	zone = 1
	salle = 1
	genre = "echo"
	choisit_classe(classe)
	pv_max = float(cl["pv"]) + st("pv")
	pv = pv_max
	bouclier = 0.0
	disette = 0
	sceaux = 1 + (1 if cle("phylactere") else 0) + int(st("orbe"))
	echos = {}
	ult = 0.0
	gains = {"xp": 0, "eclats": 0, "niveaux": 0}
	usages = {}
	elite_vue = false
	boni = 0.0
	saut = 0
	pari = false
	relances = int(st("relance"))
	Destin.denoue("pari")
	temps = 0.0
	tues = 0


func fin(gagne: bool) -> void:
	profil.erase("partie")
	profil["parties"] = int(profil["parties"]) + 1
	profil["salle_max"] = maxi(int(profil["salle_max"]), salle)
	profil["avancee"] = maxi(int(profil.get("avancee", 0)), (zone - 1) * (SALLES + 1) + salle)
	profil["dernier"] = classe
	Destin.compte_unique("classes", classe)
	if gagne:
		profil["victoires"] = int(profil["victoires"]) + 1
		prog()["victoires"] = int(prog()["victoires"]) + 1
		if float(profil["record"]) <= 0.0 or temps < float(profil["record"]):
			profil["record"] = temps
	if Destin.a("graine_plantee"):
		Destin.compte("arbre_age")
	sauve()


## La tombe du héros : elle sera au village, et parfois sur son chemin.
func tombe(par: String) -> void:
	if not profil.has("morts"):
		profil["morts"] = []
	var m: Array = profil["morts"]
	m.append({"classe": classe, "niv": int(prog()["niv"]), "par": par, "ou": str(region()["nom"])})
	profil["nb_morts"] = int(profil.get("nb_morts", 0)) + 1
	while m.size() > 12:
		m.pop_front()


## La partie en cours, gardée à chaque portail : on peut fermer le jeu et reprendre.
func photo() -> void:
	profil["partie"] = {"zone": zone, "salle": salle, "genre": genre, "rencontre": rencontre, "classe": classe, "pv": pv, "pv_max": pv_max, "bouclier": bouclier, "sceaux": sceaux, "echos": echos.duplicate(), "ult": ult, "gains": gains.duplicate(),
		"usages": usages.duplicate(true), "elite_vue": elite_vue, "temps": temps, "tues": tues, "boni": boni, "relances": relances, "graine": str(rng.seed), "etat": str(rng.state)}
	sauve()


func reprend() -> bool:
	var p: Dictionary = profil.get("partie", {})
	if p.is_empty() or not classes_db.has(str(p["classe"])):
		return false
	choisit_classe(str(p["classe"]))
	for k: String in ["zone", "salle", "sceaux", "tues", "relances"]:
		set(k, int(p[k]))
	for k: String in ["pv", "pv_max", "ult", "temps", "boni"]:
		set(k, float(p[k]))
	bouclier = float(p.get("bouclier", 0.0))
	for k: String in ["genre", "rencontre"]:
		set(k, str(p[k]))
	echos = {}
	for id: String in p["echos"]:
		if echos_db.has(id):
			echos[id] = int(p["echos"][id])
	gains = p["gains"]
	usages = p["usages"]
	elite_vue = bool(p["elite_vue"])
	saut = 0
	rng.seed = str(p["graine"]).to_int()
	rng.state = str(p["etat"]).to_int()
	return true


func prog(id: String = "") -> Dictionary:
	if id == "":
		id = classe
	var t: Dictionary = profil["classes"]
	if not t.has(id):
		t[id] = {}
	var p: Dictionary = t[id]
	var ordre: Array = classes_db[id]["ordre_runes"]
	p.merge({"niv": 1, "xp": 0, "attr": {}, "comp": {}, "roue": ordre.slice(0, 4), "boutons": ordre.slice(0, 2), "victoires": 0})
	return p


func choisit_classe(id: String) -> void:
	if not classes_db.has(id):
		id = "epeiste"
	classe = id
	profil["classe"] = id
	cl = classes_db[id]
	runes = {}
	for e: String in _runes_db[id]:
		runes[e] = fiche_rune(id, e)
	var p := prog()
	sorts = (p["boutons"] as Array).duplicate()
	calcule()


func fiche_rune(id: String, e: String) -> Dictionary:
	var a: Array = _runes_db[id][e]
	return {"el": e, "nom": a[0], "forme": a[1], "cd": float(a[2]), "icone": a[3], "desc": a[4], "o": a[5], "c": ELEMENTS[e]["c"], "c2": ELEMENTS[e]["c2"]}


## Runes connues : quatre au départ, puis une aux niveaux 3, 6, 9 et 12.
func connues(id: String = "") -> Array:
	var c := id if id != "" else classe
	return (classes_db[c]["ordre_runes"] as Array).slice(0, 4 + clampi(int(prog(c)["niv"]) / 3, 0, 4))


func roue_runes() -> Array:
	return prog()["roue"]


func equipe(el: String, place: int) -> void:
	var r: Array = prog()["roue"]
	var i := r.find(el)
	if i >= 0:
		r[i] = r[place]
	var ancien := str(r[place])
	r[place] = el
	for k in 2:
		if not r.has(sorts[k]):
			sorts[k] = el if str(sorts[k]) == ancien and sorts[1 - k] != el else (r.filter(func(x: String) -> bool: return x != sorts[1 - k]) as Array)[0]
	garde_boutons()


func garde_boutons() -> void:
	prog()["boutons"] = sorts.duplicate()


func st(k: String) -> float:
	return float(_st.get(k, 0.0))


func cle(f: String) -> bool:
	return f in _cles


func calcule() -> void:
	_st = {}
	_cles.clear()
	var p := prog()
	for a: String in p["attr"]:
		_cumule(ATTRIBUTS[a][2], float(p["attr"][a]))
	for id: String in p["comp"]:
		var n := int(p["comp"][id])
		var b: Dictionary = comp_db[classe][int(id.get_slice("_", 0))]
		var q := id.get_slice("_", 1)
		if n <= 0:
			continue
		if q == "c":
			_cles.append(str(b["cle"][2]))
		else:
			_cumule(b["noeuds"][int(q)][2], float(n))
	for m: Array in Destin.bonus():
		_cumule(m[0], float(m[1]))


func _cumule(m: Dictionary, n: float) -> void:
	for k: String in m:
		_st[k] = float(_st.get(k, 0.0)) + float(m[k]) * n


func xp_voulue(niv: int) -> int:
	return int(60.0 + 34.0 * niv + 6.0 * niv * niv)


func gagne_xp(v: float) -> void:
	var p := prog()
	if int(p["niv"]) >= NIVEAU_MAX:
		return
	v *= (1.0 + st("xp") * 0.01) * (1.0 + 0.25 * tour())
	gains["xp"] = int(gains["xp"]) + int(v)
	p["xp"] = int(p["xp"]) + int(v)
	while int(p["niv"]) < NIVEAU_MAX and int(p["xp"]) >= xp_voulue(int(p["niv"])):
		p["xp"] = int(p["xp"]) - xp_voulue(int(p["niv"]))
		p["niv"] = int(p["niv"]) + 1
		gains["niveaux"] = int(gains["niveaux"]) + 1
		niveau_gagne.emit(int(p["niv"]))


func gagne_eclats(v: float) -> int:
	var e := roundi(v * (1.0 + st("ecl") * 0.01) * (1.4 if int(profil["difficulte"]) == 2 else 1.0) * (1.0 + 0.25 * tour()))
	gains["eclats"] = int(gains["eclats"]) + e
	profil["eclats"] = int(profil["eclats"]) + e
	return e


## Deux points d'attribut et un point de compétence par niveau gagné.
func points_attr() -> int:
	var p := prog()
	var u := 0
	for a: String in p["attr"]:
		u += int(p["attr"][a])
	return (int(p["niv"]) - 1) * 2 - u


func points_comp() -> int:
	var p := prog()
	var u := 0
	for a: String in p["comp"]:
		u += int(p["comp"][a])
	return int(p["niv"]) - 1 + int(profil.get("pages", 0)) - u


func dans_branche(b: int) -> int:
	var u := 0
	for id: String in prog()["comp"]:
		if int(id.get_slice("_", 0)) == b and id.get_slice("_", 1) != "c":
			u += int(prog()["comp"][id])
	return u


func rang_comp(id: String) -> int:
	return int((prog()["comp"] as Dictionary).get(id, 0))


## Vide si la compétence peut être prise ; sinon, la raison.
func refus_comp(id: String) -> String:
	var b := int(id.get_slice("_", 0))
	var q := id.get_slice("_", 1)
	var maxi_ := 1 if q == "c" else int(comp_db[classe][b]["noeuds"][int(q)][1])
	if rang_comp(id) >= maxi_:
		return "Rang maximal"
	var s := SEUIL_CLE if q == "c" else int(SEUILS[int(q)])
	if dans_branche(b) < s:
		return "Demande %d points dans la branche" % s
	if q == "c" and _cles.size() >= CLES_MAX:
		return "Deux Clés de voûte au plus"
	return "" if points_comp() > 0 else "Aucun point"


func prend_comp(id: String) -> bool:
	if refus_comp(id) != "":
		return false
	prog()["comp"][id] = rang_comp(id) + 1
	_apres_points()
	return true


func prend_attr(a: String) -> bool:
	if points_attr() <= 0:
		return false
	var t: Dictionary = prog()["attr"]
	t[a] = int(t.get(a, 0)) + 1
	_apres_points()
	return true


func oublie() -> void:
	prog()["attr"] = {}
	prog()["comp"] = {}
	_apres_points()


## La vie maximale suit les points dépensés, même en pleine partie.
func _apres_points() -> void:
	var a := st("pv")
	calcule()
	var d := st("pv") - a
	pv_max += d
	pv = clampf(pv + maxf(0.0, d), 1.0, pv_max)
	sauve()


static func phrase(m: Dictionary) -> String:
	var l: PackedStringArray = []
	for k: String in m:
		var x := float(m[k])
		l.append(str(STATS[k]) % (str(int(x)) if is_equal_approx(x, roundf(x)) else str(snappedf(x, 0.1)).replace(".", ",")))
	return ", ".join(l)


## Nom d'une fusion pour la classe en cours : propre à la classe, ou nom commun suivi de son accent.
func nom_fusion(cle_f: String, id: String = "") -> String:
	var a: Array = accents_db[id if id != "" else classe]
	return str((a[1] as Dictionary).get(cle_f, fusions_db[cle_f][0]))


func fusion_signature(cle_f: String) -> bool:
	return (accents_db[classe][1] as Dictionary).has(cle_f)


## Nombre d'exemplaires d'un Écho.
func n(id: String) -> int:
	return int(echos.get(id, 0))


func prend(id: String) -> void:
	echos[id] = n(id) + 1
	match id:
		"coeur_aube":
			pv_max += 25.0
			pv = minf(pv_max, pv + 25.0)
		"sceau_fele":
			sceaux = mini(ORBES_MAX, sceaux + 1)
		"gateau":
			pv = minf(pv_max, pv + 40.0)


## Tirage d'Échos au choix ; rang_min : rang minimal garanti de chaque carte.
func tirage(combien: int, rang_min: int = 0) -> Array[String]:
	var out: Array[String] = []
	while out.size() < combien:
		var bassin: Array[String] = []
		var poids: Array[float] = []
		var total := 0.0
		for id: String in echos_db:
			var e: Dictionary = echos_db[id]
			if id in out or n(id) >= int(e["max"]) or int(e["rang"]) < rang_min or (e.has("classes") and classe not in e["classes"]):
				continue
			var p: float = [1.0, 0.75, 0.4][int(e["rang"])]
			bassin.append(id)
			poids.append(p)
			total += p
		if bassin.is_empty():
			if rang_min == 0:
				break
			rang_min = 0
			continue
		var x := rng.randf() * total
		for i in bassin.size():
			x -= poids[i]
			if x <= 0.0 or i == bassin.size() - 1:
				out.append(bassin[i])
				break
	return out


## Genres des portails qui s'ouvrent après la salle en cours.
func region() -> Dictionary:
	if regions.is_empty():
		regions = _json("res://data/regions.json")["r"]
	return regions[4 if genre == "village" else clampi(zone - 1, 0, 3)]


## Boucle choisie au départ : chaque fin en ouvre une de plus. Ennemis plus forts, XP et éclats en plus.
func tour() -> int:
	return clampi(int(profil.get("tour", 0)), 0, int(profil.get("boucle", 0)))


## Vie des ennemis selon la région : le héros, lui, a gagné des Échos et des niveaux.
func durete() -> float:
	return [1.0, 1.35, 1.75, 2.0][clampi(zone - 1, 0, 3)] * (1.0 + 0.3 * tour())


## Force des coups ennemis : la région, et chaque boucle terminée.
func danger() -> float:
	return [1.0, 1.4, 1.85, 2.1][clampi(zone - 1, 0, 3)] * (1.0 + 0.2 * tour())


## Avancée dans la partie, de 0 à 1.
func avancee() -> float:
	return clampf(((zone - 1) * (SALLES + 1) + salle - 1) / 19.0, 0.0, 1.0)


func portails() -> Array[String]:
	if zone == 4:
		return ["boss"]
	if salle >= SALLES:
		return ["boss"]
	if salle in [2, 4]: # une rencontre par moitié de région
		return ["echo" if rng.randf() < 0.6 else "tumulte", "rencontre"]
	var choix: Array[String] = ["echo"]
	var autres: Array[String] = ["tumulte"]
	if salle >= 2:
		autres.append("source")
	if salle >= 2 and not elite_vue:
		autres.append("elite")
	if pv < pv_max * 0.45 and salle >= 2:
		if rng.randf() < 0.7:
			autres.assign(["source"])
	choix.append(autres[rng.randi() % autres.size()])
	return choix


func chrono(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]
