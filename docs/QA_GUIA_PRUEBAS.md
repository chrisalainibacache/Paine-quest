# Guía de pruebas en el teléfono (Claude, 2026-11-30)

Reporta cada problema en una línea: **sala · junto a qué puerta/mueble · qué pasó (se pierde la cámara / atraviesa / no abre) · captura**.
Las soluciones salen de los generadores y de `data/puzzles/*.tres` (si un documento de diseño dice otra cosa, vale esto).

## Revisar siempre (todas las salas)
- La cámara no pierde a Isabella (ni en escaleras, balcones y pasarelas: arriba cambia a otra cámara).
- Se puede pasar por las puertas y los muebles de piso (bancas, cajas, carpas, escaleras) frenan a Isabella.
- El MAPA (mochila) muestra «◆ Estás aquí» y las salas conectadas.
- Guardar y cargar a mitad de un puzzle; volver atrás por un atajo; los sellos/alas se pueden hacer en cualquier orden.

## Capítulo 1 — Estación de Paine
- Caja fuerte de la boletería: código **0712** (hora del reloj detenido). Fusibles: baños y oficina → tablero de la sala de máquinas. Casillero **04** del pasillo: llave del portón sur. Palancas de la cabina: orden del diagrama de la oficina.
- Final: portón sur → vía.

## Capítulo 2 — Las vías
- Cuatro pasos en cualquier orden: apagar el incendio (válvulas de la locomotora), energía (fusible en la estiba del galpón de carga → tablero), clavija de señales (gabinete del drenaje, tras bomba y compuerta) y las palancas de la casa de cambios.

## Capítulo 3 — Buin (hub: estación)
- Mapa: archivador de atención de la estación. **Sello A**: carpeta del control, código **2100** (la barrera sube). **Sello B**: llave del galpón en el compartimento del tractor (bodega); habla con Rosa a través de la puerta de la oficina (no abras). **Sello C**: canal → palancas compuerta, desagüe; caseta de bombas → válvulas **retorno, canal, bomba**; gabinete con la batería; instálala en la radio del galpón. La radio exige los tres sellos.

## Capítulo 4 — La Maestranza (hub: patio de herramientas)
- Azul: llave de la oficina (tablero de llaves de la guardia) → archivador (sello) → control **0427** → validar el parte.
- Rojo: llave del control (casillero de la enfermería) → pasillo: abrir control → palancas **ventilación → rejas → cierre**. Tomás (opcional: suero + llave de rejilla del vestuario) da el orden.
- Verde: llave del cajón (taller) → fusible A; manivela + eje (cuarto/fosa) = manija → reja → fusible B; tablero del taller (luz en toda la Maestranza); panel de la fosa (llave del panel) → **desvío → bloqueo**.
- Dos sellos abren el puesto sanitario (Paz); tres, el patio de maniobras (jefe). Para salir: vencerlo y haber hablado con Paz.

## Capítulo 5 — Centro de Nos (hub: atrio)
- A: llave del archivo (tablero de llaves del laboratorio) → ficha 17/08 → código **1708** (archivo) → sello; tubo estéril (laboratorio) → tablero de custodia (sala de muestras) → llave de paso.
- B: llave de frío (casillero 03 de la enfermería) → fusible (cámara fría); pinza y tarjeta (quirófano) → tablero de cierre clínico (cámara fría) → llave de paso. La lista de los guardados (mortuorio) abre la opción «cortar el gas».
- C: llave de celda (galería) → módulo y cinta (control); acoplador (transferencia) + cinta = cinta acoplada → tablero → palancas **aislar → liberar → confirmar** → llave de paso; el precinto del vagón se abre después.
- Atrio: panel con las tres llaves → preaislamiento → sala de aislamiento (jefe final). Al vencerlo: salida → fin → CRÉDITOS.

## Jefes
- Del patio: cúbrete tras los vagones; si embiste contra un vagón queda aturdido (doble daño).
- Final: respiro de Leo cada 20 s; tres palancas de compuerta en el muro este (una vez cada una).
