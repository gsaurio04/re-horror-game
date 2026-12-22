# Biblioteca jugable: Archivistas y estantería móvil

## El acertijo (puzle 3 del guion)
Una sombra vigila el pasillo central desde el extremo este y otra lee de cara a la pared (inofensiva).
- La **estantería del carril oeste** bloquea el camino hacia el fondo. Un empujón (E) la desliza hacia el pasillo:
  abre el carril y, además, se interpone entre la sombra y la ruta, así que no te ve.
- Al fondo, el **libro de lomo rojo**. Al tirar de él, el panel de la estantería se desliza y aparece el pasadizo:
  fin de la demo.
- Pistas: "Normas de la sala de lectura" (junto a la puerta) y la "Ficha de préstamo nº 13".

## Cómo ve una sombra
Cono de visión (ángulo y alcance) que además barre ±15° con la cabeza. Un rayo contra la capa 1 (muros, estanterías,
puertas) decide si algo la tapa. Tras `DETECT_TIME` a la vista empieza a hacer daño cada `DRAIN_EVERY` s.
Al cargar la sala hay `GRACE` segundos en los que no te detecta.

## Ajustes
- `archivista.gd`: `GRACE`, `DETECT_TIME`, `DRAIN_EVERY`, `DRAIN_DAMAGE`, `SWEEP_PERIOD`, `MODEL_SCALE`.
- `data.gd` → `archivistas()`: posición, `face` (grados en el plano x,z), `half`, `sight`, `sweep` de cada sombra.
- `data.gd` → `pickups()`: `shelf_bib1` (posición y `slide` de la estantería) y `book_bib`.

## Verificación
La disposición se comprobó con un simulador aparte (cobertura de visión + búsqueda de rutas):
sin empujar la estantería no existe ruta segura; empujándola sí, aun con una jugadora más ancha (hasta 0.46 m de radio
frente a los 0.32 m reales). No se ha probado dentro de Godot.
