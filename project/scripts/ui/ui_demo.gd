extends Control
## Escena de prueba: elige la pantalla con las teclas 1 a 8.
## 1 Inicio · 2 Pausa · 3 Inventario · 4 Documentos · 5 Mapa · 6 HUD · 7 Guardado · 8 Game Over

var screens: Array[GDScript] = [
	SDScreenMenu, SDScreenPause, SDScreenInventory, SDScreenDocuments,
	SDScreenMap, SDScreenHUD, SDScreenSave, SDScreenGameOver,
]
var current: Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var hint := Label.new()
	hint.text = "1 Inicio · 2 Pausa · 3 Inventario · 4 Documentos · 5 Mapa · 6 HUD · 7 Guardado · 8 Game Over"
	hint.add_theme_font_size_override("font_size", 11)
	hint.modulate = Color(1, 1, 1, 0.45)
	hint.z_index = 10
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint)
	hint.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	show_screen(0)


func show_screen(i: int) -> void:
	if current != null:
		current.queue_free()
	current = screens[i].new()
	add_child(current)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.keycode - KEY_1
		if n >= 0 and n < screens.size():
			show_screen(n)
