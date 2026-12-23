"""Sushi y handroll al estilo chileno (salmón, queso crema y palta), como los describe el juego."""
import math, random
from mathutils import Matrix, Vector, Euler
from estudio import *


class Comida:
    def __init__(self):
        self.azar = random.Random(7)
        self.arroz = Mat('Arroz', (0.88, 0.85, 0.77), 0.38, sss=0.35, radio=(0.4, 0.32, 0.22), sss_escala=0.12, barniz=0.25)
        self.nori = Mat('Nori', (0.006, 0.017, 0.008), 0.42, color2=(0.016, 0.034, 0.014), escala=5, relieve=0.5, relieve_escala=6, barniz=0.35, barniz_brusco=0.3)
        self.queso = Mat('Queso', (0.92, 0.89, 0.81), 0.45, sss=0.3, sss_escala=0.2, relieve=0.15, relieve_escala=3)
        self.palta = self._palta()
        self.salmon = self._salmon()

    def _palta(self):
        m = Mat('Palta', (0.55, 0.62, 0.12), 0.32, sss=0.2, sss_escala=0.15, barniz=0.3, relieve=0.1, relieve_escala=5)
        attr = m.n.nodes.new('ShaderNodeAttribute')
        attr.attribute_name = 'canto'
        r = m.n.nodes.new('ShaderNodeValToRGB')
        r.color_ramp.elements[0].color = (0.72, 0.68, 0.17, 1)
        r.color_ramp.elements[1].color = (0.05, 0.13, 0.015, 1)
        for pos, col in ((0.55, (0.47, 0.60, 0.10, 1)), (0.86, (0.20, 0.38, 0.04, 1))):
            r.color_ramp.elements.new(pos).color = col
        m.n.links.new(attr.outputs['Fac'], r.inputs[0])
        m.n.links.new(r.outputs[0], m.b.inputs['Base Color'])
        return m

    def _salmon(self):
        m = Mat('Salmon', (0.90, 0.20, 0.055), 0.28, sss=0.35, radio=(0.6, 0.2, 0.1), sss_escala=0.2, barniz=0.5)
        onda = m.n.nodes.new('ShaderNodeTexWave')
        onda.wave_type, onda.bands_direction = 'BANDS', 'DIAGONAL'
        onda.inputs['Scale'].default_value = 1.15
        onda.inputs['Distortion'].default_value = 1.6
        onda.inputs['Detail Scale'].default_value = 0.8
        m.n.links.new(m.pos, onda.inputs['Vector'])
        c = m.rampa(onda.outputs[0], 0.86, 0.99, (0.80, 0.115, 0.018, 1), (0.95, 0.50, 0.30, 1))
        m.n.links.new(c, m.b.inputs['Base Color'])
        return m

    def grano(self):
        p, c, lados, anillos = [], [], 8, 6
        for k in range(anillos + 1):
            t = math.pi * k / anillos
            for i in range(lados):
                a = 2 * math.pi * i / lados
                p.append((0.33 * -math.cos(t), 0.125 * math.sin(t) ** 0.8 * math.cos(a), 0.115 * math.sin(t) ** 0.8 * math.sin(a)) if 0 < k < anillos else (0.33 * -math.cos(t), 0, 0))
        for k in range(anillos):
            for i in range(lados):
                j = (i + 1) % lados
                c.append((k * lados + i, k * lados + j, (k + 1) * lados + j, (k + 1) * lados + i))
        return objeto('Grano', p, c, self.arroz, True)

    def arroz_en(self, lugares, padre, desorden=0.5):
        """lugares = [(punto, normal)]. Los granos quedan acostados sobre la superficie, algo desordenados."""
        ms = []
        for punto, normal in lugares:
            q = Vector(normal).to_track_quat('Z', 'Y')
            g = Euler((self.azar.gauss(0, desorden), self.azar.gauss(0, desorden * 0.7), self.azar.uniform(0, 6.28)))
            ms.append(Matrix.Translation(Vector(punto)) @ q.to_matrix().to_4x4() @ g.to_matrix().to_4x4() @ Matrix.Scale(self.azar.uniform(0.85, 1.12), 4))
        copias(self.grano(), ms, padre)

    def lamina_palta(self, largo, ancho, grosor, curva, padre, lugar=(0, 0, 0), giro=(0, 0, 0)):
        """Rebanada curva: el borde verde oscuro sale del atributo «canto»."""
        nx, ny = 14, 9
        p, c, canto = [], [], []
        for cara in (1, -1):
            for i in range(nx + 1):
                for j in range(ny + 1):
                    u, v = i / nx * 2 - 1, j / ny * 2 - 1
                    w = ancho / 2 * math.sqrt(max(0.0, 1 - (abs(u) ** 2.6)))
                    x, y = u * largo / 2, v * w
                    filo = max(abs(u) ** 6, abs(v) ** 4)
                    z = cara * grosor / 2 * (1 - filo * 0.8) - curva * (u * u) * largo / 2
                    p.append((x, y, z)); canto.append(max(abs(v), abs(u) ** 3))
        f = (nx + 1) * (ny + 1)
        for s in (0, f):
            for i in range(nx):
                for j in range(ny):
                    a, b = s + i * (ny + 1) + j, s + (i + 1) * (ny + 1) + j
                    c.append((a, b, b + 1, a + 1) if s == 0 else (a, a + 1, b + 1, b))
        for i in range(nx):
            for j in (0, ny):
                a, b = i * (ny + 1) + j, (i + 1) * (ny + 1) + j
                c.append((a, a + f, b + f, b))
        o = objeto('Palta', p, c, self.palta, True, lugar, giro, padre)
        at = o.data.attributes.new('canto', 'FLOAT', 'POINT')
        for i, v in enumerate(canto):
            at.data[i].value = v
        return o

    def relleno(self, g, z, tam=1.12, alto=0.5):
        caja((1.15 * tam, 1.0 * tam, alto), self.salmon, (-0.28 * tam, 0.22 * tam, z), (0, 0, 14), 0.16, g)
        caja((0.62 * tam, 0.95 * tam, alto * 0.9), self.queso, (0.62 * tam, 0.18 * tam, z), (0, 0, -8), 0.12, g)
        self.lamina_palta(1.5 * tam, 0.75 * tam, alto, 0.0, g, (0.08 * tam, -0.62 * tam, z), (0, 0, 6))

    def pieza(self, tipo, lugar, giro=0, radio=1.75, alto=2.3):
        g = grupo(lugar, (0, 0, giro))
        r_arroz = radio - (0.1 if tipo == 'nori' else 0.0)
        torno([(r_arroz * 0.97, 0.05), (r_arroz, 0.2), (r_arroz, alto - 0.35), (r_arroz * 0.93, alto - 0.12)], self.arroz, padre=g)
        lugares = []
        while len(lugares) < 190:
            r = math.sqrt(self.azar.uniform(0.62 ** 2, 1)) * (r_arroz - 0.17)
            a = self.azar.uniform(0, 6.2832)
            lugares.append(((r * math.cos(a), r * math.sin(a), alto - 0.1 + self.azar.uniform(-0.05, 0.05)), (0.15 * math.cos(a), 0.15 * math.sin(a), 1)))
        self.arroz_en(lugares, g, 0.22)
        self.relleno(g, alto - 0.08)
        if tipo == 'nori':
            torno([(radio, 0), (radio + 0.03, 0.1), (radio + 0.03, alto - 0.03), (radio - 0.02, alto + 0.03), (radio - 0.08, alto + 0.03), (radio - 0.1, alto - 0.1)], self.nori, padre=g, lados=56)
        elif tipo == 'palta':
            n = 7
            for i in range(n):
                a = 360 / n * i
                q = grupo((0, 0, alto / 2), (0, 0, a), padre=g)
                self.manto_palta(q, radio, alto, 2 * math.pi / n * 1.35)
        else:
            self.apanado(g, radio, alto)
        return g

    def manto_palta(self, g, radio, alto, arco):
        """Rebanada pegada al costado del roll, montada sobre la siguiente."""
        nx, nz = 14, 10
        p, c, canto = [], [], []
        for i in range(nx + 1):
            for k in range(nz + 1):
                u, v = i / nx * 2 - 1, k / nz * 2 - 1
                r = radio + 0.10 + 0.16 * (u + 1) / 2 - 0.10 * abs(u) ** 5 - 0.12 * abs(v) ** 8
                a = u * arco / 2 + 0.22 * v
                p.append((r * math.cos(a), r * math.sin(a), v * (alto / 2 + 0.03)))
                canto.append((u + 1) / 2 * 0.98)
        for i in range(nx):
            for k in range(nz):
                a, b = i * (nz + 1) + k, (i + 1) * (nz + 1) + k
                c.append((a, b, b + 1, a + 1))
        o = objeto('Manto', p, c, self.palta, True, padre=g)
        s = o.modifiers.new('Grosor', 'SOLIDIFY')
        s.thickness, s.offset = 0.12, -1
        at = o.data.attributes.new('canto', 'FLOAT', 'POINT')
        for i, v in enumerate(canto):
            at.data[i].value = v

    def apanado(self, g, radio, alto):
        base = Mat('Apanado', (0.52, 0.22, 0.045), 0.75, color2=(0.72, 0.38, 0.10), escala=4, relieve=0.8, relieve_escala=9)
        miga = Mat('Miga', (0.70, 0.34, 0.08), 0.7, color2=(0.86, 0.55, 0.20), escala=2, sss=0.15, sss_escala=0.1)
        torno([(radio - 0.05, 0), (radio + 0.05, 0.12), (radio + 0.05, alto - 0.1), (radio - 0.06, alto + 0.02), (radio - 0.2, alto + 0.0), (radio - 0.22, alto - 0.1)], base, padre=g, lados=48)
        p = [(0.17, 0, 0), (-0.13, 0.06, 0.02), (0.02, 0.13, -0.03), (0, -0.1, 0.02), (0.03, 0.02, 0.11), (-0.02, 0.01, -0.09)]
        c = [(0, 2, 4), (2, 1, 4), (1, 3, 4), (3, 0, 4), (2, 0, 5), (1, 2, 5), (3, 1, 5), (0, 3, 5)]
        ms = []
        for _ in range(620):
            a, z = self.azar.uniform(0, 6.2832), self.azar.uniform(0.02, alto + 0.02)
            r = radio + 0.07 + self.azar.uniform(-0.04, 0.07)
            giro = Euler([self.azar.uniform(0, 6.28) for _ in range(3)]).to_matrix().to_4x4()
            ms.append(Matrix.Translation((r * math.cos(a), r * math.sin(a), z)) @ giro @ Matrix.Scale(self.azar.uniform(0.6, 1.35), 4))
        copias(objeto('Miga', p, c, miga), ms, g)

    # --- Iconos ---

    def sushi(self):
        laca = Mat('Laca', (0.010, 0.008, 0.008), 0.22, barniz=0.8, barniz_brusco=0.08)
        rojo = Mat('LacaRoja', (0.42, 0.018, 0.012), 0.3, barniz=0.7, barniz_brusco=0.1)
        caja((12.6, 8.8, 0.5), laca, (0, 0, -0.25), canto=0.2)
        caja((11.8, 8.0, 0.1), rojo, (0, 0, 0.02), canto=0.03)
        for x, y, w, d in ((0, 4.2, 12.6, 0.45), (0, -4.2, 12.6, 0.45), (6.1, 0, 0.45, 8.8), (-6.1, 0, 0.45, 8.8)):
            caja((w, d, 1.15), laca, (x, y, 0.2), canto=0.16)
        self.pieza('palta', (-3.75, 1.75, 0.07), 20)
        self.pieza('palta', (0.05, 1.85, 0.07), 75)
        self.pieza('apanado', (3.8, 1.75, 0.07), -20)
        self.pieza('nori', (-2.6, -1.95, 0.07), 10)
        self.pieza('nori', (1.2, -1.95, 0.07), -35)
        # Jengibre y wasabi
        jen = Mat('Jengibre', (0.93, 0.33, 0.27), 0.35, color2=(0.95, 0.58, 0.42), escala=1.5, sss=0.4, sss_escala=0.2, barniz=0.3)
        for i in range(5):
            a = i * 1.25
            n = 16
            p = [(0, 0, 0.25)] + [((0.95 - 0.08 * i) * math.cos(t) * (1 + 0.12 * math.sin(3 * t + i)), 0.72 * math.sin(t), 0.22 * math.sin(3 * t + i)) for t in [2 * math.pi * k / n for k in range(n)]]
            o = objeto('Jengibre', p, [(0, k + 1, (k + 1) % n + 1) for k in range(n)], jen, True, (4.3 + 0.2 * math.cos(a), -1.5 + 0.25 * math.sin(a), 0.28 + 0.22 * i), (12 * math.sin(a), 14 * math.cos(a), 50 * i), None)
            s = o.modifiers.new('G', 'SOLIDIFY'); s.thickness = 0.09
            o.modifiers.new('S', 'SUBSURF').render_levels = 2
        was = Mat('Wasabi', (0.27, 0.44, 0.08), 0.6, relieve=0.7, relieve_escala=4, sss=0.2, sss_escala=0.1)
        torno([(0.75, 0.07), (0.85, 0.3), (0.62, 0.75), (0.28, 1.0), (0.05, 1.08)], was, (3.95, -3.05, 0))
        encuadrar(con_cantidad=True)

    def handroll(self):
        g = grupo((0, 0, 0), (0, 0, 0))
        alto, boca, punta = 12.0, 3.0, 0.25
        # Cono de nori con la hoja montada: el radio crece un poco al dar la vuelta.
        na, nz = 80, 30
        p, c = [], []
        for i in range(na + 1):
            a = i / na * (2 * math.pi * 1.16) - 2.35
            t = i / na
            borde = alto + 0.9 * math.sin(a * 1.0 + 0.6) * 0.5 - 0.7 * max(0.0, t - 0.86) / 0.14
            for k in range(nz + 1):
                v = k / nz
                r = punta + (boca - punta) * v + 0.16 * t + 0.05 * math.sin(5 * a + 3 * v)
                p.append((r * math.cos(a), r * math.sin(a), v * borde))
        for i in range(na):
            for k in range(nz):
                q, w = i * (nz + 1) + k, (i + 1) * (nz + 1) + k
                c.append((q, w, w + 1, q + 1))
        o = objeto('Hoja', p, c, self.nori, True, padre=g)
        s = o.modifiers.new('G', 'SOLIDIFY'); s.thickness = 0.06
        torno([(0.3, 1), (boca * 0.9, alto - 1.1), (boca * 0.86, alto - 0.5), (boca * 0.5, alto - 0.15), (0.2, alto)], self.arroz, padre=g)
        lugares = []
        for _ in range(430):
            r = math.sqrt(self.azar.uniform(0, 1)) * boca * 0.92
            a = self.azar.uniform(0, 6.2832)
            z = alto - 0.05 - 0.62 * (r / boca) ** 2 + self.azar.uniform(-0.05, 0.12)
            lugares.append(((r * math.cos(a), r * math.sin(a), z), (0.45 * r / boca * math.cos(a), 0.45 * r / boca * math.sin(a), 1)))
        self.arroz_en(lugares, g, 0.35)
        caja((1.35, 1.0, 4.2), self.salmon, (-0.75, 0.75, alto + 0.75), (-8, -12, 25), 0.28, g)
        caja((1.25, 0.95, 3.6), self.salmon, (0.55, 1.15, alto + 0.6), (-12, 10, -20), 0.28, g)
        caja((0.85, 0.85, 3.2), self.queso, (1.45, 0.05, alto + 0.35), (3, 20, 10), 0.2, g)
        for i, (x, y, gz, inc) in enumerate(((-0.95, -0.75, 62, -16), (-0.05, -0.95, 85, -4), (0.85, -0.85, 108, 10))):
            self.lamina_palta(3.7, 1.7, 0.42, 0.10, g, (x, y, alto + 0.75), (90, -90 + inc, gz - 90))
        sesamo = Mat('Sesamo', (0.90, 0.76, 0.48), 0.45)
        p, c = [], []
        semilla = torno([(0.02, -0.16), (0.075, -0.06), (0.07, 0.05), (0.02, 0.15)], sesamo, lados=8)
        ms = []
        for _ in range(38):
            r, a = math.sqrt(self.azar.uniform(0, 1)) * boca * 0.85, self.azar.uniform(0, 6.28)
            ms.append(Matrix.Translation((r * math.cos(a), r * math.sin(a), alto + 0.18 - 0.62 * (r / boca) ** 2)) @ Euler((1.4, 0, self.azar.uniform(0, 6.28))).to_matrix().to_4x4())
        copias(semilla, ms, g)
        # Papel con franja roja
        papel = Mat('Papel', (0.86, 0.84, 0.79), 0.7, relieve=0.12, relieve_escala=2)
        franja = Mat('Franja', (0.55, 0.02, 0.015), 0.6)
        def r_en(z, extra): return punta + (boca - punta) * z / alto + 0.27 + extra
        torno([(0.12, -0.35), (r_en(0, 0), 0.1), (r_en(6.6, 0), 6.6), (r_en(6.6, -0.12), 6.6)], papel, padre=g, lados=64)
        torno([(r_en(4.1, 0), 4.1), (r_en(4.1, 0.02), 4.1), (r_en(5.3, 0.02), 5.3), (r_en(5.3, 0), 5.3)], franja, padre=g, lados=64)
        g.rotation_euler = [math.radians(v) for v in (28, 38, 0)]
        encuadrar(con_cantidad=False)
