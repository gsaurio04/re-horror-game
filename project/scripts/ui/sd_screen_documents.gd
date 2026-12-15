class_name SDScreenDocuments
extends SDScreen
## Documentos hallados. Flechas arriba/abajo para cambiar de documento.

const VISIBLE_ROWS := 5

var docs: Array = []
var start_id: String = "" # documento que se abre al entrar (el que acabas de leer)
var top: int = 0
var page: int = 0
const LINES_PER_PAGE := 10
var found: int = 0
var total: int = 14


func _setup() -> void:
	if live():
		var all: Dictionary = preload("res://scripts/data.gd").docs()
		for id in game().docs_read:
			var dd: Dictionary = all[id]
			docs.append({"id": id, "list": dd["title"], "short": dd.get("short", ""), "title": dd["title"], "date": dd.get("date", ""),
				"stamp": dd.get("stamp", false), "unread": false, "lines": wrap_lines(str(dd["text"]), 44)})
		if start_id != "":
			for i in docs.size():
				if docs[i]["id"] == start_id:
					selected = i
	else:
		_demo_docs()
	found = docs.size()
	if live():
		total = preload("res://scripts/data.gd").docs().size()
	if docs.is_empty():
		docs.append({"id": "", "list": "(sin documentos)", "short": "", "title": "Aún no has leído nada", "date": "", "stamp": false, "unread": false, "lines": ["Los documentos que leas", "quedarán guardados aquí."]})
	menu_count = docs.size()
	_scroll()


func _demo_docs() -> void:
	docs = [
		{"list": "Nota de recepción", "short": "12/08/1994", "title": "Nota de recepción", "date": "12 de agosto de 1994", "stamp": false, "unread": false,
			"lines": ["Se recuerda al personal que las", "visitas quedan suspendidas hasta", "nuevo aviso."]},
	]


func _scroll() -> void:
	if selected < top:
		top = selected
	elif selected >= top + VISIBLE_ROWS:
		top = selected - VISIBLE_ROWS + 1


func _page_count() -> int:
	return maxi(1, ceili(float(docs[selected]["lines"].size()) / LINES_PER_PAGE))


func _on_move(dx: int, dy: int) -> void:
	if dy != 0:
		selected = posmod(selected + dy, menu_count)
		docs[selected]["unread"] = false
		page = 0
		_scroll()
	elif dx != 0:
		page = clampi(page + dx, 0, _page_count() - 1)


func _paint() -> void:
	d_rect(0, 0, 680, 400, C_BG)
	d_title("Documentos", 40, 56, 30, C_TEXT, A_L, 1.0)
	d_text("%d de %d hallados" % [found, total], 640, 52, 12, C_MUTED, A_R)
	d_rect(40, 66, 600, 1.5, C_RED_D)

	# Lista
	d_rect(40, 84, 200, 270, C_PANEL)
	d_frame(40, 84, 200, 270, C_LINE)
	for k in mini(VISIBLE_ROWS, docs.size() - top):
		var i: int = top + k
		var d: Dictionary = docs[i]
		var y: float = 94 + k * 50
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
	var first: int = page * LINES_PER_PAGE
	for i in range(first, mini(doc["lines"].size(), first + LINES_PER_PAGE)):
		d_text(doc["lines"][i], 280, 164 + (i - first) * 18, 12, C_INK)
	d_text("%d/%d" % [page + 1, _page_count()], 624, 342, 11, ink_soft, A_R)
	d_hint([["navv", "documento"], ["navh", "página"], ["cancel", "volver"]])
