extends Node3D
# Objeto interactuable: recoger objeto/arma, leer documento, grabadora (guardar) y piano.

const Data = preload("res://scripts/data.gd")
const Assets = preload("res://scripts/assets.gd")
const Sfx = preload("res://scripts/sfx.gd")

# ---- Visibilidad de los objetos recogibles (ajusta aquí si se ven muy grandes o muy chicos) ----
const PICKUP_SCALE := 2.0      # tamaño de balas, llaves, hierbas, etc. (1.0 = el tamaño de antes)
const DOC_SCALE := 1.7         # tamaño de documentos y partituras
const WEAPON_SCALE := 1.2      # tamaño de las armas en el suelo
const HOVER_HEIGHT := 0.3      # altura a la que flotan sobre el piso (metros)
const TILT_FLAT := -50.0       # inclinación (grados) de papeles y partituras, para verlos desde cámaras bajas
const HALO_SIZE := 1.1         # tamaño del halo brillante (metros)
const HALO_STRENGTH := 0.55    # intensidad del halo (0 = sin halo)
const SPARKLES := true         # chispas que flotan alrededor del objeto
const GLOW_COLORS := {
	"key": Color(1.0, 0.82, 0.3),      # llaves: dorado
	"ammo": Color(1.0, 0.6, 0.25),     # munición: naranja
	"puzzle": Color(0.7, 0.92, 1.0),   # partituras y piezas de puzle: azul claro
	"heal": Color(0.4, 1.0, 0.55),     # curación: verde
	"doc": Color(0.85, 0.9, 1.0),      # documentos: blanco azulado
	"weapon": Color(1.0, 0.65, 0.3),   # armas: ámbar
}

var kind: String = "pickup"
var id: String = ""
var item_id: String = ""
var weapon_id: String = ""
var count: int = 1
var doc_id: String = ""
var trigger: String = ""
var radius: float = 1.6
var world: Node3D
var visual: Node3D
var base_y: float = 0.0
var t: float = 0.0
var consumed: bool = false
var halo: MeshInstance3D
var glow_light: OmniLight3D
var sway: bool = false
var sway_base: float = 0.0
static var _halo_tex: GradientTexture2D
static var _spark_mesh: QuadMesh
static var _spark_ramp: Gradient


func setup(def: Dictionary, w: Node3D) -> void:
	world = w
	kind = def.get("kind", "pickup")
	id = def["id"]
	item_id = def.get("item", "")
	weapon_id = def.get("weapon", "")
	count = int(def.get("count", 1))
	doc_id = def.get("doc", "")
	trigger = def.get("trigger", "")
	radius = float(def.get("radius", 1.6))
	position = def["pos"]
	base_y = position.y
	t = randf() * 6.0
	add_to_group("interactable")
	match kind:
		"pickup": _build_pickup()
		"weapon": _build_weapon()
		"doc": _build_doc()


func _glow(col: Color) -> void:
	glow_light = OmniLight3D.new()
	glow_light.light_color = col
	glow_light.light_energy = 1.1
	glow_light.omni_range = 2.4
	glow_light.position = Vector3(0, HOVER_HEIGHT + 0.1, 0)
	add_child(glow_light)


func _box_mesh(size: Vector3, col: Color) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.roughness = 0.8
	m.emission_enabled = true
	m.emission = col * 0.8
	m.emission_energy_multiplier = 1.4
	bm.material = m
	mi.mesh = bm
	return mi


# Halo brillante que siempre mira a la cámara: se ve desde lejos aunque el objeto sea pequeño.
func _add_halo(col: Color) -> void:
	if _halo_tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1.0), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)])
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 128
		tex.height = 128
		_halo_tex = tex
	halo = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(HALO_SIZE, HALO_SIZE)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = _halo_tex
	m.albedo_color = Color(col.r, col.g, col.b, HALO_STRENGTH)
	q.material = m
	halo.mesh = q
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	halo.position = Vector3(0, HOVER_HEIGHT + 0.05, 0)
	add_child(halo)


# Pequeñas chispas que suben despacio alrededor del objeto.
func _add_sparkles(col: Color) -> void:
	if _spark_mesh == null:
		var q := QuadMesh.new()
		q.size = Vector2(0.06, 0.06)
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.vertex_color_use_as_albedo = true
		q.material = m
		_spark_mesh = q
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)])
		_spark_ramp = g
	var p := CPUParticles3D.new()
	p.mesh = _spark_mesh
	p.amount = 5
	p.lifetime = 2.2
	p.preprocess = 2.0
	p.local_coords = true
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.35
	p.direction = Vector3.UP
	p.spread = 25.0
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.05
	p.initial_velocity_max = 0.18
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.4
	p.color = col.lightened(0.4)
	p.color_ramp = _spark_ramp
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.position = Vector3(0, HOVER_HEIGHT, 0)
	add_child(p)


# Monta el objeto: un pivote que gira/flota, el modelo (agrandado e inclinado) y los efectos de brillo.
func _show(body: Node3D, col: Color, scl: float, tilt_deg: float, flat: bool) -> void:
	visual = Node3D.new()
	add_child(visual)
	body.scale *= scl
	body.rotation.x = deg_to_rad(tilt_deg)
	visual.add_child(body)
	sway = flat
	sway_base = randf() * TAU
	visual.rotation.y = sway_base
	_glow(col)
	if HALO_STRENGTH > 0.0:
		_add_halo(col)
	if SPARKLES:
		_add_sparkles(col)


func _build_pickup() -> void:
	var info: Dictionary = Game.item_info(item_id)
	var model_name: String = info.get("model", "")
	var type: String = str(info.get("type", ""))
	var col: Color = GLOW_COLORS.get(type, Color(1.0, 0.9, 0.6))
	var body: Node3D
	var scl: float = PICKUP_SCALE
	var tilt: float = 0.0
	var flat: bool = false
	if model_name != "":
		body = Assets.model(model_name)
	else:
		match type:
			"key":
				body = _box_mesh(Vector3(0.16, 0.03, 0.05), Color(0.85, 0.7, 0.25))
				scl = PICKUP_SCALE * 1.2
			"ammo":
				body = _box_mesh(Vector3(0.16, 0.07, 0.1), Color(0.4, 0.45, 0.25))
			"puzzle":
				body = _box_mesh(Vector3(0.22, 0.012, 0.16), Color(0.85, 0.8, 0.6))
				scl = DOC_SCALE
				tilt = TILT_FLAT
				flat = true
			_:
				body = _box_mesh(Vector3(0.18, 0.1, 0.12), Color(0.85, 0.85, 0.85))
	_show(body, col, scl, tilt, flat)


func _build_weapon() -> void:
	var w: Dictionary = Data.weapons()[weapon_id]
	var body: Node3D = Assets.model(w["model"])
	body.rotation.y = PI * 0.5
	_show(body, GLOW_COLORS["weapon"], WEAPON_SCALE, 0.0, false)


func _build_doc() -> void:
	var body: Node3D = _box_mesh(Vector3(0.3, 0.012, 0.22), Color(0.9, 0.88, 0.75))
	_show(body, GLOW_COLORS["doc"], DOC_SCALE, TILT_FLAT, true)


func _process(delta: float) -> void:
	if visual == null or consumed:
		return
	t += delta
	visual.position.y = HOVER_HEIGHT + sin(t * 2.0) * 0.05
	if sway:
		# Los papeles se balancean en vez de girar: así nunca quedan de canto (invisibles).
		visual.rotation.y = sway_base + sin(t * 0.9) * 0.6
	else:
		visual.rotate_y(delta * 0.9)
	if halo != null:
		var s: float = 1.0 + 0.14 * sin(t * 3.0)
		halo.scale = Vector3(s, s, s)
	if glow_light != null:
		glow_light.light_energy = 1.1 + 0.3 * sin(t * 3.0)


func get_prompt() -> String:
	match kind:
		"pickup":
			return "Recoger: " + str(Game.item_info(item_id)["name"])
		"weapon":
			return "Recoger: " + str(Data.weapons()[weapon_id]["name"])
		"doc":
			return "Leer: " + str(Data.docs()[doc_id]["title"])
		"save":
			return "Grabadora (cintas: %d)" % Game.tapes
		"piano":
			return "Examinar piano"
	return "Examinar"


func can_interact(p: Node3D) -> bool:
	if consumed:
		return false
	var d := Vector2(p.global_position.x - global_position.x, p.global_position.z - global_position.z).length()
	return d < radius


func interact(p: Node3D) -> void:
	if consumed:
		return
	match kind:
		"pickup": _take_pickup()
		"weapon": _take_weapon()
		"doc": _read_doc()
		"save": Game.ui_request.emit("save")
		"piano": _use_piano(p)


func _finish() -> void:
	consumed = true
	remove_from_group("interactable")
	Game.flags["got:" + id] = true
	queue_free()


func _take_pickup() -> void:
	if not Game.add_item(item_id, count):
		Game.sfx("click")
		Game.msg("No tienes espacio en el inventario.")
		return
	Game.sfx("pickup")
	var nm: String = Game.item_info(item_id)["name"]
	Game.msg("Recogiste: %s%s" % [nm, (" x%d" % count) if count > 1 else ""])
	if trigger != "":
		Game.event.emit(trigger)
	_finish()


func _take_weapon() -> void:
	if not Game.owned_weapons.has(weapon_id):
		Game.owned_weapons.append(weapon_id)
	Game.sfx("pickup")
	Game.msg("Recogiste: " + str(Data.weapons()[weapon_id]["name"]) + " (tecla 2 para equipar)")
	Game.inventory_changed.emit()
	_finish()


func _read_doc() -> void:
	Game.sfx("pickup")
	Game.read_doc(doc_id)
	if trigger != "":
		Game.event.emit(trigger)
	_finish()


func _use_piano(p: Node3D) -> void:
	if Game.flag("piano_done"):
		Game.msg("El compartimento del piano ya está vacío.")
		return
	if not Game.has_item("partitura_7"):
		Game.sfx("click")
		Game.msg("Un piano vertical. Si tuvieras la partitura completa podrías tocar algo.")
		return
	Game.remove_item("partitura_7")
	Game.flags["piano_done"] = true
	p.locked = true
	Game.msg("Colocas la partitura y tocas la melodía...")
	# Escena de Lucía tocando el piano (main.gd la reproduce con el juego en pausa).
	Game.ui_request.emit("cutscene:piano")
	var result: String = ""
	while result == "":
		var ev = await Game.event
		if ev == "cutscene_done" or ev == "cutscene_missing":
			result = ev
	if result == "cutscene_missing":
		# Respaldo si falta el video: las notas sintetizadas de antes.
		for f in [392.0, 440.0, 523.25, 440.0, 392.0, 329.63, 392.0]:
			Game.play_stream(Sfx.piano(f), -4.0)
			await Game.wait(0.55)
	await Game.wait(0.6)
	Game.sfx("door_locked")
	Game.msg("Se abre un compartimento secreto en el piano.")
	world.spawn_pickup({"id": "p_llave_enfermeria", "item": "llave_enfermeria", "pos": Vector3(global_position.x, 0.12, global_position.z + 0.9)})
	p.locked = false
