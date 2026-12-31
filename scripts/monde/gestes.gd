class_name Gestes
extends RefCounted
## Gestes des boutons de sort. Appui court : sort faible. Appui tenu : sort moyen puis fort, lancé au relâchement.
## Roue du grimoire, au choix (Jeu.roue) :
##   1 : un bouton Grimoire à part ouvre la roue ; le sort choisi va sur le bouton 1, l'ancien glisse sur le bouton 2.
##   2 : deux appuis rapides sur un bouton de sort, le second tenu : la roue s'ouvre là, et relâcher équipe et lance le sort.

const COURT := 0.22 ## en dessous, l'appui est « court »
const PALIERS := [0.28, 0.8] ## durée d'appui pour la puissance moyenne, puis forte
const DOUBLE := 0.30 ## délai maximal entre les deux appuis
const TENU := 0.10 ## durée du second appui avant l'ouverture

var heros: Heros
var tenu := -1 ## bouton de sort enfoncé
var t := 0.0
var double := false
var depuis := [9.0, 9.0] ## temps depuis le dernier appui court de chaque bouton
var ouverte := false
var bouton := -1 ## bouton qui a ouvert la roue (2 : Grimoire)
var t_roue := 0.0
var choix := -1
var verrou := false ## roue laissée ouverte par un appui bref sur le Grimoire


func palier() -> int:
	return 0 if t < PALIERS[0] else (1 if t < PALIERS[1] else 2)


func charge() -> bool:
	return tenu >= 0 and t >= COURT and not ouverte


func tick(dt: float) -> void:
	depuis[0] += dt
	depuis[1] += dt
	for e: Array in Entrees.ordres:
		_ordre(int(e[0]), bool(e[1]))
	Entrees.ordres.clear()
	if tenu >= 0:
		var a := palier()
		t += dt
		if double and t > TENU:
			_ouvre(tenu)
		elif palier() > a:
			heros.palier_atteint(palier())
	if ouverte:
		t_roue += dt
		var v := Entrees.glisse
		var c := -1
		if v.length() > 20.0:
			c = posmod(int(round((v.angle() + PI * 0.5) / (PI * 0.5))), 4)
		if c != choix and c >= 0:
			Son.joue("ui_click", -10.0, 1.0 + 0.12 * c)
		choix = c
		if t_roue > 4.0:
			ferme()


func _ordre(b: int, bas: bool) -> void:
	if bas:
		if ouverte:
			return
		if b == 2:
			if Jeu.roue == 1:
				_ouvre(2)
		else:
			tenu = b
			t = 0.0
			double = Jeu.roue == 2 and float(depuis[b]) < DOUBLE
	elif ouverte:
		if b == bouton:
			if choix >= 0:
				_choisit()
			elif b == 2 and t_roue < 0.35:
				verrou = true
			else:
				ferme()
	elif b == tenu:
		var p := palier()
		tenu = -1
		depuis[b] = 0.0 if t < COURT else 9.0
		heros.lance(str(Jeu.sorts[b]), p)


func _ouvre(b: int) -> void:
	tenu = -1
	ouverte = true
	verrou = false
	bouton = b
	t_roue = 0.0
	choix = -1
	Entrees.glisse = Vector2.ZERO
	Son.joue("ui_open", -4.0, 1.1)


func ferme() -> void:
	ouverte = false
	verrou = false
	bouton = -1


## Appui sur une rune quand la roue est restée ouverte.
func pointe(v: Vector2) -> void:
	if v.length() > 24.0 and v.length() < 150.0:
		choix = posmod(int(round((v.angle() + PI * 0.5) / (PI * 0.5))), 4)
		_choisit()
	else:
		ferme()


func _choisit() -> void:
	var r := str(Jeu.roue_runes()[choix])
	var b := bouton
	ferme()
	Son.joue("rune_glow", -6.0, 1.3)
	var s := Jeu.sorts
	if b == 2:
		if s[0] != r:
			s[1] = s[0]
			s[0] = r
		Jeu.garde_boutons()
		heros.rune_equipee(r)
		return
	if s[1 - b] == r:
		s[1 - b] = s[b]
	s[b] = r
	Jeu.garde_boutons()
	heros.rune_equipee(r)
	heros.lance(r, 1)
