"""Municiones y armas. El fusil, la escopeta, el rifle y las armas pesadas usan los modelos del juego; la pistola, el Mauser y las
municiones se arman aquí a medida real (cm)."""
import math, os, random
import bpy
from mathutils import Matrix, Vector
from estudio import *

RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), '../..'))
LUZ_ARMAS = 0.6      # son oscuras y el casillero también
LETRA = os.path.join(RAIZ, 'assets/fonts/JosefinSans.ttf')


def materiales():
    return {
        'laton': Mat('Laton', (0.78, 0.47, 0.13), 0.24, 1.0, color2=(0.62, 0.34, 0.08), escala=1.2),
        'cobre': Mat('Cobre', (0.62, 0.23, 0.095), 0.26, 1.0, color2=(0.50, 0.17, 0.07), escala=1.5),
        'acero': Mat('Acero', (0.085, 0.092, 0.108), 0.27, 1.0, relieve=0.04, relieve_escala=9, bisel=0.05, desgaste=((0.45, 0.45, 0.46), 0.05, 0.35)),
        'acero_claro': Mat('AceroClaro', (0.30, 0.305, 0.315), 0.26, 1.0, relieve=0.04, relieve_escala=9, bisel=0.05),
        'negro': Mat('Negro', (0.016, 0.016, 0.018), 0.42, relieve=0.12, relieve_escala=22, bisel=0.05),
        'hueco': Mat('Hueco', (0.004, 0.004, 0.005), 0.8),
        'madera': Mat('Madera', (0.17, 0.045, 0.006), 0.48, color2=(0.075, 0.018, 0.003), escala=1.4, contraste=0.8, barniz=0.12, barniz_brusco=0.25),
        'oliva': Mat('Oliva', (0.105, 0.125, 0.038), 0.5, color2=(0.075, 0.09, 0.03), escala=0.6, relieve=0.08, relieve_escala=5, desgaste=((0.30, 0.28, 0.23), 0.09, 0.8)),
        'amarillo': Mat('Amarillo', (0.86, 0.55, 0.05), 0.6),
        'carton_rojo': Mat('CartonRojo', (0.52, 0.020, 0.014), 0.55, color2=(0.42, 0.014, 0.010), escala=0.8, relieve=0.05, relieve_escala=6),
        'placa': Mat('Placa', (0.72, 0.42, 0.045), 0.5, color2=(0.62, 0.34, 0.03), escala=0.9, desgaste=((0.35, 0.3, 0.2), 0.05, 0.5)),
        'tinta': Mat('Tinta', (0.018, 0.014, 0.012), 0.6),
        'crema': Mat('Crema', (0.86, 0.79, 0.62), 0.65),
        'plastico_rojo': Mat('PlasticoRojo', (0.62, 0.020, 0.012), 0.3, sss=0.15, sss_escala=0.2, barniz=0.4),
    }


# --- Cartuchos -----------------------------------------------------------------------------------------------------------

def bala_9mm(m, lugar, giro=(0, 0, 0), padre=None):
    g = grupo(lugar, giro, padre=padre)
    torno([(0.44, 0), (0.497, 0.04), (0.497, 0.12), (0.42, 0.15), (0.42, 0.22), (0.495, 0.32), (0.485, 1.91), (0.45, 1.915)], m['laton'], padre=g)
    torno([(0.452, 1.85), (0.452, 2.1), (0.43, 2.35), (0.37, 2.6), (0.26, 2.82), (0.12, 2.95), (0.02, 2.98)], m['cobre'], padre=g)
    torno([(0.18, -0.01), (0.22, 0.02)], m['cobre'], padre=g)
    return g


def bala_fusil(m, lugar, giro=(0, 0, 0), padre=None):
    g = grupo(lugar, giro, padre=padre)
    torno([(0.52, 0), (0.57, 0.04), (0.57, 0.14), (0.48, 0.18), (0.48, 0.28), (0.565, 0.4), (0.51, 3.05), (0.435, 3.4), (0.43, 3.85), (0.40, 3.86)], m['laton'], padre=g)
    torno([(0.395, 3.8), (0.395, 4.25), (0.355, 4.7), (0.27, 5.15), (0.15, 5.5), (0.03, 5.68)], m['cobre'], padre=g)
    return g


def cartucho(m, lugar, giro=(0, 0, 0), padre=None):
    g = grupo(lugar, giro, padre=padre)
    torno([(1.02, 0), (1.11, 0.04), (1.11, 0.16), (1.02, 0.2), (1.025, 1.55), (0.99, 1.6)], m['laton'], padre=g)
    torno([(1.0, 1.5), (1.005, 6.1), (0.97, 6.35), (0.80, 6.46), (0.62, 6.34), (0.1, 6.2)], m['plastico_rojo'], padre=g, lados=48)
    for i in range(6):     # pliegues de la boca
        caja((0.72, 0.07, 0.07), m['plastico_rojo'], (0.42 * math.cos(i * math.pi / 3), 0.42 * math.sin(i * math.pi / 3), 6.36), (0, 0, i * 60), 0.02, g)
    for i in range(20):    # estrías
        a = i * math.pi / 10
        caja((0.05, 0.09, 3.6), m['plastico_rojo'], (1.0 * math.cos(a), 1.0 * math.sin(a), 3.7), (0, 0, math.degrees(a)), 0, g)
    return g


# --- Cajas ---------------------------------------------------------------------------------------------------------------

def lata(m, x, y, z, frase, placa, tapa=True):
    """Caja metálica de munición, abierta, con la placa del color que tiene en el suelo del juego."""
    e = 0.18
    caja((x, y, e), m['oliva'], (0, 0, e / 2), canto=0.05)
    for lado in (1, -1):
        caja((x, e, z), m['oliva'], (0, lado * (y - e) / 2, z / 2), canto=0.06)
        caja((e, y - 2 * e, z), m['oliva'], (lado * (x - e) / 2, 0, z / 2), canto=0.06)
        caja((x + 0.22, 0.22, 0.3), m['oliva'], (0, lado * (y / 2 + 0.02), z - 0.2), canto=0.07)
        caja((0.22, y + 0.22, 0.3), m['oliva'], (lado * (x / 2 + 0.02), 0, z - 0.2), canto=0.07)
    caja((x - 0.5, y - 0.5, 0.05), m['hueco'], (0, 0, e + 0.05), canto=0)
    for i in (-1, 1):       # nervios de la chapa
        caja((x * 0.92, 0.1, 0.12), m['oliva'], (0, -y / 2 - 0.02, z * (0.16 if i < 0 else 0.80)), canto=0.04)
    caja((x * 0.74, 0.06, z * 0.58), placa, (0, -y / 2 - 0.03, z * 0.46), canto=0.02)
    texto(frase, z * 0.50, m['tinta'], (0, -y / 2 - 0.07, z * 0.45), fuente=LETRA)
    if tapa:
        g = grupo((0, y / 2 + 0.05, z), (112, 0, 0))
        caja((x + 0.25, y + 0.2, 0.18), m['oliva'], (0, -y / 2 - 0.1, 0.1), canto=0.06, padre=g)
        for lado in (1, -1):
            caja((0.16, y + 0.2, 0.5), m['oliva'], (lado * (x / 2 + 0.05), -y / 2 - 0.1, -0.1), canto=0.05, padre=g)
        caja((x + 0.25, 0.16, 0.5), m['oliva'], (0, -y - 0.12, -0.1), canto=0.05, padre=g)


def carton(m, color, x, y, z, solapa):
    """Cajita de cartón abierta por arriba, con la solapa hacia atrás."""
    e = 0.14
    for lado in (1, -1):
        caja((x, e, z), color, (0, lado * y / 2, z / 2), canto=0.03)
        caja((e, y, z), color, (lado * x / 2, 0, z / 2), canto=0.03)
    caja((x - 0.3, y - 0.3, 0.05), m['hueco'], (0, 0, 0.1), canto=0)
    s = math.radians(32)
    caja((x, 0.1, solapa), color, (0, y / 2 + math.sin(s) * solapa / 2, z + math.cos(s) * solapa / 2), (-32, 0, 0), 0.03)


def ammo_9mm():
    m = materiales()
    lata(m, 6.8, 4.3, 3.0, '9 mm', m['placa'])
    for i in range(5):
        for j in range(3):
            bala_9mm(m, (-2.5 + i * 1.25, -1.25 + j * 1.25, 0.95))
    bala_9mm(m, (-4.3, -3.7, 0.5), (90, 0, 82))
    bala_9mm(m, (-5.3, 0.4, 0.5), (90, 0, -4))
    encuadrar(con_cantidad=True)


def ammo_rifle():
    m = materiales()
    lata(m, 8.4, 4.0, 2.7, '7,62', m['crema'], tapa=False)
    for i in range(5):
        for j in range(2):
            bala_fusil(m, (-3.2 + i * 1.6, -0.8 + j * 1.6, 0.3))
    bala_fusil(m, (-0.7, -3.5, 0.57), (90, 0, -92))
    bala_fusil(m, (-1.9, -4.8, 0.57), (90, 0, -100))
    encuadrar(con_cantidad=True)


def ammo_shells():
    m = materiales()
    x, y, z = 9.6, 5.2, 3.9
    carton(m, m['carton_rojo'], x, y, z, 2.6)
    caja((x * 0.86, 0.04, z * 0.56), m['crema'], (0, -y / 2 - 0.075, z * 0.46), canto=0)
    texto('CAL. 12', z * 0.40, m['tinta'], (0, -y / 2 - 0.1, z * 0.44), fuente=LETRA)
    for i in range(4):
        for j in range(2):
            cartucho(m, (-3.5 + i * 2.33, -1.2 + j * 2.4, 0.15))
    cartucho(m, (-6.4, 2.3, 1.1), (90, 0, 0))
    cartucho(m, (-7.6, -5.5, 1.1), (90, 0, 83))
    encuadrar(con_cantidad=True)


def ammo_grenades():
    m = materiales()
    for x, y in ((-4.6, 0.6), (0, 0), (4.6, -0.6)):
        g = grupo((x, y, 0))
        torno([(2.0, 0), (2.12, 0.08), (2.12, 0.35), (2.0, 0.45), (2.0, 4.5), (1.95, 4.6)], m['laton'], padre=g, lados=56)
        torno([(1.98, 4.4), (2.02, 4.55), (2.02, 5.3), (1.98, 5.4)], m['amarillo'], padre=g, lados=56)
        torno([(1.96, 5.3), (1.98, 6.0), (1.9, 7.4), (1.62, 8.7), (1.1, 9.6), (0.5, 9.95), (0.05, 10.0)], m['oliva'], padre=g, lados=56)
    encuadrar(con_cantidad=True)


def ammo_rockets():
    m = materiales()
    g = grupo()
    torno([(0.2, 21.0), (0.35, 20.7), (0.6, 19.6), (0.75, 19.4), (1.9, 15.2), (2.1, 14.2), (2.1, 13.2)][::-1], m['oliva'], padre=g, lados=56)
    torno([(2.12, 12.4), (2.14, 12.5), (2.14, 13.1), (2.12, 13.2)], m['amarillo'], padre=g, lados=56)
    torno([(1.2, 0), (1.3, 0.1), (1.3, 2.5), (1.45, 3.2), (1.45, 10.6), (2.1, 12.0), (2.1, 12.5)], m['oliva'], padre=g, lados=56)
    torno([(0.9, -0.5), (1.1, -0.4), (1.1, 0.1)], m['acero_claro'], padre=g)
    for i in range(4):
        q = grupo((0, 0, 0), (0, 0, 45 + 90 * i), padre=g)
        perfil([(1.2, 0.3), (3.7, -0.4), (3.7, 1.8), (1.2, 4.2)], 0.14, m['acero_claro'], padre=q, canto=0.04)
    de_perfil(g, 'Z', 'Y')
    encuadrar(con_cantidad=True)


# --- Armas ---------------------------------------------------------------------------------------------------------------

def de_perfil(g, canon='X', arriba='Z', giro=26, asomo=24, desde_arriba=14):
    """Pone el arma de costado frente a la cámara, con la boca hacia arriba a la derecha."""
    ejes = {'X': Vector((1, 0, 0)), 'Y': Vector((0, 1, 0)), 'Z': Vector((0, 0, 1)), '-Y': Vector((0, -1, 0))}
    c, a = ejes[canon], ejes[arriba]
    base = Matrix((c, a, c.cross(a))).to_4x4()                    # arma -> pantalla: cañón a la derecha, arriba arriba
    r = Matrix.Rotation(math.radians(giro), 4, 'Z') @ Matrix.Rotation(math.radians(desde_arriba), 4, 'X') @ Matrix.Rotation(math.radians(asomo), 4, 'Y')
    encuadrar()
    q = bpy.context.scene.camera.rotation_euler.to_matrix().to_4x4()
    g.matrix_world = q @ r @ base @ Matrix.Diagonal((*g.scale, 1))
    bpy.context.view_layer.update()


def arma(archivo, cambios=None):
    """Modelo del juego, a 15 cm de largo para que todas reciban la misma luz."""
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(RAIZ, 'assets/weapons', archivo))
    nuevos = [o for o in bpy.data.objects if o not in antes]
    g = grupo()
    largo = 0
    bpy.context.view_layer.update()
    for o in nuevos:
        if o.type == 'MESH':
            largo = max(largo, max((o.matrix_world @ Vector(v)).y for v in o.bound_box) - min((o.matrix_world @ Vector(v)).y for v in o.bound_box))
            for s in o.material_slots:
                clave = s.material.name.split('.')[0] if s.material else ''
                if cambios and clave in cambios:
                    s.material = cambios[clave].m
        if o.parent is None:
            o.parent = g
    g.scale = (15 / max(largo, 0.01),) * 3
    return g


def assault_rifle():
    m = materiales()
    de_perfil(arma('assault_rifle.glb', {'Black': m['negro'], 'DarkMetal': m['negro'], 'Metal': m['acero'], 'DarkWood': m['madera']}), '-Y', 'Z')
    encuadrar(luz=LUZ_ARMAS)


def shotgun():
    materiales()
    de_perfil(arma('shotgun.glb'), '-Y', 'Z')
    encuadrar(luz=LUZ_ARMAS)


def sniper_rifle():
    m = materiales()
    de_perfil(arma('sniper_rifle.glb', {'Green': m['oliva'], 'Black': m['negro'], 'DarkMetal': m['acero'], 'Grey': m['acero_claro']}), '-Y', 'Z')
    encuadrar(luz=LUZ_ARMAS)


def grenade_launcher():
    de_perfil(arma('grenade_launcher.glb'), '-Y', 'Z')
    encuadrar(luz=LUZ_ARMAS)


def bazooka():
    de_perfil(arma('bazooka.glb'), '-Y', 'Z')
    encuadrar(luz=LUZ_ARMAS)


def pistol():
    """Pistola de servicio de 9 mm, la de don Héctor."""
    m = materiales()
    g = grupo()
    a, n, h, c = m['acero'], m['negro'], m['hueco'], m['acero_claro']
    # Corredera
    perfil([(0, 10.0), (0.25, 9.6), (17.9, 9.6), (18.3, 9.95), (18.3, 11.55), (17.8, 12.1), (0.5, 12.1), (0, 11.6)], 2.5, a, padre=g, canto=0.28)
    for i in range(8):
        for y in (1.25, -1.25):
            caja((0.16, 0.10, 1.75), h, (0.75 + i * 0.36, y, 10.85), (0, 10, 0), 0, g)
    caja((3.1, 2.56, 1.0), h, (10.4, -0.02, 11.75), canto=0.1, padre=g)
    caja((3.0, 1.7, 0.7), c, (10.4, 0, 11.7), canto=0.15, padre=g)
    torno([(0.72, 0), (0.78, 0.05), (0.78, 0.55)], c, (18.15, 0, 10.95), (0, 90, 0), padre=g)
    torno([(0.47, 0), (0.47, 0.06)], h, (18.7, 0, 10.95), (0, 90, 0), padre=g)
    torno([(0.42, 0), (0.42, 0.25)], a, (18.2, 0, 9.75), (0, 90, 0), padre=g)
    caja((0.75, 0.45, 0.55), n, (17.0, 0, 12.3), canto=0.08, padre=g)
    caja((0.9, 1.9, 0.6), n, (1.1, 0, 12.3), canto=0.1, padre=g)
    caja((0.95, 0.5, 0.5), h, (1.1, 0, 12.5), canto=0, padre=g)
    # Armazón con riel, guardamonte y empuñadura
    perfil([(0.2, 9.55), (17.4, 9.55), (17.4, 8.6), (16.9, 8.0), (11.2, 8.0), (10.4, 7.7), (5.2, 7.6), (4.7, 7.2), (3.5, 0.6), (-1.6, 0.6), (-0.2, 6.6), (-1.3, 8.3), (-1.0, 9.2)], 2.3, n, padre=g, canto=0.3)
    for i in range(3):
        caja((0.35, 2.34, 0.3), h, (13.2 + i * 1.1, 0, 7.98), canto=0, padre=g)
    aro = [(10.9, 8.1), (11.0, 5.6), (10.2, 4.75), (6.0, 4.6), (4.2, 5.2), (4.6, 7.7)]
    dentro = [(5.4, 7.6), (5.0, 5.7), (6.3, 5.25), (9.9, 5.35), (10.35, 5.9), (10.3, 8.1)]
    perfil(aro + dentro, 1.1, n, padre=g, canto=0.12)
    perfil([(7.0, 7.9), (7.9, 7.9), (7.75, 6.9), (8.3, 5.85), (7.75, 5.75), (6.95, 6.7)], 0.65, a, padre=g, canto=0.12)
    # Cachas de madera con tornillo y picado
    for y in (1.18, -1.18):
        perfil([(0.35, 7.0), (4.05, 6.9), (3.05, 1.35), (-0.85, 1.35)], 0.3, m['madera'], (0, y, 0), padre=g, canto=0.12)
        torno([(0.3, 0), (0.3, 0.1)], c, (1.5, y * 1.12, 4.2), (90, 0, 0), padre=g, lados=20)
    caja((5.4, 2.0, 0.55), n, (0.95, 0, 0.35), canto=0.15, padre=g)
    # Palancas y martillo
    caja((2.4, 0.3, 0.45), a, (7.2, -1.25, 9.1), (0, -4, 0), 0.1, g)
    torno([(0.42, 0), (0.42, 0.2)], a, (12.2, -1.12, 8.9), (90, 0, 0), padre=g, lados=24)
    torno([(0.35, 0), (0.35, 0.25)], a, (5.0, -1.12, 7.4), (90, 0, 0), padre=g, lados=24)
    perfil([(-0.2, 9.6), (-0.9, 9.9), (-1.5, 11.0), (-1.0, 11.35), (-0.2, 10.9)], 0.7, a, padre=g, canto=0.12)
    g.scale = (0.8,) * 3
    de_perfil(g, 'X', 'Z')
    encuadrar(luz=LUZ_ARMAS)


def mauser():
    """Pistola antigua con el cargador delante del gatillo y mango de escoba."""
    m = materiales()
    g = grupo()
    a, c, h = m['acero'], m['acero_claro'], m['hueco']
    # Cañón escalonado
    torno([(1.0, 0), (1.0, 1.4), (0.78, 1.9), (0.72, 4.0), (0.62, 10.5), (0.66, 11.4), (0.66, 11.9), (0.55, 12.0)], a, (12.6, 0, 9.0), (0, 90, 0), padre=g)
    torno([(0.33, 0), (0.33, 0.05)], h, (24.6, 0, 9.0), (0, 90, 0), padre=g)
    perfil([(23.2, 9.55), (24.2, 9.55), (24.0, 10.5), (23.7, 10.5)], 0.3, a, padre=g, canto=0.04)
    # Cajón de mecanismos
    perfil([(0, 7.0), (0.3, 9.9), (6.4, 9.9), (6.8, 10.1), (12.7, 10.1), (12.9, 8.0), (12.6, 7.2), (12.4, 3.0), (8.3, 3.0), (8.3, 6.2), (1.6, 6.2)], 2.2, a, padre=g, canto=0.16)
    caja((4.6, 2.24, 1.6), a, (3.4, 0, 8.4), canto=0.12, padre=g)
    caja((3.1, 2.3, 0.75), h, (3.5, 0, 8.55), canto=0.1, padre=g)
    caja((3.0, 2.28, 0.5), c, (3.5, 0, 8.5), canto=0.1, padre=g)
    caja((3.2, 2.26, 2.6), a, (10.35, 0, 5.0), canto=0.18, padre=g)
    caja((4.4, 2.1, 0.45), c, (10.35, 0, 2.85), canto=0.1, padre=g)
    # Alza y cerrojo
    perfil([(7.2, 10.1), (12.0, 10.1), (11.8, 10.45), (8.0, 10.9), (7.2, 10.9)], 1.0, c, padre=g, canto=0.08)
    caja((1.0, 2.5, 0.7), c, (0.8, 0, 9.35), canto=0.12, padre=g)
    torno([(0.35, 0), (0.75, 0.1), (0.75, 0.55), (0.35, 0.65)], c, (-1.0, 0.32, 9.0), (90, 0, 0), padre=g)
    caja((1.0, 0.6, 1.0), c, (-0.3, 0, 8.3), (0, 30, 0), 0.1, g)
    # Guardamonte y gatillo
    aro = [(8.6, 6.4), (8.7, 4.6), (7.8, 3.75), (5.4, 3.8), (4.4, 4.8), (4.3, 6.4)]
    dentro = [(4.75, 6.4), (4.85, 5.0), (5.6, 4.25), (7.6, 4.2), (8.2, 4.8), (8.15, 6.4)]
    perfil(aro + dentro, 0.8, a, padre=g, canto=0.1)
    perfil([(6.0, 6.4), (6.9, 6.4), (6.7, 5.5), (7.1, 4.7), (6.7, 4.6), (6.0, 5.5)], 0.45, c, padre=g, canto=0.08)
    # Mango de escoba con ranuras
    mango = grupo((2.1, 0, 6.6), (0, 14, 0), padre=g)
    torno([(1.15, -8.6), (1.62, -8.2), (1.72, -7.2), (1.45, -4.5), (1.15, -1.5), (1.05, 0.2)], m['madera'], padre=mango, lados=44)
    for i in range(15):
        z = -7.3 + i * 0.46
        r = 1.72 - (z + 7.2) * (0.27 / 2.7 if z < -4.5 else 0.30 / 3.0) + 0.03
        torno([(1.0, -0.07), (r, -0.05), (r, 0.05), (1.0, 0.07)], h, (0, 0, z), padre=mango, lados=44)
    torno([(0.35, -8.9), (0.8, -8.85), (0.9, -8.5)], a, padre=mango, lados=28)
    g.scale = (0.62,) * 3
    de_perfil(g, 'X', 'Z')
    encuadrar(luz=LUZ_ARMAS)


ICONOS = {f.__name__: f for f in (ammo_9mm, ammo_rifle, ammo_shells, ammo_grenades, ammo_rockets, pistol, mauser, shotgun, assault_rifle, sniper_rifle, grenade_launcher, bazooka)}
