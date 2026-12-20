extends "res://scripts/enemy.gd"
# El Celador: némesis. Persigue entre habitaciones, abre puertas, se oye por las llaves.
# No se puede matar: 8 disparos lo derriban un buen rato y suelta un objeto. Se adapta (más rápido tras cada derribo).
#
# Animaciones (carpeta de su modelo, ver ANIM_NAMES_CELADOR en enemy.gd):
#   Walking -> persecución | Walking_Turn_180 -> giro cuando Lucía queda a su espalda
#   Zombie_Punching / Zombie_Kicking -> ataque (uno al azar)
#   Falling_Back_Death -> al ser derribado | Zombie_Stand_Up -> al levantarse

const DOWN_TIME := 20.0        # segundos que se queda en el suelo antes de empezar a levantarse (antes: 7)
const TURN_ANGLE := 2.3        # radianes (~130°): si Lucía está más atrás de esto, da el giro de 180°
const TURN_MIN_DIST := 2.2     # no gira de 180° si Lucía está pegada a él
const TURN_COOLDOWN := 3.0     # segundos mínimos entre giros

var downs: int = 0
var jingle_t: float = 0.0
var down_time: float = DOWN_TIME
var key_item: String = "llave_biblioteca"
var rising: bool = false
var rise_end: float = 0.0
var turn_cd: float = 0.0


func setup(def: Dictionary, w: Node3D) -> void:
	super.setup(def, w)
	state = "chase"
	turn_speed = 4.0
	windup = 0.9
	attack_cd = 2.0
	downs = int(Game.celador_state.get("downs", 0))
	speed *= pow(1.1, downs)


func _st_chase(delta: float) -> void:
	var p = world.player
	if p.dead:
		return
	if not world.stream_rooms:
		for d in world.door_nodes.values():
			if not d.is_open and d.global_position.distance_to(global_position) < 2.0:
				d.open_door()
	var diff: Vector3 = p.global_position - global_position
	diff.y = 0.0
	turn_cd -= delta
	if diff.length() < attack_range and cooldown <= 0.0:
		state = "attack"
		st = 0.0
		velocity = Vector3.ZERO
		_begin_attack()
		return
	# Lucía quedó a su espalda: da el giro de 180° caminando en vez de pivotar de golpe.
	if use_anim and turn_cd <= 0.0 and diff.length() > TURN_MIN_DIST:
		var fwd: Vector3 = -transform.basis.z
		if fwd.angle_to(diff) > TURN_ANGLE:
			turn_cd = TURN_COOLDOWN
			if _begin_turn():
				return
	jingle_t -= delta
	if jingle_t <= 0.0:
		jingle_t = 0.65
		Game.sfx3d("keys", world, global_position + Vector3(0, 1.0, 0), 1.0, randf_range(0.95, 1.05))
	if diff.length() > attack_range * 0.8:
		_move_toward(world.path_target(global_position, p.global_position), speed, delta)


func _on_hurt() -> void:
	# El Celador no se tambalea con cada bala: solo se derriba al agotar su resistencia.
	pass


func _die() -> void:
	state = "down"
	st = 0.0
	rising = false
	downs += 1
	Game.celador_state["downs"] = downs
	lunge = 0.0
	shape.set_deferred("disabled", true)
	if use_anim and _has_anim("death"):
		_play("death", 1.0, true)
	else:
		var tw := create_tween()
		tw.set_parallel(true)
		tw.tween_property(holder, "rotation:x", PI * 0.5, 0.5)
		tw.tween_property(holder, "position:y", 0.15, 0.5)
	Game.sfx3d("door_slam", world, global_position, -6.0, 1.4)
	var drop_at := Vector3(global_position.x, 0.12, global_position.z)
	if not Game.flag("celador_key_dropped"):
		Game.flags["celador_key_dropped"] = true
		world.spawn_pickup({"id": "p_llave_biblioteca", "item": key_item, "pos": drop_at, "runtime": true})
		Game.msg("El Celador cae... y suelta algo.")
	else:
		world.spawn_pickup({"id": "drop_%d" % downs, "item": "balas_9mm", "count": 4, "pos": drop_at, "runtime": true})
		Game.msg("El Celador cae de nuevo. Suelta munición.")


func _st_down(delta: float) -> void:
	st += delta
	if rising:
		# Está levantándose (Zombie_Stand_Up): vuelve a ser peligroso al terminar la animación.
		if st >= rise_end:
			_finish_revive()
		return
	if st >= down_time:
		Game.sfx3d("keys", world, global_position, 3.0, 0.8)
		Game.msg("El Celador se levanta... y es un poco más rápido.")
		if use_anim and _has_anim("standup"):
			rising = true
			rise_end = st + _anim_length("standup")
			_play("standup", 1.0, true)
		else:
			var tw := create_tween()
			tw.set_parallel(true)
			tw.tween_property(holder, "rotation:x", 0.0, 0.6)
			tw.tween_property(holder, "position:y", 0.0, 0.6)
			_finish_revive()


func _finish_revive() -> void:
	rising = false
	hp = max_hp
	speed *= 1.1
	state = "chase"
	turn_cd = 1.0
	shape.set_deferred("disabled", false)
