class_name Reglette
extends Control
## Curseur de 0 à 100 %, assez haut pour le pouce.

signal bouge(v: float, fini: bool)

var valeur := 1.0
var _tenu := false


func _init(v: float = 1.0) -> void:
	valeur = v
	custom_minimum_size = Vector2(230, 48)


func _gui_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT:
		_tenu = ev.pressed
		_place(ev.position.x, not ev.pressed)
	elif ev is InputEventMouseMotion and _tenu:
		_place(ev.position.x, false)


func _place(x: float, fini: bool) -> void:
	valeur = snappedf(clampf((x - 12.0) / (size.x - 24.0), 0.0, 1.0), 0.05)
	accept_event()
	queue_redraw()
	bouge.emit(valeur, fini)


func _draw() -> void:
	var y := size.y * 0.5
	var x := lerpf(12.0, size.x - 12.0, valeur)
	draw_style_box(Style.fond(Color("191430"), Color("6a6488"), 2, 0), Rect2(4, y - 8, size.x - 8, 16))
	if valeur > 0.0:
		draw_style_box(Style.fond(Style.OR.darkened(0.25), Style.OR, 2, 0), Rect2(4, y - 8, x - 4, 16))
	draw_style_box(Style.fond(Style.TEXTE if _tenu else Style.OR, Style.ENCRE, 3, 0), Rect2(x - 11, y - 17, 22, 34))
