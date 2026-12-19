extends CanvasLayer
## Indicador de rendimiento de San Dimas.
##   F3  mostrar / ocultar el panel
##   F4  guardar un informe en user://perf_report.txt y copiarlo al portapapeles
##   F9  cambiar el V-Sync (para probar si es la causa de los tirones)
## Se instala como autoload: Proyecto > Configuración del proyecto > Globales (Autoload).

const KEY_TOGGLE := KEY_F3
const KEY_REPORT := KEY_F4
const KEY_VSYNC := KEY_F9

const HISTORY := 600 # fotogramas guardados (unos 10 s a 60 fps)
const SPIKE_MIN_MS := 24.0 # un pico es un fotograma más lento que esto...
const SPIKE_FACTOR := 2.0 # ...y además al menos el doble de la media
const REFRESH := 0.25
const REPORT_PATH := "user://perf_report.txt"
const VSYNC_NAMES := ["Desactivado", "Activado", "Adaptativo", "Mailbox"]

var _panel: ColorRect
var _label: Label
var _times: PackedFloat32Array = PackedFloat32Array()
var _last_us: int = 0
var _acc: float = 0.0
var _avg_ms: float = 16.7
var _spikes: Array = []
var _spike_count: int = 0
var _toast: String = ""
var _toast_time: float = 0.0


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = ColorRect.new()
	_panel.color = Color(0, 0, 0, 0.65)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.position = Vector2(8, 8)
	add_child(_panel)
	_label = Label.new()
	_label.position = Vector2(6, 4)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.add_theme_font_size_override("font_size", 13)
	var mono := SystemFont.new()
	mono.font_names = PackedStringArray(["Consolas", "Courier New", "DejaVu Sans Mono", "monospace"])
	_label.add_theme_font_override("font", mono)
	_panel.add_child(_label)
	visible = false
	_last_us = Time.get_ticks_usec()


func _process(delta: float) -> void:
	var now: int = Time.get_ticks_usec()
	var ms: float = (now - _last_us) / 1000.0
	_last_us = now
	_times.append(ms)
	if _times.size() > HISTORY:
		_times.remove_at(0)

	# Pico: fotograma muy lento comparado con la media reciente
	if _times.size() > 60 and ms > maxf(SPIKE_MIN_MS, _avg_ms * SPIKE_FACTOR):
		var sc: Node = get_tree().current_scene
		var scene_name: String = sc.name if sc != null else "?"
		var t: float = Time.get_ticks_msec() / 1000.0
		_spike_count += 1
		_spikes.append({"t": t, "ms": ms, "scene": scene_name})
		if _spikes.size() > 50:
			_spikes.remove_at(0)
		print("[PERF] pico de %.1f ms (%.0f fps) a los %.1f s · escena %s" % [ms, 1000.0 / ms, t, scene_name])

	if _toast_time > 0.0:
		_toast_time = maxf(0.0, _toast_time - delta)
	_acc += delta
	if _acc >= REFRESH:
		_acc = 0.0
		_update()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_TOGGLE:
				visible = not visible
				_update()
			KEY_REPORT:
				_save_report()
			KEY_VSYNC:
				_cycle_vsync()


func _stats() -> Dictionary:
	var n: int = _times.size()
	if n == 0:
		return {"avg": 16.7, "fps": 60.0, "low1": 60.0, "max": 16.7}
	var sorted: Array = Array(_times)
	sorted.sort()
	var sum: float = 0.0
	for v in _times:
		sum += v
	var avg: float = sum / n
	var worst_n: int = maxi(1, int(ceil(n * 0.01)))
	var worst_sum: float = 0.0
	for i in worst_n:
		worst_sum += sorted[n - 1 - i]
	return {"avg": avg, "fps": 1000.0 / avg, "low1": 1000.0 / (worst_sum / worst_n), "max": sorted[n - 1]}


func _vsync_name() -> String:
	return VSYNC_NAMES[clampi(int(DisplayServer.window_get_vsync_mode()), 0, 3)]


func _update() -> void:
	var st: Dictionary = _stats()
	_avg_ms = st["avg"]
	if not visible:
		return
	var fps: float = st["fps"]
	var lines := PackedStringArray()
	lines.append("FPS %d   (media %.1f · 1%% más lento %.0f)" % [int(round(Engine.get_frames_per_second())), fps, st["low1"]])
	lines.append("Fotograma %.1f ms · peor (10 s) %.1f ms" % [st["avg"], st["max"]])
	lines.append("Picos > %d ms: %d" % [int(SPIKE_MIN_MS), _spike_count])
	lines.append("Script %.1f ms · Física %.1f ms" % [Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0])
	lines.append("Dibujo: %d llamadas · %dk triáng. · %d objetos" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000.0), int(Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME))])
	lines.append("Nodos %d · huérfanos %d" % [int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))])
	lines.append("Memoria %d MB · Vídeo %d MB" % [int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	lines.append("V-Sync: %s · %s" % [_vsync_name(), str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "?"))])
	lines.append("GPU: %s" % RenderingServer.get_video_adapter_name())
	lines.append("Modo: %s" % ("EDITOR (más lento)" if OS.has_feature("editor") else "exportado"))
	if not _spikes.is_empty():
		lines.append("Últimos picos:")
		var start: int = maxi(0, _spikes.size() - 4)
		for i in range(start, _spikes.size()):
			var s: Dictionary = _spikes[i]
			lines.append("  %.1f s  %.0f ms  %s" % [s["t"], s["ms"], s["scene"]])
	lines.append("[F3 ocultar · F4 informe · F9 V-Sync]")
	if _toast_time > 0.0:
		lines.append(_toast)
	_label.text = "\n".join(lines)
	var col := Color("#8fe38f") if fps >= 55.0 else (Color("#f0c05a") if fps >= 30.0 else Color("#ff6b5e"))
	_label.add_theme_color_override("font_color", col)
	_panel.size = _label.get_minimum_size() + Vector2(12, 8)


func _cycle_vsync() -> void:
	var next: int = (int(DisplayServer.window_get_vsync_mode()) + 1) % 4
	DisplayServer.window_set_vsync_mode(next as DisplayServer.VSyncMode)
	_toast = "V-Sync: %s" % VSYNC_NAMES[next]
	_toast_time = 3.0
	_update()


func _save_report() -> void:
	var st: Dictionary = _stats()
	var info := Engine.get_version_info()
	var r := PackedStringArray()
	r.append("San Dimas — informe de rendimiento")
	r.append("Fecha: %s" % Time.get_datetime_string_from_system())
	r.append("Godot: %s · %s · %s" % [info["string"], "debug" if OS.is_debug_build() else "release", "ejecutado desde el EDITOR" if OS.has_feature("editor") else "exportado"])
	r.append("Sistema: %s · CPU: %s (%d hilos)" % [OS.get_name(), OS.get_processor_name(), OS.get_processor_count()])
	r.append("GPU: %s (%s)" % [RenderingServer.get_video_adapter_name(), RenderingServer.get_video_adapter_vendor()])
	r.append("Renderizador: %s · V-Sync: %s · max_fps: %d" % [str(ProjectSettings.get_setting("rendering/renderer/rendering_method", "?")), _vsync_name(), Engine.max_fps])
	r.append("Ventana: %dx%d · Frecuencia de pantalla: %.0f Hz" % [DisplayServer.window_get_size().x, DisplayServer.window_get_size().y, DisplayServer.screen_get_refresh_rate()])
	r.append("")
	r.append("FPS medio: %.1f · 1%% más lento: %.0f fps · fotograma medio: %.1f ms · peor: %.1f ms" % [st["fps"], st["low1"], st["avg"], st["max"]])
	r.append("Picos (> %d ms): %d" % [int(SPIKE_MIN_MS), _spike_count])
	for s in _spikes:
		r.append("  a los %.1f s · %.1f ms · escena %s" % [s["t"], s["ms"], s["scene"]])
	r.append("Draw calls: %d · Nodos: %d · Memoria: %d MB · Vídeo: %d MB" % [int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0)])
	var text: String = "\n".join(r)
	var f := FileAccess.open(REPORT_PATH, FileAccess.WRITE)
	if f != null:
		f.store_string(text)
		f.close()
	DisplayServer.clipboard_set(text)
	print("[PERF] informe guardado en: ", ProjectSettings.globalize_path(REPORT_PATH))
	_toast = "Informe guardado y copiado al portapapeles"
	_toast_time = 4.0
	_update()
