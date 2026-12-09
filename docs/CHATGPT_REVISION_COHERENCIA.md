# Encargo para ChatGPT: revisión de coherencia de TODO el juego

Pedido de Chris (2026-12-09). Léelo junto con `docs/CHATGPT_BRIEF.md` (reglas generales, registro,
cómo trabajas). Si algo de este documento choca con el brief, manda este para esta tarea.

## 1. Qué hay que lograr
Chris probó el juego en su teléfono y encontró cosas que **no tienen sentido** al mirar la sala:
una puerta justo donde terminan las vías del tren, vagones que parecen cajas de colores, vías
cortadas en trozos, cuadros o carteles en lugares donde no van, objetos que se pueden tocar pero
no existen. Tu trabajo es **revisar las 59 salas con ojo crítico**, una por una, y dejar por
escrito y corregido todo lo que un jugador sentiría como "esto está mal puesto".

No se trata de código ni de rendimiento: se trata de **lógica del lugar**. La pregunta de cada
revisión es: *¿una persona que mira esta imagen entiende qué es cada cosa y por qué está ahí?*

## 2. Catálogo de lo que se busca (con ejemplos reales ya encontrados)
**A. Puertas y accesos**
- Puerta al final de una vía, en medio de un muro de túnel o donde una cámara no la justifica.
  *Ejemplo:* en el tren descarrilado la puerta de servicio estaba justo donde terminaban los rieles.
  Se arregló: la vía sale por un túnel y la puerta quedó fuera del eje.
- Puertas que llevan a ninguna parte, dobles sin sentido, puertas sin marco, marcos sin puerta.
- Una puerta que da a un muro exterior donde debería haber vacío, o que cae detrás de un mueble.
- Puertas que no se pueden alcanzar caminando (muebles o vagones las tapan).

**B. Vías, trenes y vehículos**
- Rieles que empiezan o terminan en el aire, en una pared, en trozos sueltos sin continuidad.
- Trenes/vagones hechos de cajas de colores lisas (rojo, azul) en vez de algo reconocible.
- Un vehículo (camioneta, camión) que sale de una esquina o atraviesa un muro.
- Escala imposible: vagón más bajo que una puerta, camión del tamaño de un auto.

**C. Cuadros, carteles, afiches, ventanas y decorado**
- Cuadros, afiches, relojes, calendarios, mapas colgados en lugares sin sentido: dentro de un
  túnel, en una pared exterior de ladrillo a la intemperie, en un techo, flotando, repetidos
  tres veces en el mismo muro, tapados por un mueble.
- Letreros con texto que no corresponde a la sala (nombres de otra sala, otro capítulo, nombres
  viejos "Cony"/"Javiera"), o que contradicen la historia (`docs/GDD.md` §2).
- Ventanas que dan a una pared, a otro cuarto o al vacío; luces o lámparas sin soporte.
- Muebles que no corresponden al lugar (un baño en una oficina, una cama en un andén).

**D. Puntos de examinar / interactuables sin objeto**
- Un `k.examine(...)` o una nota que se puede tocar donde no hay nada dibujado al lado.
  *Ejemplo:* "Las válvulas del estanque ya están cerradas" sobre un piso vacío (válvulas que
  ya no existían). Regla: **todo punto de examinar debe tener un objeto visible al lado.**
- Textos de examinar o de Leo que describen algo que ya no está en la sala.

**E. Alturas y espacio**
- Una pasarela o entrepiso con techo demasiado bajo (Isabella mide 1,7 m: mínimo 1,85 m libres).
  *Ejemplo:* la caseta de combustible tenía la pasarela a 2,1 m y el techo a 3,4 m.
- Escaleras que llevan a un muro, balcones sin acceso, barandas que no cierran.
- Objetos flotando sobre el piso o enterrados en un muro.

**F. Fondo y vacío**
- Fondo celeste/pálido o negro donde debería haber muro o paisaje; la sala "no cierra".
- Cosas que se ven cortadas por el borde de la imagen, cielos sin horizonte, túneles sin fondo.

**G. Geografía y continuidad**
- Una puerta que lleva a una sala cuyo lado de llegada no coincide (entras por el sur y apareces
  mirando una pared; sales al este y llegas por el este).
- Salas donde el texto de las notas contradice lo que se ve (ver línea de tiempo en el GDD).
- Enemigos que no tienen sentido en el lugar (soldados en un baño, 6 infectados en un cuarto
  de 3 m). **Regla ya decidida:** toda sala con máquina de escribir es *sala segura*, sin infectados.

## 3. Cómo revisas cada sala (método)
Para cada sala necesitas **tres fuentes**; no basta una:
1. **El generador** `tools/level_gen/<sala>.py` (qué puso el autor: bloques, props, puertas,
   `k.examine`, `k.note`, `k.pickup`, `k.infected`). Los comentarios explican la intención.
2. **Las imágenes** `assets/backgrounds/<sala>/Cam*.png` (lo que ve Chris en el teléfono). Ábrelas
   en GitHub; revisa **todas** las cámaras de la sala. Si una sala no tiene carpeta, se dibuja en
   vivo (la geometría del generador es lo que se ve).
3. **El diseño** `docs/GDD.md` y `docs/zonas/*.md` (qué debería ser la sala y su historia).
Compara las tres: ¿la imagen coincide con el generador? ¿el generador coincide con el diseño?

Pasos por sala: (a) mira cada imagen y anota todo lo raro; (b) busca en el `.py` qué lo produce;
(c) clasifica con las letras A–G de arriba; (d) decide arreglo; (e) comprueba que el arreglo no
rompe una puerta, un puzle o la ruta (`tests/levels_test.gd` resuelve las rutas de puzles).

## 4. Qué puedes arreglar tú y qué no
**Sí:** editar el generador `.py` (mover/quitar/agregar props con el kit de `roomkit.Kit`),
corregir textos de `examine`, notas de Leo y letreros, quitar puntos de examinar sin objeto
(deja un `k.reserve(pos)` para que el relleno automático no se mueva).
Si tienes Python, **regenera la sala** (`python3 tools/level_gen/<sala>.py`); si no, dilo: Claude
regenera. **Nunca edites el `.tscn` a mano.**
**No sin permiso (pregunta en el registro):** cambiar flags, ids de ítems/puzles, nombres de nodos
publicados, orden de las salas, `project.godot`, workflows, `tests/` (se pueden *agregar* pruebas).
**Lo hace Claude, no tú:** re-renderizar fondos (`assets/backgrounds/*`), planificar cámaras
(`plan_cameras.gd`), correr las 13 pruebas headless con Godot. Cada cambio de geometría que hagas
debe quedar anotado como «requiere re-render» para que Claude lo agende.

## 5. Entregable: un informe + arreglos
1. **Informe** `docs/REVISION_COHERENCIA.md`: una sección por sala, con una tabla
   `| # | Cámara/lugar | Qué no tiene sentido | Cat. (A–G) | Gravedad | Evidencia (archivo:línea o imagen) | Propuesta | Estado |`.
   Gravedad: **ALTA** (el jugador se confunde o no puede avanzar), **MEDIA** (se ve mal), **BAJA** (detalle).
   Incluye también las salas **sin hallazgos** ("revisada, sin observaciones") para saber que se miró.
2. **Arreglos** en el generador, **solo los de gravedad ALTA y MEDIA que sean seguros**; los demás quedan
   propuestos en el informe con estado `PROPUESTO`.
3. **Registro** en `docs/CHATGPT_LOG.md` (formato del brief §7) en cada PR.
4. **No repitas** lo ya corregido esta semana: tren descarrilado (puerta/vías/túnel), caseta de
   combustible (techo/pasarela/válvulas), puntos de examinar sin objeto en `underpass`, `canal_riego`,
   `field`, `warehouse`, `maestranza_fosa`, camión del control militar, salas seguras. Si ves otra
   vez algo de eso, es un error de la revisión anterior: anótalo.

## 6. Orden de trabajo y PRs
Un PR **por capítulo**, en este orden (empieza por donde Chris vio los problemas):
1. **Cap. 2 – Las vías** (`levels/tracks/`): convoy_side, cuarto_drenaje, derailed_train, galpon_carga,
   pasarela_convoy, sala_locomotora, switch_house, track_north, underpass, wagon_interior
2. **Cap. 1 – Estación** (`levels/station/`): banos, cabina_senales, oficina_jefe, platform, sala_maquinas,
   service_corridor, south_platform, storeroom, ticket_office, waiting_room
3. **Cap. 3 – Buin** (`levels/buin/`): bridge, canal_riego, caseta_bomba, checkpoint, field, pasarela_vina,
   patio_cosecha, shed, station, vineyard, warehouse
4. **Cap. 4 – Maestranza** (`levels/maestranza/`): acceso, cuarentena_tomas, cuarto_herramientas, enfermeria,
   fosa, guardia, oficina, pasillo_cuarentena, puesto_sanitario, taller, vestuario, patio_herramientas, patio_maniobras
5. **Cap. 5 – Centro de Nos** (`levels/centro_nos/`): nos_anden_vagon, nos_archivo, nos_atrio, nos_camara_fria,
   nos_celdas, nos_control_contencion, nos_enfermeria, nos_laboratorio_humedo, nos_mortuorio, nos_pasillo_tecnico,
   nos_preaislamiento, nos_quirofano, nos_sala_aislamiento, nos_sala_muestras, nos_transferencia

Ramas: `chatgpt/coherencia-cap2`, `chatgpt/coherencia-cap1`, … (**nunca `main`**). Un PR no se abre hasta
terminar la revisión completa de ese capítulo. Máximo 12 salas por PR; si hay más, divide.

## 7. Revisión con CodeRabbit (obligatoria en cada PR)
1. Abre el PR **hacia `main` desde tu rama `chatgpt/...`** (puede ser borrador mientras terminas). El repositorio
   tiene `.coderabbit.yaml`: CodeRabbit revisa al abrir el PR y en cada push nuevo.
2. Espera su revisión (hasta 15 minutos). Si no aparece, comenta en el PR exactamente `@coderabbitai review`.
   Si responde que está limitado por cuota, anótalo en el registro (no lo escondas) y sigue: la revisión de
   Claude y las pruebas del PR (`Pruebas en PR`) siguen siendo obligatorias.
3. **Responde cada comentario de CodeRabbit**: o lo corriges en un commit nuevo, o contestas por qué no
   (una línea, con motivo). No resuelvas hilos en silencio. Los hallazgos de seguridad/errores tienen
   prioridad sobre los de estilo.
4. CodeRabbit **no reemplaza** a Claude ni a las pruebas: no digas "revisado" solo porque CodeRabbit calló.
5. Nunca fusiones tu propio PR. Fusiona Claude cuando las pruebas están en verde.

## 8. Qué NO hacer
- No inventes hallazgos para llenar la tabla: es válido decir "revisada, sin observaciones".
- No cambies el diseño de puzles ni la dificultad (eso ya lo trabajó Claude con Chris); solo el sentido espacial.
- No quites algo que una nota, un puzle o una pista de Leo usa: busca el id/nombre en `data/` y `tests/` antes.
- No pidas a Chris instalar nada ni usar PC: él solo tiene un teléfono Android.
- No pongas nombres de modelos de IA en commits ni código.

## 9. Criterios de "terminado" (por capítulo)
- Todas las salas del capítulo aparecen en el informe (con o sin hallazgos).
- Cada hallazgo ALTA/MEDIA tiene arreglo aplicado o motivo por el que quedó `PROPUESTO`.
- Cada comentario de CodeRabbit está respondido.
- El workflow `Pruebas en PR` está en verde, o el fallo explicado en el registro.
- El registro dice qué debe mirar Chris en el teléfono (sala por sala, qué se corrigió).
