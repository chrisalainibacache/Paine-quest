#!/usr/bin/env python3
"""Impactos de bala en carne (hit_*, head_*): síntesis pura con numpy, sin bancos de terceros (sin licencias).
Cada muestra mezcla capas: thump grave con barrido de tono (el peso del cuerpo), cuerpo de carne (ruido en banda grave
con ataque suave, no una palmada), definición corta, chapoteo húmedo (burbujas y reventones) y, en la cabeza, el
chasquido de hueso/cartílago más el hueco del cráneo. Tres clases de arma por familia: pistol (seca y corta),
light (subfusil/fusil: rápida y ligera), heavy (escopeta: grave y pesada). 5 variantes por tipo.
Contrato de nombres: hit_<clase>_N.ogg (cuerpo) y head_<clase>_N.ogg (cabeza), ver WeaponData.impact.
Uso: python3 tools/audio/build_impacts.py   (también lo llama build_foley.py). Mono, 22,05 kHz, Vorbis.
Desde el servidor no se puede oír: validar con `python3 tools/audio/build_impacts.py --report` y aprobar en el teléfono."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shots as S

R = S.RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx")
VARIANTS = 5

# dur: duración total; f0/f1: barrido del thump (Hz); sweep/decay: constantes de tiempo (s);
# thump/body/slap/splat/rumble: ganancias de cada capa; band: banda del cuerpo de carne; peak: nivel pico final (dB).
CLASSES = {
    "pistol": dict(dur=0.24, f0=190, f1=90, sweep=0.030, decay=0.045, thump=0.55, band=(150, 1000), body_tau=0.045, body=1.3,
                   slap=0.30, splat=0.30, pops=5, rumble=0.0, peak=-6.0),
    "light": dict(dur=0.17, f0=240, f1=120, sweep=0.020, decay=0.030, thump=0.40, band=(200, 1250), body_tau=0.030, body=1.2,
                  slap=0.34, splat=0.24, pops=4, rumble=0.0, peak=-7.5),
    "heavy": dict(dur=0.40, f0=140, f1=58, sweep=0.050, decay=0.100, thump=0.75, band=(100, 800), body_tau=0.085, body=1.35,
                  slap=0.26, splat=0.46, pops=9, rumble=0.35, peak=-3.5),
}


def shape_filter(x: np.ndarray, lo: float, hi: float) -> np.ndarray:
    """Pasa banda de fase cero con pendientes suaves (sin zumbidos de ventana)."""
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1 / R)[1:]
    gain = np.ones(len(spec))
    gain[1:] = 1 / np.sqrt(1 + (lo / f) ** 4) / np.sqrt(1 + (f / hi) ** 4)
    gain[0] = 0
    return np.fft.irfft(spec * gain, len(x)).astype(np.float32)


def unit(x: np.ndarray) -> np.ndarray:
    return x / (float(np.max(np.abs(x))) or 1.0)


def att_decay(t: np.ndarray, attack: float, tau: float) -> np.ndarray:
    return np.minimum(t / attack, 1.0) * np.exp(-t / tau)


def flesh(kind: str, head: bool, seed: int) -> np.ndarray:
    p = CLASSES[kind]
    rng = np.random.default_rng(seed)
    jit = lambda v, s=0.10: v * (1 + rng.uniform(-s, s))
    n = int(R * jit(p["dur"], 0.06))
    t = np.arange(n) / R
    noise = lambda: rng.standard_normal(n).astype(np.float32)
    # 1. Thump: seno con barrido de tono hacia abajo (si la cabeza: algo más agudo, el cráneo pesa menos).
    f0 = jit(p["f0"], 0.18) * (1.22 if head else 1.0)
    freq = p["f1"] + (f0 - p["f1"]) * np.exp(-t / jit(p["sweep"]))
    thump = np.sin(2 * np.pi * np.cumsum(freq) / R) * att_decay(t, 0.0025, jit(p["decay"], 0.2))
    # 2. Cuerpo de carne: ruido grave con ataque suave y vaivén lento (se siente húmedo, no seco).
    lo, hi = p["band"]
    wobble = 1 + 0.35 * np.sin(2 * np.pi * rng.uniform(22, 38) * t + rng.uniform(0, 6.28))
    body = unit(shape_filter(noise(), jit(lo), jit(hi))) * att_decay(t, 0.004, jit(p["body_tau"])) * wobble
    # 3. Definición corta de tejido (banda media, sin brillo).
    slap = unit(shape_filter(noise(), 250, 1300)) * att_decay(t, 0.0012, 0.011)
    # 4. Chapoteo: cama húmeda + burbujas que suben de tono + reventones sueltos.
    wet = unit(shape_filter(noise(), 500, 2300)) * att_decay(t, 0.010, 0.050) * 0.35
    pops = np.zeros(n, dtype=np.float32)
    for _ in range(p["pops"]):
        at = rng.uniform(0.015, min(0.13, t[-1] * 0.7))
        tt = np.maximum(t - at, 0.0)
        if rng.random() < 0.5:   # burbuja: tono que sube
            fr = rng.uniform(380, 700) * (1 + 1.6 * np.minimum(tt, 0.02) / 0.02)
            g = np.sin(2 * np.pi * np.cumsum(fr) / R)
        else:   # reventón: seno amortiguado
            g = np.sin(2 * np.pi * rng.uniform(500, 1500) * tt)
        pops += (g * np.exp(-tt / rng.uniform(0.004, 0.009)) * (t >= at) * rng.uniform(0.12, 0.32)).astype(np.float32)
    splat = wet + pops
    # 5. Retumbo grave de cola (escopeta).
    rumble = unit(shape_filter(noise(), 35, 150)) * att_decay(t, 0.006, 0.10)
    out = (thump * p["thump"] + body * p["body"] + slap * p["slap"] + splat * p["splat"] + rumble * p["rumble"]).astype(np.float32)
    if head:
        # Hueso y cartílago: 3 chasquidos breves en banda media-alta + hueco del cráneo.
        crack = np.zeros(n, dtype=np.float32)
        for at, g, tau in ((0.0012, 0.75, 0.0045), (rng.uniform(0.006, 0.010), 0.5, 0.0055), (rng.uniform(0.013, 0.021), 0.32, 0.0065)):
            tt = np.maximum(t - at, 0.0)
            crack += unit(shape_filter(noise(), 1300, 4300)) * np.exp(-tt / tau) * (t >= at) * g
        hollow = np.sin(2 * np.pi * rng.uniform(310, 420) * t) * att_decay(t, 0.002, 0.028) * 0.45
        out = out * 0.9 + crack * 0.9 + hollow
    # Saturación suave (densidad de cuerpo) y cierre sin chasquido.
    out = np.tanh(out * 1.3)
    return S.finish(out.astype(np.float32), p["peak"], 0.05)


def build() -> list:
    made = []
    for ci, kind in enumerate(CLASSES):
        for head in (False, True):
            name = ("head_" if head else "hit_") + kind
            for i in range(1, VARIANTS + 1):
                x = flesh(kind, head, 5000 + ci * 100 + (50 if head else 0) + i)
                path = os.path.join(OUT, "%s_%d.ogg" % (name, i))
                S.save_ogg(x, path)
                made.append((name + "_%d" % i, x))
    return made


def report(made: list) -> None:
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    for name, x in made:
        print(S.report(x, name))


if __name__ == "__main__":
    items = build()
    if "--report" in sys.argv:
        report(items)
    print("%d archivos en %s" % (len(items), os.path.normpath(OUT)))
