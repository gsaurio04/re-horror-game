extends Node
# Flujo general: intro -> título -> partida (cámaras fijas en un SubViewport de baja resolución) -> pausa/inventario/etc.

const Data = preload("res://scripts/data.gd")
const WorldScript = preload("res://scripts/world.gd")

const POST_SHADER := "res://shaders/ps1_post.gdshader"
const INTRO_VIDEO := "res://assets/video/intro.ogv"
# Escenas de video que se pueden lanzar con Game.ui_request.emit("cutscene:<id>")
const CUTSCENES := {
	"piano": "res://assets/video/lucia_piano.ogv",
}
const MUSIC_TITLE := "res://assets/audio/the_last_intake_record.mp3"
const MUSIC_GAME := "res://assets/audio/midnight_rounds.mp3"

# ---- Rendimiento ----
# Los personajes tienen ~490 000 polígonos. Godot genera versiones simplificadas (LOD) al importar y las usa según
# el tamaño en pantalla; esta cifra (en píxeles) decide cuánto se simplifica. Como el juego se dibuja a baja
# resolución, se puede ser muy agresivo. Sube a 16 si aún va lento; baja a 2 si ves los modelos deformados.
const MESH_LOD_THRESHOLD := 8.0
const SHOW_FPS_IN_TITLE := true   # muestra los FPS en la barra de la ventana (útil para comparar equipos)

enum S { INTRO, TITLE, PLAYING, OVERLAY, DEAD, END, CUTSCENE }

var state: int = S.INTRO
var overlay: String = ""
var sv_container: SubViewportContainer
var viewport: SubViewport
var post_rect: ColorRect
var ui_root: Control
var hud: SDScreenHUD = null
var screen: SDScreen = null
var fade: ColorRect
var video: VideoStreamPlayer = null
var cutscene_video: VideoStreamPlayer = null
var cutscene_start: int = 0
var cutscene_ending: bool = false
var music: AudioStreamPlayer
var world: Node3D = null
var heart_t: float = 0.0
var fps_t: float = 0.0
var current_music: String = ""


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(load("res://scripts/perf_overlay.gd").new())
	SDScreenOptions.apply_saved()
	_build_viewport()
	_build_ui()
	music = AudioStreamPlayer.new()
	music.bus = "Music"
	add_child(music)
	Game.settings_changed.connect(_apply_settings)
	Game.ui_request.connect(_on_ui_request)
	Game.doc_opened.connect(_on_doc_opened)
	_apply_settings()
	if not ResourceLoader.exists(INTRO_VIDEO):
		_show_title()
	else:
		_start_intro()


# ------------------------------------------------------------ Construcción

func _build_viewport() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 0
	add_child(cl)
	sv_container = SubViewportContainer.new()
	sv_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	sv_container.stretch = true
	sv_container.stretch_shrink = 3
	sv_container.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sv_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cl.add_child(sv_container)
	viewport = SubViewport.new()
	viewport.own_world_3d = true
	viewport.audio_listener_enable_3d = true
	viewport.msaa_3d = Viewport.MSAA_DISABLED
	viewport.size = Vector2i(427, 240)
	viewport.mesh_lod_threshold = MESH_LOD_THRESHOLD
	sv_container.add_child(viewport)
	var pl := CanvasLayer.new()
	pl.layer = 1
	add_child(pl)
	post_rect = ColorRect.new()
	post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = load(POST_SHADER)
	post_rect.material = mat
	pl.add_child(post_rect)


func _build_ui() -> void:
	var ui := CanvasLayer.new()
	ui.layer = 2
	add_child(ui)
	ui_root = Control.new()
	ui_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var theme := Theme.new()
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Courier New", "Courier", "Liberation Mono", "monospace"])
	theme.default_font = f
	theme.default_font_size = 20
	ui_root.theme = theme
	ui.add_child(ui_root)
	fade = ColorRect.new()
	fade.color = Color(0, 0, 0, 0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_root.add_child(fade)


func _apply_settings() -> void:
	if sv_container == null:
		return
	var ps1: bool = bool(Game.settings["ps1"])
	sv_container.stretch_shrink = 3 if ps1 else 1
	var mat: ShaderMaterial = post_rect.material
	mat.set_shader_parameter("quantize", 1.0 if ps1 else 0.0)
	music.volume_db = -6.0


func _play_music(path: String) -> void:
	if current_music == path and music.playing:
		return
	current_music = path
	if not ResourceLoader.exists(path):
		return
	var st = load(path)
	if "loop" in st:
		st.loop = true
	music.stream = st
	music.play()


func _fade(a: float, secs: float) -> void:
	var tw := create_tween()
	tw.tween_property(fade, "color:a", a, secs)
	await tw.finished


# ------------------------------------------------------------ Intro y título

func _start_intro() -> void:
	state = S.INTRO
	video = VideoStreamPlayer.new()
	var vs := VideoStreamTheora.new()
	vs.file = INTRO_VIDEO
	video.stream = vs
	video.expand = true
	video.set_anchors_preset(Control.PRESET_FULL_RECT)
	video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	video.finished.connect(_end_intro)
	ui_root.add_child(video)
	ui_root.move_child(video, 0)
	video.play()


func _end_intro() -> void:
	if state != S.INTRO:
		return
	if video != null:
		video.stop()
		video.queue_free()
		video = null
	_show_title()


func _show_title() -> void:
	state = S.TITLE
	_push_screen(SDScreenMenu.new())
	_play_music(MUSIC_TITLE)


## Sustituye la pantalla SD actual (menú, pausa, inventario...) por otra.
func _push_screen(s: SDScreen) -> void:
	_pop_screen()
	screen = s
	s.action.connect(_on_action)
	ui_root.add_child(s)
	ui_root.move_child(s, fade.get_index())


func _pop_screen() -> void:
	if screen != null and is_instance_valid(screen):
		screen.queue_free()
	screen = null


# ------------------------------------------------------------ Entrada

func _overlay_action(which: String) -> String:
	match which:
		"pause": return "pause"
		"inventory": return "inventory"
		"map": return "map"
		"docs": return "docs"
	return ""


func _input(event: InputEvent) -> void:
	match state:
		S.INTRO:
			if event.is_pressed() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
				_end_intro()
		S.PLAYING:
			if event.is_action_pressed("pause"):
				_open_overlay("pause")
			elif event.is_action_pressed("inventory"):
				_open_overlay("inventory")
			elif event.is_action_pressed("map"):
				_open_overlay("map")
			elif event.is_action_pressed("docs"):
				_open_overlay("docs")
			else:
				return
			get_viewport().set_input_as_handled()

		S.CUTSCENE:
			# Se puede saltar con cualquier tecla/clic, pero no en el primer segundo (por la tecla de interactuar).
			if event.is_pressed() and not event.is_echo() and (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton):
				if Time.get_ticks_msec() - cutscene_start > 1200:
					_end_cutscene()
					get_viewport().set_input_as_handled()

		S.OVERLAY:
			var act := _overlay_action(overlay)
			if act != "" and event.is_action_pressed(act) and not (screen != null and screen._subscreen != null):
				_close_overlay()
				get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if SHOW_FPS_IN_TITLE:
		fps_t -= delta
		if fps_t <= 0.0:
			fps_t = 0.5
			DisplayServer.window_set_title("Sanatorio San Dimas · %d FPS" % Engine.get_frames_per_second())
	if state == S.PLAYING:
		Game.play_time += delta
		if Game.hp < 35.0 and Game.hp > 0.0:
			heart_t -= delta
			if heart_t <= 0.0:
				heart_t = 0.9 + Game.hp / 100.0
				Game.sfx("heartbeat", -4.0)


# ------------------------------------------------------------ Acciones de menú

func _on_action(a: String, arg: String = "") -> void:
	match a:
		"new_game":
			_start_game({}, true)
		"load":
			var snap: Dictionary = Game.read_slot(int(arg))
			if not snap.is_empty():
				_start_game(snap, false)
		"save":
			_do_save(int(arg))
		"resume":
			if state == S.OVERLAY:
				_close_overlay()
		"inventory", "map", "docs":
			if state == S.OVERLAY:
				_show_overlay(a)
		"safe_open", "safe_cancel":
			if state == S.OVERLAY and overlay == "safe":
				_close_overlay()
				Game.event.emit(a)
		"baul_open", "baul_cancel":
			if state == S.OVERLAY and overlay == "baul":
				_close_overlay()
				Game.event.emit(a)
		"to_menu":
			_to_menu()
		"retry":
			var s: int = Game.latest_slot()
			if s > 0:
				_start_game(Game.read_slot(s), false)
			else:
				_start_game({}, true)


func _on_ui_request(what: String) -> void:
	if what == "save" and state == S.PLAYING:
		_open_overlay("save")

	elif what.begins_with("cutscene:"):
		_play_cutscene(what.trim_prefix("cutscene:"))
	elif what.begins_with("safe:"):
		if state == S.PLAYING:
			_open_overlay("safe", what.trim_prefix("safe:"))
		else:
			await get_tree().process_frame   # quien llamó aún no espera el evento
			Game.event.emit("safe_cancel")
	elif what.begins_with("baul:"):
		if state == S.PLAYING:
			_open_overlay("baul", what.trim_prefix("baul:"))
		else:
			await get_tree().process_frame   # quien llamó aún no espera el evento
			Game.event.emit("baul_cancel")


# ------------------------------------------------------------ Escenas de video

## Reproduce un video a pantalla completa con el juego en pausa. Al terminar emite Game.event("cutscene_done").
## Busca el video de una escena: primero la ruta exacta y, si no, cualquier .ogv de la carpeta cuyo nombre
## contenga la palabra clave (por si se guardó como "lucia piano.ogv", "lucia_piano (1).ogv", etc.).
func _resolve_cutscene(id: String) -> String:
	var exact: String = CUTSCENES.get(id, "")
	if exact != "" and ResourceLoader.exists(exact):
		return exact
	var dir: String = exact.get_base_dir() + "/" if exact != "" else "res://assets/video/"
	for f in DirAccess.get_files_at(dir):
		var real: String = f.trim_suffix(".import").trim_suffix(".remap")
		var low: String = real.to_lower()
		if low.ends_with(".ogv") and low.contains(id):
			return dir + real
	return ""


func _play_cutscene(id: String) -> void:
	var path: String = _resolve_cutscene(id)
	if path == "" or state != S.PLAYING:
		push_warning("Escena '" + id + "': no encuentro el video (.ogv con '" + id + "' en el nombre) en res://assets/video/ o el juego no está en curso (estado " + str(state) + ")")
		await get_tree().process_frame   # quien llamó aún no está esperando el evento: se lo da un cuadro después
		Game.event.emit("cutscene_missing" if path == "" else "cutscene_done")
		return
	print("[escena] reproduciendo ", path)
	state = S.CUTSCENE
	cutscene_ending = false
	cutscene_start = Time.get_ticks_msec()
	get_tree().paused = true
	if hud != null:
		hud.visible = false
	music.stream_paused = true
	await _fade(1.0, 0.35)
	cutscene_video = VideoStreamPlayer.new()
	var vs := VideoStreamTheora.new()
	vs.file = path
	cutscene_video.stream = vs
	cutscene_video.expand = true
	cutscene_video.process_mode = Node.PROCESS_MODE_ALWAYS
	cutscene_video.set_anchors_preset(Control.PRESET_FULL_RECT)
	cutscene_video.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cutscene_video.finished.connect(_end_cutscene)
	ui_root.add_child(cutscene_video)
	ui_root.move_child(cutscene_video, 0)
	cutscene_video.play()
	if not cutscene_video.is_playing():
		push_warning("Escena '" + id + "': Godot no pudo reproducir " + path + " (¿formato Theora válido?). Se continúa sin video.")
		_end_cutscene()
		return
	await _fade(0.0, 0.35)


func _end_cutscene() -> void:
	if state != S.CUTSCENE or cutscene_ending:
		return
	cutscene_ending = true
	await _fade(1.0, 0.35)
	if cutscene_video != null and is_instance_valid(cutscene_video):
		cutscene_video.stop()
		cutscene_video.queue_free()
	cutscene_video = null
	if hud != null:
		hud.visible = true
	music.stream_paused = false
	get_tree().paused = false
	state = S.PLAYING
	cutscene_ending = false
	if world != null and world.player != null:
		world.player.block_t = 0.35
	Game.event.emit("cutscene_done")
	await _fade(0.0, 0.5)



func _on_doc_opened(doc_id: String) -> void:
	if state == S.PLAYING:
		_open_overlay("docs", doc_id)


# ------------------------------------------------------------ Superposiciones

func _open_overlay(which: String, arg: String = "") -> void:
	if state != S.PLAYING:
		return
	state = S.OVERLAY
	get_tree().paused = true
	if hud != null:
		hud.visible = false
	_show_overlay(which, arg)


func _show_overlay(which: String, arg: String = "") -> void:
	overlay = which
	var s: SDScreen
	match which:
		"pause":
			s = SDScreenPause.new()
		"inventory":
			s = SDScreenInventory.new()
		"docs":
			var d := SDScreenDocuments.new()
			d.start_id = arg
			s = d
		"safe":
			var sf := SDScreenSafe.new()
			sf.safe_id = arg
			s = sf
		"baul":
			s = SDScreenChest.new()
		"map":
			var m := SDScreenMap.new()
			m.world_ref = world
			s = m
		_:
			var sv := SDScreenSave.new()
			sv.mode = "save"
			s = sv
	_push_screen(s)


func _close_overlay() -> void:
	_pop_screen()
	if hud != null:
		hud.visible = true
	get_tree().paused = false
	state = S.PLAYING
	overlay = ""
	if world != null and world.player != null:
		world.player.block_t = 0.35


func _do_save(slot: int) -> void:
	if world == null or Game.tapes <= 0:
		return
	Game.tapes -= 1
	Game.stats["saves"] = int(Game.stats["saves"]) + 1
	var p = world.player
	var snap: Dictionary = Game.make_snapshot(p.global_position, p.rotation.y, world.current_room)
	Game.save_to_slot(slot, snap)
	_close_overlay()
	Game.sfx("tape")
	Game.msg("Partida guardada en la cinta %d." % slot)
	var phrases: Array = Data.tape_phrases()
	Game.say("Elena Roca (cinta)", str(phrases.pick_random()), 5.0)


# ------------------------------------------------------------ Partida

func _clear_world() -> void:
	if world != null:
		world.queue_free()
		world = null
	if hud != null:
		hud.queue_free()
		hud = null


func _start_game(snap: Dictionary, is_new: bool) -> void:
	await _fade(1.0, 0.35)
	_pop_screen()
	_clear_world()
	get_tree().paused = false
	if is_new:
		Game.new_game()
	else:
		Game.apply_snapshot(snap)
	world = WorldScript.new()
	viewport.add_child(world)
	world.build({} if is_new else snap)
	world.player.died.connect(_on_player_died)
	world.room_entered.connect(_on_room_entered)
	world.demo_end.connect(_on_demo_end)
	hud = SDScreenHUD.new()
	hud.player = world.player
	ui_root.add_child(hud)
	ui_root.move_child(hud, fade.get_index())
	state = S.PLAYING
	overlay = ""
	_play_music(MUSIC_GAME)
	await _fade(0.0, 0.7)
	if is_new:
		_opening_cutscene(world)


func _to_menu() -> void:
	await _fade(1.0, 0.3)
	_clear_world()
	get_tree().paused = false
	if hud != null:
		hud.queue_free()
		hud = null
	state = S.TITLE
	_push_screen(SDScreenMenu.new())
	_play_music(MUSIC_TITLE)
	await _fade(0.0, 0.4)


func _alive(w) -> bool:
	return w != null and is_instance_valid(w) and world == w


func _opening_cutscene(w: Node3D) -> void:
	var p = w.player
	p.locked = true
	w.spawn_mateo()
	await Game.wait(1.0)
	if not _alive(w): return
	Game.say("Lucía", "Silencio... Aquí no hay nadie.", 3.0)
	await Game.wait(3.4)
	if not _alive(w): return
	Game.say("Mateo", "La señal venía de este edificio. Tres semanas sin noticias...", 3.6)
	await Game.wait(4.0)
	if not _alive(w): return
	Game.sfx("door_slam")
	await Game.wait(0.9)
	if not _alive(w): return
	Game.say("Lucía", "La puerta... acaba de bloquearse sola.", 3.0)
	await Game.wait(3.4)
	if not _alive(w): return
	Game.say("Mateo", "Tranquila. Yo reviso la sala de la derecha; tú, el ala médica. Mantén la radio abierta.", 4.8)
	await Game.wait(5.0)
	if not _alive(w): return
	p.locked = false
	w.mateo_leave()


func _on_room_entered(id: String) -> void:
	if id == "pasillo" and not Game.flag("radio1"):
		Game.flags["radio1"] = true
		Game.sfx("static", -4.0)
		Game.say("Mateo (radio)", "Lucía... ¿me recibes? Aquí hay algo en... —ssshh— ...no te fíes de...", 4.5)
		await Game.wait(4.6)
		Game.sfx("static", -4.0)


func _on_player_died(cause: String) -> void:
	if state == S.DEAD:
		return
	state = S.DEAD
	if hud != null:
		hud.visible = false
	Game.sfx("rewind")
	await _fade(1.0, 1.0)
	get_tree().paused = true
	var go := SDScreenGameOver.new()
	go.cause = cause
	_push_screen(go)
	await _fade(0.0, 0.4)


func _on_demo_end() -> void:
	if state != S.PLAYING:
		return
	state = S.END
	if hud != null:
		hud.visible = false
	get_tree().paused = true
	_push_screen(SDScreenEnd.new())
