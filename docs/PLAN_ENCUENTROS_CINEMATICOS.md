# Plan técnico — encuentros cinematográficos y apertura (capítulos 1 y 2)

**Base de trabajo:** rama chatgpt/desarrollo-apk. La versión estable y main quedan fuera de estos cambios.

## Objetivo

Añadir puesta en escena a las conversaciones sin rehacer el sistema de cámaras fijas, el movimiento de Isabella ni los escenarios completos. La implementación se divide en entregas pequeñas para probarlas en la APK de desarrollo.

## 1. Franjas cinematográficas reutilizables

- Crear un controlador reutilizable de letterbox con dos ColorRect negros en un CanvasLayer.
- Entrada y salida suaves (aprox. 0,25 s); proporción constante en Android horizontal.
- Exponer una ruta específica de diálogo cinematográfico, por ejemplo Dialogue.say_cinematic(...). Los diálogos normales, notas, inventario, pistas automáticas de Leo y gritos ambientales no activan las franjas.
- La caja de diálogo debe quedar dentro del área visible entre las franjas y no tapar los rostros.
- **Pausa obligatoria:** reutilizar exactamente el ciclo de pausa de Dialogue: _begin() / _end(), con su contador _depth y restauración de _paused_before. No crear un segundo sistema de pausa ni cambiar get_tree().paused desde el controlador de franjas. Esto detiene IA, física, ataques, proyectiles y temporizadores del mundo durante el diálogo.
- **Animación durante la pausa:** solo los nodos visuales que deban continuar (actor que habla y controlador letterbox/tween) podrán usar PROCESS_MODE_ALWAYS. Guardar y restaurar el process_mode anterior al finalizar, incluso al saltar el diálogo. Nunca poner el infectado, sus hitboxes, IA o lógica de daño en ALWAYS.
- La cinemática de Skull no usa Dialogue: SceneLoader la protege con CinematicGuard.begin/end. Ese guard bloquea controles, activa cinematic_immune en Isabella y deshabilita temporalmente el procesamiento de los nodos del grupo enemies, restaurando sus modos originales al terminar. No reemplazar ni duplicar CinematicGuard para las conversaciones.
- Al cerrar el diálogo: retirar franjas, restaurar los modos de proceso de los actores y liberar la pausa mediante _end(), incluso si el jugador salta la secuencia o se produce un cierre anticipado.
- Añadir pruebas de regresión: durante Dialogue.say_cinematic, el árbol debe quedar pausado, un enemigo no puede moverse ni ejecutar daño, Isabella no pierde salud, el actor visual autorizado sí anima y todos los modos/pausa vuelven exactamente a su estado previo al cerrar o saltar.

## 2. Sistema de encuentros de supervivientes

Ampliar levels/kit/fleeing_survivor.gd o crear un componente hermano pequeño; no duplicar modelos ni bibliotecas de animación.

Estados previstos:
1. WAITING: espera la bandera de una sola ejecución.
2. ARRIVING: entra corriendo por una ruta corta.
3. STOPPING: frena en una marca, gira hacia Isabella y queda a distancia de conversación.
4. TALKING: reproduce una animación de reposo/gesto y Dialogue.say_cinematic.
5. LEAVING: se da vuelta y sale por la puerta asignada; marca la bandera persistente.

Animación:
- Reutilizar el rig UAL y el retargeter que ya usa fleeing_survivor.gd.
- Verificar que el clip Interact disponible en los recursos de animación sea compatible con el rig civil. Si no sirve para un gesto de conversación, usar un gesto procedural breve en el brazo/mano; no crear un AnimationTree nuevo.
- Los gestos deben ser legibles, pero pequeños: una mano levantada para pedir atención, señalar o explicar; sin root motion.
- No agregar colisión al actor ni bloquear rutas de Isabella.

Ubicaciones y continuidad:
- Arturo: platform, antes de que se activen los infectados condicionados por found:pistol; luego conserva su cadáver en track_north.
- Hernán: oficina_jefe, sala sin infectados; luego conserva su rastro/teléfono en derailed_train.
- Muchacha: switch_house, sala segura del capítulo 2; sale hacia underpass. No crear infectados dentro de switch_house; su destino queda sin confirmar.
- Cada escena se reproduce una sola vez y debe respetar los flags de guardado. No convertir los encuentros en misiones ni añadir llaves/puzzles.

## 3. Puertas al salir

- Añadir una salida de puerta específica para NPC, sin cambiar la apertura rápida de puertas del jugador.
- Consultar la cámara activa y comprobar si la hoja de puerta queda dentro del encuadre.
- Si es visible: animar hoja/malla 3D al abrir y cerrar, con los sonidos correspondientes.
- Si no es visible: reproducir solo los sonidos de apertura y cierre.
- Los capítulos 1 y 2 tienen fondos prerenderizados en algunas salas: cualquier hoja animada debe ser una pieza 3D superpuesta y alineada con el marco. Si la geometría o el encuadre cambia, marcar la sala para re-render y auditoría de cámaras; no editar el fondo manualmente.

## 4. Apertura del capítulo 1 y telaraña

- Reducir las líneas iniciales de Leo a una observación: «El tren ya tendría que haber pasado, Isabella. Algo no está bien.»
- Al acercarse al túnel ferroviario, mostrar una telaraña gigantesca y estática sobre la boca del túnel. Leo advierte que no es seguro quedarse y ambas continúan.
- No mostrar araña, criatura ni explicar el origen. No bloquear la ruta jugable ni crear colisión que detenga a Isabella.
- Buscar primero entre los recursos Gemini ya guardados en Dropbox /Paine Quest/Recursos Gemini. No hay un recurso de telaraña registrado actualmente en el repositorio; si el PNG no tiene transparencia limpia, preparar una malla low-poly con planos cruzados y material translúcido, sin luces nuevas.
- Si la cámara fija actual no muestra la boca del túnel, usar un plano/corte de cámara temporal solo durante el descubrimiento y restaurar la cámara de sala; no cambiar las cámaras permanentes sin necesidad.

## 5. Actuación de Fuentes y Rojas

- Extender actors/enemies/dying_survivor.gd con una reacción breve al iniciar el diálogo: levantar la cabeza, orientar la mirada hacia Isabella y mover un brazo/mano.
- Fuentes: gesto de tocar/indicar el pecho y la escopeta.
- Rojas: gesto de levantar el brazo y señalar el Mauser del portaequipaje.
- Mantener respiración, tos, caída de cabeza y transición a infectado actuales.
- No confundirlos: Fuentes es cabo y entrega la escopeta; Rojas es sargento y su arma es el Mauser.

## 6. Pruebas obligatorias

- Dialogue.say_cinematic: franjas aparecen/desaparecen y se restauran aunque el diálogo se salte.
- Confirmar pausa real del SceneTree y que los infectados no procesan ni hacen daño fuera de pantalla durante la escena.
- La animación visual autorizada sigue mientras el árbol está pausado; al terminar vuelve al process_mode anterior.
- Probar también cuando el árbol ya estaba pausado antes de abrir el diálogo: _end() debe respetar _paused_before.
- Los tres encuentros tienen flags de una sola ejecución y sus salas no contienen infectados durante la conversación.
- Las puertas se animan solo cuando están encuadradas; fuera de cámara solo suenan.
- Verificar textos en APK exportada con tools/export_probe.gd.
- Ejecutar GODOT=<ruta> ./tools/run_tests.sh, auditoría de cámaras y prueba manual en Redmi 13C antes de darlo por terminado.

## Orden de implementación

1. Franjas reutilizables + escena inicial de Leo y telaraña.
2. Encuentros de Arturo y Hernán en capítulo 1.
3. Encuentro de la muchacha en capítulo 2.
4. Gestos de Fuentes y Rojas + puertas visibles/sonoras.
5. Auditoría, CodeRabbit y APK de desarrollo para prueba en teléfono.

Cada fase debe quedar en su propia entrega revisable. No se toca locomoción, controles táctiles, velocidades, colisiones de Isabella ni cámaras fijas salvo necesidad demostrada.
