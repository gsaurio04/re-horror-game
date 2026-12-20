# Salas por puertas (carga de escenarios)

Solo existe la sala donde está Lucía. Al cruzar una puerta se reproduce `puerta_transicion.ogv` mientras Godot lee
en segundo plano los modelos de la sala siguiente; al terminar se descarga la sala anterior, se carga la nueva y
Lucía aparece a 1.1 m de la puerta, mirando hacia dentro. Se puede saltar con cualquier tecla pasados 1.5 s.

## Archivos
- `scripts/world.gd`: salas como bloques que se cargan/descargan, `begin_transition`, `complete_transition`, Celador "abstracto".
- `scripts/door_transition.gd` (nuevo): fundido + video a pantalla completa. No usa main.gd.
- `scripts/door.gd`: cruzar la puerta lanza la transición (ya no se abre con animación).
- `scripts/enemy.gd`: lista de archivos para cargar en segundo plano y caché de modelos.
- `scripts/celador.gd`: ya no abre puertas físicas.
- `assets/video/puerta_transicion.ogv`.

## Ajustes (arriba de `world.gd` y `door_transition.gd`)
- `STREAM_ROOMS = false` → vuelve al modo anterior (todas las salas cargadas, puertas que se abren).
- `CE_HOP_TIME` → segundos que tarda el Celador en pasar de una sala a otra mientras no estás en ella.
- `ARRIVE_DIST` → distancia a la que aparece Lucía respecto a la puerta.
- `SKIP_AFTER_MS` → cuándo se puede saltar la animación.

## Qué cambia en el juego
- Los enemigos de una sala vuelven a su sitio al regresar, pero conservan la vida que les quedaba.
- El Celador te sigue entre salas: si te ve cruzar, llega por la misma puerta unos segundos después; si estás lejos,
  avanza una sala cada `CE_HOP_TIME` s y se oye el tintineo cuando está en la sala de al lado.
- Lo que suelta el Celador (llave, munición) se conserva al salir y volver a la sala.
