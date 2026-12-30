"""Lo que atravesaba la capucha de Isabella vista de espalda: las correas de la mochila, el pelo y la nuca pintada de pelo.
Quita los triángulos que la capucha tapa enteros y mete hacia adentro las puntas que asomaban por debajo del borde. También pinta de pelo un
pedazo de la nuca que había quedado granate. Nada más del modelo cambia, y el archivo no cambia de tamaño. Correrlo dos veces da lo mismo. Uso: python3 tools/isabella/capucha.py entrada.glb salida.glb"""
import json, struct, sys
import numpy as np

BORDE = 1.433      # altura del borde de la capucha por atrás, en metros
ANCHO = .14        # mitad del ancho de la capucha
TENIDO = 682 / 2048   # desde esa columna de la pintura el pelo ya es rojizo
HOLGURA = .012     # cuánto más adentro que la tela quedan las puntas

datos = bytearray(open(sys.argv[1], 'rb').read())
largo = struct.unpack('<I', datos[12:16])[0]
j, base = json.loads(datos[20:20 + largo]), 28 + largo


def leer(i):
    a = j['accessors'][i]
    tipo, n = {5126: 'f4', 5123: 'u2', 5125: 'u4'}[a['componentType']], {'SCALAR': 1, 'VEC2': 2, 'VEC3': 3}[a['type']]
    v = j['bufferViews'][a['bufferView']]
    assert v.get('byteStride', n * np.dtype(tipo).itemsize) == n * np.dtype(tipo).itemsize
    # una vista: escribir en ella cambia el archivo
    return np.frombuffer(datos, tipo, a['count'] * n, base + v.get('byteOffset', 0) + a.get('byteOffset', 0)).reshape(-1, n)


def pieza(material, dato='POSITION'):
    p = next(p for m in j['meshes'] for p in m['primitives'] if j['materials'][p['material']]['name'] == material)
    return leer(p['attributes'][dato]), leer(p['indices']).reshape(-1, 3)


def quitar(caras, fuera):
    """Los triángulos que sobran quedan al final y sin área."""
    quedan = caras[~fuera].copy()
    caras[:len(quedan)], caras[len(quedan):] = quedan, quedan[-1, 0]
    print('fuera', int(fuera.sum()), 'quedan', len(quedan))


def tela(x, y):
    """Hasta dónde llega hacia atrás la capucha en ese punto."""
    P, I = pieza('isa_torso')
    A, B, C = P[I[:, 0]], P[I[:, 1]], P[I[:, 2]]
    d = (B[:, 0] - A[:, 0]) * (C[:, 1] - A[:, 1]) - (C[:, 0] - A[:, 0]) * (B[:, 1] - A[:, 1])
    with np.errstate(all='ignore'):
        u = ((x - A[:, 0]) * (C[:, 1] - A[:, 1]) - (C[:, 0] - A[:, 0]) * (y - A[:, 1])) / d
        v = ((B[:, 0] - A[:, 0]) * (y - A[:, 1]) - (x - A[:, 0]) * (B[:, 1] - A[:, 1])) / d
        z = (A[:, 2] + u * (B[:, 2] - A[:, 2]) + v * (C[:, 2] - A[:, 2]))[(u >= 0) & (v >= 0) & (u + v <= 1)]
    return z.min() if len(z) else -9.


P, I = pieza('isa_correas')
c = P[I].mean(1)
quitar(I, (c[:, 1] > 1.33) & (c[:, 2] < -.055))
for material in ('isa_pelo', 'isa_cabeza'):
    P, I = pieza(material)
    T = P[I]
    quitar(I, (T[:, :, 1].max(1) < BORDE) & (T[:, :, 2].mean(1) < -.10) & (np.abs(T[:, :, 0].mean(1)) < ANCHO))
    for k in np.unique(I):
        x, y, z = P[k]
        if y < BORDE + .012 and z < -.10 and abs(x) < ANCHO:
            P[k, 2] = max(z, tela(x, min(y, BORDE - .003)) + HOLGURA)
# el lado izquierdo de la nuca tomaba el color de adentro de la boca: usa el mismo pedazo de pintura que el lado derecho
P, I = pieza('isa_cabeza')
U, _ = pieza('isa_cabeza', 'TEXCOORD_0')
usados = np.unique(I)
nuca = usados[(P[usados, 1] < 1.47) & (P[usados, 2] < -.095)]
granate = nuca[(P[nuca, 0] < .001) & (U[nuca, 0] < .235) & (U[nuca, 1] > .65) & (U[nuca, 1] < .87)]
sano = nuca[(P[nuca, 0] > -.001) & (U[nuca, 0] < .235) & (U[nuca, 1] > .19) & (U[nuca, 1] < .41)]
for k in granate:
    U[k] = U[sano[np.abs(P[sano] - P[k] * (-1, 1, 1)).sum(1).argmin()]]
# y en el borde del mismo pedazo quedó una franja gris sin teñir: se corre a donde el pelo ya es rojizo
franja = nuca[(U[nuca, 0] > .30) & (U[nuca, 0] < TENIDO) & (U[nuca, 1] > .78)]
U[franja, 0] = TENIDO
print('repintados', len(granate), 'y', len(franja))
open(sys.argv[2], 'wb').write(datos)
