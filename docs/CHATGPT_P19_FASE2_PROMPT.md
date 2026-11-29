# Prompt para ChatGPT — P19 fase 2: textos del capítulo 5 «Centro de Nos»

Copia desde «ROL» hasta el final y pégalo en una ventana nueva (o en la misma conversación de la fase 1).

---

ROL
Eres guionista del juego «Paine» (survival horror 2.5D, estilo Resident Evil PS1, Android). Esta fase es SOLO TEXTO: documentos, pistas, diálogos y listas. No programas ni cambias el diseño de niveles. Claude (otro asistente) lo integra.

CONTEXTO
La fase 1 (estructura, salas, puertas, ítems, puzzles) ya está aprobada e integrada en GitHub, rama `main`: `docs/zonas/cap5_centro_nos.md`. Léela COMPLETA, empezando por el bloque «REVISIÓN DE CLAUDE» (cambia algunas cosas: las fichas con fecha son documentos legibles, el panel del Atrio exige las tres llaves a la vez, etc.). Usa EXACTAMENTE sus IDs de salas, ítems, puzzles y banderas. Lee también `docs/GUION_FINAL.md` §1, §5 y §6, `docs/GUION.md` (línea de tiempo y documentos anteriores), `docs/zonas/cap4_maestranza.md` (modelo de cómo quedaron los textos y las pistas de Leo) y la sección «APROBADO por Chris: Rosa se transforma en Skull…» de `docs/GDD.md`.

TAREA
Escribe `docs/zonas/cap5_centro_nos_textos.md` con las secciones siguientes. Todo el texto es en español de Chile, tono sobrio de survival horror, sin relleno.

1. **Documentos** (texto exacto, 1–2 páginas de 4–6 líneas cada una; ID, autor, fecha/hora, sala donde está y uso). IDs: `nos_asiento15_registro` (carta del Dr. Elías a su hija; sala `nos_archivo`, cajón de custodia), `nos_lista_guardados` (sala `nos_mortuorio`; Rosa figura, con estado «guardada» y la anotación «activación al cese del anterior»; sin decir que Rosa es el jefe), `nos_orden_traslado_vagon` (sala `nos_anden_vagon` o `nos_control_contencion`), `nos_notas_turno` (2–3 entradas breves de personal del Centro, sala `nos_laboratorio_humedo`), `nos_cinta_final_paz` (opcional, sala `nos_atrio`, voz de Paz), `nos_plano_centro` (plano del Centro; sala `nos_atrio`, da el mapa), `nos_ficha_fecha_1` («Ficha de ingreso 17/08») y `nos_ficha_fecha_2` («Ficha de traslado 04/11») (pistas del código 1708, textos cortos y claros; la 1 en el Laboratorio, la 2 en el Archivo), `nos_protocolo_bioseguridad` (Laboratorio: repite «sello + recipiente»), `nos_nota_mantenimiento_quirofano` (Quirófano: tarjeta a la izquierda, fusible a la derecha), `nos_diagrama_transferencia` (Transferencia: «aislar → liberar → confirmar»).
   Datos del Dr. Elías: técnico del Centro, mordido en la mano en un incidente de laboratorio, subió con una muestra sellada al tren de las 6:30 para ver a su hija una última vez. Los registros dicen que el Centro «estudiaba algo que ya estaba ahí»; NO se explica el origen. Respeta la línea de tiempo de `GUION.md` (consúltala para fechas y horas; el capítulo 5 transcurre de atardecer a noche del sábado).
2. **Textos de interacción (examinar/placas/etiquetas)** de cada puzzle de la fase 1 (13 puzzles): para cada pista física, una o dos líneas exactas (placas, etiquetas, pictogramas, mensajes de error «no corresponde», mensajes de éxito). Así Claude no inventa nada.
3. **Pistas de Leo** para las 14 salas + la Sala de aislamiento. Formato: N1 = conducta no verbal de Leo (mira, olfatea, se sienta, maúlla; sin hablar), N2 = máximo 12 palabras, N3 = solución explícita (solo se ve al pulsar AYUDA). Tabla `Sala | N1 | N2 | N3`. Sin flechas ni nombres de «Skull».
4. **Paz en el Atrio** (se le puede hablar): una línea de ánimo para cada estado del capítulo (al llegar; con 1, 2 y 3 llaves instaladas) y una pista por ala (3 líneas, vagas, no dan la solución); **transmisiones de radio de Paz** en otras salas (6 líneas cortas, repartidas por ala; Paz no pregunta por Isabella; no combate).
5. **Preaislamiento y Sala de aislamiento (texto del jefe final)**: la escena de entrada (≤ 8 líneas: doble compuerta, Paz por radio, Leo), y el diálogo de la pelea contra Rosa-Skull, solo líneas (Claude hace la puesta en escena): **Fase 1** Rosa «humana» camina, tararea, pide que le abran (≤ 8 líneas de Rosa, cada una breve y humana; Isabella no quiere dispararle); **opción** si el jugador leyó la lista: no abrir y cortar el gas (texto de la decisión y de la consecuencia); **Fase 2** transformación (≤ 5 líneas, incluida una de Rosa todavía lúcida); **Fase 3** Rosa-Skull (3 líneas que Rosa dice «por momentos»), y **ventaja opcional**: si el jugador ayudó a Tomás en el capítulo 4 (`unlocked:maestranza_tomas_ayudado`), Paz reconoce a Rosa y la duerme un instante (≤ 6 líneas). Frases de Leo cuando «gana respiro» (3 variantes cortas, solo maullidos descritos o ≤ 8 palabras).
6. **Pantalla de fin del capítulo 5** (texto exacto, tono: «Terminó. O eso dijeron.») y **epílogo «Para Leo»** (amanecer; sin combate): descripción breve de la escena (≤ 10 líneas), diálogo de Isabella y Paz (≤ 8 líneas), las dos variantes del GUION_FINAL §6 (ayudó a Tomás: «Hay alguien a quien le vamos a escribir.»; recogió las tres cintas de Paz del capítulo 4: la voz de Paz de fondo «Isabella, si me escuchas…») y la dedicatoria final «Para Leo». Leo no habla; solo camina hacia la luz, se detiene, gira, maúlla una vez y se aleja.
7. **Enemigos por sala** (tabla `Sala | Enemigos (tipo y estado) | Recursos que aparecen`): usa solo los tipos `infected` (común), `infected_pale` (tumbado), `infected_worker`, `infected_soldier`, `infected_fast`, `infected_heavy`, `infected_burnt`; estados: de pie, tumbado, comiendo, cadáver. Máximo 5 por sala (el atrio y el pasillo técnico, 4), variedad de tipos (no todos comunes), nada junto a las puertas de entrada (a más de 3 m de ellas) y ninguno dentro del vagón. Equilibra: no más de unos 28 en todo el capítulo; la munición y las curas están en los contenedores de la fase 1.
8. **Descripción de los ítems nuevos** de la fase 1 (tabla `ID | Nombre | Descripción de 1 frase`): TODOS los `nos_*` y `map_nos`.
9. **Variante cooperativa** (2 líneas por ala: Isabella e Ignacia en caminos distintos).
10. **Verificación final**: checklist de canon (ver abajo), conteo de documentos/líneas, y confirmación de que ningún ID está fuera de la fase 1.

ERRORES QUE YA COMETISTE (no los repitas)
- Usar ítems o IDs que no existen en la fase 1; inventar mecánicas.
- Definir N1/N2/N3 de otra manera; poner la solución en N1 o N2.
- Documentos que contradicen la línea de tiempo, o que explican el origen de la infección.
- Declarar «subido/terminado» sin dar el hash del commit completo.

CANON (obligatorio)
- Nadie dice «Skull» (usa «el sujeto original», «el del patio» o «la criatura»). El origen de la infección NUNCA se explica. No nombrar a Kiara ni a Nala. No usar cruces rojas ni blancas médicas (usa «rombo» si hace falta un símbolo). Los gatos son inmunes y no se explica por qué; Leo nunca habla de eso.
- Rosa y el jefe final: la lista de los guardados y los documentos solo siembran indicios; NO se afirma que Rosa y la criatura son lo mismo hasta la transformación (fase 2 de la pelea). Isabella no quiere dispararle; Rosa, por momentos, todavía es Rosa.
- Paz no combate ni sigue al jugador. El vagón solo contiene la muestra en un contenedor roto; el «pasajero» ya había salido y no se explica más.

ENTREGA
- Sube `docs/zonas/cap5_centro_nos_textos.md` a una rama NUEVA `chatgpt/P19-cap5-fase2` (no toques `main`) y responde con el hash completo del commit y la URL. Si no puedes subirlo, entrégalo en bloques de código titulados con la ruta (parte 1 de N…); si te quedas sin espacio, corta en una línea limpia y escribe solo CONTINÚA.
- No añadas relleno ni resúmenes motivacionales.

Empieza ahora.
