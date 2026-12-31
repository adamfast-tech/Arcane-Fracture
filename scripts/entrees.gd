extends Node
## Commandes du joueur, tactiles et clavier réunis. Autoload « Entrees ».
## Clavier : ZQSD / WASD ou flèches ; J, clic ou Entrée : attaque ; Espace : esquive ; K et L : sorts ; U : ultime ; G : grimoire.

var joystick := Vector2.ZERO ## posé par les commandes tactiles
var attaque_tactile := false
var robot := false ## essais automatiques : le script pose directement les valeurs
var robot_dir := Vector2.ZERO
var robot_attaque := false
var tactile := false
var ordres: Array = [] ## gestes des boutons de sort : [bouton (0, 1, ou 2 pour le Grimoire), enfoncé]
var glisse := Vector2.ZERO ## direction montrée par le doigt (ou les flèches) quand la roue est ouverte
var _releve: Array = [] ## essais : boutons à relâcher plus tard
var _tampon: Dictionary = {} ## appuis récents : action -> temps restant


func _ready() -> void:
	tactile = DisplayServer.is_touchscreen_available()


func _process(dt: float) -> void:
	for k in _tampon.keys():
		_tampon[k] = float(_tampon[k]) - dt
	for r: Array in _releve.duplicate():
		r[1] = float(r[1]) - dt
		if float(r[1]) <= 0.0:
			_releve.erase(r)
			sort(int(r[0]), false)
	if not robot and joystick == Vector2.ZERO and not tactile:
		glisse = dir() * 60.0


func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch:
		tactile = true
	elif ev is InputEventKey and not ev.echo and ev.physical_keycode in [KEY_K, KEY_E, KEY_L, KEY_R, KEY_G, KEY_TAB]:
		sort({KEY_K: 0, KEY_E: 0, KEY_L: 1, KEY_R: 1}.get(ev.physical_keycode, 2), ev.pressed)
	elif ev is InputEventKey and ev.pressed and not ev.echo:
		match ev.physical_keycode:
			KEY_SPACE, KEY_SHIFT:
				appuie("esquive")
			KEY_J, KEY_ENTER:
				appuie("attaque")
			KEY_U, KEY_F:
				appuie("ultime")
	elif ev is InputEventMouseButton and ev.pressed and ev.device != InputEvent.DEVICE_ID_EMULATION:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			appuie("attaque")
		elif ev.button_index == MOUSE_BUTTON_RIGHT:
			appuie("esquive")


func appuie(action: String) -> void:
	_tampon[action] = 0.22


func sort(b: int, bas: bool) -> void:
	ordres.append([b, bas])


## Essais : appui sur un bouton de sort pendant une durée donnée.
func tape(b: int, dur: float) -> void:
	sort(b, true)
	_releve.append([b, dur])


## Vrai une fois si l'action vient d'être demandée (mémoire de 0,22 s).
func prend(action: String) -> bool:
	if float(_tampon.get(action, 0.0)) > 0.0:
		_tampon[action] = 0.0
		return true
	return false


func vide() -> void:
	_tampon.clear()
	ordres.clear()
	glisse = Vector2.ZERO
	joystick = Vector2.ZERO
	attaque_tactile = false


func dir() -> Vector2:
	if robot:
		return robot_dir
	if joystick.length() > 0.12:
		return joystick.limit_length(1.0)
	var v := Vector2.ZERO
	v.x = float(_tenue(KEY_D) or _tenue(KEY_RIGHT)) - float(_tenue(KEY_A) or _tenue(KEY_LEFT))
	v.y = float(_tenue(KEY_S) or _tenue(KEY_DOWN)) - float(_tenue(KEY_W) or _tenue(KEY_UP))
	return v.normalized()


func attaque_tenue() -> bool:
	if robot:
		return robot_attaque
	return attaque_tactile or _tenue(KEY_J) or (not tactile and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))


func _tenue(k: Key) -> bool:
	return Input.is_physical_key_pressed(k)
