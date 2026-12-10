"""Bolsos y mochilas de munición (O9): contenedor visible con dueño en vez de una caja tirada en el piso.
Sirve a las hordas (hordes.py, a nivel de Scene) y a los bolsos junto a cada estallido (Kit.bag en roomkit.py).
El bulto se dibuja en vivo (Interactables), así que no cambia los fondos prerenderizados."""
import os
from tscn import v3, fmt

REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
KB = "res://levels/kit/kit_block.gd"
CONTAINER = "res://levels/kit/interact/container.gd"
# tipo: (texto del botón, material del bulto, material de la correa, tamaño)
KINDS = {
    "bolso": ("REGISTRAR BOLSO", "seat_fabric", "metal", (0.5, 0.3, 0.3)),
    "mochila": ("REGISTRAR MOCHILA", "canvas", "olive", (0.4, 0.42, 0.28)),
}


def ensure_puzzle(puzzle_id):
    """Crea data/puzzles/<id>.tres (contenedor, tipo 3) si no existe."""
    path = os.path.join(REPO, "data", "puzzles", puzzle_id + ".tres")
    if not os.path.exists(path):
        with open(path, "w", encoding="utf-8") as f:
            f.write('[gd_resource type="Resource" script_class="PuzzleData" load_steps=2 format=3]\n\n'
                    '[ext_resource type="Script" path="res://data/puzzles/puzzle_data.gd" id="1_data"]\n\n'
                    '[resource]\nscript = ExtResource("1_data")\nid = "%s"\npuzzle_type = 3\n' % puzzle_id)


def add_bag(scene, name, pos, puzzle_id, items, counts, kind="bolso", yaw=0.0):
    """Bulto visible + contenedor «REGISTRAR …». `pos` = (x, y, z) con y en el piso (o la losa)."""
    prompt, mat, strap, size = KINDS[kind]
    ensure_puzzle(puzzle_id)
    x, y, z = pos
    if not any(h.startswith('[node name="Interactables"') for h, _ in scene.nodes):
        scene.node("Interactables", "Node3D", ".")
    M = lambda n: scene.res("res://levels/kit/materials/%s.tres" % n, "Material")
    rot = {"rotation": v3((0, yaw, 0))} if yaw else {}
    scene.node(name + "Body", "StaticBody3D", "Interactables", position=v3((x, y + size[1] / 2, z)), script=scene.res(KB, "Script"),
               size=v3(size), surface=M(mat), solid="false", **rot)
    scene.node(name + "Strap", "StaticBody3D", "Interactables", position=v3((x, y + size[1] + 0.02, z)), script=scene.res(KB, "Script"),
               size=v3((size[0] * 0.5, 0.04, 0.06)), surface=M(strap), solid="false", **rot)
    scene.node(name, "Node3D", "Interactables", position=v3((x, y, z)), script=scene.res(CONTAINER, "Script"),
               puzzle=scene.res("res://data/puzzles/%s.tres" % puzzle_id, "Resource"),
               content_item_ids="PackedStringArray(%s)" % ", ".join('"%s"' % i for i in items),
               counts="PackedInt32Array(%s)" % ", ".join(str(int(c)) for c in counts),
               reach=fmt(1.3), prompt='"%s"' % prompt)
