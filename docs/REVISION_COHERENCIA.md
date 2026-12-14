# Revisión técnica de los capítulos 1 y 2

**Corte:** 2026-12-14  
**Evidencia de auditoría:** CI del commit `b625fe752781d008960c1762b2f4d81e5f670362`.  
**Alcance vigente:** únicamente Capítulo 1 (Estación de Paine) y Capítulo 2 (Las vías). Los capítulos posteriores quedan fuera de esta revisión.

## Criterio

- Los porcentajes son de la auditoría automática de cámara: puntos caminables que quedan tapados, fuera de cuadro o demasiado pequeños.
- No equivalen a una inspección visual de los fondos. Los fondos y cámaras deben confirmarse visualmente antes de mover geometría.
- No se cambian cámaras ni fondos prerenderizados desde esta revisión sin inspección visual y planificación.
- Los sistemas de guardado, inventario, puzzles y llaves no están en alcance.

## Capítulo 1 — Estación de Paine

| Sala | Puntos malos | Desglose | Estado |
|---|---:|---|---|
| Baños | 9,4 % (60/635) | 54 tapados, 6 pequeños | **ALTA** — revisar cámara Cam2 y tabiques/cabinas. |
| Cabina de señales | 1,0 % (6/612) | 6 fuera de cuadro | BAJA — comprobar límites de Cam. |
| Oficina del jefe | 0,2 % (2/809) | 1 tapado, 1 fuera | BAJA. |
| Andén norte | 1,1 % (11/1008) | 7 tapados, 4 fuera; 46 puntos sin zona | MEDIA — revisar cobertura de zonas. |
| Sala de máquinas | 8,7 % (63/727) | 61 tapados, 2 fuera | **ALTA** — revisar cámara Cam2 y oclusores del extremo sur. |
| Pasillo de servicio | 0 % (0/180) | Sin hallazgos automáticos | Revisada por auditoría. |
| Andén sur | 2,2 % (19/862) | 17 tapados, 2 fuera | MEDIA. |
| Bodega | 2,3 % (8/349) | 5 tapados, 3 fuera | MEDIA. |
| Boletería | 0,2 % (1/529) | 1 fuera | BAJA. |
| Sala de espera | 1,1 % (7/634) | 3 tapados, 4 fuera | BAJA. |

## Capítulo 2 — Las vías

| Sala | Puntos malos | Desglose | Estado |
|---|---:|---|---|
| Costado del convoy | 2,1 % (27/1299) | 13 fuera, 14 pequeños | MEDIA. |
| Cuarto de drenaje | 4,4 % (22/505) | 11 tapados, 11 fuera | **ALTA** — revisar Cam1 y su zona de cobertura. |
| Tren descarrilado | 1,9 % (14/730) | 4 tapados, 9 fuera, 1 pequeño | MEDIA. |
| Galpón de carga | 3,8 % (60/1569) | 40 tapados, 20 fuera | MEDIA — próximo umbral crítico. |
| Pasarela del convoy | 0,2 % (2/847) | 2 pequeños | BAJA. |
| Sala de locomotora | 1,5 % (11/713) | 10 tapados, 1 fuera | MEDIA. |
| Casa de cambios | 0,7 % (2/279) | 2 fuera | BAJA. |
| Vía norte | 2,3 % (38/1649) | 30 tapados, 8 fuera | MEDIA. |
| Paso bajo nivel | 0 % (0/689) | Sin hallazgos automáticos | Revisada por auditoría. |
| Interior del vagón | 2,0 % (5/252) | 5 fuera | BAJA. |

### Hallazgo pendiente de corrección

- **Tren descarrilado — PhoneLook:** el celular de Hernán está a 1,2 m del punto caminable más cercano, pero el alcance del interactuable es 1,0 m. Diagnóstico confirmado por la auditoría. No se modificó el generador porque este entorno no puede ejecutar el generador ni regenerar/verificar el `.tscn`; Opus debe aumentar el alcance a 1,3 m, regenerar la escena y agregar una prueba de regresión.

### Colisiones confirmadas

- **Sala de máquinas — escalera de mantenimiento:** la utilería no tenía cuerpo físico. Se añadió un collider en `tools/level_gen/props3.py`, se regeneró la escena y se incorporó una prueba de regresión. La prueba automática de colisiones pasó en CI; queda pendiente validación en Android.

## Pendientes para revisión independiente

1. **Baños:** inspeccionar el fondo y Cam2. La mayor concentración de oclusión aparece en el sector de cabinas, alrededor de X=1,5–4,0 y Z=-2,8 a -2,0.
2. **Sala de máquinas:** inspeccionar Cam2; la concentración de puntos tapados aparece en el extremo sur, alrededor de X=0,5–2,0 y Z=3,2–3,5.
3. **Cuarto de drenaje:** revisar Cam1 en el sector oriental, aproximadamente X=0,0–0,5 y Z=1,2–2,5.
4. **Galpón de carga:** revisar oclusiones del entrepiso, escalera y estiba; 3,8 % de puntos malos queda cerca del umbral global.
5. Revisar las colisiones de muebles y props de cada sala contra su uso real. No agregar colliders por apariencia: comprobar escena, generador y rutas transitables.

## Estado de validación

- La sincronía entre generadores y escenas pasó en CI.
- La importación del proyecto pasó.
- Las pruebas automáticas del workflow principal pasaron.
- La auditoría de cámaras detectó el punto PhoneLook. **Sigue pendiente**: el generador y la escena versionada conservan `reach = 1.0`; el alcance recomendado es 1.3 m, pero no se modificó porque falta regenerar y validar la escena. Los porcentajes de cámara indicados arriba también requieren reevaluación tras sincronizar las tres salas.
- El workflow adicional `Validación de pistola` se activó porque se modificó un archivo de pruebas. Sus pruebas de juego no son el fallo reportado: falló `tools/audit_detail.py --check`, que exige detalle en salas de capítulos 1–5. No se modificaron los mínimos ni se excluyeron salas para ocultar ese resultado.
- No hubo ejecución local de Godot ni prueba física en Redmi 13C.

## Desfase entre generadores y escenas detectado después de la auditoría

Al contrastar directamente las fuentes con las escenas versionadas, confirmé que las estadísticas automáticas anteriores no deben tomarse como resultado definitivo hasta regenerar:

| Sala | Nombres/cámaras del generador | Escena actual |
|---|---|---|
| Baños | Entry, Cubicles, Cistern, Service | Cam1, Cam2 |
| Sala de máquinas | Board, West, South, Entry | Cam1, Cam2 |
| Cuarto de drenaje | West, East | Cam1, Cam2 |

No solo cambian los nombres: también difieren los centros de zonas, posiciones/rotaciones de cámara y FOV. Por tanto, los porcentajes de cámara citados arriba describen las escenas antiguas auditadas, no necesariamente el diseño declarado por los generadores actuales. **Opus debe regenerar estas salas desde sus fuentes y volver a ejecutar la auditoría antes de ajustar cámaras o mover geometría.**

El workflow de sincronización `regenerar_todo.sh` es la validación definitiva. No edité manualmente estas escenas ni inventé una equivalencia entre cámaras.

## Auditoría estática de identidad visual de infectados

La configuración de recursos confirma diferencias entre el rol narrativo y el modelo asignado. No cambié modelos sin inspección visual de los GLB:

| Tipo | Modelo Retro | Modelo Moderno / variantes | Hallazgo |
|---|---|---|---|
| Policía infectado | `infected_worker.glb` | `infected_shirt.glb`, variante `zombie_soldier.glb` | En Retro no tiene modelo policial dedicado; se ve como obrero genérico. |
| Guardavía (Lucho al levantarse) | `zombie_prisoner.glb` | El mismo modelo | Contradice la descripción de guardavía con chaleco naranjo; revisar continuidad entre el moribundo y su versión infectada. |
| Soldado infectado | `infected_burnt.glb` + `helmet=true` | `infected_city.glb`, variante `zombie_soldier.glb` | Confirmar visualmente que el casco y la silueta no parezcan una unidad militar caricaturesca. |
| Bombero infectado | `infected_worker.glb` + `kit=firefighter` | `infected_shirt.glb`, variante `zombie_prisoner.glb` | Revisar que el equipo de bombero se aplique y no termine pareciendo un preso. |

**Recomendación para Opus:** comprobar los modelos en modo Retro (configuración base) y Moderno antes de sustituir recursos. Priorizar un policía claramente identificable y un guardavía con ropa ferroviaria; evitar reutilizar el modelo de preso para roles civiles si la silueta/ropa no coincide.

## Instrucción para Opus

Revisar este informe junto con los generadores y los fondos de las salas marcadas **ALTA**. Confirmar visualmente cada hallazgo antes de proponer cambios de cámara o geometría. Mantener el alcance en capítulos 1 y 2 y no modificar guardado, inventario, puzzles, llaves ni cinemáticas finales.
