extends CanvasLayer
# Transición al cruzar una puerta (estilo Resident Evil): fundido a negro, animación de la puerta a pantalla completa
# y, al terminar, se carga la sala siguiente y Lucía aparece pegada a su puerta. Lo crea world.gd (begin_transition)
# y se borra solo al terminar. No depende de main.gd.
#
# Mientras suena la animación, Godot lee en segundo plano los modelos pesados de la sala de destino.

const VIDEO_DIR := "res://assets/video/"
const VIDEO_EXACT := "res://assets/video/puerta_transicion.ogv"
const VIDEO_KEYWORD := "puerta"        # si el archivo se llama distinto, sirve cualquier .ogv que contenga esto
const VIDEO_RATIO := 960.0 / 720.0     # el video es 4:3; se centra sin deformarlo
const SKIP_AFTER_MS := 1500            # se puede saltar con cualquier tecla pasado este tiempo

var world: Node3D = null
var door_id: String = ""
var fade: ColorRect
var video: VideoStreamPlayer
var holder: Control
var started_ms: int = 0
var ending: bool = false
var was_paused: bool = false


func _ready() -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	holder = Control.new()
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	holder.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(holder)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(fade)
	_run()


func _fade(a: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, secs)
	await tw.finished


func _find_video() -> String:
	if ResourceLoader.exists(VIDEO_EXACT):
		return VIDEO_EXACT
	for f in DirAccess.get_files_at(VIDEO_DIR):
		var real: String = f.trim_suffix(".import").trim_suffix(".remap")
		var low: String = real.to_lower()
		if low.ends_with(".ogv") and low.contains(VIDEO_KEYWORD):
			return VIDEO_DIR + real
	return ""


func _run() -> void:
	started_ms = Time.get_ticks_msec()
	was_paused = get_tree().paused
	get_tree().paused = true
	world.prefetch_for_door(door_id)
	await _fade(1.0, 0.3)
	var path: String = _find_video()
	if path == "":
		push_warning("Transición de puerta: no encuentro el video (.ogv con '" + VIDEO_KEYWORD + "' en el nombre) en " + VIDEO_DIR + ". Se usa solo el fundido.")
		_finish()
		return
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 1)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(bg)
	var arc := AspectRatioContainer.new()
	arc.ratio = VIDEO_RATIO
	arc.stretch_mode = AspectRatioContainer.STRETCH_FIT
	arc.set_anchors_preset(Control.PRESET_FULL_RECT)
	arc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(arc)
	video = VideoStreamPlayer.new()
	var vs := VideoStreamTheora.new()
	vs.file = path
	video.stream = vs
	video.expand = true
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video.finished.connect(_finish)
	arc.add_child(video)
	holder.move_child(fade, holder.get_child_count() - 1)   # el fundido siempre por encima del video
	video.play()
	if not video.is_playing():
		push_warning("Transición de puerta: Godot no pudo reproducir " + path + ". Se continúa solo con el fundido.")
		_finish()
		return
	await _fade(0.0, 0.3)


func _input(event: InputEvent) -> void:
	# Mientras dura la transición, ninguna tecla llega al juego (no se puede abrir la pausa, etc.).
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
		return
	get_viewport().set_input_as_handled()
	if event.is_pressed() and not event.is_echo() and Time.get_ticks_msec() - started_ms > SKIP_AFTER_MS:
		_finish()


func _finish() -> void:
	if ending:
		return
	ending = true
	await _fade(1.0, 0.3)
	if video != null and is_instance_valid(video):
		video.stop()
	if world != null and is_instance_valid(world):
		world.finish_prefetch()
		world.complete_transition(door_id)
		if world.player != null:
			world.player.locked = false
			world.player.block_t = 0.45
	get_tree().paused = was_paused
	await _fade(0.0, 0.5)
	queue_free()
