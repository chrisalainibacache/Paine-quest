#!/usr/bin/env python3
"""Pasos por piso, impactos de bala, pistola, quejidos de Isabella y sonidos de Skull (S9).
Todo CC0 de OpenGameArt (ver CREDITS.md). Uso: AUDIO_RAW=/ruta/raw python3 tools/audio/build_foley.py
Mono, 22,05 kHz, Vorbis. Los .ogg van a assets/audio/sfx/ con el contrato <nombre>_N.ogg.
Fuentes en AUDIO_RAW (una carpeta por descarga): steps/x, metal/x, mw/x, impact/x, squish/x, gunshots,
fem/f.ogg, roar/monster_roar.wav, troll/t.ogg, trollidle/i.ogg. Desde el servidor no se puede oír: aprobar en el teléfono."""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shots as S

S.RATE = 22050  # los módulos usan S.RATE al llamar; los defaults de load_mono se pasan a mano
from build_weapons import band, mix, resample  # noqa: E402

R = S.RATE
RAW = os.environ.get("AUDIO_RAW", "raw")
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio", "sfx")
rng = np.random.default_rng(909)
written = []


def load(*p: str) -> np.ndarray:
    return S.load_mono(os.path.join(RAW, *p), R)


def trim(x: np.ndarray, rel: float = 0.04, keep: float = 0.004, tail_db: float = -50.0) -> np.ndarray:
    """Quita silencio al inicio y a la cola."""
    env = S.envelope(x, 3.0)
    top = float(env.max()) or 1.0
    idx = np.where(env > rel * top)[0]
    s = max(0, int(idx[0]) - int(R * keep)) if len(idx) else 0
    y = x[s:]
    env = S.envelope(y, 10.0) / (float(np.max(np.abs(y))) or 1.0)
    above = np.where(env > 10 ** (tail_db / 20))[0]
    return y[: int(above[-1]) + int(R * 0.03)] if len(above) else y


def clip(x: np.ndarray, sec: float) -> np.ndarray:
    return x[: int(R * sec)]


def lp(x: np.ndarray, hz: float) -> np.ndarray:
    return band(x, 0, hz)


def put(name: str, x: np.ndarray, peak_db: float = -6.0, fade: float = 0.03) -> None:
    n = S.save_ogg(S.finish(x.astype(np.float32).copy(), peak_db, fade), os.path.join(OUT, name + ".ogg"))
    written.append((name, len(x) / R, n))


def slice_onsets(x: np.ndarray, gap: float, rel: float, length: float) -> list:
    return [S.cut(x, o, length, -45.0) for o in S.find_onsets(x, gap, rel)]


# --- Pasos: 4 variantes por piso (el tono al azar ±5 % lo pone Footsteps en el juego) ---
st = lambda n: trim(load("steps", "x", n))
stone, wood = st("stone01.ogg"), [st("wood0%d.ogg" % k) for k in (1, 2, 3)]
mud, leaves = st("mud02.ogg"), st("leaves01.ogg")
gravel = slice_onsets(load("steps", "x", "gravel.ogg"), 0.07, 0.25, 0.3)
metal_ids = [4, 6, 10, 12, 16, 22]
metal = [trim(load("metal", "x", "metal_steps_%02d.wav" % k)) for k in metal_ids]

for i, f in enumerate([1.0, 0.94, 1.07, 0.88], 1):  # concreto: piedra grave y seca
    put("step_concrete_%d" % i, lp(resample(stone, f), 5000))
for i, f in enumerate([1.15, 1.08, 1.22, 1.0], 1):  # baldosa: más clara, con un eco corto
    s = resample(stone, f)
    put("step_tiles_%d" % i, mix([(s, 0.0, 1.0), (s, 0.018, 0.35)]))
for i, (s, f) in enumerate([(wood[0], 1.0), (wood[1], 1.0), (wood[2], 1.0), (wood[0], 0.9)], 1):
    put("step_wood_%d" % i, resample(s, f))
for i in range(1, 5):  # ripio: cortes del pisotón, con tonos distintos si hay pocos
    g = gravel[(i - 1) % len(gravel)]
    put("step_gravel_%d" % i, resample(g, [1.0, 1.0, 0.93, 1.08][i - 1] if len(gravel) >= 4 else [1.0, 0.92, 1.08, 0.85][i - 1]))
for i, k in enumerate([0, 1, 2, 3], 1):  # metal (pasarela)
    put("step_metal_%d" % i, metal[k])
for i, s in enumerate([mud, leaves, lp(resample(mud, 0.85), 2500), lp(leaves, 3500)], 1):  # tierra
    put("step_dirt_%d" % i, s)

# --- Impactos de bala ---
meat = [trim(load("impact", "x", "qubodupImpact", "qubodupImpactMeat0%d.ogg" % k)) for k in (1, 2)]
splat = [trim(load("squish", "x", "impsplat", "impactsplat0%d.mp3.flac" % k)) for k in range(1, 9)]
# Carne: golpe sordo y húmedo (sin agudos) + chapoteo corto. Reemplaza hit_1..4 (mismo nombre que ya usa el juego).
for i, (m, f, sp) in enumerate([(0, 0.85, 2), (1, 0.8, 3), (0, 0.72, 4), (1, 0.9, 5)], 1):
    body = lp(resample(meat[m], f), 1600)
    put("hit_%d" % i, mix([(body, 0.0, 1.0), (clip(lp(splat[sp], 3000), 0.28), 0.012, 0.7)]), -5.0, 0.06)
stone_i = trim(load("impact", "x", "qubodupImpact", "qubodupImpactStone.ogg"))
metal_i = trim(load("impact", "x", "qubodupImpact", "qubodupImpactMetal.ogg"))
mw = lambda n: trim(load("mw", "x", n))
spark = lambda n: band(clip(mw(n), 0.25), 2500, 9000)  # chispa/rebote: brillo corto
for i, (f, n) in enumerate([(1.0, "metal_sheet_01.ogg"), (0.9, "metal_sheet_03.ogg"), (1.1, "metal_sheet_04.ogg")], 1):
    put("impact_wall_%d" % i, mix([(resample(stone_i, f), 0.0, 1.0), (spark(n), 0.0, 0.25)]), -6.0, 0.05)
for i, (f, n) in enumerate([(1.0, "metal_slam_01.ogg"), (1.15, "metal_sheet_01.ogg"), (0.9, "metal_falling_02.ogg")], 1):
    put("impact_metal_%d" % i, mix([(clip(resample(metal_i, f), 0.4), 0.0, 1.0), (spark(n), 0.0, 0.5)]), -6.0, 0.05)
for i, (f, n) in enumerate([(1.0, "wood_hit_01.ogg"), (0.92, "wood_hit_04.ogg"), (1.1, "wood_hit_08.ogg")], 1):
    put("impact_wood_%d" % i, mix([(resample(trim(load("impact", "x", "qubodupImpact", "qubodupImpactWood.ogg")), f), 0.0, 0.8), (clip(mw(n), 0.3), 0.0, 0.7)]), -6.0, 0.05)

# --- Pistola: chasquido seco + cuerpo grave + cola corta (el fusil y la escopeta no se tocan) ---
pist = load("gunshots", "22%20Pistol.wav")
mag = load("gunshots", "22%20Magnum.wav")
unk = load("gunshots", "Unkown.wav")
bp = load("gunshots", "Black%20Powder.wav")
mo = S.find_onsets(mag, 0.5)
uo = S.find_onsets(unk, 0.5)
bo = S.find_onsets(bp, 0.5)
srcs = [(S.cut(pist, S.find_onsets(pist, 0.5)[0], 0.9, -45.0), 1.0), (S.cut(mag, mo[0], 0.9, -45.0), 0.95),
        (S.cut(unk, uo[0], 0.9, -45.0), 1.0), (S.cut(bp, bo[1], 0.9, -45.0), 1.05)]
for i, (s, f) in enumerate(srcs, 1):
    s = resample(s, f)
    crack = band(clip(s, 0.05), 1500, 9000)
    body = band(s, 90, 1400)
    tail = band(s, 150, 4000)
    put("shot_%d" % i, mix([(body, 0.0, 1.0), (crack, 0.0, 0.6), (tail, 0.0, 0.3)]) * 1.0, -2.0, 0.08)

# --- Isabella: quejidos suaves al recibir daño, y al morir ---
fem = load("fem", "f.ogg")
fo = S.find_onsets(fem, 0.6)
for i, k in enumerate([0, 2, 3, 5], 1):
    put("hurt_%d" % i, band(clip(S.cut(fem, fo[k], 1.0), 0.6), 150, 5000), -9.0, 0.12)
for i, k in enumerate([4, 6], 1):
    put("isabella_death_%d" % i, resample(clip(S.cut(fem, fo[k], 2.2), 1.6), 0.93), -7.0, 0.35)

# --- Skull: pasos pesados, respiración grave y rugido distorsionado ---
def thump(f0: float, f1: float, dur: float, seed: int) -> np.ndarray:
    t = np.arange(int(R * dur)) / R
    ph = 2 * np.pi * (f1 * t + (f0 - f1) / 18.0 * (1 - np.exp(-18.0 * t)))
    noise = lp(np.random.default_rng(seed).standard_normal(len(t)), 140)
    return (np.sin(ph) * np.exp(-t * 5.5) + noise * 3.0 * np.exp(-t * 7.0)).astype(np.float32)


for i, (f0, seed) in enumerate([(70.0, 1), (62.0, 2), (56.0, 3)], 0):
    sfx = "creature_step_far" if i == 0 else "creature_step_far_%d" % i
    slam = lp(resample(meat[1], 0.35), 500)  # golpe de carne grave: el peso del cuerpo
    cr = band(clip(mw("wood_slam_04.ogg"), 0.3), 60, 900)  # crujido del suelo
    put(sfx, mix([(thump(f0, 28.0, 0.9, seed), 0.0, 1.0), (slam, 0.0, 0.8), (cr, 0.02, 0.35)]), -3.0, 0.2)
idle = load("trollidle", "i.ogg")
io = S.find_onsets(idle, 0.6)
for i, k in enumerate([1, 3, 4], 1):  # respiración: gruñido bajo y largo
    b = lp(resample(clip(S.cut(idle, io[k], 3.0), 2.4), 0.8), 700)
    put("creature_breath_%d" % i, b, -6.0, 0.4)
roar = trim(load("roar", "monster_roar.wav"))
troll = load("troll", "t.ogg")
to = S.find_onsets(troll, 0.6)


def dist(x: np.ndarray, drive: float) -> np.ndarray:
    return np.tanh(x / (float(np.max(np.abs(x))) or 1.0) * drive).astype(np.float32)


r1 = dist(mix([(resample(clip(roar, 3.2), 0.78), 0.0, 1.0), (resample(clip(S.cut(troll, to[2], 3.0), 2.6), 0.7), 0.1, 0.6)]), 3.5)
put("creature_roar_far", band(r1, 40, 6000), -3.0, 0.5)
r2 = dist(mix([(resample(clip(roar, 3.2), 1.25), 0.0, 1.0), (resample(clip(S.cut(troll, to[4], 2.0), 1.6), 1.3), 0.0, 0.5)]), 5.0)
put("creature_scream_far", band(r2, 150, 7000), -3.0, 0.4)  # chillido distorsionado

total = sum(n for _, _, n in written)
for name, dur, n in written:
    print("%-24s %5.2f s %6.1f KB" % (name, dur, n / 1024))
print("TOTAL: %d archivos, %.2f MB" % (len(written), total / 1048576))
