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
const PICKUP_LIGHT := false     # una luz por objeto es muy cara en equipos lentos; el halo ya basta para verlos
const PICKUP_VIEW_DIST := 20.0  # más lejos que esto (m) del jugador, el objeto no se dibuja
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
var opened: bool = false
var cull_t: float = 0.0
var door_pivot: Node3D
var lid_pivot: Node3D
var home: Vector3 = Vector3.ZERO
var slide: Vector3 = Vector3.ZERO
var pushed: bool = false
var moving: bool = false
var panel: Node3D
var led_mat: StandardMaterial3D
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
		"safe": _build_safe(def)
		"baul": _build_chest(def)
		"shelf": _build_shelf(def)
		"book": _build_book(def)


func _glow(col: Color) -> void:
	if not PICKUP_LIGHT:
		return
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
	elif item_id.begins_with("retrato_"):
		body = _portrait_piece()
		scl = DOC_SCALE
		tilt = TILT_FLAT
		flat = true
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


# Marco de madera con una foto sepia: así las mitades del retrato no se confunden con las partituras.
func _portrait_piece() -> Node3D:
	var root := Node3D.new()
	root.add_child(_box_mesh(Vector3(0.26, 0.014, 0.2), Color(0.32, 0.2, 0.1)))
	root.add_child(_box_mesh(Vector3(0.2, 0.016, 0.145), Color(0.75, 0.66, 0.5)))
	return root


func _build_weapon() -> void:
	var w: Dictionary = Data.weapons()[weapon_id]
	var body: Node3D = Assets.model(w["model"])
	body.rotation.y = PI * 0.5
	_show(body, GLOW_COLORS["weapon"], WEAPON_SCALE, 0.0, false)


func _build_doc() -> void:
	var body: Node3D = _box_mesh(Vector3(0.3, 0.012, 0.22), Color(0.9, 0.88, 0.75))
	_show(body, GLOW_COLORS["doc"], DOC_SCALE, TILT_FLAT, true)


# ---------------------------------------------------------------- Caja fuerte

func _metal(col: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col
	m.metallic = 0.7
	m.roughness = 0.45
	return m


func _safe_part(mesh: Mesh, mat: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	return mi


# La caja se construye con el frente hacia +Z; "rot" del dato la gira hacia la sala.
func _build_safe(def: Dictionary) -> void:
	rotation_degrees.y = float(def.get("rot", 0))
	opened = Game.flag("safe_open:" + id)
	var steel := _metal(Color(0.17, 0.18, 0.2))
	var steel_light := _metal(Color(0.27, 0.28, 0.3))
	var brass := _metal(Color(0.7, 0.55, 0.2))
	# cuerpo
	var body := BoxMesh.new()
	body.size = Vector3(0.8, 0.9, 0.7)
	add_child(_safe_part(body, steel, Vector3(0, 0.45, 0)))
	# puerta con bisagra en el borde izquierdo del frente
	door_pivot = Node3D.new()
	door_pivot.position = Vector3(-0.36, 0.45, 0.35)
	add_child(door_pivot)
	var door := BoxMesh.new()
	door.size = Vector3(0.72, 0.82, 0.06)
	door_pivot.add_child(_safe_part(door, steel_light, Vector3(0.36, 0.0, 0.03)))
	var dial := CylinderMesh.new()
	dial.top_radius = 0.1
	dial.bottom_radius = 0.1
	dial.height = 0.04
	var dial_mi := _safe_part(dial, brass, Vector3(0.36, 0.1, 0.08))
	dial_mi.rotation_degrees.x = 90.0
	door_pivot.add_child(dial_mi)
	var handle := BoxMesh.new()
	handle.size = Vector3(0.2, 0.05, 0.05)
	door_pivot.add_child(_safe_part(handle, brass, Vector3(0.36, -0.16, 0.08)))
	# luz indicadora: roja cerrada, verde abierta
	led_mat = StandardMaterial3D.new()
	led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	led_mat.albedo_color = Color(0.2, 1.0, 0.35) if opened else Color(1.0, 0.15, 0.1)
	var led := SphereMesh.new()
	led.radius = 0.03
	led.height = 0.06
	door_pivot.add_child(_safe_part(led, led_mat, Vector3(0.62, 0.3, 0.07)))
	# colisión sólida
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.8, 0.9, 0.7)
	cs.shape = bs
	cs.position = Vector3(0, 0.45, 0)
	sb.add_child(cs)
	add_child(sb)
	if opened:
		door_pivot.rotation.y = -deg_to_rad(105.0)
		consumed = true
		remove_from_group("interactable")
		_spawn_safe_rewards()
	else:
		# halo rojo suave para que se note desde la cámara
		_add_halo(Color(1.0, 0.3, 0.25))
		halo.position = Vector3(0, 1.15, 0.45)
		(halo.mesh as QuadMesh).size = Vector2(0.8, 0.8)


# El baúl se construye igual que la caja fuerte pero es REUTILIZABLE: no se consume,
# no se quita del grupo de interactuables y no suelta recompensas. Su tapa gira sobre
# una bisagra horizontal (eje X). El estado "abierto" se guarda en flags y se lee al
# cargar la sala, así el baúl vuelve a abrirse tras cambiar de habitación.
func _build_chest(def: Dictionary) -> void:
	rotation_degrees.y = float(def.get("rot", 0))
	opened = Game.flag("baul_open:" + id)
	var steel := _metal(Color(0.17, 0.18, 0.2))
	var steel_light := _metal(Color(0.27, 0.28, 0.3))
	var brass := _metal(Color(0.7, 0.55, 0.2))
	# cuerpo del baúl
	var body_mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.9, 0.7, 0.8)
	body_mi.mesh = bm
	body_mi.material_override = steel
	body_mi.position = Vector3(0, 0.35, 0)
	add_child(body_mi)
	# tapa con bisagra en el borde trasero (eje X)
	lid_pivot = Node3D.new()
	lid_pivot.position = Vector3(0, 0.7, -0.4)
	add_child(lid_pivot)
	var lid := BoxMesh.new()
	lid.size = Vector3(0.92, 0.12, 0.82)
	var lid_mi := MeshInstance3D.new()
	lid_mi.mesh = lid
	lid_mi.material_override = steel_light
	lid_mi.position = Vector3(0, 0.06, 0)
	lid_pivot.add_child(lid_mi)
	# manecilla de latón al frente
	var handle := BoxMesh.new()
	handle.size = Vector3(0.18, 0.04, 0.04)
	var handle_mi := MeshInstance3D.new()
	handle_mi.mesh = handle
	handle_mi.material_override = brass
	handle_mi.position = Vector3(0, 0.38, 0.42)
	lid_pivot.add_child(handle_mi)
	# luz indicadora: roja cerrada, verde abierta
	led_mat = StandardMaterial3D.new()
	led_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	led_mat.albedo_color = Color(0.2, 1.0, 0.35) if opened else Color(1.0, 0.35, 0.1)
	var led := SphereMesh.new()
	led.radius = 0.03
	led.height = 0.06
	var led_mi := MeshInstance3D.new()
	led_mi.mesh = led
	led_mi.material_override = led_mat
	led_mi.position = Vector3(0, 0.52, 0.44)
	lid_pivot.add_child(led_mi)
	# colisión sólida
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(0.9, 0.7, 0.8)
	cs.shape = bs
	cs.position = Vector3(0, 0.35, 0)
	sb.add_child(cs)
	add_child(sb)
	if opened:
		lid_pivot.rotation.x = -deg_to_rad(110.0)
		# se queda interactuable para poder cerrarlo / seguir usando el baúl
	else:
		_add_halo(Color(1.0, 0.35, 0.1))
		halo.position = Vector3(0, 1.05, 0.25)
		(halo.mesh as QuadMesh).size = Vector2(0.9, 0.9)


# Estantería móvil (Biblioteca): corre sobre raíles. Cada empujón la lleva de su sitio a `slide` y otro la devuelve.
# Su colisión y su sombra cambian de sitio con ella, así que tapa (o deja ver) a los Archivistas.
func _build_shelf(def: Dictionary) -> void:
	home = position
	slide = def.get("slide", Vector3(2.2, 0, 0))
	rotation_degrees.y = float(def.get("rot", 0))
	add_child(Assets.model("estante_de_libros"))
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.56, 2.2, 0.55)
	cs.shape = bs
	cs.position = Vector3(0, 1.1, 0)
	sb.add_child(cs)
	add_child(sb)
	pushed = Game.flag("shelf:" + id)
	if pushed:
		position = home + slide
	_add_halo(Color(0.9, 0.8, 0.5))
	halo.position = Vector3(0, 1.2, 0.5)
	(halo.mesh as QuadMesh).size = Vector2(0.7, 0.7)


func _use_shelf(_p: Node3D) -> void:
	if moving:
		return
	moving = true
	pushed = not pushed
	Game.flags["shelf:" + id] = pushed
	if not Game.flag("shelf_hint"):
		Game.flags["shelf_hint"] = true
		Game.msg("La estantería corre sobre raíles. Se desliza con un chirrido.")
	Game.sfx("door_slam", -10.0, 0.55)
	var tw := create_tween()
	tw.tween_property(self, "position", home + (slide if pushed else Vector3.ZERO), 1.4).set_trans(Tween.TRANS_SINE)
	await tw.finished
	moving = false


# Libro de lomo rojo sobre un panel de estantería que oculta el pasadizo. Al tirar de él el panel se desliza,
# se ve la abertura y la demo termina (world._start_ending).
func _build_book(def: Dictionary) -> void:
	slide = def.get("slide", Vector3(0, 0, 1.6))
	opened = Game.flag("library_open")
	panel = Node3D.new()
	panel.position = Vector3(-0.15, 0, -0.7)   # ligeramente hundido en la pared: al deslizarse no roza a Lucía
	add_child(panel)
	var holder := Node3D.new()
	holder.rotation_degrees.y = float(def.get("rot", 90))
	holder.add_child(Assets.model("estante_de_libros"))
	var sb := StaticBody3D.new()
	sb.collision_layer = 1
	sb.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.56, 2.2, 0.55)
	cs.shape = bs
	cs.position = Vector3(0, 1.1, 0)
	sb.add_child(cs)
	holder.add_child(sb)
	panel.add_child(holder)
	var book := _box_mesh(Vector3(0.07, 0.3, 0.22), Color(0.55, 0.05, 0.05))
	book.position = Vector3(0.33, 1.05, 0.5)
	panel.add_child(book)
	# la abertura del pasadizo, detrás del panel (negro)
	var gap := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 2.3)
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(0.0, 0.0, 0.0)
	q.material = gm
	gap.mesh = q
	gap.position = Vector3(-0.19, 1.15, -0.7)
	gap.rotation_degrees.y = 90.0
	add_child(gap)
	if opened:
		panel.position += slide
		consumed = true
		remove_from_group("interactable")
	else:
		_add_halo(Color(1.0, 0.25, 0.2))
		halo.position = Vector3(0.45, 1.1, -0.15)
		(halo.mesh as QuadMesh).size = Vector2(0.8, 0.8)


func _use_book(p: Node3D) -> void:
	if opened:
		return
	opened = true
	consumed = true
	remove_from_group("interactable")
	p.locked = true
	if halo != null:
		halo.queue_free()
		halo = null
	Game.flags["library_open"] = true
	Game.msg("Tiras del libro. Algo cede dentro de la pared...")
	Game.sfx("door_slam", -6.0, 0.5)
	var tw := create_tween()
	tw.tween_property(panel, "position", panel.position + slide, 1.8).set_trans(Tween.TRANS_SINE)
	await tw.finished
	await get_tree().create_timer(0.6).timeout
	if world != null and is_instance_valid(world):
		world._start_ending()


func _spawn_safe_rewards() -> void:
	var list: Array = Data.safe_rewards().get(id, [])
	for rw in list:
		if Game.flag("got:" + str(rw["id"])):
			continue
		var d: Dictionary = (rw as Dictionary).duplicate()
		d["pos"] = position + transform.basis * Vector3(d["off"])
		d.erase("off")
		world.spawn_pickup(d)


func _use_safe(_p: Node3D) -> void:
	Game.ui_request.emit("safe:" + id)
	var result: String = ""
	while result == "":
		var ev = await Game.event
		if ev == "safe_open" or ev == "safe_cancel":
			result = ev
	if result != "safe_open":
		return
	Game.flags["safe_open:" + id] = true
	opened = true
	consumed = true
	remove_from_group("interactable")
	Game.remove_item("retrato_completo")
	if halo != null:
		halo.queue_free()
		halo = null
	Game.sfx("door_open")
	Game.msg("La combinación es correcta. La caja fuerte se abre.")
	if led_mat != null:
		led_mat.albedo_color = Color(0.2, 1.0, 0.35)
	var tw := create_tween()
	tw.tween_property(door_pivot, "rotation:y", -deg_to_rad(105.0), 0.9).set_trans(Tween.TRANS_SINE)
	await tw.finished
	_spawn_safe_rewards()
	Game.sfx("pickup")
	Game.msg("Dentro hay un botiquín, munición y unos papeles.")


func _use_chest(_p: Node3D) -> void:
	Game.ui_request.emit("baul:" + id)
	var result: String = ""
	while result == "":
		var ev = await Game.event
		if ev == "baul_open" or ev == "baul_cancel":
			result = ev
	if result != "baul_open":
		return
	Game.flags["baul_open:" + id] = true
	var was_open: bool = opened
	opened = true
	# El baúl NO se consume ni se quita del grupo: se puede volver a abrir / usar.
	if lid_pivot != null and not was_open:
		var tw := create_tween()
		tw.tween_property(lid_pivot, "rotation:x", -deg_to_rad(110.0), 0.6).set_trans(Tween.TRANS_SINE)
		await tw.finished
	if led_mat != null:
		led_mat.albedo_color = Color(0.2, 1.0, 0.35)
	Game.sfx("door_open")
	Game.msg("El baúl está abierto. Guarda o toma objetos dentro.")


func _process_safe(delta: float) -> void:
	t += delta
	if halo != null:
		var s: float = 1.0 + 0.12 * sin(t * 2.5)
		halo.scale = Vector3(s, s, s)
	if led_mat != null and not opened:
		led_mat.albedo_color = Color(1.0, 0.15, 0.1).lerp(Color(0.35, 0.03, 0.03), 0.5 + 0.5 * sin(t * 4.0))


func _process_chest(delta: float) -> void:
	t += delta
	if halo != null:
		var s: float = 1.0 + 0.14 * sin(t * 3.0)
		halo.scale = Vector3(s, s, s)
	if led_mat != null:
		if not opened:
			led_mat.albedo_color = Color(1.0, 0.35, 0.1).lerp(Color(0.5, 0.1, 0.03), 0.5 + 0.5 * sin(t * 4.0))
		else:
			led_mat.albedo_color = Color(0.2, 1.0, 0.35)


func _process(delta: float) -> void:
	if kind == "safe":
		_process_safe(delta)
		return
	if kind == "baul":
		_process_chest(delta)
		return
	if kind == "book":
		_process_safe(delta)
		return
	cull_t -= delta
	if cull_t <= 0.0:
		cull_t = 0.5
		var pl = world.player
		if pl != null:
			visible = global_position.distance_to(pl.global_position) < PICKUP_VIEW_DIST
	if not visible or visual == null or consumed:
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
		"safe":
			return "Examinar caja fuerte"
		"baul":
			return "Examinar baúl"
		"shelf":
			return "Empujar estantería"
		"book":
			return "Examinar el libro de lomo rojo"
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
		"safe": _use_safe(p)
		"baul": _use_chest(p)
		"shelf": _use_shelf(p)
		"book": _use_book(p)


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
	var slot: int = ["pistola", "escopeta", "cuchillo", "revolver"].find(weapon_id) + 1
	Game.msg("Recogiste: " + str(Data.weapons()[weapon_id]["name"]) + " (tecla %d para equipar)" % slot)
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
