class_name SDScreenEnd
extends SDScreen
## Resultados al terminar la demo: tiempo, guardados, documentos, enemigos y clasificación.

const DOCS_TOTAL := 4


func _setup() -> void:
	menu_count = 1


func _on_back() -> void:
	pass


func _on_accept() -> void:
	if live():
		request("to_menu")


func _paint() -> void:
	var g = game()
	var t: float = 6120.0
	var saves: int = 2
	var docs: int = 4
	var kills: int = 5
	var rank: String = "B"
	if g != null:
		t = g.play_time
		saves = int(g.stats["saves"])
		docs = g.docs_read.size()
		kills = int(g.stats["kills"])
		rank = g.call("rank_text")
	d_rect(0, 0, 680, 400, Color("#060809"))
	d_frame(10, 10, 660, 380, ca(C_RED_D, 0.18), 20)
	d_title("Fin de la demo", 340, 82, 40, C_TEXT, A_C, 2.0)
	d_rect(190, 96, 300, 1.5, C_RED_D)
	d_rect(150, 118, 380, 170, C_PANEL)
	d_frame(150, 118, 380, 170, C_LINE)
	var rows := [["Tiempo", time_text(t)], ["Guardados usados", str(saves)], ["Documentos hallados", "%d de %d" % [docs, DOCS_TOTAL]], ["Enemigos derrotados", str(kills)]]
	for i in rows.size():
		var y: float = 148 + i * 30
		d_text(rows[i][0], 172, y, 13, C_MUTED)
		d_text(rows[i][1], 508, y, 14, C_TEXT, A_R)
	d_rect(172, 262, 336, 0.5, C_LINE)
	d_text("Clasificación", 172, 280, 11, C_MUTED)
	d_text(rank, 508, 284, 30, C_AMBER, A_R, true)
	d_text("La Biblioteca guarda a los Archivistas... Continuará.", 340, 318, 12, Color("#b8a99a"), A_C)
	var y2: float = 336
	d_rect(240, y2, 200, 26, ca(C_RED_D, 0.3))
	d_rect(240, y2, 3, 26, C_RED)
	d_text("Menú principal", 340, y2 + 18, 14, C_HI, A_C)
	d_hint([["confirm", "volver al menú"]], 340, A_C)
