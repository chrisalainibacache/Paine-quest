# Auditoría de flujo y orientación de salas

Estado: propuesta de auditoría y rediseño gradual. No modifica geometría, puertas ni generadores todavía.
Rama: `chatgpt/flujo-salas-lineal`.

## Problema a resolver

Los jugadores reportan que hay demasiadas puertas y que el recorrido se siente como un laberinto. El objetivo no es reducir el tamaño ni eliminar exploración, sino hacer legible el camino principal y reducir retrocesos confusos.

## Principio de diseño

Cada capítulo debe comunicar con claridad:
- cuál es la ruta principal;
- qué salas son laterales y qué recompensa/propósito tienen;
- cómo volver al punto de referencia;
- qué puertas están bloqueadas y qué falta para abrirlas.

La ruta principal será predominantemente lineal. Las ramas opcionales pueden conservar exploración, recursos, documentos y secretos, pero deben ser cortas, reconocibles y volver a un punto conocido o terminar en una recompensa clara.

## Antes de cambiar niveles: auditoría obligatoria

1. Extraer el grafo real de conexiones desde los generadores `tools/level_gen/*.py` y los recursos de zona.
2. Dibujar por capítulo el recorrido actual, incluyendo puertas unidireccionales, bloqueos por llave/bandera, atajos y retornos.
3. Marcar:
   - puertas que solo producen una cadena de habitaciones sin decisión útil;
   - bifurcaciones que no tienen señalización o landmark;
   - salas que obligan a regresar varias veces por el mismo trayecto;
   - puertas que conectan zonas visualmente parecidas;
   - puertas bloqueadas que no explican qué falta;
   - salas laterales sin recompensa, información o función narrativa.
4. Comparar el grafo con el mapa que ve el jugador y con el orden real de objetivos.
5. Revisar comentarios de jugadores y partidas de prueba, separando confusión real de preferencia personal.

## Dirección propuesta

- Mantener el número de salas inicialmente: primero mejorar conexiones y legibilidad.
- Definir una columna vertebral de avance por capítulo (entrada → referencia/hub pequeño → objetivo → salida).
- Reducir bifurcaciones simultáneas: idealmente una decisión clara por cruce.
- Convertir desvíos secundarios en ramales cortos con retorno claro o recompensa visible.
- Evitar que varias puertas indistinguibles aparezcan juntas sin señalética, iluminación o composición que las diferencie.
- Usar hitos visuales y nombres de salas coherentes para orientar sin llenar la pantalla de flechas.
- Conservar atajos solo cuando ahorren recorrido y se entiendan desde ambos extremos.
- No convertir todos los capítulos en un pasillo recto: mantener exploración y tensión, pero sin navegación opaca.

## Restricciones técnicas y de continuidad

- No editar archivos `.tscn` manualmente: modificar generadores Python y regenerar.
- No renombrar nodos de ítems/infectados existentes: las rutas forman parte de las claves de guardado.
- Si cambia geometría visible en fondos prerenderizados, borrar/regenerar el fondo correspondiente y revisar las cámaras.
- Replanificar y auditar cámaras después de cambios geométricos.
- Mantener spawns, puertas, llaves, banderas, guardado y progresión alcanzables.
- No tocar `main`; cambios por capítulo y en commits pequeños.
- No alterar el sistema de movimiento ya aprobado.

## Entregables de auditoría

Por capítulo:
1. Mapa ASCII del grafo actual.
2. Lista de los 3–5 puntos que más desorientan, con sala y conexión exacta.
3. Propuesta de grafo futuro, conservando las salas siempre que sea viable.
4. Tabla de puertas que se conservan, conectan distinto, se vuelven atajo o se eliminan.
5. Riesgos para guardados, puzzles, cámaras, fondos y pruebas.
6. Comparación de cantidad de decisiones/retrocesos antes y después.

## Criterios de aceptación

- Un jugador nuevo puede identificar la dirección principal sin memorizar un laberinto.
- Las salas opcionales se reconocen como opcionales y tienen un propósito.
- El jugador no necesita abrir puertas al azar para descubrir por dónde avanzar.
- No se rompe ninguna llave, bandera, pickup, documento, puzzle, spawn o punto de guardado.
- Las pruebas de niveles y progresión pasan; la revisión visual confirma cámaras y fondos.
- Se prueba el recorrido completo en Android con un jugador que no conozca el mapa.

## Orden de trabajo

1. Auditar primero el capítulo que los jugadores reportan como más confuso.
2. Presentar el grafo actual y la propuesta sin tocar escenas.
3. Priorizar cambios de conexiones y señalización antes de mover paredes.
4. Implementar un capítulo piloto en esta rama, con cambios pequeños.
5. Validar con pruebas automatizadas y recorrido en teléfono.
6. Repetir solo si el piloto mejora claramente la orientación.

No asumir que «menos puertas» es siempre mejor: la métrica es menos confusión, no un número arbitrario de puertas.
