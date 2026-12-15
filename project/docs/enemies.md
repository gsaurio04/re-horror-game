# Enemigos (implementados en la demo)

Definidos en `scripts/data.gd` → `enemies()` y `celador()`. Lógica en `scripts/enemy.gd` y `scripts/celador.gd`.

| Enemigo | Modelo | Vida | Comportamiento |
|---|---|---|---|
| Olvidado (`olvidado`) | `olvidado`, `olvidado_2` | 5 (4–5 disparos de pistola) | Repite una **rutina** (ruta de puntos en su sala). Si ve a Lucía en su misma sala, la persigue despacio y muerde (18). Una escopeta lo mata con 1–2 disparos. |
| Susurrante (`susurrante`) | `enfermera` | 3 | Cuelga del techo. Se deja caer al pasar Lucía por debajo (radio 2,6 m) y la ataca (16). Se oye un susurro antes de verla. |
| El Celador (`celador`) | `celador_base` | 8 (derribo) | **Némesis**. Aparece al leer el diario de Elena en la Enfermería. Persigue entre habitaciones (BFS sobre puertas), abre cualquier puerta y se oye por las llaves. 8 disparos lo derriban 7 s; el primer derribo suelta la *Llave de la Biblioteca* y los siguientes, munición. Cada vez se levanta un 10 % más rápido ("se adapta"). Pega fuerte (30). |

Pendientes del guion (modelos ya incluidos en `assets/models`): Bañistas (`banistas`), Archivistas (`archivistas`, solo decorado en la Biblioteca), Doctora (`doctora`, aparición en el pasillo), Celador Furioso/Final (`celador_final`).
