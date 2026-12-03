"""Luz de red de La Maestranza: se enciende con el sello verde (el tablero del taller), ya que la bandera «maestranza_energia» no existe.
Se importa desde los generadores del capítulo 4 (reemplaza mz.lamps solo dentro de ese proceso; mz.py es compartido)."""
import mz
from mz import *

FLAG = "unlocked:maestranza_sello_verde"


def lamps(k, base=0.9, power=1.3):
    rng = max(k.XR, k.ZR) * 1.5 + 2.0
    k.group("Lights")
    k.light("EmergencyLamp", "Lights", (0.0, k.H - 0.6, 0.0), (1.0, 0.82, 0.6), base, rng)
    k.s.node("PowerLamp", "OmniLight3D", "Lights", position=v3((0.0, k.H - 0.8, 0.0)), light_color=col((1.0, 0.95, 0.85)), light_energy="0.0",
             omni_range=fmt(rng), script=k.s.res("res://levels/kit/flag_light.gd", "Script"), on_energy=fmt(power), required_flag='"%s"' % FLAG)


mz.lamps = lamps
