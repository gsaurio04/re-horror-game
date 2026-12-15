# Mapa de habitaciones (demo)

Coordenadas en metros; norte = −Z. Las salas están separadas 0,4 m (grosor de dos muros). Datos en `scripts/data.gd` → `rooms()`, `doors()`.

```
                 [Biblioteca]  (fin de la demo)
                       |  d_pas_bib  (llave de la Biblioteca – la tiene el Celador)
   [Enfermería] --d_pas_enf-- [Ala Médica (pasillo)]
   (llave Enfermería)              |  d_vest_pasillo (llave de Recepción)
                       [Vestíbulo] --d_vest_musica-- [Sala de Música]
                           |  d_entrada (bloqueada)
```

| Sala | Contenido |
|---|---|
| Vestíbulo | Inicio, Mateo (cinemática), llave de Recepción, fragmento I de partitura, nota, balas |
| Sala de Música | Piano (puzle), Niña del Piano (aparición), fragmento II, grabadora, salvia, Olvidado |
| Ala Médica | Fragmento III, informe de Aurora, Olvidado, Susurrante, aparición de la Doctora |
| Enfermería | Diario de Elena (activa al Celador), escopeta, botiquín, salvia, munición, grabadora |
| Biblioteca | Estanterías, Archivistas (decorado). Entrar termina la demo |

**Cadena:** llave Recepción → 3 fragmentos (combinar en inventario con `C`) → piano → llave Enfermería → diario (Celador) → derribarlo → llave Biblioteca → puerta norte.
