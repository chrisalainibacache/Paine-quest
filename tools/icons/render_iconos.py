"""Uso: python3 tools/icons/render_iconos.py [salida] [tamaño] [muestras] [icono ...]   (sin iconos: todos)"""
import os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from estudio import nueva_escena, guardar
from comida import Comida

ICONOS = {'sushi': lambda: Comida().sushi(), 'handroll': lambda: Comida().handroll()}
try:
    import armeria
    ICONOS.update(armeria.ICONOS)
except ImportError:
    pass

if __name__ == '__main__':
    a = sys.argv[1:]
    salida = a[0] if a else os.path.join(os.path.dirname(__file__), '../../assets/ui/icons')
    tamano, muestras = int(a[1]) if len(a) > 1 else 512, int(a[2]) if len(a) > 2 else 160
    for nombre in a[3:] or ICONOS:
        nueva_escena(muestras, tamano)
        ICONOS[nombre]()
        guardar(os.path.abspath(os.path.join(salida, nombre + '.png')))
        print('icono', nombre, flush=True)
