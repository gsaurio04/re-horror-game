extends Node3D
# Mateo (cinemática inicial). Modelo FBX de Mixamo con animaciones de idle y caminar.
# Si faltan los FBX, usa el modelo estático mateo.glb de siempre.

const Assets = preload("res://scripts/assets.gd")

const MATEO_DIR := "res://assets/characters/mateo/"
const MODEL_FILES := ["mateo.fbx", "Mateo.fbx"]
# nombre interno -> posibles nombres de archivo (acepta guion bajo, espacios y mayúsculas distintas)
const ANIM_FILES := {
	"idle": ["Idle.fbx", "idle.fbx", "Mateo_Idle.fbx", "mateo_idle.fbx"],
	"walk": ["Start_Walking.fbx", "Start Walking.fbx", "start_walking.fbx", "start walking.fbx"],
}
const HEIGHT := 2.3               # altura de Mateo en metros (Lucía mide 2.2; las puertas, 2.3)
const FACING_FLIP := true         # pon false si Mateo se ve de espaldas
const WALK_LOOP_FROM := 0.5       # "Start Walking" arranca desde quieto: al repetirse, vuelve a este punto (0-1) para no re-arrancar
const FOOT_SOLE_OFFSET := 0.07
const FOOT_EXTRA_LIFT := 0.0      # ajuste fino de pies al suelo, en metros (positivo = sube)

var body: Node3D
var anim: AnimationPlayer
var skeleton: Skeleton3D
var cur_anim: String = ""
var foot_bones: PackedInt32Array = PackedInt32Array()
var foot_extra: float = 0.0
var base_y: float = 0.0
var calib_t: float = 0.0
var calibrated: bool = false


func _ready() -> void:
	var path := _first_existing(MATEO_DIR, MODEL_FILES)
	var packed = load(path) if path != "" else null
	if packed == null:
		push_warning("Mateo: no encuentro el modelo (" + ", ".join(MODEL_FILES) + ") en " + MATEO_DIR + ". Uso el modelo estático mateo.glb, sin animaciones.")
		add_child(Assets.model("mateo"))   # respaldo: modelo estático
		return
	var model: Node3D = packed.instantiate()
	body = Node3D.new()
	add_child(body)
	body.add_child(model)
	Assets.style(model)
	if FACING_FLIP:
		body.rotation.y = PI
	_fit_height(model)
	base_y = body.position.y
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	if aps.size() > 0:
		anim = aps[0]
	else:
		anim = AnimationPlayer.new()
		anim.name = "MateoAnim"
		model.add_child(anim)
		anim.root_node = NodePath("..")
	skeleton = _find_skeleton(model)
	_find_foot_bones()
	_load_animations()
	anim.animation_finished.connect(_on_anim_finished)


func _first_existing(dir: String, names: Array) -> String:
	for n in names:
		var p: String = dir + str(n)
		if ResourceLoader.exists(p):
			return p
	return ""


func _find_skeleton(model: Node) -> Skeleton3D:
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.size() > 0:
		return sks[0]
	return null


# Escala el modelo a HEIGHT metros y lo apoya sobre y = 0 usando los huesos (no el AABB en cm).
func _fit_height(model: Node3D) -> void:
	var inv: Transform3D = body.global_transform.affine_inverse()
	var mn := Vector3(INF, INF, INF)
	var mx := Vector3(-INF, -INF, -INF)
	var sk := _find_skeleton(model)
	if sk != null and sk.get_bone_count() > 0:
		var tfs: Transform3D = inv * sk.global_transform
		for b in sk.get_bone_count():
			var c: Vector3 = tfs * sk.get_bone_global_rest(b).origin
			mn = mn.min(c)
			mx = mx.max(c)
		mx.y += (mx.y - mn.y) * 0.04
	else:
		for n in model.find_children("*", "MeshInstance3D", true, false):
			var mi: MeshInstance3D = n
			if mi.mesh == null:
				continue
			var bb: AABB = mi.get_aabb()
			var tf: Transform3D = inv * mi.global_transform
			for i in 8:
				var c2: Vector3 = tf * bb.get_endpoint(i)
				mn = mn.min(c2)
				mx = mx.max(c2)
	var h: float = mx.y - mn.y
	if h < 0.001 or is_inf(h):
		return
	var s: float = HEIGHT / h
	body.scale = Vector3(s, s, s)
	body.position.y = -mn.y * s


func _get_animation(path: String) -> Animation:
	var found: Animation = null
	var res = load(path)
	if res is AnimationLibrary:
		for n in res.get_animation_list():
			if n != &"RESET" and found == null:
				found = res.get_animation(n).duplicate()
	elif res is PackedScene:
		var inst: Node = res.instantiate()
		var aps := inst.find_children("*", "AnimationPlayer", true, false)
		if aps.size() > 0:
			for n in aps[0].get_animation_list():
				if n != &"RESET" and found == null:
					found = aps[0].get_animation(n).duplicate()
		inst.free()
	return found


# Las animaciones vienen de otros FBX de Mixamo (mismo esqueleto): reapunta las pistas a este esqueleto.
func _retarget_tracks(a: Animation) -> void:
	if skeleton == null or anim == null:
		return
	var root: Node = anim.get_node_or_null(anim.root_node)
	if root == null:
		return
	var sk_path: String = str(root.get_path_to(skeleton))
	for t in a.get_track_count():
		var p: NodePath = a.track_get_path(t)
		if p.get_subname_count() == 0:
			continue
		var bone := String(p.get_concatenated_subnames())
		if skeleton.find_bone(bone) < 0:
			var alt := bone.replace(":", "_") if bone.contains(":") else bone.replace("_", ":")
			if skeleton.find_bone(alt) >= 0:
				bone = alt
			else:
				continue
		a.track_set_path(t, NodePath(sk_path + ":" + bone))


# Quita el desplazamiento horizontal de la cadera (lo mueve el código), conserva la altura.
func _strip_root_motion(a: Animation) -> void:
	for t in a.get_track_count():
		if a.track_get_type(t) == Animation.TYPE_POSITION_3D:
			var p := str(a.track_get_path(t)).to_lower()
			if p.ends_with("hips"):
				var n := a.track_get_key_count(t)
				if n == 0:
					continue
				var first: Vector3 = a.track_get_key_value(t, 0)
				for k in n:
					var v: Vector3 = a.track_get_key_value(t, k)
					a.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))


func _load_animations() -> void:
	var lib := AnimationLibrary.new()
	for key in ANIM_FILES.keys():
		var path := _first_existing(MATEO_DIR, ANIM_FILES[key])
		if path == "":
			push_warning("Mateo: no encuentro el FBX de la animación '" + key + "' en " + MATEO_DIR + " (busqué: " + ", ".join(ANIM_FILES[key]) + ")")
			continue
		var a := _get_animation(path)
		if a == null:
			push_warning("Mateo: el archivo " + path + " no contiene una animación válida")
			continue
		# idle se repite; walk se reproduce y la repetición la controla _on_anim_finished
		a.loop_mode = Animation.LOOP_LINEAR if key == "idle" else Animation.LOOP_NONE
		_retarget_tracks(a)
		_strip_root_motion(a)
		lib.add_animation(key, a)
	anim.add_animation_library("game", lib)
	play_anim("idle", 1.0, 0.0)   # sin mezcla: así la primera pose ya es la de la animación


func play_anim(n: String, spd: float = 1.0, blend: float = 0.25) -> void:
	if anim == null or not anim.has_animation("game/" + n):
		return
	if cur_anim != n:
		cur_anim = n
		anim.play("game/" + n, blend)
	anim.speed_scale = spd


# "Start Walking" empieza desde quieto: al terminar, se repite desde la parte del paso ya en marcha.
func _on_anim_finished(anim_name: StringName) -> void:
	if anim_name == &"game/walk" and cur_anim == "walk":
		anim.play("game/walk")
		anim.seek(anim.current_animation_length * WALK_LOOP_FROM, true)


func _find_foot_bones() -> void:
	foot_bones = PackedInt32Array()
	foot_extra = FOOT_SOLE_OFFSET
	if skeleton == null:
		return
	var toe_end := PackedInt32Array()
	var toe := PackedInt32Array()
	var foot := PackedInt32Array()
	for b in skeleton.get_bone_count():
		var n := skeleton.get_bone_name(b).to_lower()
		if n.contains("toe_end") or n.contains("toeend"):
			toe_end.append(b)
		elif n.contains("toe"):
			toe.append(b)
		elif n.ends_with("foot"):
			foot.append(b)
	if toe_end.size() > 0:
		foot_bones = toe_end
		foot_extra = 0.0
	elif toe.size() > 0:
		foot_bones = toe
		foot_extra = 0.015
	else:
		foot_bones = foot


func _lowest_foot_y() -> float:
	var inv: Transform3D = global_transform.affine_inverse()
	var low: float = INF
	for b in foot_bones:
		var p: Vector3 = inv * (skeleton.global_transform * skeleton.get_bone_global_pose(b).origin)
		low = minf(low, p.y)
	return low - foot_extra


# Mantiene las suelas de Mateo sobre el piso en cada cuadro (idle y caminar). Siempre hay un pie apoyado,
# así que el punto más bajo de los pies es el suelo.
func _process(delta: float) -> void:
	if body == null or skeleton == null or foot_bones.is_empty():
		return
	calib_t += delta
	if calib_t < 0.1:
		return   # deja que la animación se aplique antes de medir
	var raw: float = _lowest_foot_y() - (body.position.y - base_y)
	var target: float = base_y - raw + FOOT_EXTRA_LIFT
	if not calibrated:
		calibrated = true
		body.position.y = target
	else:
		body.position.y = lerpf(body.position.y, target, clampf(6.0 * delta, 0.0, 1.0))
