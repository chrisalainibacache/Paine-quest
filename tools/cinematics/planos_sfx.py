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
# El tono de espera, por el parlante chico del teléfono.
t = T(1.0); x = np.zeros(int(1.1 * SR)); put(x, (np.sin(2 * np.pi * 400 * t) + .25 * np.sin(2 * np.pi * 800 * t)) * np.clip(t / .015, 0, 1) * np.clip((1.0 - t) / .02, 0, 1), .02)
save("phone_wait_1", band(x, 330, 2600), .4)
# Un celular que suena dentro de un abrigo: cuatro notas apagadas por la tela y el zumbido contra el ripio. `_cut`: se corta a la mitad.
def campana(f, d): t = T(d); return (np.sin(2 * np.pi * f * t) + .45 * np.sin(2 * np.pi * 2.76 * f * t) * np.exp(-t * 16)) * np.exp(-t * 7) * np.clip(t / .004, 0, 1)
def abrigo(d, corta=None):
    x = np.zeros(int(2.0 * SR))
    for a, f in ((0, 587.3), (.18, 740.0), (.36, 880.0), (.72, 659.3), (.90, 880.0), (1.08, 987.8)): put(x, campana(f, .8), .03 + a)
    t = T(1.35); z = np.sign(np.sin(2 * np.pi * 158 * t)) * (np.sin(2 * np.pi * 1.4 * t - .5) > -.2); put(x, band(z * 1.0, 120, 700) * .22, .02)
    if corta: x[int(corta * SR):] = 0
    return x
save("phone_coat_1", room(band(abrigo(2.0), 110, 1150), .5, .16, 150, 1500), .6)
save("phone_coat_cut_1", room(band(abrigo(2.0, .70), 110, 1150), .5, .16, 150, 1500), .6)
# El mismo timbre al descubierto, dentro de un vagón de fierro: fuerte y con rebote de lata.
save("phone_ring_1", room(band(abrigo(2.0), 160, 7000), .9, .34, 200, 5200), .85)
