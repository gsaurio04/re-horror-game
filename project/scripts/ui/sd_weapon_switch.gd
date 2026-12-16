class_name SDWeaponSwitch
extends Node
## Cambio de arma en juego con las acciones weapon_prev / weapon_next (L1 / R1, LB / RB, L / R en mando).
## Recorre Game.owned_weapons y asigna Game.weapon, igual que hace el inventario con las teclas 1 / 2 / 3.
##
## Solo actúa si esas acciones las creó SDControls (el juego no las tenía): si tu jugador ya lee una acción
## propia para cambiar de arma, esa acción solo recibe los botones del mando y esta clase no hace nada.
## Se instala sola desde SDScreenOptions.apply_saved().


static func install(tree: SceneTree) -> void:
	if tree.root.get_node_or_null("SDWeaponSwitch") != null:
		return
	var n := SDWeaponSwitch.new()
	n.name = "SDWeaponSwitch"
	tree.root.add_child.call_deferred(n)


func _menu_open() -> bool:
	for m in get_tree().get_nodes_in_group("sd_menu"):
		if m is CanvasItem and m.is_visible_in_tree():
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	var dir: int = 0
	var next_name: String = SDControls.resolve("weapon_next")
	var prev_name: String = SDControls.resolve("weapon_prev")
	if next_name != "" and SDControls.created.has(next_name) and event.is_action_pressed(next_name):
		dir = 1
	elif prev_name != "" and SDControls.created.has(prev_name) and event.is_action_pressed(prev_name):
		dir = -1
	else:
		return
	if get_tree().paused or _menu_open():
		return
	var g = get_node_or_null("/root/Game")
	if g == null:
		return
	var owned = g.get("owned_weapons")
	if not (owned is Array) or owned.size() < 2:
		return
	var idx: int = owned.find(g.get("weapon"))
	if idx < 0:
		idx = 0
	g.set("weapon", owned[posmod(idx + dir, owned.size())])
	if g.has_method("sfx"):
		g.call("sfx", "pickup")
	get_viewport().set_input_as_handled()
