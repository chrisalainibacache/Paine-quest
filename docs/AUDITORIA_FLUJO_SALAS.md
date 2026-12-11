# Auditoría de flujo y orientación de salas

Estado: propuesta de auditoría. No modifica escenas ni conexiones todavía.
Rama: `chatgpt/flujo-salas-lineal`.

## Objetivo

Los jugadores reportan que hay demasiadas puertas y que el recorrido se siente como un laberinto. La solución debe aprovechar el trabajo visual ya terminado: **conservar las salas renderizadas, sus cámaras y fondos prerenderizados** siempre que sea viable, y corregir principalmente el orden y las conexiones.

No se propone rehacer las habitaciones ni cambiar sus dimensiones, encuadres o fondos para resolver un problema de navegación.

## Estrategia

Trabajar sobre el grafo de conexiones:
- Reordenar la secuencia de visita de salas existentes.
- Cambiar qué puerta conecta con qué sala cuando mejore la orientación.
- Eliminar conexiones redundantes o puertas que generan bifurcaciones innecesarias.
- Retirar alguna sala solo si la auditoría demuestra que es prescindible y no sostiene puzzles, recursos, narrativa o progresión.
- Mantener ramales opcionales cortos y comprensibles.
- Mantener una ruta principal fácil de reconocer, con exploración secundaria deliberada.

No se fija una cantidad objetivo de puertas ni salas. La métrica es reducir confusión y retrocesos inútiles, no reducir contenido por reducir.

## Auditoría obligatoria antes de modificar

1. Extraer el grafo real de conexiones desde los generadores `tools/level_gen/*.py` y los recursos de zona.
2. Dibujar el recorrido actual de cada capítulo, incluyendo conexiones unidireccionales, puertas bloqueadas, atajos, llaves y banderas.
3. Marcar puertas redundantes, bifurcaciones confusas, retornos largos y cadenas de salas sin decisión significativa.
4. Identificar qué salas son imprescindibles por puzzle, llave, documento, recurso, encuentro, guardado o evento narrativo.
5. Proponer un nuevo orden/conjunto de conexiones usando primero las salas existentes.
6. Presentar antes/después y riesgos; no ejecutar cambios hasta aprobar la propuesta.

## Restricciones técnicas y visuales

- Conservar fondos prerenderizados, cámaras fijas, dimensiones y composición visual.
- No mover paredes, muebles ni elementos renderizados como primera solución.
- No regenerar fondos ni cámaras salvo que un cambio aprobado lo haga estrictamente necesario.
- No editar archivos `.tscn` manualmente: modificar generadores Python y regenerar solo si corresponde.
- No renombrar nodos de ítems/infectados: sus rutas pueden formar parte de claves de guardado.
- Preservar spawns, puertas, llaves, banderas, guardado, puzzles y progresión.
- No tocar el sistema de movimiento aprobado.
- Trabajar en ramas `chatgpt/*`, sin modificar `main` directamente.

## Entregables por capítulo

1. Mapa del grafo actual.
2. Lista de los puntos concretos que desorientan, indicando sala y conexión.
3. Propuesta de recorrido futuro, reutilizando las salas terminadas.
4. Tabla de conexiones que se conservan, cambian, se eliminan o se convierten en atajos.
5. Salas candidatas a retirarse, con justificación funcional y narrativa.
6. Impacto en llaves, puzzles, flags, spawns, guardado y cámaras.
7. Comparación del número de decisiones y retrocesos antes/después.

## Criterios de aceptación

- El jugador identifica la dirección principal sin memorizar un laberinto.
- Las salas secundarias tienen un propósito claro.
- No necesita abrir puertas al azar para encontrar el avance.
- Se conservan las salas, fondos y cámaras ya terminados en la medida de lo posible.
- Ninguna llave, bandera, pickup, documento, puzzle, spawn o punto de guardado queda inaccesible.
- Pruebas automatizadas y recorrido completo en Android confirman el resultado.

## Orden de trabajo

1. Auditar primero el capítulo que más confunde a los jugadores.
2. Presentar grafo actual y propuesta de reordenamiento sin modificar archivos.
3. Aprobar cambios de conexiones antes de considerar retirar una sala.
4. Implementar un capítulo piloto en commits pequeños.
5. Ejecutar pruebas de progresión y revisar con CodeRabbit.
6. Validar el recorrido en Android antes de continuar con otros capítulos.

**Regla central:** las salas ya construidas son un activo. Primero reorganizamos el recorrido; solo retiramos una sala cuando exista una razón clara y se haya comprobado que no rompe contenido.
