extends Node3D
# Archivista: sombra que repite el gesto de leer y archivar. No se puede matar ni se le dispara.
# Su mirada es un cono con alcance limitado; una estantería (o cualquier muro) entre sus ojos y Lucía la oculta.
# Si Lucía permanece a la vista, la sombra "archiva" uno de sus recuerdos: pierde vida cada segundo.
#
# Las cifras de cada sombra salen de Data.archivistas(). La sala de la Biblioteca está comprobada con un simulador
# de líneas de visión: la ruta segura existe contando con el barrido de la cabeza (sweep).

const Assets = preload("res://scripts/assets.gd")

const MODEL := "archivistas"
const MODEL_SCALE := 1.1
const GRACE := 3.0            # segundos tras cargar la sala en los que aún no te detectan (para que puedas reaccionar)
const DETECT_TIME := 0.8      # segundos a la vista antes de que empiece a hacerte daño
const DRAIN_EVERY := 1.0      # cada cuántos segundos hace daño mientras te ve
const DRAIN_DAMAGE := 10.0
const SWEEP_PERIOD := 7.0     # segundos que tarda su cabeza en ir y volver
const EYE_HEIGHT := 1.5

var world: Node3D = null
var face_deg: float = 90.0    # hacia dónde mira, en el plano (x, z): 90 = hacia +z (la puerta), 270 = hacia el fondo
var half_deg: float = 25.0    # medio ancho del cono de visión
var sight: float = 10.0       # alcance (m)
var sweep_deg: float = 15.0   # cuánto gira la cabeza a cada lado
var t: float = 0.0
var grace_t: float = GRACE
var seen_t: float = 0.0
var drain_t: float = 0.0
var check_t: float = 0.0
var seeing: bool = false
var warned: bool = false
var eyes: OmniLight3D


func setup(def: Dictionary, w: Node3D) -> void:
	world = w
	position = def["pos"]
	face_deg = float(def.get("face", 90.0))
	half_deg = float(def.get("half", 25.0))
	sight = float(def.get("sight", 10.0))
	sweep_deg = float(def.get("sweep", 15.0))
	t = randf() * SWEEP_PERIOD


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE   # se detienen con la pausa y durante las transiciones de puerta
	add_to_group("archivistas")                 # no están en "enemies": las balas no los afectan
	var m: Node3D = Assets.model(MODEL)
	m.scale = Vector3(MODEL_SCALE, MODEL_SCALE, MODEL_SCALE)
	add_child(m)
	eyes = OmniLight3D.new()
	eyes.light_color = Color(1.0, 0.15, 0.1)
	eyes.light_energy = 0.0
	eyes.omni_range = 3.0
	eyes.position = Vector3(0, EYE_HEIGHT, 0.4)
	add_child(eyes)
	_point(_facing())


# Ángulo actual de la mirada (la cabeza barre de un lado a otro).
func _facing() -> float:
	return deg_to_rad(face_deg) + deg_to_rad(sweep_deg) * sin(TAU * t / SWEEP_PERIOD)


# El modelo mira hacia -Z cuando rotation.y = 0.
func _point(theta: float) -> void:
	rotation.y = atan2(-cos(theta), -sin(theta))


func _sees_player(theta: float) -> bool:
	var p = world.player
	if p == null or p.dead:
		return false
	var to: Vector3 = p.global_position - global_position
	to.y = 0.0
	if to.length() > sight:
		return false
	var diff: float = absf(wrapf(atan2(to.z, to.x) - theta, -PI, PI))
	if diff > deg_to_rad(half_deg):
		return false
	# línea de visión: capa 1 = muros, estanterías y puertas (Lucía está en la capa 2 y no estorba al rayo)
	var from: Vector3 = global_position + Vector3(0, EYE_HEIGHT, 0)
	var target: Vector3 = p.global_position + Vector3(0, 1.0, 0)
	var q := PhysicsRayQueryParameters3D.create(from, target, 1)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func _physics_process(delta: float) -> void:
	t += delta
	var theta: float = _facing()
	_point(theta)
	grace_t = maxf(0.0, grace_t - delta)
	check_t -= delta
	if check_t <= 0.0:
		check_t = 0.1
		seeing = _sees_player(theta)
	if seeing and grace_t <= 0.0:
		seen_t += delta
	else:
		seen_t = maxf(0.0, seen_t - delta * 2.0)
	# los ojos se encienden en rojo según lo cerca que está de detectarte
	eyes.light_energy = lerpf(eyes.light_energy, 1.6 * clampf(seen_t / DETECT_TIME, 0.0, 1.0), clampf(8.0 * delta, 0.0, 1.0))
	if seen_t >= DETECT_TIME:
		drain_t -= delta
		if drain_t <= 0.0:
			drain_t = DRAIN_EVERY
			_drain()


func _drain() -> void:
	if not warned:
		warned = true
		Game.msg("Las sombras te miran. Sientes que se te escapa un recuerdo. ¡Ponte a cubierto!")
	Game.sfx("moan", -3.0, 0.6)
	world.player.take_damage(DRAIN_DAMAGE, "archivista")
