class_name SDScreenExtras
extends SDScreen
## Extras: controles y créditos. Se abre como subpantalla del menú de inicio.


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Extras", 40, 56, 30, C_TEXT, A_L, 1.0)
	d_rect(40, 66, 600, 1.5, C_RED_D)

	d_rect(40, 84, 300, 270, C_PANEL)
	d_frame(40, 84, 300, 270, C_LINE)
	d_text("Controles (teclado)", 54, 104, 11, C_MUTED)
	var rows := [
		["Avanzar / retroceder", "W S  ·  ↑ ↓"], ["Girar", "A D  ·  ← →"], ["Correr", "Shift"],
		["Giro rápido", "Shift + S"], ["Apuntar", "Clic der. · Ctrl"], ["Disparar", "Clic izq. · Espacio"],
		["Interactuar", "E · Enter"], ["Recargar", "R"], ["Linterna", "F"], ["Armas", "1 · 2 · 3"],
		["Inventario", "Tab"], ["Mapa / Documentos", "M · L"],
	]
	for i in rows.size():
		var y: float = 126 + i * 19
		d_text(rows[i][0], 54, y, 11, C_SOFT)
		d_text(rows[i][1], 326, y, 11, C_TEXT, A_R)

	d_rect(360, 84, 280, 270, C_PANEL)
	d_frame(360, 84, 280, 270, C_LINE)
	d_text("Sobre la demo", 374, 104, 11, C_MUTED)
	var lines := [
		"Vertical slice: Vestíbulo,", "Sala de Música, Ala Médica y", "Enfermería.", "",
		"Modelos, música e intro:", "material del equipo.", "", "Interfaz: sistema SD", "(pantallas dibujadas por", "código, lienzo 680x400).",
	]
	for i in lines.size():
		d_text(lines[i], 374, 130 + i * 18, 12, C_TEXT)
	d_hint([["cancel", "volver"]])
