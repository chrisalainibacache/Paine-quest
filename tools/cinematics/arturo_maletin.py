"""El maletín de don Arturo, armado con piezas (live_prop.gd)."""
# maletín de cuero: X adelante, Y arriba, el origen en el puño
CU, OSC, LAT = dict(col=[.20, .085, .04], rug=.7), dict(col=[.09, .035, .02], rug=.6), dict(col=[.55, .42, .20], met=.8, rug=.4)
pz = [dict(caja=[.42, .29, .105], p=[0, -.205, 0], **CU), dict(caja=[.425, .012, .110], p=[0, -.115, 0], **OSC), dict(caja=[.13, .018, .022], p=[0, -.004, 0], **OSC)]
for s in (-1, 1): pz += [dict(caja=[.014, .055, .020], p=[s * .062, -.032, 0], **OSC), dict(caja=[.035, .040, .112], p=[s * .13, -.118, 0], **LAT), dict(caja=[.05, .05, .108], p=[s * .187, -.327, 0], col=[.12, .05, .028], rug=.7)]
MALETIN = dict(piezas=pz)
