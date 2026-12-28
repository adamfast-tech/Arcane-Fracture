extends Node
## État de la partie (« run ») et données du jeu. Autoload « Jeu ».

const SALLES := 5 ## salles avant la Sylvarche
const FICHIER := "user://fracture.json"
const ECOLES := {"acier": Color("d8dce8"), "lumiere": Color("ffe9a0"), "vent": Color("9af0d0"), "feu": Color("ff9a4a"), "givre": Color("8fe0ff"),
	"sang": Color("ff5a6e"), "foudre": Color("fff06a"), "arcane": Color("c79aff")}
const RANGS := [["Commun", Color("9fb0c8")], ["Rare", Color("7fc8ff")], ["Légendaire", Color("ffc860")]]

var echos_db: Dictionary = {}
var ennemis_db: Dictionary = {}
var textes: Dictionary = {}

var salle := 1 ## 1 à SALLES, puis SALLES + 1 : le boss
var genre := "echo" ## genre de la salle en cours : echo, source, tumulte, elite, boss
var pv := 100.0
var pv_max := 100.0
var sceaux := 1 ## Retours d'Écho restants
var echos: Dictionary = {}
var elite_vue := false
var temps := 0.0
var tues := 0
var sorts: Array = ["foudre", "vent"] ## runes équipées sur les deux boutons
var roue := 2 ## ouverture du grimoire : 1, bouton à part ; 2, deux appuis rapides
var lumiere_voulue := true ## choix du joueur, appliqué à la salle suivante
var lumiere := false ## éclairage réaliste dans la salle en cours : lampes, ombres portées, flaques, brume (avec hd)
var coupe := "" ## mesure : morceaux de l'éclairage à couper (?coupe=brume+sol+acteurs+reflets+ombres)
var hd := true ## graphismes deux fois plus fins
var rng := RandomNumberGenerator.new()
var profil: Dictionary = {"parties": 0, "victoires": 0, "record": 0.0, "salle_max": 0, "vol": 1.0, "vol_musique": 0.8, "vol_sons": 1.0, "contact": 1, "morceau": 0, "eclair": 0, "roue": 2, "eclairage": true}


func _ready() -> void:
	echos_db = _json("res://data/echos.json")
	ennemis_db = _json("res://data/ennemis.json")
	textes = _json("res://data/textes.json")
	if FileAccess.file_exists(FICHIER):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
		if d is Dictionary:
			profil.merge(d, true)
			if not bool(profil.get("son", true)): # ancien bouton « Son : non »
				profil["vol"] = 0.0
			profil.erase("son")
			profil.erase("musique")
			profil.erase("lumiere") # ancien réglage, enregistré « non » sans que le joueur l'ait choisi
	roue = clampi(int(profil["roue"]), 1, 2)
	profil["contact"] = clampi(int(profil["contact"]), 1, 4)
	profil["morceau"] = clampi(int(profil["morceau"]), 0, 3)
	lumiere_voulue = bool(profil["eclairage"])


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


func sauve() -> void:
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(profil))


func nouvelle(graine: int = -1) -> void:
	if graine >= 0:
		rng.seed = graine
	else:
		rng.randomize()
	salle = 1
	genre = "echo"
	pv = 100.0
	pv_max = 100.0
	sceaux = 1
	sorts = ["foudre", "vent"]
	echos = {}
	elite_vue = false
	temps = 0.0
	tues = 0


func fin(gagne: bool) -> void:
	profil["parties"] = int(profil["parties"]) + 1
	profil["salle_max"] = maxi(int(profil["salle_max"]), salle)
	if gagne:
		profil["victoires"] = int(profil["victoires"]) + 1
		if float(profil["record"]) <= 0.0 or temps < float(profil["record"]):
			profil["record"] = temps
	sauve()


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
			sceaux += 1


## Tirage d'Échos au choix ; rang_min : rang minimal garanti de chaque carte.
func tirage(combien: int, rang_min: int = 0) -> Array[String]:
	var out: Array[String] = []
	while out.size() < combien:
		var bassin: Array[String] = []
		var poids: Array[float] = []
		var total := 0.0
		for id: String in echos_db:
			var e: Dictionary = echos_db[id]
			if id in out or n(id) >= int(e["max"]) or int(e["rang"]) < rang_min:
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
func portails() -> Array[String]:
	if salle >= SALLES:
		return ["boss"]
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
