# Integración de la interfaz SD (re-horror-game) en la demo

Las pantallas de tu compañero (`scripts/ui/sd_screen*.gd`) se usan tal cual en el juego: mismo lienzo 680×400, misma paleta, mismas fuentes y mismo estilo.
Lo único que se añadió es que **leen datos reales** cuando existe el autoload `Game`, y siguen mostrando sus datos de ejemplo en `scenes/ui/ui_demo.tscn` (que activa `SDScreen.demo_mode`).

| Pantalla | Qué hace ahora |
|---|---|
| `SDScreenMenu` | Nueva partida / Continuar / Cargar (subpantalla) / Opciones / Extras / Salir. Continuar y Cargar se atenúan si no hay cintas grabadas |
| `SDScreenPause` | Estado (ECG por color), ubicación, tiempo, guardados, cintas y objetivo reales |
| `SDScreenInventory` | Mochila real de 8 casillas. Enter usar · `C` combinar (fragmentos de partitura) · `X` descartar · `V` examinar · `1/2/3` equipar arma |
| `SDScreenDocuments` | Documentos leídos, con paginación (←/→) |
| `SDScreenMap` | Salas reales: exploradas / con objetos / puerta cerrada / sin explorar, jugadora con su orientación |
| `SDScreenSave` | `mode = "save"` (grabadora, gasta 1 cinta) o `"load"` (cargar). Frase de Elena distinta cada vez |
| `SDScreenGameOver` | Causa de muerte, frase de Elena y cinta rebobinando |
| `SDScreenHUD` | Transparente sobre el juego: ECG animado, aviso de interacción (línea 2 = requisito), munición solo al apuntar/recargar, mensajes, subtítulos, objetivo y destello al recibir daño |
| `SDScreenOptions` | Sonido (buses Master/Music/SFX), Controles (tanque/moderno, giro rápido, autoapuntado, remapeo de las acciones reales), Pantalla (filtro PS1, brillo, subtítulos) |
| `SDScreenExtras`, `SDScreenEnd` | **Nuevas**, en el mismo estilo: controles/créditos y resultados de la demo |

## Cómo se comunican
- `SDScreen` tiene ahora `signal action(action_name, arg)` y `request(name, arg)`. Main las escucha: `new_game`, `load` (arg = ranura), `save`, `resume`, `inventory`, `map`, `docs`, `to_menu`, `retry`.
- Las subpantallas (`is_sub`) se cierran solas con Esc; las demás piden `resume`.
- `Game.reload_settings()` lee `user://settings.cfg` (la sección `[settings]` que ya escribe Opciones). `SDScreenOptions.apply_saved()` lo aplica al arrancar.
- Se pueden crear pantallas nuevas heredando de `SDScreen` y sobrescribiendo `_paint()`, `_on_move()`, `_on_accept()` y `_on_back()`.

## Cambios en la base (`sd_screen.gd`)
`signal action`, `request()`, `game()/live()`, subpantallas (`_open_subscreen`), `ui_cancel`, `transparent`, `wrap_lines()`, `time_text()`, `state_name/color()`, `d_menu(..., disabled)` y etiquetas de botón `interact`.
