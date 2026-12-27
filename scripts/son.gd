extends Node
## Sons et musiques. Autoload « Son ». Trois volumes réglables, gardés dans le profil : général, musique, effets.

const VOIX := 16
const NIVEAU := {"titre": -7.0, "combat": -8.5, "calme": -5.5, "boss": -8.0} ## niveau de chaque musique, en dB
const MARGE := -3.0 ## place laissée pour que plusieurs effets à la fois ne saturent pas
const JUMELLES := ["combat", "calme"] ## même morceau joué deux façons : on passe de l'une à l'autre sans couture
var contact := "" ## essais : préfixe d'une autre famille de contacts (?contact=1 à 4)
var _voix: Array[AudioStreamPlayer] = []
var _i := 0
var _flux: Dictionary = {}
var _dernier: Dictionary = {}
var _tirage: Dictionary = {} ## dernière variante jouée de chaque famille
var _mus: Dictionary = {} ## musique -> lecteur
var _fondu: Dictionary = {} ## musique -> 0 à 1
var _tw: Dictionary = {} ## musique -> fondu en cours
var _titre := ""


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
	p.pitch_scale = maxf(0.1, ton + randf_range(-jeu, jeu))
	p.play()


## Joue une variante d'une famille (coup_0, coup_1…), jamais deux fois la même de suite, avec un peu de hasard dans la force
## et la hauteur : deux coups ne sonnent jamais pareil.
func varie(famille: String, n: int, db: float = -6.0, ton: float = 1.0, jeu: float = 0.07) -> void:
	var t := Time.get_ticks_msec()
	if t - int(_dernier.get(famille, -999)) < 45:
		return
	_dernier[famille] = t
	var i := (int(_tirage.get(famille, 0)) + randi_range(1, maxi(1, n - 1))) % n
	_tirage[famille] = i
	joue("%s%s_%d" % [contact if famille.begins_with("coup") else "", famille, i], db + randf_range(-1.5, 1.0), ton, jeu)


## Passe à une musique. Les jumelles démarrent ensemble et tournent en même temps : seul leur volume change.
## (Dans un navigateur, un morceau lancé au milieu reboucle au mauvais endroit : on part toujours de zéro.)
func musique(nom: String) -> void:
	if nom == _titre or DisplayServer.get_name() == "headless":
		return
	var suite := nom in JUMELLES and _titre in JUMELLES
	_titre = nom
	if nom != "" and not suite:
		for x: String in (JUMELLES if nom in JUMELLES else [nom]):
			_lance(x)
	for x: String in _mus:
		if x == nom:
			_fond(x, 1.0, 0.35 if x in ["combat", "boss"] else 1.4)
		else:
			_fond(x, 0.0, 1.4 if suite else 0.9, not (nom in JUMELLES and x in JUMELLES))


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
	(_mus[nom] as AudioStreamPlayer).volume_db = maxf(-80.0, linear_to_db(maxf(0.0001, float(_fondu[nom]))) + float(NIVEAU[nom]) + _vol("musique"))


## Change un volume (« vol », « vol_musique » ou « vol_sons ») ; garde le réglage quand le doigt se lève.
func volume(cle: String, v: float, fini: bool = true) -> void:
	Jeu.profil[cle] = snappedf(clampf(v, 0.0, 1.0), 0.05)
	for x: String in _mus:
		_regle(x)
	if fini:
		Jeu.sauve()
