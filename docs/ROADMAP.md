# Hoja de ruta

Estado del proyecto y próximos hitos. Las tareas se entregan en partes pequeñas; cada cambio de
código termina con «Pruebas en PR» verde. Chris prueba el APK en su teléfono Android.

## Estado general

- **Puzzles mínimos y ritmo rápido (2026-12-08, pedido de Chris):** una llave por capítulo, el casillero de la metralleta (0712) como único candado con clave, un arma nueva por capítulo junto a un muerto, más hordas y munición. Ver GDD, decisión 10 y «Ritmo y combate».
- **Capítulos completos (base):** 1 (Estación de Paine), 2 (vías y tren destruido) y 3 (Buin). El capítulo 1 está en rediseño P15 como hub de diez salas.
- **Capítulo 4:** La Maestranza rehecha (no lineal, 13 salas, jefe del patio y aplauso); ver Hito 10.
- **Capítulo 5:** diseño (fase 1 y 2) integrado en `docs/zonas/cap5_centro_nos*.md`; implementación en curso. **El epílogo «Para Leo» se omitió (2026-11-30).**
- **Sistemas:** P1 (créditos, opciones, sonidos y anuncios de prueba) fusionado; audio por sala y director de audio integrados. Los OGG definitivos y sus ajustes de mezcla se incorporan por Claude.
- **Trenes:** locomotora, coche de pasajeros y vagón de carga CC0 importados; Vía norte y Tren descarrilado tienen fondos prerenderizados. El campo abierto de Buin usa cerco, portones y continuidad visual exterior.
- **Protagonistas:** Isabella y su hermana Paz. Los nombres internos antiguos, como cony en recursos de personaje, se conservan por compatibilidad; en textos visibles se usan Isabella y Paz.
- **Protagonistas:** Isabella y su hermana Paz. Los nombres internos antiguos, como `cony`
  en recursos de personaje, se conservan por compatibilidad; en textos visibles se usan
  Isabella y Paz.

## Hito 0 — Cimientos

- [x] Documentos de diseño, arquitectura y arte.
- [x] Estructura de carpetas y proyecto Godot.
- [x] Compilación automática del APK en GitHub.
- [x] Pruebas automáticas headless y workflow de validación de PR.

## Hito 1 — Sala de prueba

- [x] Kit modular de muros, pisos y techos.
- [x] Andén norte con cámaras fijas.
- [x] Movimiento de Isabella con stick y animaciones.
- [x] Leo acompaña a Isabella.
- [x] Filtro visual Retro, niebla e iluminación base.

## Hito 2 — Combate base

- [x] Apuntar, disparar, autoapuntado, munición y recarga.
- [x] Infectados con estados, ataques, daño y muerte.
- [x] Salud de Isabella, estados Bien / Precaución / Peligro y pantalla de muerte.
- [x] Efectos de impacto, sangre y vibración.
- [x] Movimiento de trote.

## Hito 3 — Sistemas de juego

- [x] Acción contextual: recoger, leer, abrir, usar y examinar.
- [x] Puertas, cambios de sala, fundidos y puntos de aparición.
- [x] Inventario, objetos consumibles y lector de documentos.
- [x] Máquina de escribir, guardado, carga y memoria del estado de las salas.
- [x] Diálogos y pistas de Leo; Leo detecta también a los infectados que fingen estar muertos.
- [x] Pantallas de título, fin de capítulo y continuación.

## Hito 4 — Capítulo 1: Estación de Paine (remodelación P15 en curso)

La versión base tenía seis salas. P15 la convierte en un **hub no lineal de diez salas**:
andén norte, sala de espera, boletería, oficina del jefe, baños, pasillo de servicio,
bodega, andén sur, sala de máquinas y cabina de señales.

- [x] Diseño de hub + tres alas, dos rutas al andén sur y dos atajos de regreso.
- [x] Generadores de las cuatro salas nuevas y reformas de las salas existentes.
- [x] Recursos de puzzles: código 0712, fusibles, palancas 2-1-3, cisterna, casillero 04,
  pestillo, máquina de ruido y salida con tres sellos.
- [x] Mapa de zona actualizado a diez salas y conexiones.
- [x] Todas las salas nuevas/rehechas registradas en `tools/detail_rooms.json`.
- [~] Regeneración de escenas desde los generadores y auditoría `python3 tools/audit_detail.py --check`
  pendientes de ejecución/confirmación en GitHub Actions.
- [~] Replanificación de cámaras y fondos por Claude pendiente.
- [ ] Prueba manual de recorrido completo en Android.

## Arsenal y remaster de la estación

- [x] Mochila de 16 casillas; llaves en lista separada, sin límite de espacio.
- [x] Armas repartidas progresivamente por capítulos; la partida nueva empieza sin arma ni munición.
- [x] Baúl compartido de 24 casillas en salas con máquina de escribir; guardar y retirar desde la cuadrícula de mochila.
- [x] Descarte con confirmación (1 / 10 / TODO); se protege la única arma equipada y no se descartan llaves.
- [x] Bazuca reservada para el capítulo 5; todas las armas tienen max_range de 40 m.
- [x] Remaster de arquitectura y texturas de la estación.
- [x] Filtro Retro ajustado a 480 líneas.

## Hito 5 — Capítulo 2: Vías y tren destruido (completo)

Seis salas: vía norte, tren descarrilado, interior del vagón, costado del convoy,
paso bajo nivel y casa de cambios.

- [x] Tren de las 6:30 destruido y atravesado en la vía; se cruza a pie.
- [x] Llave del maquinista para abrir la reja del paso bajo nivel.
- [x] Infectado rápido y linterna para el tramo en apagón.
- [x] Punto de control y cierre del capítulo.

## Hito 6 — Capítulo 3: Buin (completo)

**Rehecho el 2026-11-27 (no lineal):** 11 salas con la estación como hub y tres sellos independientes
(control despejado, Rosa localizada, radio alimentada), tres atajos de un solo lado y verticalidad en 8 salas.
Detalle en `docs/zonas/cap3_buin.md` (sección «Implementación de Claude»). Salas: puente del Maipo, control militar,
estación de Buin, bodega agrícola, potrero, viña Santa Rosa, galpón, canal de riego, caseta de bombas, patio de cosecha
y pasarela de la viña.

- [x] El puente conduce al control militar abandonado.
- [x] Soldados infectados con casco y chaleco; la orden del día revela que el tren sanitario
  trasladaba personas mordidas a cuarentena.
- [x] La estación conserva la lista de pasajeros del tren sanitario.
- [x] La bodega agrícola está a oscuras; Isabella usa la linterna para encontrar en el tractor
  la llave del galpón y leer la carta de Ana.
- [x] ~~Escena de Kiara y Nala~~ **eliminada el 2026-11-26** (el potrero se rehace como sala de exploración, P17).
- [x] La llave del tractor abre el galpón de la viña.
- [x] En el galpón, Rosa habla desde la oficina cerrada y la radio transmite el mensaje de Paz:
  está en La Maestranza, San Bernardo. Fin del capítulo.

## Hito 7 — Orientación, cámaras y presentación visual (implementado)

### Cámaras fijas

- [x] Planificador de cámaras: `tools/plan_cameras.gd`.
- [x] Planificación guardada en `tools/level_gen/cameras.json`: 73 zonas de cámara distribuidas
  en 19 salas.
- [x] Los generadores aplican los datos de cámara al crear las escenas.
- [x] Auditoría global: `tools/audit_cameras.gd`, incluida en «Pruebas en PR».
- [ ] Si se modifica geometría, props grandes o cámaras, volver a planificar, regenerar,
  auditar y avisar si se necesitan nuevos fondos prerenderizados.

### Túneles

- [x] Portales ferroviarios con arco y túneles transitables generados por
  `tools/level_gen/tunnels.py`.
- [x] Variantes de portal oscuro y con resplandor rojo.
- [x] Paso bajo nivel del capítulo 2 con apagón y linterna.

### Modo gráfico

- [x] **Moderno es el modo predeterminado** en una instalación nueva.
- [x] El jugador puede alternar entre Moderno y Retro; la preferencia queda guardada.
- [x] Moderno aplica materiales de mayor detalle, suavizado, sombras limitadas y fondos
  prerenderizados cuando existen.
- [x] Retro conserva el aspecto PS1 y el filtro de pantalla.
- [x] Los fondos prerenderizados cubren los capítulos 1 a 5 (re-renderizados con la geometría
  actual en dic. 2026). Quedan en vivo `underpass`, `creature_door` y `galpon_carga`.

### Señalización y orientación

- [x] Las puertas de avance muestran una flecha amarilla y el nombre del destino.
- [x] Si la puerta de avance está bloqueada, el marcador indica «CON LLAVE».
- [x] Las puertas de retorno con el texto «VOLVER» no muestran flecha.
- [x] Los destinos se resuelven mediante `Door.LABELS` o el texto explícito de la puerta.
- [x] Al entrar a una sala, aparece temporalmente el nombre del lugar en la parte superior
  central de la pantalla.

### Diagnóstico en el teléfono

- [x] Botón **DIAG** en la mochila.
- [x] La pantalla DIAG muestra información del dispositivo, últimos eventos y errores
  registrados; sirve para que Chris comparta una captura cuando algo no responde.

## Hito 8 — Audio real (sistema integrado; activos definitivos en incorporación)

- [x] **T7 — Parte 1:** cargador de SFX con variantes y respaldo sintetizado; buses Master, Sfx, Music, Ambience y Ui; director de audio con ambiente por sala, música por capítulo, tensión y atenuación durante diálogos.
- [x] **T8 — Parte 2:** propiedad ambience en Room y asignación de ambiente en los generadores de salas.
- [ ] Claude incorpora los OGG definitivos por tandas y revisa la mezcla; no inventar ni subir audios desde este trabajo.
- [x] El sistema conserva el respaldo sintetizado cuando no hay archivos OGG.

## Hito 9 — Cinemática de Skull (implementada; revisión visual de Claude)

- [x] **T9:** cinemática en vivo de unos 10 segundos al inicio del capítulo 2, una sola vez por partida y saltable con un toque.
- [x] Skull nunca se muestra: solo puerta metálica, impactos, polvo, luz, sombra y sonido.
- [x] Escena y geometría generadas por Python; reproducción integrada en el sistema de cinemáticas, sin prerenderizar.
- [x] PR #8 fusionado; Claude revisó la secuencia con capturas y ajustó la sombra. Los sonidos específicos de criatura siguen a cargo de Claude.

## Hito 10 — Capítulo 4: La Maestranza (aprobado; implementación en curso)

- [x] APROBADO D por Chris: Rosa muere en paz; Paz es sanitaria de apoyo; se conservan las semillas A y D.
- [x] Recorrido definido en siete salas: acceso, guardia, enfermería, taller, vestuario, pasillo de cuarentena y puesto sanitario.
- [x] Ocho documentos, diálogos y pistas de Leo definidos en docs/cap4_notas.md y docs/cap4_dialogos.md.
- [x] **Rehecho el 2026-11-29 (no lineal):** 13 salas con hub en el patio de herramientas, tres sellos independientes (azul/guardia, rojo/enfermería, verde/talleres),
  atajos de un solo lado (Tomás→hub, fosa→hub), puesto sanitario con dos sellos, portón del patio de maniobras con tres. Detalle en `docs/zonas/cap4_maestranza.md`.
- [x] Patio de maniobras con el jefe (`boss_encounter`) y la escena del aplauso (`levels/kit/applause_scene.gd`); la salida a la vía exige haber vencido al jefe y visto a Paz.
- [x] El vagón del Centro de Nos permanece sellado y sin interior visible (la puerta del precinto no lleva a ninguna sala).
- [x] Pruebas: `tests/chapter4_test.gd` (sellos en su ala, alcanzabilidad, contador de sellos, salida).
- [x] Daño de entorno al jefe del patio (2026-12-08): palanca de desvío (28) y barril de combustible (32), una vez cada uno, con `boss_hazard.gd` configurable; además de la embestida contra un vagón.
- [ ] Pendiente: aspecto de Tomás (figura); re-render si se quiere fondo prerenderizado.

## Hito 11 — Capítulo 5, epílogo y pulido

- [x] Diseño de capítulo 5 / Centro de Nos y epílogo Para Leo documentado en P3.
- [x] **Capítulo 5 implementado (2026-11-30):** 15 salas, tres alas, panel de tres llaves, jefe final Rosa-Skull en tres fases y pantalla de fin (sin epílogo). Ver `docs/zonas/cap5_centro_nos.md`.
- [x] **Cámaras y puertas (2026-11-30):** el planificador entiende pisos elevados y escaleras (cámaras «Hi» con prioridad), 41 salas replanificadas (spawns malos 0; peor sala 11 %), cada puerta tiene baliza de luz (ámbar; roja si está trancada) siempre visible.
- [ ] Pulido final: afinar el jefe jugándolo, créditos, APK de prueba.
- [x] Menú de opciones con controles de efectos, música y ambiente; etiquetas alineadas junto a sus deslizadores.
- [ ] Balance de munición y dificultad tras jugar los capítulos completos.
- [ ] Ícono y nombre definitivo de la app.
- [x] Josefin Sans incorporada; conservar su licencia OFL en el inventario.
- [ ] Revisar y confirmar licencias pendientes de personajes y paquetes PSX.

## Hito 12 — Monetización y publicación (en planificación)

- [x] Auditoría documental de recursos y licencias en docs/store/licencias_activos.md.
- [x] Créditos visibles en el juego y atribuciones CC BY de música y texturas.
- [ ] Resolver recursos con licencia comercial no verificada y paquetes que no permiten redistribuir archivos fuente.
- [ ] Confirmar los términos del fondo del título generado con IA antes de publicar.
- [ ] Cerrar modelo de ingresos, política de privacidad, requisitos de Google Play y reparto de tareas.

Ver docs/MONETIZACION.md para el detalle del modelo y los riesgos pendientes.

## Próximos trabajos

### P11 — Mochila, llaves, baúl y armas por el camino (implementación en PR #16)
- [x] Pestaña LLAVES separada y migración de guardados antiguos.
- [x] Descartar con confirmación y cantidades.
- [x] Consumir llaves cuando todas sus cerraduras estén abiertas.
- [x] Baúl compartido de 24 casillas y persistencia.
- [x] Arsenal progresivo; nueva partida sin armas y bazuca reservada al capítulo 5.
- [x] Flujo «¿QUÉ DEJO?» cuando la mochila está llena.
- [ ] CI verde, escenas regeneradas por Claude y prueba manual en teléfono.

Orden vigente: terminar P6 (siete salas, notas, conexiones, pruebas, limpieza y documentación); Claude ejecuta los generadores y prepara cámaras/renders; tras la fusión de P6 comienza P7 (capítulo 5 y epílogo). Los OGG definitivos y las tareas visuales reservadas permanecen con Claude.

## Hito 13 — Cooperativo por Wi‑Fi con Ignacia (decidido por Chris el 2026-11-21; P9: base técnica entregada)

- [x] Guion adaptado para dos jugadores: `docs/GUION.md` §10 (**aprobado por Chris**; Ignacia solo en cooperativo).
- [ ] Diseño de Ignacia: aspecto, habilidad/equipo, voz y animaciones (después del guion).
- [ ] Prueba de conexión en dos teléfonos reales por Wi‑Fi (cubo sincronizado) para estimar el trabajo.
- [x] Diseño de arquitectura: anfitrión autoritativo, jugador 2 remoto, misma sala, cámaras locales y guardado solo en el anfitrión (implementación de gameplay pendiente).
- [x] Menú de prueba: crear partida, descubrir/unirse por LAN o IP manual, ping y señal; pruebas automáticas del codec y carga del menú.
- [ ] Prueba manual de conexión en dos teléfonos Android; confirmar permisos de red local/broadcast.
- [ ] Equilibrio para dos jugadores (enemigos, munición).
- [ ] (Más adelante) juego por internet con servidor intermediario.
- [ ] Sincronización jugable de avatares, combate, inventario, puertas, diálogos, transiciones y reconexión.


## P15 — Capítulo 1: Estación de Paine (2026-11-26)

- Rama: `chatgpt/P15-cap1`, PR #25.
- Objetivo: rehacer el capítulo como hub de diez salas, con tres sellos para abrir la salida.
- No tocar `main`; no editar `.tscn` a mano; regenerar desde `tools/level_gen/regenerar_todo.sh`.
- Cada sala nueva o rehecha debe estar en `tools/detail_rooms.json` y pasar `python3 tools/audit_detail.py --check`.
- La guía de detalle oficial es `tools/level_gen/detail.py` + `props3.py`; Claude planifica cámaras y fondos.
