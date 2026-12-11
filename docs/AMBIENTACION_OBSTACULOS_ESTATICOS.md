# Ambientación ambiental: telarañas, raíces y vegetación invasiva

Estado: propuesta visual/técnica; sin cambios jugables implementados.
Rama: `chatgpt/ambientacion-obstaculos`.

## Dirección artística

Reforzar la atmósfera survival horror de Paine Quest con obstáculos ambientales grandes, orgánicos y estáticos, sin copiar diseños, escenarios ni recursos protegidos de otras obras. Referencia de tono: survival horror clásico de cámaras fijas; identidad visual propia de Paine Quest.

## Ejemplos

### Acceso al túnel al inicio

Una telaraña gigantesca, densa y envejecida tapa el hoyo del túnel que queda a la izquierda al comenzar. Debe leerse como una barrera física de pared a pared, no como una textura plana sin volumen. Hilos principales gruesos, capas secundarias, polvo y suciedad; evitar detalles caricaturescos.

### Vegetación invasiva

- Raíces gruesas que rompen el suelo.
- Enredaderas que salen de grietas en paredes y techos.
- Raíces que abrazan columnas o invaden rincones.
- Vegetación acumulada en accesos secundarios y zonas derrumbadas.
- Fragmentos de mampostería desplazados alrededor de las grietas para justificar visualmente su origen.

## Comportamiento de juego

Todos estos elementos son ambientación estática:
- No atacan ni causan daño.
- No se recogen ni tienen interacción.
- No activan puzzles ni eventos.
- No se animan como criaturas.
- Si bloquean un paso, una colisión estática debe impedir el tránsito de Isabella.
- La forma de la colisión debe coincidir con la barrera visible; no crear paredes invisibles alejadas del elemento.

## Integración visual y técnica

1. Revisar el encuadre fijo y el fondo prerenderizado de la sala elegida.
2. Determinar si el elemento se integra como prop 3D, malla con material alfa, sprite/overlay o combinación.
3. Mantener perspectiva, escala, iluminación y oclusión coherentes con el fondo.
4. Preferir props locales y reutilizables; no alterar la geometría base de la sala.
5. No reemplazar ni regenerar el fondo prerenderizado como primera opción.
6. Añadir colisión estática solo donde el elemento debe bloquear realmente el paso.
7. Revisar que no tape al personaje, enemigos, puertas, pickups ni puntos de interacción.
8. Controlar transparencia, overdraw y cantidad de polígonos para Android/renderer Compatibility.

## Plan piloto

- Caso 1: telaraña gigante en el hueco del túnel a la izquierda del inicio.
- Caso 2: una raíz/enredadera que emerge de una grieta existente, en una sala donde no interfiera con la ruta.
- Caso 3: un bloqueo vegetal en un acceso secundario, solo si el diseño del recorrido ya establece que esa puerta no debe ser transitable.

No desplegar en todas las salas de una vez. Producir primero un piloto, comparar con el encuadre original y probar en Android.

## Criterios de aceptación

- La barrera se entiende visualmente y bloquea exactamente donde parece hacerlo.
- No altera cámara fija, fondo, dimensiones ni composición de la sala.
- No produce daño ni interacción.
- No oculta información esencial ni crea colisiones invisibles injustas.
- Mantiene rendimiento aceptable en Android.
- CodeRabbit revisa el cambio y el jugador valida el resultado en el teléfono.

## Exclusiones

No añadir arañas enemigas, criaturas, combate, daño, recolección, puzzles ni mecánicas nuevas. La referencia a telaraña significa únicamente un elemento ambiental inmóvil.
