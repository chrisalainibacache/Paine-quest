#!/usr/bin/env python3
"""Empareja el volumen de los sonidos sin volver a comprimirlos: mide cada archivo y escribe la corrección en
systems/sound_gain.gd, que Sfx y AudioDirector suman al reproducir. Los archivos no se tocan.

- Efectos (assets/audio/sfx): nivel «activo» = RMS de las ventanas de 50 ms que están a menos de 25 dB de la
  ventana más fuerte (así la cola en silencio no cuenta). Cada tipo de sonido tiene su nivel objetivo (TARGETS):
  las armas arriba, las pisadas y los objetos abajo. Corrección limitada a ±12 dB; el limitador de Master
  ataja los picos que pasen de 0 dB.
- Ambientes (assets/audio/ambience): sonoridad integrada (EBU R128) llevada a AMBIENCE_LUFS.

Uso: python3 tools/audio/measure_gain.py [--report]   (necesita ffmpeg y numpy)
"""
import glob, json, os, re, subprocess, sys
import numpy as np

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SFX = os.path.join(ROOT, "assets/audio/sfx")
AMB = os.path.join(ROOT, "assets/audio/ambience")
OUT = os.path.join(ROOT, "systems/sound_gain.gd")
RATE = 32000
MAX_GAIN = 12.0
AMBIENCE_LUFS = -26.0

# Nivel activo objetivo (dBFS RMS) por nombre de sonido, sin el sufijo _N. Lo que no está usa DEFAULT.
DEFAULT = -20.0
TARGETS = {
    # Armas: lo más fuerte del juego.
    "shot": -12, "shotgun": -12, "rifle": -12, "mauser": -12, "assault": -12, "launcher": -12, "bazooka": -12,
    "explosion": -10, "rifle_far": -22,
    "reload": -22, "reload_rifle": -22, "click": -22, "shell_drop": -24, "shotgun_pump": -21, "weapon_equip": -22,
    # Golpes.
    "hit_pistol": -16, "hit_light": -16, "hit_heavy": -15, "head_pistol": -15, "head_light": -15, "head_heavy": -14,
    "impact_wall": -20, "impact_metal": -20, "impact_wood": -20,
    "glass_break": -16, "brick_thud": -16, "thrown_hit": -17, "throw_whoosh": -22,
    # Infectados.
    "groan": -17, "groan_short": -17, "chase": -16, "rise": -18, "death": -17, "bite": -16, "groan_far": -24,
    "fall": -19, "heavy_step": -19,
    # Leo.
    "meow_alarm": -14,
    # Skull.
    "creature_breath": -16, "creature_roar_far": -14, "creature_scream_far": -14, "creature_door_smash": -13,
    "creature_step_far": -20,
    # Isabella.
    "hurt": -17, "hurt_low": -19, "isabella_death": -16, "breath_low": -26,
    # Los demás.
    "breath_man": -25, "cough_man": -19, "pain_man": -18,
    # Pasos.
    "step_concrete": -24, "step_tiles": -24, "step_wood": -24, "step_gravel": -24, "step_metal": -24, "step_dirt": -24,
    # Puertas y objetos.
    "door": -19, "door_close": -19, "door_metal": -18, "gate_chain": -19, "chain_drag": -19, "locked": -20, "unlock": -21,
    "handle_creak": -22,
    "pickup": -23, "heal": -23, "page": -24, "typewriter": -23, "pencil": -25, "paper_tear": -23, "cloth_move": -26,
    "lamp_creak": -24, "menu": -24,
    "phone_ring": -20, "phone_wait": -22, "phone_cut": -22, "phone_coat": -22, "phone_coat_cut": -22,
    "phone_buzz": -21, "radio_static": -22,
    "slide_rack": -20, "blood_splat": -16,
    "wagon_roll": -20, "wagon_bump": -18, "wagon_crash": -15,
    "drip": -26, "shed_wind": -24, "hum_far": -26, "applause_slow": -24,
}


def decode(path):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32)


def active_db(x):
    win = int(0.05 * RATE)
    if len(x) < win:
        x = np.pad(x, (0, win - len(x)))
    n = len(x) // win
    rms = np.sqrt(np.mean(x[: n * win].reshape(n, win) ** 2, axis=1) + 1e-12)
    db = 20 * np.log10(rms)
    keep = db > db.max() - 25.0
    return 10 * np.log10(np.mean(rms[keep] ** 2) + 1e-12)


def lufs(path):
    err = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af", "ebur128", "-f", "null", "-"],
                         capture_output=True, text=True).stderr
    return float(re.findall(r"I:\s+(-?[\d.]+) LUFS", err)[-1])


def main():
    report = "--report" in sys.argv
    sfx = {}
    for path in sorted(glob.glob(os.path.join(SFX, "*.ogg"))):
        name = os.path.basename(path)[:-4]
        kind = re.sub(r"_\d+$", "", name)
        level = active_db(decode(path))
        gain = float(np.clip(TARGETS.get(kind, DEFAULT) - level, -MAX_GAIN, MAX_GAIN))
        sfx[name] = round(gain, 1)
        if report:
            print(f"{name:24s} activo {level:6.1f} dB  objetivo {TARGETS.get(kind, DEFAULT):5.1f}  corrección {gain:+5.1f}")
    amb = {}
    for path in sorted(glob.glob(os.path.join(AMB, "*.ogg"))):
        name = os.path.basename(path)[:-4]
        amb[name] = round(float(np.clip(AMBIENCE_LUFS - lufs(path), -MAX_GAIN, MAX_GAIN)), 1)
        if report:
            print(f"ambiente {name:18s} corrección {amb[name]:+5.1f}")

    def table(d):
        return "{\n" + "".join(f'    "{k}": {v},\n' for k, v in d.items()) + "}"

    with open(OUT, "w", encoding="utf-8") as f:
        f.write("extends RefCounted\n")
        f.write("## Corrección de volumen (dB) de cada archivo, para que suenen parejos según su tipo.\n")
        f.write("## Lo escribe tools/audio/measure_gain.py: no editar a mano; volver a correrlo si cambia un sonido.\n\n")
        f.write("const SFX := " + table(sfx) + "\n\n")
        f.write("const AMBIENCE := " + table(amb) + "\n")
    print(f"{len(sfx)} efectos y {len(amb)} ambientes -> {os.path.relpath(OUT, ROOT)}")


if __name__ == "__main__":
    main()
