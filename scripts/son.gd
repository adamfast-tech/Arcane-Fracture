extends Node
## Sons et musiques. Autoload « Son ». Trois volumes réglables, gardés dans le profil : général, musique, effets.

const VOIX := 16
const NIVEAU := {"titre": -7.0, "combat": -8.5, "calme": -5.5, "boss": -8.0, "havre": -6.0, "final": -8.0} ## niveau de chaque genre de musique, en dB
const MARGE := -3.0 ## place laissée pour que plusieurs effets à la fois ne saturent pas
const MORCEAUX := ["Guitares", "Électronique", "Tambours"] ## combats 1 à 3 ; combat_N et calme_N sont le même morceau joué deux façons
const DUREE := 40000 ## playlist : temps minimal d'un morceau, en ms
const CONTACTS := ["Tranchant", "Lourd", "Arcade", "Acier"] ## familles de coups d'épée, 1 à 4
const COUPS := {"coup": 6, "coup_lourd": 3, "coup_crit": 3} ## variantes de chaque contact
var _voix: Array[AudioStreamPlayer] = []
var _i := 0
var _flux: Dictionary = {}
var _dernier: Dictionary = {}
var _tirage: Dictionary = {} ## dernière variante jouée de chaque famille
var _mus: Dictionary = {} ## musique -> lecteur
var _fondu: Dictionary = {} ## musique -> 0 à 1
var _tw: Dictionary = {} ## musique -> fondu en cours
var _titre := "" ## musique en cours
var _genre := "" ## genre demandé par le jeu
var _morceau := 0 ## combat en cours, 1 à 3
var _debut := 0 ## heure de départ du morceau en cours
var _ordre: Array[int] = [] ## suite de la playlist
var _ecoute := false ## le joueur essaie une musique dans les options


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOIX:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voix.append(p)


## Réglage de 0 à 1 vers décibels : la moitié du curseur s'entend à peu près moitié moins fort.
func _vol(genre: String) -> float:
	var v := float(Jeu.profil["vol"]) * float(Jeu.profil["vol_" + genre])
	return linear_to_db(v * v) if v > 0.001 else -80.0


func joue(nom: String, db: float = -6.0, ton: float = 1.0, jeu: float = 0.06) -> void:
	if DisplayServer.get_name() == "headless" or _vol("sons") <= -60.0:
		return
	var t := Time.get_ticks_msec()
	if t - int(_dernier.get(nom, -999)) < 45:
		return
	_dernier[nom] = t
	if not _flux.has(nom):
		_flux[nom] = load("res://assets/sons/%s.ogg" % nom)
	var p := _voix[_i]
	_i = (_i + 1) % VOIX
	p.stream = _flux[nom]
	p.volume_db = db + MARGE + _vol("sons")
	p.pitch_scale = maxf(0.1, ton * (1.0 + randf_range(-jeu, jeu)))
	p.play()


## Joue une variante d'une famille (coup_0, coup_1…), jamais deux fois la même de suite, avec un peu de hasard dans la force
## et la hauteur : deux coups ne sonnent jamais pareil.
func varie(famille: String, n: int, db: float = -6.0, ton: float = 1.0, jeu: float = 0.08) -> void:
	var t := Time.get_ticks_msec()
	if t - int(_dernier.get(famille, -999)) < 45:
		return
	_dernier[famille] = t
	var i := (int(_tirage.get(famille, 0)) + randi_range(1, maxi(1, n - 1))) % n
	_tirage[famille] = i
	joue("%s_%d" % [famille, i], db + randf_range(-1.5, 1.0), ton, jeu)


## Coup d'épée qui touche (« coup », « coup_lourd » ou « coup_crit »), avec le contact choisi par le joueur.
func coup(force: String, db: float) -> void:
	varie("c%d_%s" % [int(Jeu.profil["contact"]), force], COUPS[force], db)


## Nouvelle salle : morceau choisi par le joueur, ou playlist (les trois dans le désordre, puis on remélange). La playlist
## n'avance que si le morceau a eu le temps de vivre ; sinon il reprend sa version combat sans couture.
func combat() -> void:
	if DisplayServer.get_name() == "headless":
		return
	var choix := int(Jeu.profil["morceau"])
	if choix > 0:
		_morceau = choix
	elif _morceau == 0 or not _titre in _paire("combat_%d" % _morceau) or Time.get_ticks_msec() - _debut > DUREE:
		if _ordre.is_empty():
			_ordre = [1, 2, 3]
			_ordre.shuffle()
			if _ordre[0] == _morceau:
				_ordre.reverse()
		_morceau = _ordre.pop_front()
	musique("combat")


## Passe à un genre de musique : titre, combat, calme, boss, ou "" pour le silence.
func musique(genre: String) -> void:
	_genre = genre
	if _morceau == 0:
		_morceau = int(Jeu.profil["morceau"]) if int(Jeu.profil["morceau"]) > 0 else randi_range(1, 3)
	if not _ecoute:
		_passe("%s_%d" % [genre, _morceau] if genre in ["combat", "calme"] else genre)


## Options : fait entendre un combat, puis rend la main au jeu avec 0.
func ecoute(n: int) -> void:
	_ecoute = n > 0
	if _ecoute:
		_passe("combat_%d" % n)
		return
	if int(Jeu.profil["morceau"]) > 0:
		_morceau = int(Jeu.profil["morceau"])
	musique(_genre)


func _paire(nom: String) -> Array:
	var i := nom.get_slice("_", 1)
	return ["combat_" + i, "calme_" + i] if "_" in nom else [nom]


## Les deux versions d'un combat démarrent ensemble et tournent en même temps : seul leur volume change.
## (Dans un navigateur, un morceau lancé au milieu reboucle au mauvais endroit : on part toujours de zéro.)
func _passe(nom: String) -> void:
	if nom == _titre or DisplayServer.get_name() == "headless":
		return
	var paire := _paire(nom)
	var suite := _titre in paire
	_titre = nom
	if nom != "" and not suite:
		_debut = Time.get_ticks_msec()
		for x: String in paire:
			_lance(x)
	for x: String in _mus:
		if x == nom:
			_fond(x, 1.0, 1.4 if x == "titre" or x.begins_with("calme") else 0.35)
		else:
			_fond(x, 0.0, 1.4 if suite else 0.9, not x in paire)


func _lance(nom: String) -> void:
	if not _mus.has(nom):
		var f: AudioStreamOggVorbis = load("res://assets/musique/%s.ogg" % nom)
		f.loop = true
		var p := AudioStreamPlayer.new()
		p.stream = f
		add_child(p)
		_mus[nom] = p
	_fondu[nom] = 0.0
	_regle(nom)
	(_mus[nom] as AudioStreamPlayer).play()


func _fond(nom: String, but: float, dur: float, arret: bool = false) -> void:
	if _tw.has(nom):
		(_tw[nom] as Tween).kill()
	var tw := create_tween()
	_tw[nom] = tw
	tw.tween_method(func(x: float) -> void:
		_fondu[nom] = x
		_regle(nom), float(_fondu[nom]), but, dur)
	if arret:
		tw.tween_callback((_mus[nom] as AudioStreamPlayer).stop)


func _regle(nom: String) -> void:
	(_mus[nom] as AudioStreamPlayer).volume_db = maxf(-80.0, linear_to_db(maxf(0.0001, float(_fondu[nom]))) + float(NIVEAU[nom.get_slice("_", 0)]) + _vol("musique"))


## Change un volume (« vol », « vol_musique » ou « vol_sons ») ; garde le réglage quand le doigt se lève.
func volume(cle: String, v: float, fini: bool = true) -> void:
	Jeu.profil[cle] = snappedf(clampf(v, 0.0, 1.0), 0.05)
	for x: String in _mus:
		_regle(x)
	if fini:
		Jeu.sauve()
