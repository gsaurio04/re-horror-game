# Rendimiento del juego (guía para equipos lentos)

## Qué pasa
Cada personaje (Lucía, Mateo, Olvidados, enfermera, Celador) tiene unos **260 000 vértices y ~490 000 polígonos**
y texturas de 2048×2048. El juego dibuja la escena a 427×240 px, así que ese detalle no se ve, pero la tarjeta
gráfica lo procesa igual (y varias veces por cuadro por las sombras). Es la causa principal de que vaya lento.
Un personaje de estilo PS1 necesita entre 1 000 y 10 000 polígonos.

## Medir
La barra de la ventana muestra los FPS (`SHOW_FPS_IN_TITLE` en `main.gd`). Anota los FPS antes y después de cada cambio.

## 1. Cambios de código (ya incluidos en los scripts)
- `main.gd` → `MESH_LOD_THRESHOLD`: simplifica los modelos según su tamaño en pantalla. Sube a 16 si sigue lento; baja a 2 si ves modelos deformados.
- `world.gd`: solo la luz principal de la sala actual proyecta sombras.
- `enemy.gd` → `CULL_DISTANCE`: los enemigos lejanos no se dibujan ni se animan.
- `interactable.gd` → `PICKUP_LIGHT = false` y `PICKUP_VIEW_DIST`: los objetos recogibles no llevan luz propia y se ocultan si están lejos.

## 2. Ajustes de importación en Godot (sin salir del editor)
Para cada FBX de personaje (`lucia_base`, `mateo`, `olvidado`, `olvidado_2`, `enfermera`, `el_celador_base`):
1. Selecciónalo en el panel Sistema de archivos y abre la pestaña **Importar**.
2. En **Meshes**, comprueba que **Generate LODs** está activado.
3. Pulsa **Reimportar**.
Para las texturas (`*_0.png`, `*_1.png` extraídas junto a cada FBX): en **Importar**, activa **Process → Size Limit = 1024** y reimporta.

## 3. Reducir los polígonos de verdad (lo que más ayuda)
- Si el modelo viene de Tripo, usa el límite de caras (≈10 000) al generarlo o exportarlo, antes de subirlo a Mixamo.
- Si no, en Blender: importa el FBX, selecciona la malla, añade el modificador **Decimate** (Collapse) con Ratio ≈ 0.02,
  colócalo **encima** del modificador Armature, aplícalo y exporta de nuevo como FBX (Path Mode: Copy + Embed Textures).
  Prueba primero con un solo personaje y guarda una copia del original.
Con ~10 000 polígonos por personaje, el peso de cada FBX baja de ~24 MB a ~2 MB (también ayuda con GitHub).

## 4. Si sigue lento
- Mantén el **filtro PS1 activado** en Opciones (dibuja el 3D a menor resolución).
- Proyecto → Configuración del proyecto → Rendering → **Renderer**: prueba **Mobile** y, si hace falta, **Compatibility**
  (más ligero; el aspecto puede variar un poco). En Rendering Device → Driver → Windows prueba **vulkan** en vez de d3d12.
