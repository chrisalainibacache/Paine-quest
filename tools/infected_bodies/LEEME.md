# Cuerpos de los infectados

Arma los infectados a partir de personas de Microsoft Rocketbox (MIT): deforma la cara, pinta piel, heridas, ropa rota y sangre, y deja el `.glb` importado.

1. `python3 malla.py <tipo>`: malla y sombra de contacto (Blender como módulo de Python, `bpy`).
2. `bash pinta.sh 2048 <tipo>...`: pinta cabeza y cuerpo.
3. `bash exportar.sh <tipo>...`: brazos en T, `.glb`, mapa de huesos y texturas comprimidas.

Qué cuerpo usa cada tipo y qué heridas lleva está en `tipos.py`. Las heridas se escriben en el espacio del obrero (`ref.py`), así caen en el mismo lugar de cualquier cuerpo.
El obrero del hacha tiene sus propios guiones en `obrero/` (antebrazo roído y mordida modelados).
Las rutas (`/home/user/work`, el clon de Rocketbox) son las del computador donde se armaron: hay que cambiarlas.
