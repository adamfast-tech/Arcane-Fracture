extends Node
## Sons et musiques. Autoload « Son ».

const VOIX := 16
var _voix: Array[AudioStreamPlayer] = []
var _i := 0
var _flux: Dictionary = {}
var _dernier: Dictionary = {}
var _mus: Array[AudioStreamPlayer] = []
var _m := 0
var _titre := ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in VOIX:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voix.append(p)
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -60.0
		add_child(p)
		_mus.append(p)


func joue(nom: String, db: float = -6.0, ton: float = 1.0, jeu: float = 0.06) -> void:
	if not bool(Jeu.profil["son"]) or DisplayServer.get_name() == "headless":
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
	p.volume_db = db
	p.pitch_scale = maxf(0.1, ton + randf_range(-jeu, jeu))
	p.play()


func musique(nom: String) -> void:
	if nom == _titre or DisplayServer.get_name() == "headless":
		return
	_titre = nom
	var ancien := _mus[_m]
	_m = 1 - _m
	var p := _mus[_m]
	if nom != "":
		var f: AudioStreamOggVorbis = load("res://assets/musique/%s.ogg" % nom)
		f.loop = true
		p.stream = f
		p.volume_db = -50.0
		p.play()
		create_tween().tween_property(p, "volume_db", _db(), 0.8)
	var tw := create_tween()
	tw.tween_property(ancien, "volume_db", -60.0, 0.9)
	tw.tween_callback(ancien.stop)


func _db() -> float:
	return -13.0 if bool(Jeu.profil["musique"]) else -80.0


## Coupe ou remet le son (bouton de la pause).
func bascule() -> bool:
	var on := not bool(Jeu.profil["son"])
	Jeu.profil["son"] = on
	Jeu.profil["musique"] = on
	_mus[_m].volume_db = _db()
	Jeu.sauve()
	return on
