# Candidatos de zombies realistas — revisión aislada

**Estado:** candidatos importados a Dropbox; todavía NO aprobados para sustituir enemigos del juego.  
**Rama:** `chatgpt/zombies-realistas-candidatos`  
**Base:** `main` en el commit `10a0426dc58024cd15efa805ae94b0b3970a452f`.

## Archivos

Ubicación en Dropbox: `/Paine-quest/Assets/Zombies/`

| Archivo | Tamaño | Geometría | Rig | Animaciones |
|---|---:|---:|---|---|
| `zombie-brute.glb` | 3.170.072 bytes | 39.237 vértices / 64.708 triángulos | 1 skin; esqueleto Mixamo | Idle, Walk, Run, Attack, Bite, Hit, Death, Scream |
| `zombie-office-worker.glb` | 3.702.196 bytes | 50.142 vértices / 86.271 triángulos | 1 skin; esqueleto Mixamo | Idle, Walk, Run, Attack, Bite, Hit, Death, Scream |

Datos leídos directamente de los encabezados GLB. Ambos incluyen 1 mesh; el Brute declara 8 materiales y 9 imágenes, y Office Worker declara 12 materiales y 9 imágenes.

### Enlaces Dropbox

- Brute: https://www.dropbox.com/scl/fi/9gsnw0qfefssq5j6upx8r/zombie-brute.glb?rlkey=9eoi87d2pdlzvwy7tnvz0agkd&dl=0
- Office Worker: https://www.dropbox.com/scl/fi/tx16xq7j547aukigmkbog/zombie-office-worker.glb?rlkey=libf8pibpuc4w44lsr0h5qq2f&dl=0

**IMPORTANTE — acceso:** los enlaces actuales son privados (`audience=no_one`), de solo lectura y permiten descarga, pero solo funcionan para personas con acceso directo al Dropbox. No asumir que Claude puede descargarlos. Chris debe abrir cada enlace en Dropbox y cambiar el acceso del vínculo a **Cualquier persona con el enlace / Anyone with the link** (solo lector, descarga permitida), o conectar Dropbox directamente en el entorno de Claude. Después actualizar aquí los enlaces públicos si Dropbox genera otros.

## Encargo para Claude

1. **No modificar `main`.** Trabajar únicamente en esta rama o en una rama de prueba derivada de ella.
2. No reemplazar todavía los infectados existentes ni cambiar escenas, scripts, spawners, colisiones, navegación, cámaras o lógica de combate.
3. Cuando los enlaces sean accesibles, descargar los dos GLB y guardarlos en una carpeta temporal/aislada del proyecto para evaluación. No añadir los GLB al repositorio Git normal ni a LFS sin autorización expresa.
4. Importarlos con Godot **4.7.2**, renderer **Compatibility**, proyecto Android horizontal.
5. Revisar en cada modelo: escala/unidades, orientación frontal, origen/pivote, materiales y texturas, transparencia, rig, retargeting del esqueleto Mixamo, nombres de animaciones, loops, root motion y compatibilidad de las ocho animaciones.
6. Crear una escena de demostración aislada que permita comparar Idle, Walk, Run, Attack, Bite, Hit, Death y Scream. No integrar esa escena al flujo jugable.
7. Comprobar visualmente si realmente se ven más humanos y menos caricaturescos que el pack actual: proporciones, rostro, piel, ropa y silueta. El Brute y el Office Worker son dos arquetipos distintos; no inferir que el pack contiene policía, militares, médicos u otros oficios.
8. Medir el coste real en Android y probar en dispositivo de gama baja (objetivo Redmi 13C). Los 64.708 y 86.271 triángulos por personaje son relativamente altos para tener varios enemigos simultáneos. Evaluar LOD/decimación, resolución y compresión de texturas, materiales compartidos y coste de skinning antes de recomendar uso. No optimizar destructivamente los originales.
9. Entregar informe breve con capturas, problemas de importación, rendimiento observado, ajustes recomendados y decisión **APTO / APTO CON OPTIMIZACIÓN / NO APTO** por modelo.
10. No hacer merge ni cambiar los enemigos actuales hasta que Chris revise el resultado y lo autorice.

## Licencia y procedencia pendientes

Los archivos GLB adjuntos no incluyen en la información disponible una atribución verificable del autor, URL de origen ni licencia. **No asumir CC0 ni permiso comercial.** Antes de distribuir el juego, identificar la fuente original y confirmar por escrito la licencia y las condiciones de uso comercial/redistribución.

## Criterio visual del proyecto

Paine-quest es un survival horror 2.5D de cámaras fijas, estilo Resident Evil clásico. Se busca una apariencia humana, seria y creíble: civiles con vestimenta cotidiana, y cuando corresponda, uniformes policiales o militares reconocibles. Evitar estética cartoon, proporciones exageradas y enemigos visualmente indistinguibles. La evaluación debe respetar la identidad visual y el presupuesto de rendimiento Android.
