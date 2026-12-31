class_name Recit
extends Node
## Joue les scènes de data/dialogues.json : répliques, conditions, choix, effets, enchaînements.
## Une scène est une liste : ["qui", "texte"], ou { si, choix, e (effets), l (suite), va (autre scène) }.

var dialogue: Dialogue
var suite := "" ## ce que la scène demande au jeu ensuite : « poules »…


func joue(scene: Variant) -> void:
	suite = ""
	await _lignes(Destin.dialogues.get(scene, []) if scene is String else scene)
	dialogue.ferme()


func _lignes(l: Array) -> void:
	for x: Variant in l:
		if x is Array:
			await dialogue.dit(str(x[0]), str(x[1]))
			continue
		var o: Dictionary = x
		if o.has("si") and not Destin.vrai(str(o["si"])):
			continue
		if o.has("choix"):
			var ouverts: Array = (o["choix"] as Array).filter(func(c: Dictionary) -> bool: return Destin.vrai(str(c.get("si", ""))))
			var i: int = await dialogue.demande(ouverts)
			await _suit(ouverts[i])
		else:
			await _suit(o)


func _suit(o: Dictionary) -> void:
	if o.has("e"):
		var e: Dictionary = o["e"]
		if e.has("aller"):
			suite = str(e["aller"])
		Destin.applique(e)
	if o.has("l"):
		await _lignes(o["l"])
	if o.has("va"):
		await _lignes(Destin.dialogues[o["va"]])


## Un habitant : ce qu'il a de neuf à dire, ses quêtes, son ouvrage, puis de quoi bavarder.
func habitant(id: String) -> void:
	suite = ""
	var g: Dictionary = Destin.dialogues["gens"][id]
	var vus: Dictionary = Destin.d()["vus"]
	var neuf := false
	for s: Array in g["scenes"]:
		if not vus.has(s[1]) and Destin.vrai(str(s[0])):
			vus[s[1]] = true
			await _lignes(Destin.dialogues[s[1]])
			neuf = true
			break
	for q: String in Destin.quetes_de(id):
		var f: Dictionary = Destin.quetes_db[q]
		if Destin.quete_prete(q):
			await dialogue.dit(id, str(f["f"]))
			Destin.rend_quete(q)
			neuf = true
		elif Destin.quete(q) == "":
			Destin.prend_quete(q)
			await dialogue.dit(id, str(f["d"]))
			if Destin.quete_prete(q):
				await dialogue.dit(id, str(f["f"]))
				Destin.rend_quete(q)
			else:
				Destin.fil_noue.emit("Quête : " + str(f["nom"]))
			neuf = true
			break
	if not neuf:
		await dialogue.dit(id, _bavarde(id))
	while true:
		var o: Array = []
		var m := ouvrage(id)
		if m != "":
			var p := Destin.prix_maison(m)
			var v: Dictionary = Destin.village_db[m]
			if p >= 0:
				var niv := Destin.maison(m)
				var ph := Jeu.phrase(v["effets"][niv])
				o.append({"t": "%s %s" % ["Bâtir" if niv == 0 else "Agrandir", (str(v["nom"])).replace("La ", "la ").replace("Le ", "le ").replace("L'", "l'")], "n": "%d éclats : %s" % [p, ph], "k": "batir", "grise": int(Jeu.profil["eclats"]) < p})
		o.append({"t": "Bavarder", "k": "parle"})
		if id == "morvaen":
			o.append({"t": "Ouvrir le grimoire", "n": "Compétences, attributs, runes, quêtes", "k": "carnet"})
		o.append({"t": "Au revoir", "k": "fin"})
		var i: int = await dialogue.demande(o)
		match str(o[i]["k"]):
			"batir":
				if Destin.batit(m):
					Son.joue("level_up", -4.0)
					Destin.fil_noue.emit("%s : niveau %d" % [Destin.village_db[m]["nom"], Destin.maison(m)])
					suite = "rebatir"
					Jeu.sauve()
			"parle":
				await dialogue.dit(id, _bavarde(id))
			"carnet":
				suite = "carnet"
				break
			_:
				break
	dialogue.ferme()


func ouvrage(id: String) -> String:
	for m: String in Destin.village_db:
		if str(Destin.village_db[m]["qui"]) == id:
			return m
	return ""


var _derniers: Dictionary = {}
func _bavarde(id: String) -> String:
	var l: Array[String] = []
	for b: Array in Destin.dialogues["gens"][id]["bavarde"]:
		if Destin.vrai(str(b[0])):
			l.append(str(b[1]))
			if str(b[0]) not in ["", "!souvenir_vendu"]: # ce qui dépend de tes choix revient plus souvent
				l.append(str(b[1]))
	var t: String = l[randi() % l.size()]
	for essai in 6:
		if t != str(_derniers.get(id, "")):
			break
		t = l[randi() % l.size()]
	_derniers[id] = t
	return t


## Signe au-dessus d'un habitant : « ? » quête à rendre, « ! » quête ou scène neuve.
static func signe(id: String) -> String:
	if not (Destin.dialogues["gens"] as Dictionary).has(id):
		return ""
	var s := ""
	for q: String in Destin.quetes_de(id):
		if Destin.quete_prete(q):
			return "?"
		if Destin.quete(q) == "":
			s = "!"
	for x: Array in Destin.dialogues["gens"][id]["scenes"]:
		if not Destin.d()["vus"].has(x[1]) and Destin.vrai(str(x[0])):
			return "!"
	return s
