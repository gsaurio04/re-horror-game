extends RefCounted
# Datos del juego: objetos, armas, documentos, salas, puertas, props, objetos del mapa y enemigos.
# Todo es editable desde aquí (ver docs/rooms-map.md y docs/enemies.md).


static func items() -> Dictionary:
    return {
        "llave_recepcion": {"long": "Una etiqueta de cartón: «Mostrador».", "name": "Llave de Recepción", "type": "key", "desc": "Llave de latón con una etiqueta ajada: «Mostrador». Abre la puerta del Ala Médica."},
        "llave_enfermeria": {"long": "Una etiqueta de cartón: «Enf. - Ala Médica».", "name": "Llave de Enfermería", "type": "key", "desc": "Llave pequeña con una cruz roja pintada. Estaba escondida en el piano."},
        "llave_biblioteca": {"long": "Huele a metal y a tabaco frío. Tintinea sola.", "name": "Llave de la Biblioteca", "type": "key", "desc": "Pesada, de hierro negro. Pertenecía al Celador."},
        "partitura_1": {"long": "Faltan otros fragmentos. La Niña del Piano la tararea.", "name": "Partitura rota (I)", "type": "puzzle", "desc": "Un fragmento de partitura. Faltan otros trozos. Puedes combinarlo con ellos."},
        "partitura_2": {"long": "Faltan otros fragmentos. La Niña del Piano la tararea.", "name": "Partitura rota (II)", "type": "puzzle", "desc": "Un fragmento de partitura. Faltan otros trozos. Puedes combinarlo con ellos."},
        "partitura_4": {"long": "Faltan otros fragmentos. La Niña del Piano la tararea.", "name": "Partitura rota (III)", "type": "puzzle", "desc": "Un fragmento de partitura. Faltan otros trozos. Puedes combinarlo con ellos."},
        "partitura_3": {"long": "Aún falta un fragmento.", "name": "Partitura incompleta", "type": "puzzle", "desc": "Dos fragmentos unidos. Aún falta uno."},
        "partitura_5": {"long": "Aún falta un fragmento.", "name": "Partitura incompleta", "type": "puzzle", "desc": "Dos fragmentos unidos. Aún falta uno."},
        "partitura_6": {"long": "Aún falta un fragmento.", "name": "Partitura incompleta", "type": "puzzle", "desc": "Dos fragmentos unidos. Aún falta uno."},
        "partitura_7": {"long": "La melodía completa. Suena a nana.", "name": "Partitura completa", "type": "puzzle", "desc": "La melodía entera. Una niña la tarareaba en la sala de música. Quizá el piano responda."},
        "retrato_a": {"long": "El cristal del marco está roto. Alguien lo rompió a propósito.", "name": "Retrato roto (mitad izquierda)", "type": "puzzle", "desc": "La mitad de un retrato enmarcado: una mujer de bata blanca. Falta la otra mitad. Puedes combinarla con ella."},
        "retrato_b": {"long": "El cristal del marco está roto. Alguien lo rompió a propósito.", "name": "Retrato roto (mitad derecha)", "type": "puzzle", "desc": "La otra mitad de un retrato enmarcado. Falta la primera. Puedes combinarla con ella."},
        "retrato_completo": {"long": "Das la vuelta al marco. En el reverso, escrito a lápiz: «" + safe_code() + "».", "name": "Retrato de la Dra. Roca", "type": "puzzle", "desc": "El retrato de Elena Roca, de nuevo entero. En el reverso hay cuatro cifras escritas a lápiz: " + safe_code() + ". Parece la combinación de una caja fuerte."},
        "salvia": {"long": "Huele a campo. Se mezcla bien con otras hierbas.", "name": "Infusión de salvia", "type": "heal", "heal": 35.0, "model": "sage", "desc": "Hierba verde en frasco. Cura poco."},
        "botiquin": {"long": "Una cruz roja desconchada en la tapa.", "name": "Botiquín", "type": "heal", "heal": 100.0, "desc": "Vendas y antisépticos. Cura por completo."},
        "balas_revolver": {"long": "Seis balas de calibre grueso, envueltas en un pañuelo.", "name": "Balas de revólver", "type": "ammo", "weapon": "revolver", "desc": "Munición para el revólver antiguo."},
        "balas_9mm": {"long": "Una caja de cartón con la tapa aplastada.", "name": "Balas 9 mm", "type": "ammo", "weapon": "pistola", "desc": "Munición para la pistola reglamentaria."},
        "cartuchos": {"long": "Cartuchos de caza, algo húmedos.", "name": "Cartuchos de escopeta", "type": "ammo", "weapon": "escopeta", "desc": "Cartuchos del calibre 12."},
    }


static func weapons() -> Dictionary:
    return {
        "pistola": {"name": "Pistola reglamentaria", "model": "pistola_9mm", "dmg": 1.0, "mag": 9, "ammo": "balas_9mm", "range": 16.0, "cooldown": 0.42, "reload": 1.3, "pellets": 1, "spread": 0.0, "sfx": "shot", "len": 0.22},
        "escopeta": {"name": "Escopeta de caza", "model": "escopeta", "dmg": 1.4, "mag": 2, "ammo": "cartuchos", "range": 9.0, "cooldown": 1.0, "reload": 2.4, "pellets": 5, "spread": 0.1, "sfx": "shotgun", "len": 0.95},
        "revolver": {"name": "Revólver antiguo", "model": "revolver", "dmg": 2.6, "mag": 6, "ammo": "balas_revolver", "range": 18.0, "cooldown": 0.85, "reload": 2.8, "pellets": 1, "spread": 0.0, "sfx": "shot", "len": 0.24},
        "cuchillo": {"name": "Cuchillo de cocina", "model": "cuchillo", "dmg": 0.8, "melee": true, "range": 1.7, "cooldown": 0.55, "len": 0.26},
    }


static func docs() -> Dictionary:
    return {
        "nota_recepcion": {"date": "14 de septiembre de 1994", "short": "14/09/1994", "stamp": false, "title": "Registro de visitas", "text": "SANATORIO SAN DIMAS\nRegistro de visitas\n\nÚltima entrada anotada: 14 de septiembre de 1994.\n«Inspección de Laboratorios Aurora. Acceso a la planta -1 restringido. No dejar pasar a nadie sin permiso del Sr. Lagos.»\n\nAl margen, con otra letra:\n«Las puertas del Ala Médica se cierran a las diez. La llave está en el vestíbulo, donde siempre.»"},
        "carta_paciente": {"date": "29 de septiembre de 1994", "short": "29/09/1994", "stamp": false, "title": "Carta de un paciente", "text": "Querida Marta:\n\nAquí me dicen que descanse, pero cada mañana hago el mismo paseo por el pasillo y no sé por qué. Los demás también. Camino hasta la ventana, vuelvo, camino hasta la ventana.\n\nHoy la niña del piano volvió a tararear esa canción. Ya nadie recuerda quién era su madre.\n\nSi me quieres, no vengas."},
        "informe_aurora": {"date": "21 de septiembre de 1994", "short": "21/09/1994", "stamp": true, "title": "Informe interno Aurora", "text": "LABORATORIOS AURORA — CONFIDENCIAL\nProyecto MNEMOSINA, fase III\n\nEl compuesto devuelve recuerdos perdidos. Efecto secundario constante: el sujeto pierde la identidad y repite sus últimos recuerdos.\n\nRecomendación del Sr. Lagos: no interrumpir el ensayo. Los sujetos 'estancados' son datos valiosos.\n\nLa Dra. Roca ha pedido el cese del programa. Denegado."},
        "memo_aurora": {"date": "12 de septiembre de 1994", "short": "12/09/1994", "stamp": true, "title": "Memorándum de Aurora", "text": "LABORATORIOS AURORA — INTERNO\nDe: R. Lagos\nPara: Seguridad del Sanatorio\nAsunto: Visita policial\n\nSi la policía responde a la señal, no se les cierra el paso. Nuestro contacto en la comisaría ya viaja en la patrulla que vendrá.\n\nQue revise el edificio y recoja lo que haga falta. La carpeta azul le llegará por el canal de siempre.\n\nLa inspectora no debe bajar a la planta -1. Si lo intenta, activar el protocolo del Celador.\n\nNada de esto por teléfono."},
        "normas_biblioteca": {"date": "2 de septiembre de 1994", "short": "02/09/1994", "stamp": false, "title": "Normas de la sala de lectura", "text": "NORMAS DE LA SALA DE LECTURA\n\n1. Silencio absoluto.\n2. Los volúmenes no salen de la sala.\n3. Los archivistas no se interrumpen. No sostengas su mirada: leen lo que recuerdas.\n4. «Lo que no ven, no lo archivan.» Una estantería entre ellos y tú es suficiente.\n5. Las estanterías del fondo corren sobre raíles. Empújalas con cuidado y sin ruido.\n\n(a lápiz) El libro de lomo rojo no se presta."},
        "ficha_prestamo": {"date": "13 de septiembre de 1994", "short": "13/09/1994", "stamp": false, "title": "Ficha de préstamo nº 13", "text": "FICHA DE PRÉSTAMO Nº 13\n\nLector: E. Roca\nVolumen: «Memorias de un sanatorio» (lomo rojo)\nDevuelto: nunca.\n\nObservación del bibliotecario: la doctora pidió que el pasadizo del fondo siguiera cerrado «hasta que alguien aprenda a mirar»."},
        "nota_enfermera": {"date": "9 de septiembre de 1994", "short": "09/09/1994", "stamp": false, "title": "Aviso al personal de planta", "text": "AVISO AL PERSONAL DE PLANTA\nDe: Enf. Jefe M. Soler\n\nLas luces del pasillo fallan desde el lunes. No es la instalación: algo se mueve por encima del falso techo. Las del turno de noche juran que se oye susurrar.\n\nLlevad siempre linterna. Dicen que la luz las obliga a encogerse.\n\nLa habitación 13 sigue cerrada. La doctora Roca puso su propia combinación y solo ella la sabe. Dijo que era la fecha en que empezó todo: día y mes, como en su diario."},
        "hoja_carpeta_azul": {"date": "10 de septiembre de 1994", "short": "10/09/1994", "stamp": true, "title": "Hoja suelta (carpeta azul)", "text": "LABORATORIOS AURORA — CONFIDENCIAL\nCarpeta azul · hoja 4 de 9\n\nObjetivos del enviado:\n1. Localizar la muestra M-7 en la planta -1.\n2. Retirar los registros de pacientes antes de cualquier inspección.\n3. Mantener a la inspectora cerca y, si es posible, desinformada.\n\nNo sacar esta carpeta de su funda.\n\n(Al margen, a mano:) Que no vea esto. Ya sospecha."},
        "registro_celador": {"date": "1 de septiembre de 1994", "short": "01/09/1994", "stamp": false, "title": "Registro de rondas", "text": "REGISTRO DE RONDAS — TURNO DE NOCHE\nVigilante: A. Prieto\n\n23:00  Puertas de planta baja cerradas con llave.\n01:30  Ronda del ala médica. Sin novedad.\n02:15  Ruido en la Biblioteca. Puerta cerrada por dentro. Sin novedad.\n03:40  Dirección me ordena entregar la llave de la Biblioteca. No lo entiendo.\n04:05  Me citan en el Sótano para una prueba de la nueva medicación.\n\nObservaciones: llevaré las llaves siempre encima. Es mi trabajo."},
        "diario_elena_2": {"date": "17 de septiembre de 1994", "short": "17/09/1994", "stamp": true, "title": "Diario de Elena Roca", "text": "17 de septiembre\n\nHe pedido que me trasladen al ala médica. Aurora no lo permite.\n\nLa Mnemosina devuelve los recuerdos, sí. Lo que no dicen es a quién se los quita para dárselos a otro.\n\nMarta no se reconoció en el espejo. Dijo mi nombre, luego el de su madre, y luego ninguno.\n\nHe escondido aquí el revólver de mi padre, con la combinación de siempre. Si Lagos manda a alguien, que no encuentre nada más.\n\nSi alguien lee esto: baja a las termas. La fuente está en el agua."},
        "nota_hab13": {"date": "18 de septiembre de 1994", "short": "18/09/1994", "stamp": false, "title": "Nota para quien venga", "text": "Si has llegado hasta aquí con mi diario en la mano, no te fíes de quien venga a ayudarte con una carpeta azul.\n\nPero tampoco lo condenes sin leerlo todo. Los que Aurora envía no siempre saben para qué.\n\nSi sale con vida, que recuerde esto: la memoria se defiende contando.\n\n— E. R."},
        "diario_elena_1": {"date": "3 de septiembre de 1994", "short": "03/09/1994", "stamp": true, "title": "Diario de Elena Roca", "text": "Diario de la Dra. Elena Roca\n\nHe firmado cien informes sin leerlos. Hoy leí uno.\n\nLos pacientes no se curan: se quedan atascados en una rutina. El guardia de seguridad cierra puertas toda la noche, y cuando le hablo me responde con un tintineo de llaves.\n\nSi alguien lee esto: no confíes en nadie de Aurora."},
    }


# Combinación de la caja fuerte del Vestíbulo (aparece en el reverso del retrato de la Dra. Roca).
static func safe_code() -> String:
    return "7305"


# Código de cada cerradura de combinación (cajas fuertes y puertas con "lock": "codigo").
# La de la Habitación 13 es la fecha del primer diario de Elena: 3 de septiembre -> 0309.
static func code_for(id: String) -> String:
    match id:
        "d_pas_h13":
            return "0309"
    return safe_code()


# Recetas para combinar en el inventario: "id_a|id_b" (en orden alfabético) -> resultado.
# Las partituras se combinan por separado (en sd_screen_inventory.gd).
static func recipes() -> Dictionary:
    return {
        "retrato_a|retrato_b": "retrato_completo",
    }


# Lo que sale al abrir cada caja fuerte. "off" = posición relativa a la caja (x = lado, z = hacia el frente).
static func safe_rewards() -> Dictionary:
    return {
        "safe_vest": [
            {"id": "safe_vest_botiquin", "item": "botiquin", "off": Vector3(-0.3, 0.12, 1.0)},
            {"id": "safe_vest_balas", "item": "balas_9mm", "count": 8, "off": Vector3(0.2, 0.12, 1.3)},
            {"id": "safe_vest_memo", "kind": "doc", "doc": "memo_aurora", "off": Vector3(0.7, 0.1, 1.0)},
        ],
    }


static func tape_phrases() -> Array:
    return [
        "«Primera cinta. Si me oyes, estás vivo. Eso ya es algo.»",
        "«No fuerces las puertas. Todo lo que está cerrado se cerró por una razón.»",
        "«El agua de las termas recuerda. Nosotros solo la bebimos.»",
        "«Lucía... así te llamas, ¿verdad? Sigue contando las balas.»",
        "«Cada cinta es un trocito de mí que ellos no pueden borrar.»",
        "«Si oyes llaves, no corras al principio. Corre cuando ya no puedas oírlas.»",
    ]


static func death_phrase(cause: String) -> String:
    match cause:
        "olvidado": return "«Se quedó repitiendo su rutina. No dejes que sea la tuya.»"
        "susurrante": return "«Mira hacia arriba, Lucía. Siempre mira hacia arriba.»"
        "celador": return "«Siempre cierra la última puerta. Siempre.»"
        "archivista": return "«Lo que se mira demasiado tiempo, se archiva. Escóndete.»"
    return "«Rebobina. Inténtalo otra vez.»"


# ---------------------------------------------------------------- Mundo

static func rooms() -> Array:
    return [
        {"id": "vestibulo", "map": Rect2(150, 262, 190, 72), "name": "Vestíbulo", "x0": -6.0, "z0": -5.0, "x1": 6.0, "z1": 5.0, "h": 3.4,
         "light": Color(1.0, 0.8, 0.52), "lights": [Vector3(0, 3.0, 0), Vector3(-4, 3.0, 3), Vector3(4, 3.0, -3)], "energy": 1.5, "range": 9.0},
        {"id": "musica", "map": Rect2(352, 266, 100, 64), "name": "Sala de Música", "x0": 6.4, "z0": -3.0, "x1": 12.4, "z1": 3.0, "h": 3.0,
         "light": Color(0.95, 0.78, 0.55), "lights": [Vector3(9.4, 2.7, 0)], "energy": 1.6, "range": 8.0},
        {"id": "pasillo", "map": Rect2(225, 134, 40, 122), "name": "Ala Médica", "x0": -2.0, "z0": -21.4, "x1": 2.0, "z1": -5.4, "h": 3.0,
         "light": Color(0.72, 0.92, 0.82), "lights": [Vector3(0, 2.7, -8), Vector3(0, 2.7, -13.5), Vector3(0, 2.7, -19)], "energy": 1.1, "range": 7.5},
        {"id": "enfermeria", "map": Rect2(275, 170, 110, 56), "name": "Enfermería", "x0": 2.4, "z0": -16.5, "x1": 9.4, "z1": -10.5, "h": 3.0,
         "light": Color(0.75, 0.9, 1.0), "lights": [Vector3(5.9, 2.7, -13.5)], "energy": 1.6, "range": 9.0},
        {"id": "habitacion13", "map": Rect2(168, 192, 50, 42), "name": "Habitación 13", "x0": -8.4, "z0": -13.0, "x1": -2.4, "z1": -8.0, "h": 3.0,
         "light": Color(0.95, 0.85, 0.6), "lights": [Vector3(-5.4, 2.7, -10.5)], "energy": 1.3, "range": 7.5},
        {"id": "biblioteca", "map": Rect2(185, 78, 120, 50), "name": "Biblioteca", "x0": -5.0, "z0": -29.8, "x1": 5.0, "z1": -21.8, "h": 3.6,
         "light": Color(0.9, 0.7, 0.45), "lights": [Vector3(0, 3.2, -25.8)], "energy": 1.3, "range": 10.0},
    ]


# axis "x": el muro corre a lo largo de X (la línea es una Z); axis "z": corre a lo largo de Z (la línea es una X).
static func doors() -> Array:
    return [
        {"id": "d_entrada", "map": Vector2(245, 334), "a": "vestibulo", "b": "", "axis": "x", "line": 5.1, "pos": 0.0, "lock": "bloqueada", "kind": "puerta", "name": "Puerta de entrada"},
        {"id": "d_vest_pasillo", "map": Vector2(245, 259), "a": "vestibulo", "b": "pasillo", "axis": "x", "line": -5.2, "pos": 0.0, "lock": "llave_recepcion", "kind": "puerta", "name": "Puerta del Ala Médica"},
        {"id": "d_vest_musica", "map": Vector2(346, 298), "a": "vestibulo", "b": "musica", "axis": "z", "line": 6.2, "pos": 0.0, "lock": "", "kind": "puerta", "name": "Puerta de la Sala de Música"},
        {"id": "d_pas_enf", "map": Vector2(270, 198), "a": "pasillo", "b": "enfermeria", "axis": "z", "line": 2.2, "pos": -13.5, "lock": "llave_enfermeria", "kind": "puerta", "name": "Puerta de la Enfermería"},
        {"id": "d_pas_h13", "map": Vector2(225, 217), "a": "pasillo", "b": "habitacion13", "axis": "z", "line": -2.2, "pos": -10.5, "lock": "codigo", "kind": "puerta", "name": "Puerta de la Habitación 13"},
        {"id": "d_pas_bib", "map": Vector2(245, 131), "a": "pasillo", "b": "biblioteca", "axis": "x", "line": -21.6, "pos": 0.0, "lock": "llave_biblioteca", "kind": "oxidada", "name": "Puerta de la Biblioteca"},
    ]


# box: tamaño del colisionador (ejes locales: x ancho, y alto, z fondo). Los props miran a -Z con rot 0.
static func props() -> Array:
    return [
        {"model": "estante_de_libros", "pos": Vector3(-8.1, 0, -9.6), "rot": -90, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(-8.1, 0, -11.4), "rot": -90, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(-5.7, 0, -3.2), "rot": -90, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(-5.7, 0, -1.5), "rot": -90, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "desague", "pos": Vector3(0, 0.012, 0), "scale": 2.2},
        {"model": "piano", "pos": Vector3(9.4, 0, -2.65), "rot": 180, "box": Vector3(1.5, 1.3, 0.63)},
        {"model": "save", "pos": Vector3(7.3, 0, 2.4), "rot": 90, "box": Vector3(0.88, 1.05, 0.68)},
        {"model": "estante_de_libros", "pos": Vector3(12.1, 0, 0.8), "rot": 90, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "desague", "pos": Vector3(9.4, 0.012, 0.5), "scale": 1.8},
        {"model": "desague", "pos": Vector3(0, 0.012, -9.0), "scale": 1.6},
        {"model": "desague", "pos": Vector3(0, 0.012, -17.0), "scale": 1.6},
        {"model": "save", "pos": Vector3(3.2, 0, -15.5), "rot": 90, "box": Vector3(0.88, 1.05, 0.68)},
        {"model": "estante_de_libros", "pos": Vector3(9.1, 0, -14.4), "rot": 90, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(9.1, 0, -12.6), "rot": 90, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "desague", "pos": Vector3(5.9, 0.012, -13.5), "scale": 1.8},
        {"model": "estante_de_libros", "pos": Vector3(-2.9, 0, -24.5), "rot": 0, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(-1.3, 0, -24.5), "rot": 0, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(1.3, 0, -24.5), "rot": 0, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(2.9, 0, -24.5), "rot": 0, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(-2.9, 0, -27.0), "rot": 0, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(-1.3, 0, -27.0), "rot": 0, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(1.3, 0, -27.0), "rot": 0, "box": Vector3(1.56, 2.2, 0.55)},
        {"model": "estante_de_libros", "pos": Vector3(2.9, 0, -27.0), "rot": 0, "box": Vector3(1.56, 2.2, 0.55)},
    ]


static func scenery() -> Array:
    return []   # las sombras de la Biblioteca ahora son actores (archivistas(), con su propia mirada)


static func ghosts() -> Array:
    return [
        {"id": "g_nina", "model": "nina_del_piano", "positions": [Vector3(10.7, 0, -1.2), Vector3(8.1, 0, 0.9), Vector3(11.0, 0, 2.2)], "rot": 160, "fade_dist": 3.2, "alpha": 0.6},
        {"id": "g_doctora", "model": "doctora", "positions": [Vector3(0, 0, -19.8)], "rot": 0, "fade_dist": 8.0, "alpha": 0.5},
    ]


static func pickups() -> Array:
    return [
        {"id": "p_llave_recepcion", "item": "llave_recepcion", "pos": Vector3(-4.8, 0.12, 3.8)},
        {"id": "p_part1", "item": "partitura_1", "pos": Vector3(4.6, 0.12, -3.2)},
        {"id": "p_balas_v", "item": "balas_9mm", "count": 8, "pos": Vector3(4.9, 0.12, 3.6)},
        {"id": "d_nota", "kind": "doc", "doc": "nota_recepcion", "pos": Vector3(-2.6, 0.1, -3.6)},
        {"id": "p_part2", "item": "partitura_2", "pos": Vector3(11.6, 0.12, -2.2)},
        {"id": "p_salvia1", "item": "salvia", "pos": Vector3(11.7, 0.12, 2.4)},
        {"id": "d_carta", "kind": "doc", "doc": "carta_paciente", "pos": Vector3(8.8, 0.1, -1.0)},
        {"id": "save1", "kind": "save", "pos": Vector3(7.3, 0, 2.4), "radius": 2.1},
        {"id": "piano", "kind": "piano", "pos": Vector3(9.4, 0, -1.8), "radius": 1.9},
        {"id": "p_retrato_a", "item": "retrato_a", "pos": Vector3(-1.3, 0.12, -14.8)},
        {"id": "p_retrato_b", "item": "retrato_b", "pos": Vector3(9.6, 0.12, 2.0)},
        {"id": "d_nota_enf", "kind": "doc", "doc": "nota_enfermera", "pos": Vector3(1.3, 0.1, -6.8)},
        {"id": "d_hoja_azul", "kind": "doc", "doc": "hoja_carpeta_azul", "pos": Vector3(7.6, 0.1, -2.3)},
        {"id": "d_registro", "kind": "doc", "doc": "registro_celador", "pos": Vector3(8.4, 0.1, -11.4)},
        {"id": "w_revolver", "kind": "weapon", "weapon": "revolver", "pos": Vector3(-6.6, 0.45, -12.3)},
        {"id": "p_balas_rev", "item": "balas_revolver", "count": 6, "pos": Vector3(-7.4, 0.12, -9.0)},
        {"id": "d_diario2", "kind": "doc", "doc": "diario_elena_2", "pos": Vector3(-5.2, 0.1, -12.2)},
        {"id": "d_nota13", "kind": "doc", "doc": "nota_hab13", "trigger": "final_c_note", "pos": Vector3(-6.9, 0.1, -10.9)},
        {"id": "shelf_bib1", "kind": "shelf", "pos": Vector3(-4.3, 0, -25.75), "rot": 90, "slide": Vector3(2.2, 0, 0), "radius": 1.7},
        {"id": "book_bib", "kind": "book", "pos": Vector3(-4.8, 0, -28.3), "rot": 90, "slide": Vector3(0, 0, 1.6), "radius": 1.8},
        {"id": "d_normas_bib", "kind": "doc", "doc": "normas_biblioteca", "pos": Vector3(1.9, 0.1, -23.0)},
        {"id": "d_ficha_bib", "kind": "doc", "doc": "ficha_prestamo", "pos": Vector3(-2.0, 0.1, -23.3)},
        {"id": "safe_vest", "kind": "safe", "pos": Vector3(-5.55, 0, 1.4), "rot": 90, "radius": 1.9},
        {"id": "p_part4", "item": "partitura_4", "pos": Vector3(1.2, 0.12, -17.6)},
        {"id": "p_balas_p", "item": "balas_9mm", "count": 6, "pos": Vector3(-1.3, 0.12, -7.6)},
        {"id": "d_informe", "kind": "doc", "doc": "informe_aurora", "pos": Vector3(-1.2, 0.1, -12.2)},
        {"id": "d_diario1", "kind": "doc", "doc": "diario_elena_1", "pos": Vector3(8.6, 0.1, -15.5), "trigger": "celador_start"},
        {"id": "w_escopeta", "kind": "weapon", "weapon": "escopeta", "pos": Vector3(5.8, 0.45, -11.2)},
        {"id": "p_cart", "item": "cartuchos", "count": 4, "pos": Vector3(6.6, 0.12, -11.2)},
        {"id": "p_salvia2", "item": "salvia", "pos": Vector3(8.6, 0.12, -11.2)},
        {"id": "p_botiquin", "item": "botiquin", "pos": Vector3(7.0, 0.12, -15.7)},
        {"id": "p_balas_e", "item": "balas_9mm", "count": 10, "pos": Vector3(4.6, 0.12, -15.7)},
        {"id": "save2", "kind": "save", "pos": Vector3(3.2, 0, -15.5), "radius": 2.1},
        {"id": "baul_vest", "kind": "baul", "pos": Vector3(-4.2, 0, 2.6), "rot": 90, "radius": 1.8},
        {"id": "baul_enf", "kind": "baul", "pos": Vector3(7.2, 0, -14.2), "rot": 90, "radius": 1.8},
        {"id": "baul_h13", "kind": "baul", "pos": Vector3(-6.8, 0, -10.2), "rot": 90, "radius": 1.8},
        {"id": "baul_pas", "kind": "baul", "pos": Vector3(0.4, 0, -17.4), "rot": 90, "radius": 1.8},
    ]


# Archivistas de la Biblioteca. "face" = hacia dónde miran en el plano (x, z): 90 = hacia la puerta, 270 = hacia el fondo, 180 = hacia el oeste.
# "half" = medio ancho de su cono (grados); "sight" = alcance (m); "sweep" = cuánto barre la cabeza a cada lado.
static func archivistas() -> Array:
    return [
        {"id": "arch_fondo", "room": "biblioteca", "pos": Vector3(0, 0, -29.0), "face": 270.0, "half": 25.0, "sight": 4.0, "sweep": 15.0},
        {"id": "arch_pasillo", "room": "biblioteca", "pos": Vector3(4.3, 0, -25.75), "face": 180.0, "half": 18.0, "sight": 10.0, "sweep": 15.0},
    ]


static func enemies() -> Array:
    return [
        {"id": "e_olv1", "kind": "olvidado", "model": "olvidado", "room": "musica", "pos": Vector3(10.8, 0, 1.4), "hp": 5.0, "speed": 0.95, "dmg": 18.0, "height": 1.72, "sight": 6.5,
         "routine": [Vector3(10.8, 0, 1.4), Vector3(8.4, 0, 1.4), Vector3(8.4, 0, -0.8), Vector3(10.8, 0, -0.8)]},
        {"id": "e_olv2", "kind": "olvidado", "model": "olvidado_2", "room": "pasillo", "pos": Vector3(0.6, 0, -10.5), "hp": 5.0, "speed": 0.95, "dmg": 18.0, "height": 1.68, "sight": 7.0,
         "routine": [Vector3(0.6, 0, -10.5), Vector3(-0.6, 0, -8.0)]},
        {"id": "e_sus1", "kind": "susurrante", "model": "enfermera", "room": "pasillo", "pos": Vector3(0, 0, -16.8), "hp": 3.0, "speed": 1.9, "dmg": 16.0, "height": 1.65, "ceiling": true, "sight": 2.6},
    ]


static func celador() -> Dictionary:
    return {"id": "celador", "kind": "celador", "model": "celador_base", "room": "pasillo", "pos": Vector3(0, 0, -7.0), "hp": 8.0, "speed": 2.0, "dmg": 30.0, "height": 2.15, "attack_range": 1.6}


static func rank(seconds: float, saves: int) -> String:
    var score := 0
    if seconds < 1500.0: score += 2
    elif seconds < 2400.0: score += 1
    if saves <= 1: score += 2
    elif saves <= 3: score += 1
    match score:
        4: return "S"
        3: return "A"
        2: return "B"
    return "C"
