import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tscn import *
# Objetos 3D de los documentos (levels/kit/items/doc_<tipo>.tscn): cada tipo de papel tiene su forma y color.
# Medidas parecidas a las de paper.tscn (algo grandes para que se vean en las salas prerenderizadas).
# Cada pieza: (nombre, tamaño (x, y, z), posición (x, y, z), color RGB, rotación Y opcional)
KINDS = {
    "notebook": [   # libreta de espiral: tapa azul, hojas y argollas
        ("Cover", (0.2, 0.014, 0.27), (0, 0.007, 0), (0.18, 0.25, 0.45)),
        ("Pages", (0.18, 0.012, 0.25), (0.006, 0.02, 0), (0.93, 0.91, 0.82)),
        ("Rings", (0.012, 0.016, 0.24), (-0.09, 0.028, 0), (0.6, 0.62, 0.68)),
        ("Line", (0.12, 0.002, 0.006), (0.012, 0.027, -0.04), (0.2, 0.2, 0.35)),
    ],
    "agenda": [     # agenda de cuero con cinta roja
        ("Cover", (0.14, 0.022, 0.2), (0, 0.011, 0), (0.27, 0.17, 0.1)),
        ("Pages", (0.125, 0.016, 0.185), (0.004, 0.024, 0), (0.9, 0.86, 0.72)),
        ("Ribbon", (0.012, 0.002, 0.1), (0.04, 0.033, 0.12), (0.62, 0.12, 0.12)),
    ],
    "ledger": [     # libro de registro grande, lomo de tela verde
        ("Cover", (0.27, 0.036, 0.21), (0, 0.018, 0), (0.14, 0.22, 0.18)),
        ("Pages", (0.25, 0.026, 0.195), (0.006, 0.04, 0), (0.86, 0.87, 0.76)),
        ("Spine", (0.03, 0.04, 0.215), (-0.125, 0.02, 0), (0.1, 0.16, 0.13)),
    ],
    "book": [       # libro o manual con tapa dura
        ("Cover", (0.16, 0.034, 0.23), (0, 0.017, 0), (0.42, 0.27, 0.16)),
        ("Pages", (0.145, 0.026, 0.215), (0.005, 0.038, 0), (0.88, 0.83, 0.68)),
        ("Label", (0.08, 0.002, 0.05), (0.0, 0.056, -0.04), (0.8, 0.7, 0.4)),
    ],
    "ticket": [     # boleto de cartulina con franja roja
        ("Card", (0.07, 0.003, 0.12), (0, 0.0015, 0), (0.92, 0.85, 0.67)),
        ("Band", (0.07, 0.0034, 0.02), (0, 0.002, -0.05), (0.6, 0.2, 0.15)),
    ],
    "sticky": [     # nota adhesiva amarilla
        ("Note", (0.1, 0.003, 0.1), (0, 0.0015, 0), (0.97, 0.88, 0.38)),
        ("Strip", (0.1, 0.0034, 0.02), (0, 0.002, -0.04), (0.9, 0.78, 0.25)),
    ],
    "crumpled": [   # papel arrugado: dos capas torcidas
        ("SheetA", (0.17, 0.012, 0.2), (0, 0.006, 0), (0.78, 0.72, 0.56), 0.18),
        ("SheetB", (0.12, 0.016, 0.13), (0.01, 0.014, 0.01), (0.72, 0.66, 0.5), -0.5),
    ],
    "form": [       # formulario en tablilla con pinza
        ("Board", (0.24, 0.012, 0.33), (0, 0.006, 0), (0.25, 0.17, 0.1)),
        ("Sheet", (0.21, 0.004, 0.28), (0, 0.014, 0.01), (0.9, 0.88, 0.8)),
        ("Clip", (0.1, 0.012, 0.03), (0, 0.02, -0.15), (0.55, 0.56, 0.6)),
        ("Line", (0.15, 0.002, 0.006), (0, 0.017, -0.06), (0.15, 0.15, 0.2)),
    ],
    "letter": [     # carta con membrete y sobre
        ("Envelope", (0.22, 0.006, 0.15), (0.02, 0.003, 0.05), (0.85, 0.8, 0.68), -0.15),
        ("Sheet", (0.18, 0.003, 0.24), (-0.01, 0.0085, -0.02), (0.94, 0.92, 0.85), 0.1),
        ("Letterhead", (0.14, 0.0034, 0.02), (-0.01, 0.0095, -0.115), (0.2, 0.25, 0.45), 0.1),
    ],
    "phone": [      # celular con la pantalla encendida
        ("Body", (0.075, 0.009, 0.15), (0, 0.0045, 0), (0.05, 0.05, 0.06)),
        ("Screen", (0.065, 0.0094, 0.13), (0, 0.0048, 0), (0.2, 0.34, 0.55)),
    ],
}

for kind, parts in KINDS.items():
    s = Scene()
    s.node("Paper", "Node3D")
    for part in parts:
        name, size, pos, color = part[:4]
        rot = part[4] if len(part) > 4 else 0.0
        mat = s.subres("StandardMaterial3D", {"albedo_color": col(color), "roughness": "0.85", "metallic": "0", "specular_mode": "2"})
        mesh = s.subres("BoxMesh", {"size": v3(size)})
        props = {"position": v3(pos), "mesh": mesh, "material_override": mat}
        if rot:
            props["rotation"] = v3((0, rot, 0))
        s.node(name, "MeshInstance3D", ".", **props)
    out = REPO + "/levels/kit/items/doc_%s.tscn" % kind
    # Sin cámaras ni hordas: son objetos sueltos, no salas. Se escribe directo.
    lines = ["[gd_scene format=3]", ""]
    for typ, rid, props in s.sub:
        lines.append('[sub_resource type="%s" id="%s"]' % (typ, rid))
        lines += ["%s = %s" % kv for kv in props.items()]
        lines.append("")
    for h, props in s.nodes:
        lines.append(h)
        lines += ["%s = %s" % kv for kv in props.items()]
        lines.append("")
    open(out, "w").write("\n".join(lines))
print("doc_props ok")
