#!/usr/bin/env python3
"""Voces grabadas por personas: limpia cada línea, la recorta y mide cómo se abre la boca (levels/kit/live/voice_mouth.gd la usa).
Uso: VOCES=/ruta/a/voces python3 tools/audio/build_voices.py
Escribe assets/audio/voice/<clave>.ogg y data/voices.json: {texto en pantalla: {"file", "db", "mouth": 30 valores 0..1 por segundo}}.
El texto tiene que ser EXACTO al que se ve en el juego: si cambia uno, cambia el otro (tests/voices_test.gd avisa)."""
import json
import os
import subprocess
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import shots as S

R = S.RATE
ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
VOCES = os.environ.get("VOCES", "voces")
OUT = os.path.join(ROOT, "assets", "audio", "voice")
TARGET = -17.0   # nivel parejo de la parte hablada (dB)
SALINAS = "teniente-salinas/salinas_completo.ogg"
# clave, archivo, desde, hasta (0 = entero), texto en pantalla
LINES = [
    ("arturo_1", "padre-busca-hija/busca_hija_1.ogg", 0, 0, "Arturo: ¿Hija?"),
    ("arturo_2", "padre-busca-hija/busca_hija_2.ogg", 0, 0, "Arturo: No… Perdone. Con esta luz, se parecen."),
    ("arturo_3", "padre-busca-hija/busca_hija_3.ogg", 0, 0, "Arturo: Estudia en Buin. Ningún tren la trajo de vuelta."),
    ("arturo_4", "padre-busca-hija/busca_hija_4.ogg", 0, 0, "Arturo: Voy a pie. Usted también busca a alguien, ¿no?"),
    ("paz_1", "paz/a.ogg", 0, 0, "Paz: ¿Isa? ¿Dónde estái?"),
    ("paz_2", "paz/b.ogg", 0, 0, "Paz: ¿Viste un vagón cerrado?"),
    ("paz_3", "paz/c.ogg", 0, 0, "Paz: Nada. Olvídalo."),
    ("paz_4", "paz/d.ogg", 0, 0, "Paz: ¿Quién está contigo?"),
    ("paz_5", "paz/e.ogg", 0, 0, "Paz: Isa. Alguien está respirando."),
    ("fuentes_1", "cabo-fuentes/1.ogg", 0, 0, "Fuentes: No me toque, señorita. Me mordieron en el andén."),
    ("fuentes_2", "cabo-fuentes/2.ogg", 0, 0, "Fuentes: Ya ni me miran, ¿cachó? Saben que soy de ellos."),
    ("fuentes_3", "cabo-fuentes/3.ogg", 0, 0, "Fuentes: ¿La mandó mi teniente?"),
    ("fuentes_4", "cabo-fuentes/4.ogg", 0, 0, "Fuentes: Mi sargento, Rojas, quedó en el tren volcado."),
    ("fuentes_5", "cabo-fuentes/5.ogg", 0, 0, "Fuentes: Si lo ve, dígale que llegué a Paine. Que cumplí."),
    ("fuentes_6", "cabo-fuentes/6.ogg", 0, 0, "Fuentes: Tome la escopeta. Le quedan cinco. A la cabeza, si me paro."),
    ("salinas_01", SALINAS, 1.05, 3.0, "Salinas: ¡Las manos! ¡Muéstreme las manos!"),
    ("salinas_02", SALINAS, 4.10, 6.7, "Salinas: Perdone. Teniente Salinas, milicia de Buin."),
    ("salinas_03", SALINAS, 7.60, 9.9, "Salinas: Busco a dos míos. Un cabo y un sargento."),
    ("salinas_04", SALINAS, 10.50, 11.5, "Salinas: ¿Su nombre?"),
    ("salinas_05", SALINAS, 12.75, 14.3, "Salinas: Una más."),
    ("salinas_06", SALINAS, 14.82, 17.3, "Salinas: Yo bajo por la vía. Usted salga por la reja."),
    ("salinas_07", SALINAS, 18.75, 22.4, "Salinas: Pase. El maquinista dejó su termo. Sigue tibio."),
    ("salinas_08", SALINAS, 24.20, 26.7, "Salinas: Mi hija prometió esperarme despierta."),
    ("salinas_09", SALINAS, 28.15, 31.2, "Salinas: A Rojas. Está en el vagón. No quise hablarle."),
    ("salinas_10", SALINAS, 32.95, 36.6, "Salinas: Alameda… Sí. Vamos a ver."),
    ("salinas_11", SALINAS, 38.35, 41.4, "Salinas: La mía tiene siete. Duerme con la luz prendida."),
    ("salinas_12", SALINAS, 43.38, 46.4, "Salinas: La llave del galpón quedó en el vagón, con Rojas."),
    ("salinas_13", SALINAS, 47.85, 50.8, "Salinas: Yo doy la vuelta por afuera. Nos vemos allá."),
    ("salinas_14", SALINAS, 52.60, 55.8, "Salinas: Doscientos once. Me falta uno."),
    ("salinas_15", SALINAS, 59.28, 63.2, "Salinas: Rojas habló con usted. Se le nota."),
    ("salinas_16", SALINAS, 65.52, 67.2, "Salinas: Usted viene del tren volcado."),
    ("salinas_17", SALINAS, 70.62, 74.8, "Salinas: Al que viene de Paine no lo sacan. Lo cuentan."),
    ("salinas_18", SALINAS, 77.40, 80.3, "Salinas: Yo los llevaba caminando. Creí que era lo mejor."),
    ("salinas_19", SALINAS, 82.32, 83.85, "Salinas: Usted no pasó por aquí."),
    ("salinas_20", SALINAS, 84.24, 87.85, "Salinas: Váyase por arriba. Y no baje en…"),
    ("salinas_21", SALINAS, 88.27, 90.4, "Salinas: No me pasó nada, ¿cierto?"),
    ("salinas_22", SALINAS, 91.03, 92.9, "Salinas: Entonces ayúdeme a salir."),
]
CLEAN = "highpass=f=80,afftdn=nr=10:nf=-42,deesser=i=0.25,acompressor=threshold=-24dB:ratio=2.6:attack=6:release=140:makeup=1"
PHONE = CLEAN + ",highpass=f=380:p=2,highpass=f=380:p=2,lowpass=f=3100:p=2,lowpass=f=3100:p=2,acompressor=threshold=-26dB:ratio=5:attack=3:release=90"
# Pausas entre frases que se acortan para que la línea quepa donde se dice (segundos que quedan como mucho).
PAUSE = {"salinas_10": 0.40, "salinas_15": 0.30, "salinas_20": 0.30, "salinas_17": 0.45, "salinas_01": 0.30, "fuentes_1": 0.34, "fuentes_4": 0.14, "fuentes_5": 0.30,
         "arturo_2": 0.30, "arturo_3": 0.22, "arturo_4": 0.26}
# Lo que además se dice apenas más rápido, sin cambiar el tono.
TEMPO = {"fuentes_1": 1.05, "fuentes_4": 1.24, "fuentes_5": 1.14, "arturo_2": 1.05, "arturo_3": 1.18, "arturo_4": 1.07, "salinas_20": 1.05}


def read(path, a, b, chain):
    cut = ["-ss", str(a), "-to", str(b)] if b else []
    raw = subprocess.run(["ffmpeg", "-v", "error", *cut, "-i", os.path.join(VOCES, path), "-af", chain, "-ac", "1", "-ar", str(R), "-f", "f32le", "-"],
                         capture_output=True, check=True).stdout
    return np.frombuffer(raw, dtype=np.float32).copy()


def level(x, ms=10):
    n = int(R * ms / 1000)
    m = len(x) // n
    return 20 * np.log10(np.sqrt((x[: m * n].reshape(m, n) ** 2).mean(1)) + 1e-6), n


def speech(x, below=30.0):
    """Tramos [desde, hasta) en muestras en que se habla."""
    db, n = level(x)
    on = db > db.max() - below
    out = []
    quiet = 99
    for i, v in enumerate(on):
        if v:
            if quiet > 14 or not out:
                out.append([i * n, (i + 1) * n])
            else:
                out[-1][1] = (i + 1) * n
            quiet = 0
        else:
            quiet += 1
    return [s for s in out if s[1] - s[0] > 0.05 * R]


def shape(x, longest):
    """Saca el aire de las puntas y acorta las pausas de más de `longest` s."""
    parts = speech(x)
    pad = int(0.05 * R)
    keep = [x[max(0, parts[0][0] - pad): parts[0][1]]]
    for before, now in zip(parts, parts[1:]):
        gap = x[before[1]: now[0]]
        most = int(longest * R)
        if len(gap) > most:
            half = most // 2
            fade = np.linspace(1, 0, half)
            gap = np.concatenate([gap[:half] * fade, gap[-half:] * fade[::-1]])
        keep += [gap, x[now[0]: now[1]]]
    keep.append(x[parts[-1][1]: parts[-1][1] + int(0.14 * R)])
    x = np.concatenate(keep)
    n = int(0.012 * R)
    x[:n] *= np.linspace(0, 1, n)
    tail = min(len(x), int(0.12 * R))
    x[-tail:] *= np.linspace(1, 0, tail)
    return x


def mouth(x):
    """Cuánto se abre la boca, 30 veces por segundo: la fuerza de la voz en la zona de las vocales, sin el temblor de cada pulso."""
    X = np.fft.rfft(x)
    f = np.fft.rfftfreq(len(x), 1.0 / R)
    vowels = np.fft.irfft(X * (f > 220) * (f < 2600), len(x))
    n = R // 30
    m = len(x) // n + 1
    e = np.sqrt((np.pad(vowels, (0, m * n - len(x))).reshape(m, n) ** 2).mean(1))
    e = np.convolve(e, [0.2, 0.6, 0.2], mode="same")
    return [round(float(v), 2) for v in np.clip((e / np.percentile(e[e > e.max() * 0.05], 88)) ** 0.8, 0, 1)]


def main():
    os.makedirs(OUT, exist_ok=True)
    table = {}
    for key, path, a, b, text in LINES:
        chain = PHONE if key.startswith("paz") else CLEAN
        x = shape(read(path, a, b, chain + (",atempo=%.2f" % TEMPO[key] if key in TEMPO else "")), PAUSE.get(key, 0.62))
        db, _ = level(x, 50)
        loud = 10 * np.log10(np.mean(10 ** (db[db > db.max() - 22] / 10)))
        x = x * 10 ** ((TARGET - loud) / 20)
        peak = float(np.abs(x).max())
        if peak > 0.92:   # un tope suave en vez de cortar los picos
            over = np.abs(x) > 0.6
            x[over] = np.sign(x[over]) * (0.6 + 0.32 * np.tanh((np.abs(x[over]) - 0.6) / 0.32))
        S.save_ogg(x, os.path.join(OUT, key + ".ogg"), 4.0)
        table[text] = {"file": key, "seconds": round(len(x) / R, 2), "mouth": mouth(x)}
        print("%-11s %5.2f s  pico %.2f  %s" % (key, len(x) / R, peak, text))
    with open(os.path.join(ROOT, "data", "voices.json"), "w", encoding="utf-8") as f:
        f.write("{\n" + ",\n".join(" %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in table.items()) + "\n}\n")


if __name__ == "__main__":
    main()
