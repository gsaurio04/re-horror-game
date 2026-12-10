class_name SDScreenDocuments
extends SDScreen
## Documentos hallados. Flechas arriba/abajo para cambiar de documento.

var docs: Array = []


func _setup() -> void:
	docs = [
		{"list": "Nota de recepción", "short": "12/08/1994", "title": "Nota de recepción", "date": "12 de agosto de 1994", "stamp": false, "unread": false,
			"lines": ["Se recuerda al personal que las", "visitas quedan suspendidas hasta", "nuevo aviso. Las llaves de cada", "ala se guardan en la portería.", "", "No dejen puertas abiertas por la", "noche. Es una orden de la", "dirección."]},
		{"list": "Diario de Roca", "short": "03/09/1994", "title": "Diario de la Dra. Elena Roca", "date": "3 de septiembre de 1994", "stamp": true, "unread": false,
			"lines": ["Los resultados de la ronda doce son claros:", "la Mnemosina devuelve el recuerdo, pero se", "lleva a quien lo recibe. El paciente de la", "14 repitió seis horas el mismo paseo por el", "pasillo. Lagos dice que es un éxito.", "Yo no he vuelto a dormir.", "", "Si alguien lee esto: la llave de la", "Biblioteca la guarda el Celador.", "No lo despiertes."]},
		{"list": "Informe Aurora 7", "short": "21/09/1994", "title": "Informe interno n.º 7", "date": "21 de septiembre de 1994", "stamp": true, "unread": true,
			"lines": ["Ronda de pruebas con Mnemosina", "completada.", "", "Sujetos tratados: 31.", "Recuerdos recuperados: 31.", "Sujetos estables: 4.", "", "Se aconseja sellar las termas."]},
		{"list": "Carta del paciente 14", "short": "29/09/1994", "title": "Carta del paciente 14", "date": "29 de septiembre de 1994", "stamp": false, "unread": true,
			"lines": ["Querida Marta:", "", "Hoy me han dado un medicamento", "nuevo y por fin recuerdo tu cara.", "Pero ya no recuerdo la mía.", "Si no vuelvo, no me esperes.", "", "Tu Julián"]},
		{"list": "Ficha de enfermería", "short": "30/09/1994", "title": "Ficha de enfermería", "date": "30 de septiembre de 1994", "stamp": false, "unread": false,
			"lines": ["Paciente 14. Habitación 14.", "Rutina: pasea por el pasillo a las", "03:00 y vuelve a la cama.", "", "Observación: no responde a su", "nombre. Responde a un timbre.", "La llave de la Biblioteca ya no", "está en el cajón."]},
	]
	menu_count = docs.size()


func _on_move(_dx: int, dy: int) -> void:
	if dy != 0:
		selected = posmod(selected + dy, menu_count)
		docs[selected]["unread"] = false


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Documentos", 40, 56, 30, C_TEXT, A_L, 1.0)
	d_text("5 de 14 hallados", 640, 52, 12, C_MUTED, A_R)
	d_rect(40, 66, 600, 1.5, C_RED_D)

	# Lista
	d_rect(40, 84, 200, 270, C_PANEL)
	d_frame(40, 84, 200, 270, C_LINE)
	for i in docs.size():
		var d: Dictionary = docs[i]
		var y: float = 94 + i * 50
		var sel: bool = (i == selected)
		if sel:
			d_rect(44, y, 192, 44, ca(C_RED_D, 0.3))
			d_rect(44, y, 3, 44, C_RED)
		d_text(d["list"], 56, y + 20, 13, C_HI if sel else C_SOFT)
		d_text(d["short"], 56, y + 36, 11, Color("#b8a99a") if sel else C_MUTED)
		if d["unread"]:
			d_disc(230, y + 16, 3, C_RED)

	# Hoja de papel
	var doc: Dictionary = docs[selected]
	var ink_soft := Color("#6a5a3a")
	d_rect(260, 84, 380, 270, C_PAPER)
	d_frame(260, 84, 380, 270, Color("#a89a6a"))
	d_ring(590, 300, 22, ca(Color("#a88c5a"), 0.35), 3.0)
	d_text(doc["title"], 280, 112, 13, C_INK)
	d_text(doc["date"], 280, 130, 11, ink_soft)
	if doc["stamp"]:
		d_frame(538, 98, 90, 22, Color("#a32d2d"), 2.0)
		d_text("Confidencial", 583, 113, 11, Color("#a32d2d"), A_C)
	d_rect(280, 142, 340, 0.8, Color("#a89a6a"))
	for i in doc["lines"].size():
		d_text(doc["lines"][i], 280, 164 + i * 18, 12, C_INK)
	d_text("1/1", 624, 342, 11, ink_soft, A_R)
	d_text("↑↓: documento · Esc: volver", 40, 384, 11, C_MUTED)
