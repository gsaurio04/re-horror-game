# San Dimas — demo jugable (Godot 4.8)

Abre el proyecto en Godot (la primera vez importará los modelos, tarda un poco) y pulsa **F5**.
Escena principal: `scenes/main.tscn`. Nada se construye a mano en escenas: salas, muros, puertas, objetos y enemigos se generan desde `scripts/data.gd`.

## Controles
W/S o ↑/↓ avanzar/retroceder · A/D o ←/→ girar · Shift correr (Shift+S giro rápido) · clic derecho/Ctrl apuntar ·
clic izquierdo/Espacio disparar · E/Enter interactuar · R recargar · F linterna · 1/2/3 armas · Tab inventario ·
M mapa · L documentos · Esc pausa. Mando básico incluido. En el inventario: C combinar, X descartar, V examinar.

## Interfaz
Menús, pausa, inventario, documentos, mapa, guardado, game over, HUD y opciones usan las pantallas SD de tu compañero (`scripts/ui/sd_screen*.gd`). Detalles en `docs/ui-integration.md`.
`scenes/ui/ui_demo.tscn` sigue funcionando para probar las pantallas con datos de ejemplo.

## Ajustes rápidos
- Lucía camina de espaldas → `LUCIA_FACING_FLIP` en `scripts/game.gd`.
- Animación de apuntar (opcional): añade `aim.fbx` (Mixamo) en `assets/characters/lucia/` y se usará sola.
- Filtro PS1 (en Opciones: «Filtro CRT»), brillo, volumen, controles modernos y remapeo de teclas: menú Opciones.
