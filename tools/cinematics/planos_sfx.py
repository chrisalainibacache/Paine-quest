"""Sonidos por síntesis para las escenas del capítulo 1 (manilla, llamada cortada, disparo lejano, linterna). Propios: no piden crédito.
Uso: python3 tools/cinematics/planos_sfx.py assets/audio/sfx"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
src = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "galpon_salinas_sfx.py")).read().split("# Lápiz:")[0]; exec(src)   # mismas herramientas (ruido, sala, guardar)
# Manilla: resorte viejo que cede de a poco y el pestillo que se corre.
d = 1.7; t = T(d); x = np.zeros(int(2.0 * SR)); f = 410 + 190 * t / d + 45 * (lfo(d, 14, 5) - .5); ph = 2 * np.pi * np.cumsum(f) / SR; stick = np.clip(lfo(d, 26, 6) * 2.2 - .9, 0, 1)
put(x, (np.sin(ph) + .55 * np.sin(2.03 * ph) + .35 * np.sin(3.4 * ph)) * stick * .22 * np.sin(np.pi * np.clip(t / d, 0, 1)) ** .5, .05); put(x, noise(d, 900, 5200) * stick * .10, .05)
for a, g in ((.02, .35), (1.42, .9)): put(x, noise(.05, 400, 5200) * np.exp(-T(.05) * 90) * g, a); put(x, sum(np.sin(2 * np.pi * q * T(.25)) * np.exp(-T(.25) * 34) for q in (1130, 1890, 2740)) * .16 * g, a)
save("handle_creak_1", room(x, .5, .22, 300, 4000), .7)
# La llamada se corta: tres tonos por el parlante chico.
x = np.zeros(int(1.5 * SR))
for i in range(3): t = T(.20); put(x, np.sin(2 * np.pi * 425 * t) * np.clip(t / .008, 0, 1) * np.clip((.20 - t) / .012, 0, 1), .05 + i * .42)
save("phone_cut_1", band(x, 380, 2800), .5)
# Disparo de fusil al fondo del andén: chasquido, golpe y la cola larga de la estación.
x = np.zeros(int(2.6 * SR)); put(x, noise(.02, 900, 7000) * np.exp(-T(.02) * 160) * 1.0, .0); put(x, noise(.30, 90, 1700) * np.exp(-T(.30) * 17) * 1.5, .004); t = T(.5); put(x, np.sin(2 * np.pi * (62 * t + 70 * (1 - np.exp(-t * 26)) / 26)) * np.exp(-t * 9) * 1.2, .003)
for a, g in ((.16, .40), (.31, .26), (.52, .15)): put(x, noise(.22, 140, 1300) * np.exp(-T(.22) * 16) * g, a)
save("rifle_far_1", room(x, 2.4, .75, 110, 2100), .95)
# Ropa que se mueve: dos roces suaves de tela gruesa.
d = .8; t = T(d); x = np.zeros(int(1.0 * SR)); put(x, noise(d, 350, 3600) * (np.exp(-((t - .18) / .09) ** 2) + .6 * np.exp(-((t - .50) / .11) ** 2)) * (.5 + .5 * lfo(d, 40, 9)), .02)
save("cloth_move_1", room(x, .4, .12, 250, 4200), .5)
