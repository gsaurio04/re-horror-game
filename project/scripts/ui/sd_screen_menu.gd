class_name SDScreenMenu
extends SDScreen
## Menú de inicio. Flechas / D-pad / stick para mover, Enter o X/A para elegir.

const ITEMS := ["Nueva partida", "Continuar", "Cargar partida", "Opciones", "Extras", "Salir"]

var _has_save: bool = false


func _setup() -> void:
	menu_count = ITEMS.size()
	_has_save = live() and game().latest_slot() > 0
	grab_focus()


func _disabled() -> Array:
	return [] if (_has_save or not live()) else [1, 2]


func _on_move(dx: int, dy: int) -> void:
	super._on_move(dx, dy)
	var dis: Array = _disabled()
	var guard := 0
	while dis.has(selected) and guard < 8:
		selected = posmod(selected + (dy if dy != 0 else 1), menu_count)
		guard += 1


func _on_back() -> void:
	pass


func _on_accept() -> void:
	var choice: String = ITEMS[selected]
	if _disabled().has(selected):
		return
	if not live():
		print("Menú de inicio: ", choice)
	match choice:
		"Nueva partida":
			request("new_game")
		"Continuar":
			request("load", str(game().latest_slot()))
		"Cargar partida":
			var ls := SDScreenSave.new()
			ls.mode = "load"
			_open_subscreen(ls)
		"Opciones":
			_open_subscreen(SDScreenOptions.new())
		"Extras":
			_open_subscreen(SDScreenExtras.new())
		"Salir":
			get_tree().quit()


func _paint() -> void:
	var fog := Color("#9fb8c8")
	var black := Color("#04070a")
	var dark := Color("#0c1218")

	# Cielo y luna
	d_rect(0, 0, 680, 400, C_BG)
	d_rect(0, 190, 680, 210, C_PANEL)
	d_disc(560, 70, 70, ca(fog, 0.04))
	d_disc(560, 70, 48, ca(fog, 0.07))
	d_disc(560, 70, 26, Color("#d5e3ee"))
	for st in [[330, 40, 1.2, 0.5], [400, 70, 1.2, 0.4], [640, 30, 1.2, 0.5], [470, 28, 1.0, 0.4], [620, 110, 1.0, 0.4]]:
		d_disc(st[0], st[1], st[2], Color(0.81, 0.88, 0.93, st[3]))

	# Montañas
	d_poly([280, 260, 340, 215, 400, 245, 470, 190, 560, 235, 640, 200, 680, 220, 680, 340, 280, 340], Color("#0b1218"))

	# Árboles
	d_poly([296, 335, 310, 272, 324, 335], black)
	d_poly([318, 335, 334, 255, 350, 335], black)
	d_poly([344, 335, 356, 285, 368, 335], black)

	# Sanatorio
	d_rect(400, 200, 220, 130, black)
	d_rect(335, 240, 70, 90, black)
	d_rect(615, 235, 65, 95, black)
	d_rect(485, 150, 50, 55, black)
	d_poly([395, 200, 430, 178, 590, 178, 625, 200], black)
	d_poly([480, 150, 510, 112, 540, 150], black)
	d_poly([330, 240, 345, 225, 395, 225, 410, 240], black)
	d_poly([610, 235, 625, 220, 680, 220, 680, 235], black)
	d_rect(560, 160, 10, 22, black)
	d_line(510, 112, 510, 96, black, 2.0)

	# Ventanas
	for p in [[418, 215], [444, 215], [470, 215], [540, 215], [566, 215], [592, 215], [418, 252], [444, 252], [470, 252], [540, 252], [566, 252], [592, 252]]:
		d_rect(p[0], p[1], 7, 11, dark)
	for p in [[350, 258], [372, 258], [632, 252], [656, 252]]:
		d_rect(p[0], p[1], 6, 10, dark)
	d_rect(505, 165, 8, 12, dark)
	d_rect(444, 215, 7, 11, ca(Color("#d4a84a"), 0.85))
	d_rect(566, 252, 7, 11, ca(Color("#d4a84a"), 0.6))
	d_rect(505, 165, 8, 12, ca(Color("#d4a84a"), 0.35))
	d_rect(500, 296, 20, 34, dark)

	# Suelo y niebla
	d_poly([0, 345, 680, 335, 680, 400, 0, 400], black)
	d_ellipse(450, 318, 240, 18, ca(fog, 0.10))
	d_ellipse(560, 336, 200, 14, ca(fog, 0.12))
	d_ellipse(360, 340, 180, 12, ca(fog, 0.10))
	d_ellipse(120, 372, 200, 16, ca(fog, 0.07))

	# Oscurecer la zona del menú para que se lea
	d_rect(0, 0, 320, 400, ca(C_DEEP, 0.18))
	d_rect(0, 0, 250, 400, ca(C_DEEP, 0.18))
	d_rect(0, 0, 180, 400, ca(C_DEEP, 0.18))

	# Textos
	d_text("Laboratorios Aurora · Confidencial", 48, 32, 11, C_RED_D)
	d_title("San Dimas", 48, 104, 52)
	d_text("Sanatorio y balneario · 1994", 50, 128, 12, Color("#8a9a94"))
	d_rect(48, 140, 200, 1.5, C_RED_D)
	d_menu(ITEMS, 40, 166, 30, 214, 16.0, 28.0, _disabled())
	d_hint([["nav", "mover"], ["confirm", "seleccionar"]], 48)
	d_text("v0.1.0 · Prototipo", 632, 384, 11, C_MUTED, A_R)
