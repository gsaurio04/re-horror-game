# Habitación 13 (puzle opcional)

**Solución:** la cerradura es `0309` (la fecha del primer diario de Elena: 3 de septiembre, día y mes).

## Cadena de pistas
1. **Aviso al personal de planta** (Ala Médica, junto a la entrada): la doctora puso su combinación en la 13 y era
   "la fecha en que empezó todo: día y mes, como en su diario".
2. **Diario de Elena Roca** (Enfermería): su primera entrada es del 3 de septiembre. Al leerlo se activa el Celador.
3. **Puerta de la Habitación 13** (lado oeste del Ala Médica): pide 4 cifras → 0309.

## Dentro
- Revólver antiguo (tecla 4, o L1/R1) y 6 balas de revólver (el arma empieza descargada: equipar y recargar).
- Diario de Elena Roca (17 de septiembre).
- Nota para quien venga: al leerla se marca `Game.flags["final_c"] = true` (desbloquea el Final C).

## Documentos nuevos (también por el nivel)
- Aviso al personal de planta (Ala Médica), Hoja suelta de la carpeta azul (Sala de Música), Registro de rondas (Enfermería).

## Dónde cambiar cosas (`data.gd`)
- Código de la puerta: `code_for()`.
- Revólver: `weapons()` → "revolver" (daño, cargador, cadencia...). Munición: `items()` → "balas_revolver".
- Posición de la sala y de los objetos: `rooms()`, `doors()` ("d_pas_h13") y `pickups()`.
