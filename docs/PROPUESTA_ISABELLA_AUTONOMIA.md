# Isabella: comportamiento autónomo y presencia de Leo

Estado: propuesta técnica para revisión. No modifica código ni animaciones existentes todavía.
Rama: `chatgpt/isabella-autonomia`.

## Objetivo

Añadir pequeños comportamientos contextuales que den vida a Isabella cuando el jugador no le da órdenes. No se modifica el sistema de locomoción: joystick, velocidad, aceleración, frenado, orientación del cuerpo durante el movimiento, colisiones y controles quedan fuera de alcance.

## Hallazgos del código actual

- `actors/player/player.gd` ya usa `Idle` como animación de reposo y mantiene locomoción/acciones en el mismo controlador. La nueva capa debe integrarse sin interferir con `_physics_process`, `play_action`, combate, daño ni bloqueos.
- `actors/companion/leo.gd` ya incluye reposo de Leo (sentarse, echarse, acicalarse), detección y mirada hacia infectados, y pistas escalonadas.
- `actors/companion/leo_look.gd` ya define pelaje gris plomo atigrado mediante materiales y capas.
- `actors/companion/leo_body.gd` ya aplica respiración, movimiento de cola y mirada de cabeza/cuello con límites. No duplicar estos sistemas.
- Leo ya dispone de un sistema de pistas contextuales. No crear un segundo sistema global de pistas ni hacer que comente cada objeto brillante.

## Alcance propuesto

### A. Isabella en reposo

- Activar solo tras un periodo continuo sin movimiento, sin apuntar, sin recargar, sin recibir daño y sin interactuar.
- Variaciones breves y de baja amplitud: cambio leve de peso/postura, relajación de hombros y brazos, respiración o una mirada corta al entorno.
- Volver suavemente a `Idle` al recibir input.
- No reproducir poses de combate, no desplazar el cuerpo, no cambiar la cápsula ni la colisión.
- Priorizar clips ya incluidos en `cony_animations.res`. Si no existe un clip apropiado, evaluar una animación procedural acotada solo tras comprobar los huesos reales del modelo.
- Nunca interrumpir disparo, recarga, daño, muerte, cinemáticas, diálogo, puertas o controles bloqueados.

### B. Miradas de Isabella

- Reaccionar solo a estímulos explícitos y relevantes: infectado cercano, sonido direccional, puerta narrativa u objeto marcado como importante.
- La reacción debe afectar, si el esqueleto lo permite, cuello/cabeza y como máximo parte superior del torso; no rotar el nodo raíz `Model` para simular una mirada.
- Ángulo pequeño, interpolación suave, duración corta y retorno a reposo.
- Prioridad: combate/daño/cinemática > movimiento del jugador > estímulo contextual > idle.
- No girar la cabeza 180/360 grados ni mirar a través de paredes. Comprobar línea de visión o usar un marcador explícito.
- No revelar enemigos fuera de cámara ni entregar información que el personaje no podría percibir.

### C. Leo y sus pistas

- Conservar el pelaje gris plomo atigrado y el sistema actual.
- Revisar si las pistas existentes cubren los objetos brillantes relevantes antes de añadir frases nuevas.
- Las frases de Leo deben ser ocasionales, cortas y ligadas a un marcador concreto, por ejemplo: «Isabella, algo brilla encima de esa mesa».
- No señalar todos los pickups ni sustituir exploración/puzzles por navegación automática.
- Mantener la ayuda escalonada actual y sus banderas de persistencia.

## Exclusiones explícitas

- No tocar joystick, locomoción, velocidades, aceleración, giro corporal ni colisiones de Isabella.
- No rediseñar el modelo de Leo ni cambiar su patrón atigrado.
- No modificar combate, armas, infectados, cámaras fijas ni controles táctiles.
- No añadir diálogos masivos ni pistas universales.
- No modificar salas o progresión en esta rama.

## Verificación y criterios de aceptación

1. Dejar a Isabella quieta: la animación contextual aparece tras una espera y vuelve a reposo al moverla.
2. Apuntar, disparar, recargar, recibir daño, abrir inventario o entrar en diálogo: ninguna animación autónoma interrumpe la acción.
3. Un infectado cercano provoca como máximo una mirada discreta, con giro limitado de cabeza/cuello; nunca una vuelta completa del cuerpo.
4. Un objeto marcado puede provocar una mirada; un objeto no marcado no dispara reacciones.
5. Leo conserva su pelaje plomo atigrado, sus animaciones y las pistas ya existentes.
6. La locomoción debe permanecer idéntica: no cambiar ni un parámetro de movimiento.
7. Ejecutar las pruebas oficiales y revisar el comportamiento en Android antes de integrar.

## Orden de implementación recomendado

1. Auditar los clips y huesos disponibles de Isabella.
2. Diseñar una máquina de estados de animación autónoma aislada de locomoción y acciones.
3. Implementar solo una variación de reposo y probar prioridades/interrupciones.
4. Añadir mirada contextual limitada, con estímulos explícitos.
5. Auditar el sistema de pistas de Leo y añadir únicamente las frases que falten.
6. Someter el cambio a CodeRabbit y pruebas de Godot/Android.

No declarar terminado ni funcional hasta que las pruebas y la comprobación en teléfono estén confirmadas.
