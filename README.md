[README.md](https://github.com/user-attachments/files/36526281/README.md)
# San Dimas

**Survival horror clásico en 3D con cámaras fijas, controles tipo tanque y estética de PlayStation 1.**
Otoño de 1994. La inspectora Lucía Ferrer investiga el Sanatorio San Dimas, un antiguo balneario aislado en la sierra que Laboratorios Aurora reabrió en secreto para probar *Mnemosina*, un compuesto que devuelve recuerdos pero borra la identidad de quien lo recibe.

> Proyecto en desarrollo. Hecho con **Godot 4** (se recomienda 4.4 o superior).

---

## Contenido

1. [Estado del proyecto](#estado-del-proyecto)
2. [Cómo ejecutarlo](#cómo-ejecutarlo)
3. [Controles](#controles)
4. [Qué incluye el juego hasta ahora](#qué-incluye-el-juego-hasta-ahora)
5. [Historia y diseño](#historia-y-diseño)
6. [Estructura del repositorio](#estructura-del-repositorio)
7. [Arquitectura del código](#arquitectura-del-código)
8. [Audio](#audio)
9. [Flujo de trabajo del equipo](#flujo-de-trabajo-del-equipo)
10. [Pendiente (roadmap)](#pendiente-roadmap)
11. [Créditos y licencias](#créditos-y-licencias)

---

## Estado del proyecto

| Área | Estado |
|---|---|
| Jugadora (Lucía): movimiento tanque, correr, giro rápido, linterna, interacción | Listo |
| Combate: apuntado con auto-apuntado, disparo, recarga, cuchillo con durabilidad | Listo |
| Armas: pistola reglamentaria, escopeta de caza, cuchillo | Listo |
| Animaciones de Lucía (reposo, caminar, correr, apuntar, retroceder, herida, muerte) | Listo |
| Interfaz 2D: inicio, pausa, inventario, armas, documentos, mapa, HUD, guardado, Game Over, opciones | Listo |
| Teclado y mando con cambio automático de iconos y reasignación de botones | Listo |
| Biblioteca de efectos de sonido (SFX) | Base sintetizada (placeholder) |
| Enemigos, jefes y El Celador (némesis) | Diseñados; en desarrollo |
| Puzles, escenarios finales, música, voces | Pendiente |

---

## Cómo ejecutarlo

**Requisitos**
- [Godot 4.4 o superior](https://godotengine.org/download) (versión estándar, no .NET).
- [Git LFS](https://git-lfs.com/) para descargar los archivos pesados (modelos, texturas y audio).

**Pasos**
```bash
git lfs install
git clone https://github.com/TU_USUARIO/re-horror-game.git
cd re-horror-game
```
1. Abre Godot y pulsa **Importar**.
2. Elige el archivo `project/project.godot`. **No** elijas la carpeta raíz del repositorio.
3. Espera a que Godot importe los recursos la primera vez y pulsa **F5**.

> Si Godot dice que falta `project.godot`, estás abriendo la carpeta equivocada: tiene que ser `project/`.

---

## Controles

Se puede jugar **solo con teclado** o **con mando**; no hace falta el mouse. Los iconos y las ayudas en pantalla cambian solos según el último dispositivo que uses y reconocen mandos Xbox, PlayStation y Nintendo.

| Acción | Teclado | Mando (PlayStation / Xbox / Nintendo) |
|---|---|---|
| Avanzar / retroceder | `W` / `S` | Stick izquierdo ↑ / ↓ |
| Girar | `A` / `D` | Stick izquierdo ← / → |
| Correr | `Shift` | Círculo / B / A |
| Apuntar | `Ctrl` | L2 / LT / ZL |
| Disparar | `Espacio` | R2 / RT / ZR |
| Recargar | `R` | Cuadrado / X / Y |
| Interactuar | `E` | Cruz / A / B |
| Arma anterior / siguiente | `Z` / `X` | L1 / R1 · LB / RB · L / R |
| Elegir arma directamente | `1` `2` `3` | — |
| Linterna | Acción `flashlight` del InputMap | — |
| Inventario | `Tab` | Triángulo / Y / X |
| Mapa | `M` | Share / Back / − |
| Pausa | `Esc` | Options / Start / + |

- **Giro rápido (180°):** corre y pulsa *retroceder* (si está activado en Opciones).
- **Auto-apuntado:** al apuntar, Lucía se orienta hacia el enemigo más cercano frente a ella (se puede desactivar).
- **Todo es reasignable:** en **Opciones → Asignación** hay una tabla con una columna para el teclado y otra para el mando. Si eliges una tecla o botón que ya usa otra acción, las dos se intercambian. También hay un botón **Restablecer**.
- En los menús: flechas o D-pad para moverse, `Enter` o `A`/Cruz para aceptar, `Esc` o `B`/Círculo para volver, `Q`/`E` o L1/R1 para cambiar de pestaña.

---

## Qué incluye el juego hasta ahora

### Lucía Ferrer (jugadora)
- Movimiento tipo tanque (clásico) y opción de movimiento moderno relativo a la cámara.
- Caminar, correr, retroceder y **caminar herida** cuando la vida baja del 35 %.
- Linterna, interacción con objetos del mundo (puertas, llaves, documentos, cintas) y aviso en pantalla de lo que se puede hacer.
- Modelo y animaciones de Mixamo con **ajuste automático de los pies al suelo**, para que el modelo no flote en ninguna animación.
- El arma se coloca en las manos de Lucía siguiendo el esqueleto durante la animación.
- Muerte animada y pantalla de Game Over.

### Armas y combate
| Arma | Tipo | Notas |
|---|---|---|
| Pistola reglamentaria | Fuego | Cargador de 9, buena precisión, daño bajo |
| Escopeta de caza | Fuego | Perdigones con dispersión, daño alto a corta distancia |
| Cuchillo de cocina | Cuerpo a cuerpo | Sin munición; **se rompe** tras un número de golpes |

- Munición por cargador y reserva en el inventario; recarga con duración propia por arma.
- Fogonazo de luz al disparar y chispas al impactar contra el entorno.
- Los enemigos se detectan por el grupo `enemies` y reciben daño con `take_hit()`.

### Interfaz (2D, dibujada por código)
Estilo de archivo antiguo: tipografía de máquina de escribir, papel envejecido, blanco hueso y rojo apagado.

- **Menú de inicio:** sanatorio en la niebla, Nueva partida, Continuar, Cargar, Opciones, Extras y Salir.
- **Pausa:** estado, ubicación, tiempo, guardados, cintas y objetivo actual.
- **Inventario de 8 casillas:** usar, examinar, combinar y descartar objetos (por ejemplo, hierba verde + roja = cura completa). Los objetos clave no se pueden descartar.
- **Página de Armas** dentro del inventario: lista de armas, estadísticas (daño, cadencia, alcance, precisión), cargador, reserva, durabilidad del cuchillo y botón para equipar. Se abre con `Q`/`E` o L1/R1.
- **Documentos:** notas, diarios e informes que cuentan la historia.
- **Mapa:** planta baja y subsuelo, con zonas exploradas, puertas cerradas y objetos pendientes.
- **HUD mínimo:** electrocardiograma de salud, munición al apuntar y aviso de interacción.
- **Guardado con cintas:** tres ranuras en forma de casete; grabar gasta una cinta, que son limitadas.
- **Game Over:** cinta rebobinando y opciones de reintentar o cargar.
- **Opciones:** Sonido, Controles, Asignación (teclado y mando) y Pantalla, con botones **Confirmar** (guarda) y **Volver** (descarta). Los ajustes se guardan en `user://settings.cfg`.

### Teclado y mando
- Detección automática del dispositivo y de la marca del mando; las ayudas muestran el botón **real** asignado.
- Cambio de arma en juego con L1/R1 en mando (sin tocar el código del jugador).
- Opción para forzar iconos de teclado o de mando.

---

## Historia y diseño

- **Ambientación:** otoño de 1994, Sanatorio San Dimas, antiguo hospital de reposo y balneario.
- **Premisa:** los infectados no atacan por hambre, repiten la rutina del lugar donde quedaron atrapados.
- **Protagonistas:** Lucía Ferrer (inspectora) y Mateo Ibarra (agente, segundo personaje opcional).
- **Estructura:** cuatro actos (Vestíbulo y Recepción → Ala Médica, Biblioteca y Jardín → Termas y Sala de máquinas → Laboratorio Aurora y Túnel de servicio).
- **Enemigos planeados:** Olvidados, Susurrantes, Bañistas, Perros de Guardia, Archivistas, y dos jefes (La Doctora y Mnemosina).
- **Némesis:** **El Celador**, un guardia muy alto con un manojo de llaves que persigue al jugador entre habitaciones, cierra puertas con llave y evoluciona en tres fases.
- **Finales:** A (Cenizas), B (Testigo) y C (Lo que Mateo recuerda).

El detalle completo (personajes, objetos, ocho puzles, mapa de conexiones entre escenarios y pantallas) está en la carpeta [`docs/`](docs/).

---

## Estructura del repositorio

```
re-horror-game/
├── README.md
├── .gitattributes            # Git LFS para binarios pesados
├── .gitignore
├── docs/                     # Diseño: GDD, guion, mapa de habitaciones, objetos, enemigos
├── raw_assets/               # Fuentes editables (Blender, PSD, SVG, WAV sin comprimir)
│   ├── 3d/
│   ├── 2d_ui_textures/
│   └── audio/
├── project/                  # Proyecto de Godot (aquí está project.godot)
│   ├── scenes/               # Habitaciones, jugador, enemigos, interfaz
│   ├── scripts/              # Lógica del juego
│   │   └── ui/               # Pantallas 2D y sistema de controles
│   ├── resources/            # Datos del juego (objetos, armas, documentos)
│   ├── assets/               # Modelos, texturas y animaciones ya importables
│   └── audio/                # Efectos, música, ambientes y pasos
├── tools/                    # Utilidades (por ejemplo, el generador de SFX)
└── builds/                   # Exportables (ignorado por Git)
```

**Regla de assets:** `raw_assets/` (lo editable) → exportar → `project/assets/` o `project/audio/` (lo optimizado). Nunca se edita directamente lo de `project/`.

---

## Arquitectura del código

- **`Game` (autoload):** estado global. Vida, armas, cargadores, inventario, ajustes y señales como `inventory_changed` y `damaged`. También reproduce efectos con `Game.sfx()` y avisos con `Game.msg()`.
- **`player.gd`:** Lucía. Controles, apuntado, disparo, recarga, linterna, interacción, animaciones y ajuste de pies.
- **`data.gd`:** datos de las armas (daño, cadencia, alcance, perdigones, recarga) y de otros elementos del juego.
- **`assets.gd`:** carga y estiliza los modelos 3D con el aspecto de PS1.
- **Interfaz (`project/scripts/ui/`):**
  - `sd_screen.gd`: clase base. Dibuja sobre un lienzo de 680×400 escalado a cualquier ventana, y detecta teclado o mando.
  - `sd_screen_*.gd`: una pantalla por archivo (menú, pausa, inventario, armas, documentos, mapa, HUD, guardado, Game Over, opciones).
  - `sd_controls.gd`: acciones del juego con su tecla y su botón de mando por defecto; las aplica al InputMap, guarda lo que el jugador cambie y genera las etiquetas de las ayudas.
  - `sd_weapon_switch.gd`: cambio de arma con L1/R1 recorriendo las armas que tiene Lucía.
- **Ajustes:** se guardan en `user://settings.cfg` (secciones `settings`, `keys` y `pad`).

---

## Audio

- **Biblioteca de efectos de sonido:** 705 archivos WAV (44,1 kHz, 16 bits) organizados por carpetas: Lucía, armas, enemigos, personajes, jefes, ambientes de cada zona, interacciones, puzles, guardado, interfaz y eventos. Incluye 33 bucles cerrados para los ambientes.
- **Son sonidos sintetizados por código**, pensados como base coherente y como *placeholder*. Los más artificiales (voces y animales) conviene reemplazarlos por grabaciones.
- **Voces:** las frases de Elena, Mateo, Lagos y Don Anselmo están pendientes de actor o actriz.
- El generador y el catálogo (Excel y JSON) están en `tools/sfx_generator/`. Cada sonido es una receta editable y reproducible.

Buses de audio recomendados en Godot: `Master`, `Music`, `SFX`, `Ambience`, `UI`, `Voice` y `Tape`. El volumen de Opciones actúa sobre `Master`, `Music` y `SFX`.

---

## Flujo de trabajo del equipo

**Ramas**
- `main`: siempre jugable.
- `develop`: integración diaria.
- `feature/nombre`, `fix/nombre`, `art/nombre`: trabajo individual; se fusiona a `develop`.

**Commits (Conventional Commits)**
```
feat(inventory): añadir página de armas
fix(camera): corregir salto al cambiar de cuarto
art(props): modelo de llave de pique
docs(gdd): definir reglas de guardado con cintas
```

**Convenciones**
- Archivos y carpetas en `snake_case`, sin acentos.
- Prefijos: `room_`, `enemy_`, `item_`, `ui_`, `sfx_`, `mus_`.
- Habitaciones: `room_<zona>_<número>`.
- Antes de hacer `git pull`, guarda tus cambios (`git commit` o `git stash`) para evitar conflictos de fusión en archivos como `player.gd`.

**Git LFS:** se usa para `.blend`, `.fbx`, `.glb`, `.psd`, `.wav`, `.png`, `.jpg`, `.ogg`, `.mp4` y otros binarios pesados (ver `.gitattributes`).

---

## Pendiente (roadmap)

1. **Cámaras fijas** por habitación con cuartos de prueba (caja gris) y transiciones por corte.
2. **Enemigos:** Olvidados, Susurrantes, Bañistas, Perros de Guardia y Archivistas, con su IA y sonidos.
3. **El Celador:** persecución entre habitaciones, puertas cerradas con llave y las tres fases.
4. **Escenarios 3D** de las ocho zonas y puzles (piano, fichas, retrato, válvulas, fusibles, laboratorio de memoria y Habitación 13).
5. **Jefes:** La Doctora y Mnemosina.
6. **Revólver antiguo** (ya previsto en la página de armas) y segundo personaje jugable.
7. **Música** por zona y **voces** grabadas.
8. Reconstruir las pantallas con nodos de interfaz de Godot y cargar los ajustes guardados desde un autoload al arrancar.
9. Textos definitivos de documentos y frases de guardado.

---

## Créditos y licencias

- **Diseño, guion y programación:** equipo de San Dimas. *(Gino Cova y Geremmy Ferrer)*
- **Modelo y animaciones de Lucía:** [Mixamo](https://www.mixamo.com/) (Adobe). Revisa sus términos de uso antes de distribuir el juego.
- **Efectos de sonido:** sintetizados por código; sin muestras de terceros.
- **Motor:** [Godot Engine](https://godotengine.org/) (licencia MIT).
- **Licencia del proyecto:** por definir. Mientras tanto, todos los derechos están reservados por el equipo.
