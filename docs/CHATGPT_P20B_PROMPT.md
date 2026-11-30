# Prompt para ChatGPT — P20b: pruebas de cámara y puertas (urgente)

Pégalo en la MISMA conversación del P20 (o en una nueva). Claude está corrigiendo el motor (cámaras que pierden a Isabella y puertas que no se distinguen); tú preparas la parte de pruebas y documentación.

---

CONTEXTO
Chris detectó dos problemas graves en el juego: (1) la cámara fija a veces pierde a Isabella (muros, entrepisos o escaleras la tapan, o queda fuera del cuadro); (2) las puertas no se distinguen de los muros. Claude lo corrige en el código (planificador de cámaras con pisos elevados y una baliza luminosa en cada puerta). NO toques código ni escenas.

TAREA (rama `chatgpt/P20-cierre`, un commit por archivo, hash completo al terminar)
1. En `docs/QA_GUIA_PRUEBAS.md` (si ya existe, añade; si no, créalo) agrega la sección **«Prueba de cámara y puertas (por sala)»**: una tabla `Sala | Cómo entrar | Qué recorrer | ¿Se pierde la cámara? (sí/no) | ¿Se ve la puerta de salida? (sí/no) | Nota`. Incluye TODAS las salas de los capítulos 1 a 5 (nombres en `docs/zonas/cap1_estacion.md` … `cap5_centro_nos.md`). En «Qué recorrer», para cada sala con entrepiso, balcón, pasarela o escalera, indica «subir por la escalera, caminar por arriba hasta cada borde y bajar».
2. Un apartado **«Cómo reportar un problema de cámara»** de 6 líneas para que Chris, desde el teléfono, mande: nombre de la sala, en qué punto estaba (junto a qué puerta o mueble), qué pasó (se pierde / queda tapada / muy lejos / muy chica) y una captura. Incluye una plantilla de una línea.
3. Un apartado **«Puertas»**: qué debe ver el jugador al entrar a una sala (un halo de luz ámbar suave con un anillo en el piso en cada puerta; rojizo si está trancada) y una lista de verificación: «¿cuento todas las puertas de la sala?», «¿distingo una puerta trancada de una abierta?».
No inventes comportamientos del juego que no estén en el repositorio; si dudas, escribe «no verificado».
