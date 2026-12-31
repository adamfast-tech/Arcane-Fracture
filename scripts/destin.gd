extends Node
## Autoload « Destin » : ce que le joueur a choisi et ce qui en découle. Fils du temps, quêtes, village, chroniques.
## Tout est rangé dans le profil : { fils, compteurs, uniques, quetes, village, codex }.

signal fil_noue(texte: String) ## un choix vient de changer quelque chose
signal quete_finie(nom: String)

var quetes_db: Dictionary = {}
var village_db: Dictionary = {}
var dialogues: Dictionary = {}
var codex_db: Dictionary = {}
var _pret := false


func _charge() -> void:
	if _pret:
		return
	_pret = true
	quetes_db = Jeu._json("res://data/quetes.json")
	village_db = Jeu._json("res://data/village.json")
	dialogues = Jeu._json("res://data/dialogues.json")
	codex_db = Jeu._json("res://data/chroniques.json")


func _ready() -> void:
	_charge()


func d() -> Dictionary:
	if not Jeu.profil.has("destin"):
		Jeu.profil["destin"] = {}
	var x: Dictionary = Jeu.profil["destin"]
	for k: String in ["fils", "compteurs", "quetes", "village", "uniques", "codex", "vus"]:
		if not x.has(k):
			x[k] = {}
	return x


# ---------------------------------------------------------------- fils du temps

func fil(id: String) -> Variant:
	return d()["fils"].get(id, null)


func a(id: String) -> bool:
	return d()["fils"].has(id)


func noue(id: String, v: Variant = true) -> void:
	d()["fils"][id] = v


func denoue(id: String) -> void:
	(d()["fils"] as Dictionary).erase(id)


## Condition écrite dans les données : « fil », « !fil », « fil=valeur », « victoires>2 », plusieurs séparées par des virgules.
func vrai(c: String) -> bool:
	if c == "":
		return true
	for x: String in c.split(",", false):
		x = x.strip_edges()
		var ok := false
		if x.contains(">"):
			ok = valeur(x.get_slice(">", 0)) > float(x.get_slice(">", 1))
		elif x.contains("<"):
			ok = valeur(x.get_slice("<", 0)) < float(x.get_slice("<", 1))
		elif x.contains("="):
			var g := x.get_slice("=", 0)
			var dr := x.get_slice("=", 1)
			ok = (Jeu.classe == dr) if g == "classe" else str(fil(g)) == dr
		elif x.begins_with("!"):
			ok = not a(x.substr(1))
		else:
			ok = a(x)
		if not ok:
			return false
	return true


func valeur(k: String) -> float:
	match k:
		"eclats":
			return float(Jeu.profil["eclats"])
		"niveau":
			return float(Jeu.prog()["niv"])
		"victoires", "parties":
			return float(Jeu.profil[k])
		"pv":
			return Jeu.pv
		"morts":
			return float(Jeu.profil.get("nb_morts", 0))
		"echos":
			return float(Jeu.echos.size())
		"maisons":
			var n := 0
			for v: Variant in d()["village"].values():
				n += int(v)
			return float(n)
	return float(d()["compteurs"].get(k, 0))


# ---------------------------------------------------------------- compteurs et quêtes

func compte(k: String, n: int = 1) -> void:
	var c: Dictionary = d()["compteurs"]
	c[k] = int(c.get(k, 0)) + n


## Garde le plus grand.
func releve(k: String, n: int) -> void:
	var c: Dictionary = d()["compteurs"]
	c[k] = maxi(int(c.get(k, 0)), n)


## Compte des choses différentes : fusions vues, classes jouées…
func compte_unique(k: String, quoi: String) -> void:
	var u: Dictionary = d()["uniques"]
	if not u.has(k):
		u[k] = {}
	u[k][quoi] = true
	releve(k, (u[k] as Dictionary).size())


func quete(id: String) -> String:
	return str(d()["quetes"].get(id, ""))


func prend_quete(id: String) -> void:
	if quete(id) == "":
		d()["quetes"][id] = "prise"
		var q: Dictionary = quetes_db[id]
		if bool(q.get("remise", false)): # compte seulement à partir de maintenant
			d()["compteurs"][q["compte"]] = 0


func avancee(id: String) -> Array:
	var q: Dictionary = quetes_db[id]
	if q.has("si"):
		return [1 if vrai(str(q["si"])) else 0, 1]
	return [mini(int(valeur(str(q["compte"]))), int(q["n"])), int(q["n"])]


func quete_prete(id: String) -> bool:
	var v := avancee(id)
	return quete(id) == "prise" and int(v[0]) >= int(v[1])


func rend_quete(id: String) -> void:
	if not quete_prete(id):
		return
	d()["quetes"][id] = "finie"
	applique(quetes_db[id].get("prix", {}))
	quete_finie.emit(str(quetes_db[id]["nom"]))
	Jeu.sauve()


## Quêtes qu'un habitant propose ou attend.
func quetes_de(qui: String) -> Array:
	var l: Array = []
	for id: String in quetes_db:
		var q: Dictionary = quetes_db[id]
		if str(q["qui"]) == qui and quete(id) != "finie" and vrai(str(q.get("ouvre", ""))):
			l.append(id)
	return l


# ---------------------------------------------------------------- effets d'un choix

## Effets écrits dans les données : fil, defait, eclats, xp, pv, pvmax, pages, echo, orbe, ult, codex, compte, texte, quete, bouclier.
func applique(f: Dictionary) -> void:
	for k: String in f:
		var v: Variant = f[k]
		match k:
			"fil":
				for x: String in str(v).split(","):
					if x.contains("="):
						noue(x.get_slice("=", 0), x.get_slice("=", 1))
					else:
						noue(x)
			"defait":
				for x: String in str(v).split(","):
					denoue(x)
			"eclats":
				if float(v) >= 0.0:
					Jeu.gagne_eclats(float(v))
				else:
					Jeu.profil["eclats"] = maxi(0, int(Jeu.profil["eclats"]) + int(v))
			"xp":
				Jeu.gagne_xp(float(v))
			"pv":
				Jeu.pv = clampf(Jeu.pv + float(v), 1.0, Jeu.pv_max)
			"pvmax":
				Jeu.pv_max = maxf(20.0, Jeu.pv_max + float(v))
				Jeu.pv = clampf(Jeu.pv + maxf(0.0, float(v)), 1.0, Jeu.pv_max)
			"pages":
				Jeu.profil["pages"] = int(Jeu.profil.get("pages", 0)) + int(v)
			"pvk":
				Jeu.pv = minf(Jeu.pv_max, Jeu.pv + Jeu.pv_max * float(v))
			"boni":
				Jeu.boni += float(v)
			"pacte":
				Jeu.boni += 0.3
			"saut":
				Jeu.saut = int(v)
			"zero":
				d()["compteurs"][str(v)] = 0
			"hasard":
				applique((v as Array)[randi() % (v as Array).size()])
			"perd_echo":
				if not Jeu.echos.is_empty():
					var ke: String = Jeu.echos.keys()[randi() % Jeu.echos.size()]
					Jeu.echos.erase(ke)
					fil_noue.emit("Perdu : " + str(Jeu.echos_db[ke]["nom"]))
			"echo", "echo2":
				if str(v) == "?":
					var t := Jeu.tirage(1, 0)
					_offre(t)
				elif str(v) == "??":
					var t := Jeu.tirage(1, 1)
					_offre(t)
				else:
					Jeu.prend(str(v))
			"orbe":
				Jeu.sceaux = clampi(Jeu.sceaux + int(v), 0, Jeu.ORBES_MAX)
			"ult":
				Jeu.ult = clampf(Jeu.ult + float(v), 0.0, 100.0)
			"codex":
				trouve(str(v))
			"compte":
				compte(str(v))
			"quete":
				prend_quete(str(v))
			"texte":
				fil_noue.emit(str(v))


func _offre(t: Array[String]) -> void:
	if not t.is_empty():
		Jeu.prend(t[0])
		fil_noue.emit("Écho : %s. %s" % [Jeu.echos_db[t[0]]["nom"], Jeu.echos_db[t[0]]["desc"]])


func trouve(id: String) -> void:
	if codex_db.has(id) and not d()["codex"].has(id):
		d()["codex"][id] = true
		fil_noue.emit("Chronique : " + str(codex_db[id]["nom"]))
		releve("chroniques", (d()["codex"] as Dictionary).size())


# ---------------------------------------------------------------- village

func maison(id: String) -> int:
	return int(d()["village"].get(id, 0))


func prix_maison(id: String) -> int:
	var p: Array = village_db[id]["prix"]
	return int(p[maison(id)]) if maison(id) < p.size() else -1


func batit(id: String) -> bool:
	var p := prix_maison(id)
	if p < 0 or int(Jeu.profil["eclats"]) < p:
		return false
	Jeu.profil["eclats"] = int(Jeu.profil["eclats"]) - p
	d()["village"][id] = maison(id) + 1
	Jeu._apres_points()
	return true


## Bonus permanents : village et certains fils du temps. Liste de [effets, multiplicateur].
func bonus() -> Array:
	_charge()
	var l: Array = []
	for id: String in village_db:
		for i in maison(id):
			l.append([village_db[id]["effets"][i], 1.0])
	for id: String in d()["quetes"]:
		if quete(id) == "finie" and quetes_db.has(id) and (quetes_db[id] as Dictionary).has("bonus"):
			l.append([quetes_db[id]["bonus"], 1.0])
	return l
