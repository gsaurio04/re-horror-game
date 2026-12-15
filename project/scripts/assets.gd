extends RefCounted
# Carga de modelos (.glb) con materiales al estilo PS1 (filtro de textura "nearest").

const BASE := "res://assets/models/"
static var _cache: Dictionary = {}


static func scene(model_name: String) -> PackedScene:
    if not _cache.has(model_name):
        var path := BASE + model_name + ".glb"
        if ResourceLoader.exists(path):
            _cache[model_name] = load(path)
        else:
            push_warning("Modelo no encontrado: " + path)
            _cache[model_name] = null
    return _cache[model_name]


static func model(model_name: String, alpha: bool = false) -> Node3D:
    var ps: PackedScene = scene(model_name)
    var root: Node3D
    if ps == null:
        var mi := MeshInstance3D.new()
        var bm := BoxMesh.new()
        bm.size = Vector3(0.5, 1.0, 0.5)
        mi.mesh = bm
        mi.position.y = 0.5
        root = Node3D.new()
        root.add_child(mi)
    else:
        root = ps.instantiate()
    style(root, alpha)
    return root


static func style(root: Node, alpha: bool = false) -> void:
    for n in root.find_children("*", "MeshInstance3D", true, false):
        var mi: MeshInstance3D = n
        if mi.mesh == null:
            continue
        for s in mi.mesh.get_surface_count():
            var m = mi.mesh.surface_get_material(s)
            var d: BaseMaterial3D
            if m is BaseMaterial3D:
                d = m.duplicate()
            else:
                d = StandardMaterial3D.new()
            d.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
            d.roughness = 1.0
            d.metallic = 0.0
            if alpha:
                d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
            mi.set_surface_override_material(s, d)


static func set_alpha(root: Node, a: float) -> void:
    for n in root.find_children("*", "MeshInstance3D", true, false):
        var mi: MeshInstance3D = n
        if mi.mesh == null:
            continue
        for s in mi.mesh.get_surface_count():
            var m = mi.get_surface_override_material(s)
            if m is BaseMaterial3D:
                var c: Color = m.albedo_color
                c.a = a
                m.albedo_color = c
