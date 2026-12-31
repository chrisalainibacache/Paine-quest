# Utilidades compartidas para armar salas (genera .tscn legibles).
import math
from tscn import *
KB = "res://levels/kit/kit_block.gd"
# Material -> tipo de piso (metadato `surface` del StaticBody; sin metadato = concreto)
SURFACE_OF = {"concrete_floor": "concrete", "paving_floor": "concrete", "asphalt": "concrete", "tiles_wall": "tiles",
              "planks": "wood", "wood": "wood", "barrel_wood": "wood", "gravel": "gravel", "metal": "metal", "rust": "metal",
              "iron_green": "metal", "dirt": "dirt"}
M = lambda n: "res://levels/kit/materials/%s.tres" % n
PROP = lambda n: "res://levels/kit/props/%s.tscn" % n
ITEM = lambda n: "res://data/items/%s.tres" % n
DOC = lambda n: "res://data/documents/%s.tres" % n
# Texto del botón ACCIÓN según el objeto que se lee (cada documento es un objeto distinto).
NOTE_PROMPTS = {"notebook": "LEER LIBRETA", "agenda": "LEER AGENDA", "ledger": "LEER LIBRO", "book": "LEER MANUAL", "ticket": "LEER BOLETO",
                "sticky": "LEER NOTA", "crumpled": "LEER PAPEL", "form": "LEER PARTE", "letter": "LEER CARTA", "phone": "LEER MENSAJE"}
IA = lambda n: "res://levels/kit/interact/%s.gd" % n
INF = "res://actors/enemies/infected.tscn"

def add_leo_hint(s, name, pos, lines, show_if=None, hide_if=None, show_item=None, hide_item=None):
    """Pista de Leo (levels/kit/leo_hint.gd): adonde guía a Isabella y qué le dice."""
    p = {"position": v3(pos), "script": s.res("res://levels/kit/leo_hint.gd", "Script"),
         "lines": "PackedStringArray(%s)" % ", ".join('"%s"' % l for l in lines)}
    if show_if: p["show_if_flag"] = '"%s"' % show_if
    if hide_if: p["hide_if_flag"] = '"%s"' % hide_if
    if show_item: p["show_if_item"] = '"%s"' % show_item
    if hide_item: p["hide_if_item"] = '"%s"' % hide_item
    s.node(name, "Marker3D", ".", **p)


def add_story_beat(s, name, lines, requires_flag="", requires_item="", once_flag="", play_now=False, pos=(0, 0, 0),
                   shout_only=False, sounds=None, also_requires="", phone=False):
    """Pieza de historia (levels/kit/story_beat.gd): suena una vez al entrar a la sala, o en cuanto se cumple con play_now.
    shout_only: subtítulos que no pausan. sounds: parámetros de add_sound_cues (lo que se oye antes de las líneas, o a la vez con shout_only)."""
    q = lambda x: x.replace("\\", "\\\\").replace('"', '\\"')
    p = {"position": v3(pos), "script": s.res("res://levels/kit/story_beat.gd", "Script"),
         "lines": "PackedStringArray(%s)" % ", ".join('"%s"' % q(l) for l in lines)}
    if requires_flag: p["requires_flag"] = '"%s"' % requires_flag
    if also_requires: p["also_requires"] = '"%s"' % also_requires
    if requires_item: p["requires_item"] = '"%s"' % requires_item
    if once_flag: p["once_flag"] = '"%s"' % once_flag
    if play_now: p["play_now"] = "true"
    if shout_only: p["shout_only"] = "true"
    if phone: p["phone"] = "true"   # llega un mensaje: zumba y vibra el teléfono
    s.node(name, "Node3D", ".", **p)
    if sounds: add_sound_cues(s, "Sounds", parent=name, **sounds)


def add_sound_cues(s, name, cues, parent=".", tail=0.6, vibrate_ms=0, with_intro=False):
    """Secuencia de sonidos con lugar y tiempo (levels/kit/sound_cues.gd). cues: [(segundo, sonido, dB, tono, (x, y, z)), ...] en
    coordenadas de la sala. with_intro: suena junto con la primera intro."""
    line = lambda c: '"%s:%s:%s:%s:%s"' % (fmt(float(c[0])), c[1], fmt(float(c[2])), fmt(float(c[3])), ",".join(fmt(float(x)) for x in c[4]))
    p = {"script": s.res("res://levels/kit/sound_cues.gd", "Script"), "cues": "PackedStringArray(%s)" % ", ".join(line(c) for c in cues), "tail": fmt(float(tail))}
    if vibrate_ms: p["vibrate_ms"] = str(vibrate_ms)
    if with_intro: p["with_intro"] = "true"
    s.node(name, "Node3D", parent, **p)


def roof_steps(points, start=0.0, gap=0.62, db=0.0, pitch=1.0):
    """Pasos de algo pesado por el techo: uno por punto (x, y, z), con el compás un poco cojo para que no parezca una máquina."""
    out, t = [], start
    for i, at in enumerate(points):
        out.append((round(t, 2), "creature_step_far", db, pitch * (1.0 if i % 2 == 0 else 0.94), at))
        t += gap * (1.0 if i % 2 == 0 else 1.18)
    return out


def add_flag_zone(s, name, center, size, flag, requires_flag=""):
    """Zona invisible (levels/kit/flag_zone.gd): al entrar Isabella marca `flag`. Sirve con un Scene suelto o con un Kit."""
    s.node(name, "Area3D", ".", position=v3(center), script=s.res("res://levels/kit/flag_zone.gd", "Script"), sets_flag='"%s"' % flag,
           **({"requires_flag": '"%s"' % requires_flag} if requires_flag else {}))
    s.node("Zone", "CollisionShape3D", name, shape=s.subres("BoxShape3D", {"size": v3(size)}))


def add_runner(s, name, kind, points, lines, trigger_flag, once_flag, after_sfx="", after_lines=(), chaser_flag="", requires_flag="",
               cloth=None, briefcase=False, speed=0.0, after_pitch=1.0, entry_sfx="", exit_sfx="", exit_door=""):
    """Persona viva que cruza corriendo (levels/kit/fleeing_survivor.gd). Va en «Interactables» para dibujarse en vivo aunque la sala tenga
    fondo prerenderizado. `points`: recorrido en coordenadas de la sala (el último, fuera de cámara). `cloth`: {material: (r, g, b)}."""
    q = lambda x: x.replace("\\", "\\\\").replace('"', '\\"')
    arr = lambda xs: "PackedStringArray(%s)" % ", ".join('"%s"' % q(x) for x in xs)
    p = {"position": v3(points[0]), "script": s.res("res://levels/kit/fleeing_survivor.gd", "Script"), "kind": '"%s"' % kind,
         "points": "PackedVector3Array(%s)" % ", ".join(", ".join(fmt(c) for c in pt) for pt in points),
         "lines": arr(lines), "trigger_flag": '"%s"' % trigger_flag, "once_flag": '"%s"' % once_flag}
    if speed > 0.0: p["speed"] = fmt(float(speed))   # 0 = la del clip de carrera (fleeing_survivor.gd)
    if entry_sfx: p["entry_sfx"] = '"%s"' % entry_sfx
    if exit_sfx: p["exit_sfx"] = '"%s"' % exit_sfx
    if exit_door: p["exit_door"] = 'NodePath("../%s")' % exit_door   # hoja (pieza viva en Interactables) que se abre al salir
    if requires_flag: p["requires_flag"] = '"%s"' % requires_flag
    if after_sfx: p["after_sfx"] = '"%s"' % after_sfx
    if after_pitch != 1.0: p["after_pitch"] = fmt(float(after_pitch))
    if after_lines: p["after_lines"] = arr(after_lines)
    if chaser_flag: p["chaser_flag"] = '"%s"' % chaser_flag
    if briefcase: p["briefcase"] = "true"
    if cloth:
        p["cloth_names"] = arr(list(cloth.keys()))
        p["cloth_colors"] = "PackedColorArray(%s)" % ", ".join("%s, 1" % ", ".join(fmt(float(c)) for c in rgb) for rgb in cloth.values())
    s.node(name, "Node3D", "Interactables", **p)


def add_encounter(s, name, enc_id, kind, entry_path, isabella_mark, lines, seconds, door_pos, actor_cues=(), isabella_cues=(), exit_path=(),
                  arrive_cue="", leave_cue="", cloth=None, briefcase=False, trigger_flag="", requires_flag="", forbid_flag="", skip_if_flag="",
                  once_flag="", delay=1.0, walk_speed=1.0, exit_speed=1.0, exit_clip="Walk", door_sfx="door", close_sfx="door_close",
                  photo=False, backpack=False, after_sfx="", after_pos=(0, 0, 0), after_delay=1.2, after_pitch=1.0, after_db=-9.0,
                  line_variants=None, reel="", reel_flags=()):
    """Escena de encuentro con una persona viva (levels/kit/encounter/encounter_director.gd, ver docs/PLAN_ENCUENTROS.md). Coordenadas de la sala.
    `entry_path`: primer punto = donde aparece (fuera de cámara, junto a la puerta), último = donde se detiene. `exit_path`: vacío = el de entrada al revés.
    `line_variants`: {bandera: líneas} con otra versión del diálogo según lo que Isabella ya sabe (manda la primera bandera que exista).
    `lines` ("Nombre: texto") con su duración en `seconds`; `actor_cues` / `isabella_cues`: un gesto por línea ("nombre@lado:arg;look=player;point=x,y,z@lado")."""
    q = lambda x: x.replace("\\", "\\\\").replace('"', '\\"')
    arr = lambda xs: "PackedStringArray(%s)" % ", ".join('"%s"' % q(x) for x in xs)
    pts = lambda ps: "PackedVector3Array(%s)" % ", ".join(", ".join(fmt(float(c)) for c in pt) for pt in ps)
    p = {"script": s.res("res://levels/kit/encounter/encounter_director.gd", "Script"), "id": '"%s"' % enc_id, "kind": '"%s"' % kind,
         "entry_path": pts(entry_path), "isabella_mark": v3(isabella_mark), "lines": arr(lines),
         "seconds": "PackedFloat32Array(%s)" % ", ".join(fmt(float(x)) for x in seconds), "door_pos": v3(door_pos)}
    if line_variants:
        assert all(len(v) == len(lines) for v in line_variants.values()), "line_variants: misma cantidad de líneas (%s)" % name
        p["line_variants"] = "{%s}" % ", ".join('"%s": %s' % (flag, arr(v)) for flag, v in line_variants.items())
    if exit_path: p["exit_path"] = pts(exit_path)
    if actor_cues: p["actor_cues"] = arr(actor_cues)
    if isabella_cues: p["isabella_cues"] = arr(isabella_cues)
    for key, value in (("arrive_cue", arrive_cue), ("leave_cue", leave_cue), ("trigger_flag", trigger_flag), ("requires_flag", requires_flag),
                       ("forbid_flag", forbid_flag), ("skip_if_flag", skip_if_flag), ("once_flag", once_flag)):
        if value: p[key] = '"%s"' % value
    if exit_clip != "Walk": p["exit_clip"] = '"%s"' % exit_clip
    if door_sfx != "door": p["door_sfx"] = '"%s"' % door_sfx
    if close_sfx != "door_close": p["close_sfx"] = '"%s"' % close_sfx
    if briefcase: p["briefcase"] = "true"
    if photo: p["photo"] = "true"
    if backpack: p["backpack"] = "true"
    if after_sfx:
        p["after_sfx"] = '"%s"' % after_sfx
        p["after_pos"] = v3(after_pos)
        if after_delay != 1.2: p["after_delay"] = fmt(float(after_delay))
        if after_pitch != 1.0: p["after_pitch"] = fmt(float(after_pitch))
        if after_db != -9.0: p["after_db"] = fmt(float(after_db))
    if reel: p["reel"] = '"%s"' % reel   # escena hecha de planos (data/live/<reel>): corre en lugar de esta, que queda de respaldo
    if reel_flags: p["reel_flags"] = arr(reel_flags)
    if delay != 1.0: p["delay"] = fmt(float(delay))
    if walk_speed != 1.0: p["walk_speed"] = fmt(float(walk_speed))
    if exit_speed != 1.0: p["exit_speed"] = fmt(float(exit_speed))
    if cloth:
        p["cloth_names"] = arr(list(cloth.keys()))
        p["cloth_colors"] = "PackedColorArray(%s)" % ", ".join("%s, 1" % ", ".join(fmt(float(c)) for c in rgb) for rgb in cloth.values())
    s.node(name, "Node3D", "Interactables", **p)


class Kit:
    def __init__(self, root_name, room_name, dark=False, intro=None, ambience=""):
        self.s = Scene()
        extra = {}
        if ambience:
            extra["ambience"] = '&"%s"' % ambience
        if dark:
            extra["dark"] = "true"
        if intro:
            extra["intro_lines"] = "PackedStringArray(%s)" % ", ".join('"%s"' % l for l in intro)
        self.s.node(root_name, "Node3D", script=self.s.res("res://levels/kit/room.gd", "Script"), room_name='"%s"' % room_name, **extra)
        for n in ("Interactables", "Enemies", "Cameras", "Spawns"):
            pass
        self._groups = set()

    def group(self, name, parent="."):
        if (parent, name) not in self._groups:
            hidden = {"visible": "false"} if name == "RenderLights" else {}   # luces solo para la foto del fondo
            self.s.node(name, "Node3D", parent, **hidden)
            self._groups.add((parent, name))

    def env(self, bg, ambient, energy, fog, fog_density):
        e = self.s.subres("Environment", {"background_mode": "1", "background_color": col(bg),
            "ambient_light_source": "2", "ambient_light_color": col(ambient), "ambient_light_energy": fmt(energy),
            "fog_enabled": "true", "fog_light_color": col(fog), "fog_density": fmt(fog_density)})
        self.s.node("Environment", "WorldEnvironment", ".", environment=e)

    def block(self, name, parent, pos, size, mat, solid=True, rot=None, visible=True):
        self.group(parent) if "/" not in parent and parent != "." else None
        p = {"position": v3(pos)}
        if rot: p["rotation"] = v3(rot)
        p.update({"script": self.s.res(KB, "Script"), "size": v3(size), "surface": self.s.res(M(mat), "Material")})
        if not solid: p["solid"] = "false"
        if not visible: p["visible"] = "false"   # solo colisión
        surface = SURFACE_OF.get(mat)   # tipo de piso para los pasos (actors/player/footsteps.gd)
        if surface and solid and not any(k in name for k in ("Wall", "Ceiling", "Wainscot")):
            p["metadata/surface"] = '"%s"' % surface
        self.s.node(name, "StaticBody3D", parent, **p)

    def prop(self, name, parent, scene, pos, rot=None, **extra):
        self.group(parent) if "/" not in parent and parent != "." else None
        if rot is None and scene == "travel_poster" and getattr(self, "bounds", None):
            # el afiche va pegado al muro más cercano y mirando hacia la sala (sin girar se leería al revés desde dentro)
            b = self.bounds
            dist = {"+x": pos[0] - b[0], "-x": b[1] - pos[0], "+z": pos[2] - b[2], "-z": b[3] - pos[2]}
            face = min(dist, key=dist.get)
            rot = {"+z": (0, 0, 0), "-z": (0, math.pi, 0), "+x": (0, math.pi / 2, 0), "-x": (0, -math.pi / 2, 0)}[face]
        p = {"position": v3(pos)}
        if rot: p["rotation"] = v3(rot)
        p.update(extra)
        self.s.node(name, None, parent, instance=self.s.res(PROP(scene), "PackedScene"), **p)

    def mesh(self, name, parent, size, material, pos, rot=None):
        self.group(parent) if "/" not in parent and parent != "." else None
        p = {"position": v3(pos)}
        if rot: p["rotation"] = v3(rot)
        p["mesh"] = self.s.subres("BoxMesh", {"size": v3(size)})
        p["material_override"] = material
        self.s.node(name, "MeshInstance3D", parent, **p)

    def emissive(self, color, energy):
        return self.s.subres("StandardMaterial3D", {"albedo_color": col(color), "emission_enabled": "true",
                                                    "emission": col(color), "emission_energy_multiplier": fmt(energy)})

    def light(self, name, parent, pos, color, energy, rng, flicker=False):
        self.group(parent) if "/" not in parent and parent != "." else None
        p = {"position": v3(pos), "light_color": col(color), "light_energy": fmt(energy), "omni_range": fmt(rng)}
        if flicker: p["script"] = self.s.res("res://levels/kit/flicker_light.gd", "Script")
        self.s.node(name, "OmniLight3D", parent, **p)

    def label(self, name, parent, pos, text, size, color, rot=None):
        self.group(parent) if "/" not in parent and parent != "." else None
        p = {"position": v3(pos)}
        if rot: p["rotation"] = v3(rot)
        p.update({"text": '"%s"' % text, "font_size": str(size), "pixel_size": "0.004", "modulate": col(color), "outline_size": "0"})
        self.s.node(name, "Label3D", parent, **p)

    def wall_sign(self, name, pos, text, letters, wall, least=None, depth=0.03, kind=0):
        """Letrero de verdad (levels/kit/wall_sign.gd): placa con pernos y el nombre encima. pos va en el muro; wall = hacia dónde mira:
        '+z', '-z', '+x' o '-x'. Se dibuja encima de la foto de la sala: `least` (ancho, alto) tapa el nombre que la foto traía escrito.
        kind: 0 azul, 1 roja, 2 tarjeta de casillero."""
        self.group("Interactables")
        p = {"position": v3(pos)}
        turn = {"+z": 0, "-z": math.pi, "+x": math.pi / 2, "-x": -math.pi / 2}[wall]
        if turn: p["rotation"] = v3((0, turn, 0))
        p.update({"script": self.s.res("res://levels/kit/wall_sign.gd", "Script"), "text": '"%s"' % text, "letters": fmt(letters)})
        if least: p["least"] = "Vector2(%s, %s)" % (fmt(least[0]), fmt(least[1]))
        if depth != 0.03: p["depth"] = fmt(depth)
        if kind: p["kind"] = str(kind)
        self.s.node(name, "Node3D", "Interactables", **p)

    # --- Interactuables
    def door(self, name, pos, target_room, target_spawn, key=None, lock_id="", locked_text=None, prompt=None, reach=1.3, marker=None, metal_door=False, one_way=False, one_way_origin=True, requires_flag=False, one_way_locked_text=None, bolted=None):
        self.group("Interactables")
        p = {"position": v3(pos), "script": self.s.res(IA("door"), "Script"), "reach": fmt(reach)}
        if target_room: p["target_room"] = '"%s"' % target_room
        if target_spawn: p["target_spawn"] = '"%s"' % target_spawn
        if key: p["key_item"] = self.s.res(ITEM(key), "Resource")
        if lock_id: p["lock_id"] = '"%s"' % lock_id
        if locked_text: p["locked_text"] = '"%s"' % locked_text
        if prompt: p["prompt"] = '"%s"' % prompt
        if marker: p["marker_text"] = '"%s"' % marker
        if metal_door: p["metal_door"] = "true"
        if one_way:
            p["one_way"] = "true"
            p["one_way_origin"] = "true" if one_way_origin else "false"
            if one_way_locked_text: p["one_way_locked_text"] = '"%s"' % one_way_locked_text
        if requires_flag: p["requires_flag"] = "true"
        if bolted: p["bolted_until"], p["bolted_text"] = '"%s"' % bolted[0], '"%s"' % bolted[1]   # (sala que hay que conocer antes, lo que dice)
        self.s.node(name, "Node3D", "Interactables", **p)

    def pickup(self, name, pos, item, count=1, rot=(0, 0, 0), sets_flag=None, held_by=None, loose_position=None):
        self.group("Interactables")
        p = {"position": v3(pos), "script": self.s.res(IA("pickup"), "Script"), "item": self.s.res(ITEM(item), "Resource"),
             "count": str(count), "model_rotation": v3(rot)}
        if sets_flag: p["sets_flag"] = '"%s"' % sets_flag
        if held_by: p["held_by"] = '"%s"' % held_by
        if loose_position: p["loose_position"] = v3(loose_position)
        self.s.node(name, "Node3D", "Interactables", **p)

    def corpse_loot(self, name, pos, item, count=1, rot=(0, 0, 0), sets_flag=None, look_text="", reach=1.3, closeup_from=None, closeup_distance=None, closeup_height=None, closeup_look_up=None):
        """Ítem sobre un cuerpo: al registrarlo, acercamiento de cámara y toma lenta (ver corpse_loot.gd)."""
        self.group("Interactables")
        p = {"position": v3(pos), "script": self.s.res(IA("corpse_loot"), "Script"), "item": self.s.res(ITEM(item), "Resource"),
             "count": str(count), "model_rotation": v3(rot), "reach": fmt(reach)}
        if sets_flag: p["sets_flag"] = '"%s"' % sets_flag
        if look_text: p["look_text"] = '"%s"' % look_text
        if closeup_from: p["closeup_from"] = v3(closeup_from)
        if closeup_distance: p["closeup_distance"] = fmt(closeup_distance)
        if closeup_height: p["closeup_height"] = fmt(closeup_height)
        if closeup_look_up: p["closeup_look_up"] = fmt(closeup_look_up)
        self.s.node(name, "Node3D", "Interactables", **p)

    def note(self, name, pos, doc, paper_rot=(0, 0, 0), paper_scale=1.0, reach=1.4, required_flag="", locked_text="", focus_penalty=0.0, paper_offset=(0, 0, 0), kind=""):
        """Documento legible. `kind` elige el objeto (levels/kit/items/doc_<kind>.tscn, ver doc_props.py) y el texto del botón."""
        self.group("Interactables")
        props = {"position": v3(pos), "script": self.s.res(IA("note"), "Script"),
                 "document": self.s.res(DOC(doc), "Resource"), "reach": fmt(reach)}
        if kind: props["prompt"] = '"%s"' % NOTE_PROMPTS[kind]
        if required_flag: props["required_flag"] = '"%s"' % required_flag
        if locked_text: props["locked_text"] = '"%s"' % locked_text
        if focus_penalty: props["focus_penalty"] = fmt(focus_penalty)
        self.s.node(name, "Node3D", "Interactables", **props)
        extra = {"scale": v3((paper_scale,) * 3)} if paper_scale != 1.0 else {}
        if paper_offset != (0, 0, 0): extra["position"] = v3(paper_offset)   # papel visual separado del punto de interacción
        self.s.node("Paper", None, "Interactables/" + name, instance=self.s.res("res://levels/kit/items/%s.tscn" % ("doc_" + kind if kind else "paper"), "PackedScene"),
                    rotation=v3(paper_rot), **extra)

    def examine(self, name, pos, lines, reach=1.4, known_flag="", unknown_lines=(), sets_flag=""):
        """`known_flag` + `unknown_lines`: lo que se dice si esa bandera falta (gente que Isabella no conoció)."""
        self.group("Interactables")
        arr = lambda xs: "PackedStringArray(%s)" % ", ".join('"%s"' % t for t in xs)
        extra = {"known_flag": '"%s"' % known_flag, "unknown_lines": arr(unknown_lines)} if known_flag else {}
        if sets_flag: extra["sets_flag"] = '"%s"' % sets_flag
        self.s.node(name, "Node3D", "Interactables", position=v3(pos), script=self.s.res(IA("examine_spot"), "Script"),
                    reach=fmt(reach), lines=arr(lines), **extra)

    def interact(self, name, script, pos, **props):
        self.group("Interactables")
        self.s.node(name, "Node3D", "Interactables", position=v3(pos), script=self.s.res(IA(script), "Script"), **props)

    def flag_toggle(self, name, flag, visible_when_set=True, pos=(0, 0, 0)):
        """Nodo contenedor (en Interactables, se ve en vivo aunque la sala tenga fondo prerenderizado) que muestra/oculta a sus hijos
        según una bandera. Los hijos se añaden con parent='Interactables/<name>'."""
        self.group("Interactables")
        props = {"position": v3(pos), "script": self.s.res("res://levels/kit/flag_toggle.gd", "Script"), "flag": '"%s"' % flag}
        if not visible_when_set: props["visible_when_set"] = "false"
        self.s.node(name, "Node3D", "Interactables", **props)
        return "Interactables/" + name

    def flag_light(self, name, parent, pos, color, energy, rng, flag):
        """Luz que se enciende con una bandera (levels/kit/flag_light.gd); si `parent` es un flag_toggle, aparece junto con su foco."""
        self.group(parent) if "/" not in parent and parent != "." else None
        self.s.node(name, "OmniLight3D", parent, position=v3(pos), light_color=col(color), light_energy=fmt(energy), omni_range=fmt(rng),
                    script=self.s.res("res://levels/kit/flag_light.gd", "Script"), required_flag='"%s"' % flag, on_energy=fmt(energy))

    def way_out(self, path, beyond, lines, after_flag=""):
        """Por dónde se arranca de Skull la primera vez: Leo corre adelante y lo grita (levels/kit/way_out.gd). `path`: puntos por el piso."""
        p = {"script": self.s.res("res://levels/kit/way_out.gd", "Script"),
             "path": "PackedVector3Array(%s)" % ", ".join(fmt(float(n)) for at in path for n in at),
             "beyond": '"%s"' % beyond, "lines": "PackedStringArray(%s)" % ", ".join('"Leo: %s"' % l for l in lines)}
        if after_flag: p["after_flag"] = '"%s"' % after_flag
        self.s.node("WayOut", "Node3D", ".", **p)

    def stalker_room(self, keep="", delay=0.0, overhead=False, charge=False, hold_intro=False):
        """Sala donde Skull puede perseguir a Isabella (levels/kit/stalker_room.gd). `keep`: infectado que se queda con él cerca."""
        p = {"script": self.s.res("res://levels/kit/stalker_room.gd", "Script"),
             "body": self.s.res("res://assets/characters/maquinista/maquinista.glb", "PackedScene")}
        if keep: p["keep_infected"] = '"%s"' % keep
        if delay: p["extra_delay"] = fmt(float(delay))
        if overhead: p["overhead"] = "true"
        if charge: p["can_charge"] = "true"
        if hold_intro: p["hold_intro"] = "true"
        self.s.node("StalkerRoom", "Node3D", ".", **p)

    def storage_chest(self, name, pos, reach=1.3):
        self.interact(name, "storage_chest", pos, reach=fmt(reach))

    def _puzzle_resource(self, puzzle):
        return self.s.res("res://data/puzzles/%s.tres" % puzzle, "Resource")

    def code_lock(self, name, pos, puzzle, unlock_id="", reach=1.4, solved_text="", failed_text=""):
        props = {"puzzle": self._puzzle_resource(puzzle), "reach": fmt(reach)}
        if unlock_id: props["unlock_id"] = '"%s"' % unlock_id
        if solved_text: props["solved_text"] = '"%s"' % solved_text
        if failed_text: props["failed_text"] = '"%s"' % failed_text
        self.interact(name, "code_lock", pos, **props)

    def fuse_box(self, name, pos, puzzle, unlock_id="", fuse_item=None, reach=1.4, solved_text="", missing_text=""):
        props = {"puzzle": self._puzzle_resource(puzzle), "reach": fmt(reach)}
        if unlock_id: props["unlock_id"] = '"%s"' % unlock_id
        if solved_text: props["solved_text"] = '"%s"' % solved_text
        if missing_text: props["missing_text"] = '"%s"' % missing_text
        if fuse_item: props["fuse_item"] = self.s.res(ITEM(fuse_item), "Resource")
        self.interact(name, "fuse_box", pos, **props)

    def lever(self, name, pos, puzzle, lever_id, unlock_id="", reach=1.3, required_flag="", blocked_text="", solved_text=""):
        props = {"puzzle": self._puzzle_resource(puzzle), "lever_id": '"%s"' % lever_id, "reach": fmt(reach)}
        if unlock_id: props["unlock_id"] = '"%s"' % unlock_id
        if required_flag: props["required_flag"] = '"%s"' % required_flag
        if blocked_text: props["blocked_text"] = '"%s"' % blocked_text
        if solved_text: props["solved_text"] = '"%s"' % solved_text
        self.interact(name, "lever", pos, **props)

    def lever_sequence(self, name, pos, puzzle, reach=1.4):
        self.interact(name, "lever_sequence", pos, puzzle=self._puzzle_resource(puzzle), reach=fmt(reach))

    def furniture(self, kind, name, pos, face=None, w=None, h=None, d=None, mat=None):
        """Mueble reconocible en `pos` (base en pos.y), con el frente hacia el interior de la sala: cabinet (armario de dos hojas),
        locker (casillero metálico), drawers (archivador de cajones), chest (cofre/caja con tapa y flejes), toolbox (caja de herramientas).
        face = '+x' | '-x' | '+z' | '-z' (hacia dónde mira el frente); si no se da, mira al centro de la sala y se pega al muro más cercano."""
        x, y, z = pos
        spec = {"cabinet": (1.0, 1.9, 0.55, "wood"), "locker": (0.9, 1.9, 0.5, "iron_green"), "drawers": (0.7, 1.3, 0.6, "metal"),
                "chest": (0.95, 0.55, 0.55, "planks"), "toolbox": (0.6, 0.34, 0.3, "paint_red")}[kind]
        w = w or spec[0]; h = h or spec[1]; d = d or spec[2]; mat = mat or spec[3]
        b = getattr(self, "bounds", None)
        if face is None:
            if b:
                dist = {"+x": x - b[0], "-x": b[1] - x, "+z": z - b[2], "-z": b[3] - z}   # frente hacia la sala = lejos del muro más cercano
                face = min(dist, key=dist.get)
            else:
                face = "+z"
        if b:   # pegar la espalda al muro si está a menos de 1 m
            lim = {"+x": (b[0], 0), "-x": (b[1], 0), "+z": (b[2], 1), "-z": (b[3], 1)}[face]
            wall = lim[0]; axis = lim[1]
            cur = (x if axis == 0 else z)
            if abs(cur - wall) < 1.0:
                sgn = 1 if face[0] == "+" else -1
                if axis == 0: x = wall + sgn * (d / 2 + 0.03)
                else: z = wall + sgn * (d / 2 + 0.03)
        fx, fz = {"+x": (1, 0), "-x": (-1, 0), "+z": (0, 1), "-z": (0, -1)}[face]
        lx, lz = -fz, fx            # eje lateral
        def at(f, l, yy):           # f = hacia el frente, l = lateral, yy = alto desde la base
            return (x + fx * f + lx * l, y + yy, z + fz * f + lz * l)
        def sz(a, b2, c):           # (profundidad a, alto b2, ancho c) -> tamaño en ejes del mundo
            return (a, b2, c) if fx != 0 else (c, b2, a)
        self.block(name + "Body", "Furniture", at(0, 0, h / 2), sz(d, h, w), mat)
        front = d / 2 + 0.02
        if kind in ("cabinet", "locker"):
            n = 2 if kind == "cabinet" else 3
            leaf = (w - 0.12) / n
            for i in range(n):
                l = -w / 2 + 0.06 + leaf * (i + 0.5)
                self.block("%sDoor%d" % (name, i), "Furniture", at(front, l, h / 2), sz(0.04, h - 0.18, leaf - 0.03), "planks" if kind == "cabinet" else "metal", solid=False)
                self.block("%sHandle%d" % (name, i), "Furniture", at(front + 0.04, l + (leaf * 0.35 if i < n / 2 else -leaf * 0.35), h * 0.52), sz(0.05, 0.2, 0.04), "metal", solid=False)
            if kind == "cabinet":
                self.block(name + "Crown", "Furniture", at(0.02, 0, h + 0.05), sz(d + 0.1, 0.1, w + 0.1), "planks", solid=False)
            else:
                for i in range(3):   # rejillas de ventilación
                    self.block("%sVent%d" % (name, i), "Furniture", at(front + 0.03, -w / 2 + 0.06 + leaf * (i + 0.5), h - 0.2), sz(0.03, 0.12, leaf * 0.6), "soot", solid=False)
        elif kind == "drawers":
            rows = 3 if h > 0.9 else 2
            for i in range(rows):
                yy = 0.18 + i * (h - 0.3) / rows + (h - 0.3) / rows / 2
                self.block("%sDrawer%d" % (name, i), "Furniture", at(front, 0, yy), sz(0.03, (h - 0.3) / rows - 0.04, w - 0.1), "planks", solid=False)
                self.block("%sPull%d" % (name, i), "Furniture", at(front + 0.04, 0, yy), sz(0.05, 0.04, 0.22), "rust", solid=False)
        elif kind == "chest":
            self.block(name + "Lid", "Furniture", at(0, h + 0.04, 0), sz(d + 0.06, 0.1, w + 0.06), "wood", solid=False)
            for l in (-w * 0.3, w * 0.3):
                self.block("%sBand%d" % (name, int(l > 0)), "Furniture", at(0, l, h / 2 + 0.02), sz(d + 0.04, h + 0.1, 0.07), "metal", solid=False)
            self.block(name + "Latch", "Furniture", at(front + 0.02, 0, h * 0.75), sz(0.04, 0.12, 0.1), "rust", solid=False)
        elif kind == "toolbox":
            self.block(name + "Lid", "Furniture", at(0, h + 0.02, 0), sz(d + 0.02, 0.04, w + 0.02), "metal", solid=False)
            self.block(name + "Handle", "Furniture", at(0, h + 0.1, 0), sz(0.04, 0.05, w * 0.55), "metal", solid=False)
            self.block(name + "Latch", "Furniture", at(front + 0.01, 0, h * 0.8), sz(0.03, 0.08, 0.08), "rust", solid=False)

    def container(self, name, pos, puzzle, item_ids=(), counts=(), reach=1.2, required_flag="", key_item=None, lock_id="", kind=None, face=None, locked_text=None, prompt=None, focus_penalty=0.0, shows=None, **furn):
        """`shows` = (posición relativa, giro, escala): lo que guarda se ve sin registrarlo."""
        if kind:
            self.furniture(kind, name, pos, face=face, **furn)
        ids = "PackedStringArray(%s)" % ", ".join('"%s"' % item_id for item_id in item_ids)
        amounts = "PackedInt32Array(%s)" % ", ".join(str(int(amount)) for amount in counts)
        props = {"puzzle": self._puzzle_resource(puzzle), "content_item_ids": ids,
                 "counts": amounts, "reach": fmt(reach)}
        if required_flag: props["required_flag"] = '"%s"' % required_flag
        if key_item: props["key_item"] = self.s.res(ITEM(key_item), "Resource")
        if lock_id: props["lock_id"] = '"%s"' % lock_id
        if locked_text: props["locked_text"] = '"%s"' % locked_text
        if prompt: props["prompt"] = '"%s"' % prompt
        if focus_penalty: props["focus_penalty"] = fmt(focus_penalty)
        if shows: props.update(shows_at=v3(shows[0]), shows_rotation=v3(shows[1]), shows_scale=fmt(shows[2]))
        self.interact(name, "container", pos, **props)

    def one_way_door(self, name, pos, target_room, target_spawn, lock_id, origin=True, marker=None, reach=1.3):
        self.door(name, pos, target_room, target_spawn, lock_id=lock_id, marker=marker,
                  reach=reach, one_way=True, one_way_origin=origin)

    # --- Infectados
    def infected(self, name, pos, yaw=0.0, state="idle", heavy=False, requires_flag=None, kind=None, pose=None, appear_flag=None, cloth=None, briefcase=False, tool=None):
        self.group("Enemies")
        p = {"position": v3(pos)}
        if yaw: p["rotation"] = v3((0, yaw, 0))
        if heavy: kind = "infected_heavy"
        if kind: p["data"] = self.s.res("res://data/enemies/%s.tres" % kind, "Resource")
        if state != "idle": p["start_state"] = '"%s"' % state
        if pose: p["corpse_pose"] = '"%s"' % pose
        if requires_flag: p["requires_flag"] = '"%s"' % requires_flag
        if appear_flag: p["appear_flag"] = '"%s"' % appear_flag
        if tool: p["tool"] = self.s.res("res://data/enemies/tools/%s.tres" % tool, "Resource")   # hacha o tijera de podar en la mano
        if briefcase: p["corpse_briefcase"] = "true"   # cadáver que aprieta su maletín
        if cloth:   # {material: (r, g, b)}: ropa de un color propio (actors/enemies/cloth_tint.gd)
            p["cloth_names"] = "PackedStringArray(%s)" % ", ".join('"%s"' % n for n in cloth)
            p["cloth_colors"] = "PackedColorArray(%s)" % ", ".join("%s, 1" % ", ".join(fmt(float(c)) for c in rgb) for rgb in cloth.values())
        self.s.node(name, None, "Enemies", instance=self.s.res(INF, "PackedScene"), **p)

    def dying(self, name, pos, yaw, kind, pose, survivor_id, lines, death_lines, gives_item="", gives_amount=0, gives_flag="",
              rise_after_s=20.0, rise_flag="", wound_bones=(), gives_clip=-1, known_flag="", unknown_lines=(), civil=False, scene="", scene_rises=False):
        """Moribundo (actors/enemies/dying_survivor.gd): mordido que todavía habla. Es un infectado con start_state «dying» y un hijo
        «Survivor» con el diálogo. Nunca en salas seguras. `pose`: lying | sit_wall | sit_seat | sit_leg. `civil`: piel y ropa de persona hasta que se levanta. La pista de Leo va aparte (hide_if='talked:<id>')."""
        self.infected(name, pos, yaw=yaw, state="dying", kind=kind, pose=pose)
        q = lambda x: x.replace("\\", "\\\\").replace('"', '\\"')
        arr = lambda xs: "PackedStringArray(%s)" % ", ".join('"%s"' % q(x) for x in xs)
        p = {"script": self.s.res("res://actors/enemies/dying_survivor.gd", "Script"), "survivor_id": '"%s"' % survivor_id,
             "lines": arr(lines), "death_lines": arr(death_lines), "rise_after_s": fmt(float(rise_after_s))}
        if gives_item: p["gives_item"] = '"%s"' % gives_item; p["gives_amount"] = str(int(gives_amount) or 1)
        if gives_flag: p["gives_flag"] = '"%s"' % gives_flag
        if gives_clip >= 0: p["gives_clip"] = str(int(gives_clip))
        if rise_flag: p["rise_flag"] = '"%s"' % rise_flag
        if wound_bones: p["wound_bones"] = arr(wound_bones)
        if civil: p["civil"] = "true"
        if known_flag: p["known_flag"] = '"%s"' % known_flag; p["unknown_lines"] = arr(unknown_lines)
        if scene: p["scene"] = 'NodePath("%s")' % scene   # LiveCue con la conversación completa
        if scene_rises: p["scene_rises"] = "true"
        self.s.node("Survivor", "Node3D", "Enemies/" + name, **p)

    # --- Cámaras y apariciones
    def camera(self, name, zone_center, zone_size, cam_pos, target, fov=60.0, priority=0):
        self.group("Cameras")
        p = {"position": v3(zone_center), "script": self.s.res("res://levels/kit/camera_zone.gd", "Script")}
        if priority: p["camera_priority"] = str(priority)
        self.s.node(name, "Area3D", "Cameras", **p)
        self.s.node("Zone", "CollisionShape3D", "Cameras/" + name, shape=self.s.subres("BoxShape3D", {"size": v3(zone_size)}))
        rel = tuple(cam_pos[i] - zone_center[i] for i in range(3))
        self.s.node("Camera", "Camera3D", "Cameras/" + name, position=v3(rel), rotation=v3(look_rotation(cam_pos, target)),
                    fov=fmt(float(fov)), near="0.1", far="30.0")

    def spawn(self, name, pos, facing):
        """facing: dirección hacia donde mira Isabella al aparecer (vector XZ)."""
        self.group("Spawns")
        # El marcador mira hacia -Z; su giro debe apuntar -Z hacia `facing`.
        yaw = math.atan2(-facing[0], -facing[1])
        self.s.node(name, "Marker3D", "Spawns", position=v3(pos), rotation=v3((0, yaw, 0)))

    # --- Caja cerrada (piso, cielo y 4 muros) con zócalo opcional
    def shell(self, x0, x1, z0, z1, h, floor="concrete_floor", wall="plaster_wall", ceiling="concrete_wall", wainscot=None, walls=None):
        W, D = x1 - x0, z1 - z0
        cx, cz = (x0 + x1) / 2, (z0 + z1) / 2
        self.bounds = (x0, x1, z0, z1)
        walls = walls or {}
        self.block("Floor", "Shell", (cx, -0.5, cz), (W + 0.6, 1, D + 0.6), floor)
        if ceiling:
            self.block("Ceiling", "Shell", (cx, h + 0.05, cz), (W + 0.6, 0.1, D + 0.6), ceiling)
        self.block("NorthWall", "Shell", (cx, h / 2, z0 - 0.15), (W + 0.6, h, 0.3), walls.get("N", wall))
        self.block("SouthWall", "Shell", (cx, h / 2, z1 + 0.15), (W + 0.6, h, 0.3), walls.get("S", wall))
        self.block("WestWall", "Shell", (x0 - 0.15, h / 2, cz), (0.3, h, D), walls.get("W", wall))
        self.block("EastWall", "Shell", (x1 + 0.15, h / 2, cz), (0.3, h, D), walls.get("E", wall))
        if wainscot:
            for n, pos, size in [("N", (cx, 0.6, z0 + 0.02), (W, 1.2, 0.04)), ("S", (cx, 0.6, z1 - 0.02), (W, 1.2, 0.04)),
                                 ("W", (x0 + 0.02, 0.6, cz), (0.04, 1.2, D)), ("E", (x1 - 0.02, 0.6, cz), (0.04, 1.2, D))]:
                self.block("Wainscot" + n, "Shell", pos, size, wainscot, solid=False)

    def wall_label(self, name, parent, pos, text, size, color, wall):
        """Cartel de texto pegado a un muro y girado hacia el interior de la sala.
        wall = hacia dónde mira el cartel: '+z', '-z', '+x' o '-x' (un Label3D sin girar se ve al revés desde el otro lado)."""
        rot = {"+z": (0, 0, 0), "-z": (0, math.pi, 0), "+x": (0, math.pi / 2, 0), "-x": (0, -math.pi / 2, 0)}[wall]
        self.label(name, parent, pos, text, size, color, rot=rot)

    def door_frame(self, name, x, z, axis, width=1.1, wall_side=1, panel="planks", group="Doors", base_y=0.0, sign=None):
        """Puerta dibujada en un muro. axis 'x' = muro a lo largo de X (norte/sur); 'z' = muro este/oeste.
        wall_side: hacia dónde queda la sala respecto del muro (+1/-1) para separar del muro.
        Lleva hoja con tableros, manija y umbral. `sign` se ignora a propósito: el cartel con el destino sobre
        el dintel se quitó (se veía mal); queda el parámetro para no tocar los generadores."""
        g = group
        off = 0.04 * wall_side
        if axis == "x":
            self.block(name + "Panel", g, (x, base_y + 1.1, z + off), (width, 2.2, 0.06), panel, solid=False)
            self.block(name + "FrameL", g, (x - width / 2 - 0.06, base_y + 1.2, z + off * 1.5), (0.1, 2.4, 0.1), "wood", solid=False)
            self.block(name + "FrameR", g, (x + width / 2 + 0.06, base_y + 1.2, z + off * 1.5), (0.1, 2.4, 0.1), "wood", solid=False)
            self.block(name + "Lintel", g, (x, base_y + 2.45, z + off * 1.5), (width + 0.22, 0.1, 0.1), "wood", solid=False)
            for tag, y in (("Top", 1.65), ("Low", 0.62)):
                self.block(name + "Inset" + tag, g, (x, base_y + y, z + off * 1.6), (width * 0.72, 0.85, 0.02), "wood", solid=False)
            self.block(name + "Handle", g, (x + width * 0.36, base_y + 1.05, z + off * 2.4), (0.07, 0.11, 0.05), "metal", solid=False)
            self.block(name + "Sill", g, (x, base_y + 0.03, z + off * 3.0), (width + 0.24, 0.06, 0.26), "concrete_floor", solid=False)
        else:
            self.block(name + "Panel", g, (x + off, base_y + 1.1, z), (0.06, 2.2, width), panel, solid=False)
            self.block(name + "FrameL", g, (x + off * 1.5, base_y + 1.2, z - width / 2 - 0.06), (0.1, 2.4, 0.1), "wood", solid=False)
            self.block(name + "FrameR", g, (x + off * 1.5, base_y + 1.2, z + width / 2 + 0.06), (0.1, 2.4, 0.1), "wood", solid=False)
            self.block(name + "Lintel", g, (x + off * 1.5, base_y + 2.45, z), (0.1, 0.1, width + 0.22), "wood", solid=False)
            for tag, y in (("Top", 1.65), ("Low", 0.62)):
                self.block(name + "Inset" + tag, g, (x + off * 1.6, base_y + y, z), (0.02, 0.85, width * 0.72), "wood", solid=False)
            self.block(name + "Handle", g, (x + off * 2.4, base_y + 1.05, z + width * 0.36), (0.05, 0.11, 0.07), "metal", solid=False)
            self.block(name + "Sill", g, (x + off * 3.0, base_y + 0.03, z), (0.26, 0.06, width + 0.24), "concrete_floor", solid=False)

    def reserve(self, pos):
        """Guarda el hueco de un interactuable quitado: el relleno automático (detail.dress, _clear_approaches) queda igual que antes y
        el fondo prerenderizado sigue coincidiendo con la sala (no hay que re-renderizar)."""
        if not hasattr(self, "_occupied"):
            self._occupied = []
        self._occupied.append((pos[0], pos[2]))

    def untracked(self):
        """Bloque `with k.untracked():` para agregar interactuables nuevos SIN mover el relleno automático (no cuentan como ocupados)."""
        kit = self

        class _Untracked:
            def __enter__(self):
                self.n = len(getattr(kit, "_occupied", []))

            def __exit__(self, *exc):
                if hasattr(kit, "_occupied"):
                    del kit._occupied[self.n:]
        return _Untracked()

    def live_group(self, name, pos=(0, 0, 0)):
        """Grupo en Interactables (se dibuja en vivo, también con fondo prerenderizado). Devuelve la ruta para usarla como `parent`."""
        self.group("Interactables")
        self.s.node(name, "Node3D", "Interactables", position=v3(pos))
        return "Interactables/" + name

    def bag(self, name, pos, puzzle, items, counts, kind="bolso", yaw=0.0):
        """Bolso o mochila de munición junto a un estallido (tools/level_gen/bags.py). `pos` con y en el piso."""
        import bags
        bags.add_bag(self.s, name, pos, puzzle, items, counts, kind, yaw)

    def flag_zone(self, name, center, size, flag, requires_flag=""):
        """Zona invisible (levels/kit/flag_zone.gd): al entrar Isabella marca `flag` (dispara infectados con appear_flag)."""
        add_flag_zone(self.s, name, center, size, flag, requires_flag)

    def runner(self, name, kind, points, lines, trigger_flag, once_flag, after_sfx="", after_lines=(), chaser_flag="", **extra):
        """Gente viva que huye (fleeing_survivor.gd): aparece en points[0] al existir `trigger_flag`, cruza corriendo gritando `lines` (subtítulos
        que no bloquean) y desaparece en el último punto (fuera de cámara). Ver add_runner para requires_flag, cloth, briefcase, speed, entry_sfx / exit_sfx (sonido de la puerta por donde entra y sale)."""
        self.group("Interactables")
        add_runner(self.s, name, kind, points, lines, trigger_flag, once_flag, after_sfx, after_lines, chaser_flag, **extra)

    def encounter(self, name, enc_id, kind, entry_path, isabella_mark, lines, seconds, door_pos, **extra):
        """Escena de encuentro con una persona viva y franjas de cine (add_encounter). Va en Interactables (se dibuja en vivo)."""
        self.group("Interactables")
        add_encounter(self.s, name, enc_id, kind, entry_path, isabella_mark, lines, seconds, door_pos, **extra)

    def live_cue(self, name, cue_id, requires=(), item="", area=(), forbid=(), once="", sets=(), delay=0.6, by_hand=False, needs_calm=True, reveals=(), hides=(), on_arrival=False):
        """Escena hecha de planos que parte sola (levels/kit/live/live_cue.gd). `area`: (x0, z0, x1, z1) donde tiene que estar Isabella."""
        arr = lambda xs: "PackedStringArray(%s)" % ", ".join('"%s"' % x for x in xs)
        p = {"script": self.s.res("res://levels/kit/live/live_cue.gd", "Script"), "id": '"%s"' % cue_id}
        if requires: p["requires_flags"] = arr(requires)
        if item: p["requires_item"] = '"%s"' % item
        if area: p["area"] = "PackedFloat32Array(%s)" % ", ".join(fmt(float(x)) for x in area)
        if forbid: p["forbid_flags"] = arr(forbid)
        if once: p["once_flag"] = '"%s"' % once
        if sets: p["sets_flags"] = arr(sets)
        if delay != 0.6: p["delay"] = fmt(float(delay))
        if by_hand: p["by_hand"] = "true"
        if on_arrival: p["on_arrival"] = "true"   # la corre SceneLoader al llegar, antes de mostrar la sala
        if not needs_calm: p["needs_calm"] = "false"
        for key, nodes in (("reveals", reveals), ("hides", hides)):   # rutas desde la sala
            if nodes: p[key] = "Array[NodePath]([%s])" % ", ".join('NodePath("../../%s")' % n for n in nodes)
        self.group("Interactables")
        self.s.node(name, "Node3D", "Interactables", **p)

    def live_person(self, name, folder, clip, model, pos, talks, seen=""):
        """Persona que sigue en la sala después de su escena (levels/kit/live/live_person.gd): repite `clip` de data/live/<folder>/ y conversa.
        `talks`: una lista de líneas por cada vez que se le habla. Va oculta en `reveals` de la escena; al volver a la sala ya se fue."""
        arr = lambda xs: "PackedStringArray(%s)" % ", ".join('"%s"' % x for x in xs)
        self.group("Interactables")
        self.s.node(name, "Node3D", "Interactables", position=v3(pos), script=self.s.res("res://levels/kit/live/live_person.gd", "Script"), prompt='"HABLAR"', reach="1.7",
                    clip='"res://data/live/%s/%s.res"' % (folder, clip), model='"%s"' % model, gone_flag='"%s"' % (seen or "cinematic:" + folder),
                    talks="Array[PackedStringArray]([%s])" % ", ".join(arr(t) for t in talks))

    def story_beat(self, name, lines, **conditions):
        add_story_beat(self.s, name, lines, **conditions)

    def sound_cues(self, name, cues, **extra):
        add_sound_cues(self.s, name, cues, **extra)

    def leo_hint(self, name, pos, lines, **conditions):
        add_leo_hint(self.s, name, pos, lines, **conditions)

    def save(self, path):
        self._clear_approaches()
        self._open_door_gaps()
        self.s.save(path)

    def _open_door_gaps(self, margin=0.3):
        """El zócalo, la moldura, el rodapié, las pilastras, las ventanas y los faroles de detail.dress corren por todo el muro y se
        cruzaban con las puertas (las dejaban «cortadas» o tapadas). Aquí se parten o se quitan donde hay una puerta en un muro N/S."""
        import re
        vec_re = re.compile(r"Vector3\(([-0-9.e]+), ([-0-9.e]+), ([-0-9.e]+)\)")

        def vec(props, key):
            m = vec_re.search(str(props.get(key, "")))
            return tuple(float(g) for g in m.groups()) if m else None

        gaps = []   # (x0, x1, z) de cada puerta dibujada en un muro a lo largo de X
        for header, props in self.s.nodes:
            if re.match(r'\[node name="[^"]*Panel"[^\]]*parent="Doors"', header):
                pos, size = vec(props, "position"), vec(props, "size")
                if pos and size and size[0] >= size[2]:
                    gaps.append((pos[0] - size[0] / 2 - margin, pos[0] + size[0] / 2 + margin, pos[2]))
        if not gaps:
            return

        def near(z, tol=0.45):
            return [(a, b) for a, b, gz in gaps if abs(gz - z) < tol]

        def hits(x, half, z):
            return any(x + half > a and x - half < b for a, b in near(z))

        windows_out = set()
        for header, props in self.s.nodes:
            m = re.match(r'\[node name="Window(\d+)"[^\]]*parent="Detail"', header)
            pos = vec(props, "position")
            if m and pos and hits(pos[0], 0.8, pos[2]):
                windows_out.add(m.group(1))
        kept = []
        for header, props in self.s.nodes:
            nm = re.match(r'\[node name="([^"]+)"[^\]]*parent="Detail"', header)
            pos = vec(props, "position")
            if not nm or not pos:
                kept.append((header, props))
                continue
            name = nm.group(1)
            wm = re.match(r"(?:Window|Sill|Lintel)(\d+)$|Bar(\d+)_\d+$", name)
            if wm and (wm.group(1) or wm.group(2)) in windows_out:
                continue
            if re.match(r"Pilaster[NS]\d+$", name) and hits(pos[0], 0.15, pos[2]):
                continue
            if re.match(r"WallLantern\d+$", name) and hits(pos[0], 0.3, pos[2]):
                continue
            if re.match(r"Conduit\d+$", name) and hits(pos[0], 0.05, pos[2]):
                continue
            if re.match(r"(DadoMid|DadoCap|Base)[NS]$", name):
                size = vec(props, "size")
                cuts = sorted(near(pos[2]))
                if size and cuts:
                    lo, hi = pos[0] - size[0] / 2, pos[0] + size[0] / 2
                    segs, cur = [], lo
                    for a, b in cuts:
                        if a > cur:
                            segs.append((cur, min(a, hi)))
                        cur = max(cur, b)
                    if cur < hi:
                        segs.append((cur, hi))
                    for i, (a, b) in enumerate(segs):
                        if b - a < 0.25:
                            continue
                        np = dict(props)
                        np["position"] = v3(((a + b) / 2, pos[1], pos[2]))
                        np["size"] = v3((b - a, size[1], size[2]))
                        kept.append((header.replace('name="%s"' % name, 'name="%s%s"' % (name, "" if i == 0 else "_%d" % (i + 1)), 1), np))
                    continue
            kept.append((header, props))
        self.s.nodes = kept

    def _clear_approaches(self, radius=1.8):
        """Quita el relleno de detail.dress y de las salas de Maestranza (Extra<n>, Fill<n>) que quedó a menos de `radius` m de una puerta, aparición o interactuable:
        nada tapa el paso ni el acceso a un objeto."""
        occupied = getattr(self, "_occupied", [])
        if not occupied:
            return
        import re
        kept = []
        for header, props in self.s.nodes:
            m = re.search(r"Vector3\(([-0-9.e]+), ([-0-9.e]+), ([-0-9.e]+)\)", str(props.get("position", "")))
            if re.match(r'\[node name="(Extra|Fill)\d+"', header) and m:
                x, z = float(m.group(1)), float(m.group(3))
                if any(math.hypot(x - ox, z - oz) < radius for ox, oz in occupied):
                    continue
            kept.append((header, props))
        self.s.nodes = kept


# --- Calcomanías (grafitis, sangre, hoyos, manchas) -----------------------
DECAL_SCENE = "res://levels/kit/props/decal.tscn"
DECAL_TEX = lambda n: ("res://assets/environment/graffiti/%s.png" % n) if (n.startswith("graffiti") or n.startswith("mural")) \
    else "res://assets/environment/decals/%s.png" % n
NORMALS = {"+z": (0.0, 0.0), "-z": (0.0, math.pi), "+x": (0.0, math.pi / 2), "-x": (0.0, -math.pi / 2)}

def add_decal(s, parent, name, tex, pos, size, normal, rot=0.0, tint=None, opacity=1.0, wear=0.0):
    """normal: hacia dónde mira la calcomanía (+z, -z, +x, -x) o 'up' para el piso (rot = giro en el piso)."""
    if isinstance(size, (int, float)):
        size = (size, size)
    if normal == "up":
        r = (-math.pi / 2, rot, 0.0)
    else:
        r = (NORMALS[normal][0], NORMALS[normal][1], rot)
    p = {"position": v3(pos), "rotation": v3(r), "texture": s.res(DECAL_TEX(tex), "Texture2D"), "size": "Vector2(%s, %s)" % (fmt(float(size[0])), fmt(float(size[1])))}
    if tint: p["tint"] = col(tint)
    if opacity != 1.0: p["opacity"] = fmt(float(opacity))
    if wear: p["wear"] = fmt(float(wear))
    s.node(name, None, parent, instance=s.res(DECAL_SCENE, "PackedScene"), **p)

def decal(self, name, tex, pos, size, normal, rot=0.0, tint=None, opacity=1.0, wear=0.0):
    self.group("Decals")
    add_decal(self.s, "Decals", name, tex, pos, size, normal, rot, tint, opacity, wear)

Kit.decal = decal


# --- Registro de lo ocupado: detail.dress no pone mobiliario sobre spawns, puertas ni objetos interactivos ---
_OCCUPY = ("spawn", "door", "pickup", "note", "examine", "interact", "infected", "storage_chest", "code_lock", "fuse_box",
           "lever", "lever_sequence", "container", "one_way_door")


def _track_occupied(name):
    if not hasattr(Kit, name):
        return
    original = getattr(Kit, name)

    def wrapped(self, *args, **kw):
        for a in args:
            if isinstance(a, (tuple, list)) and len(a) == 3 and all(isinstance(v, (int, float)) for v in a):
                if not hasattr(self, "_occupied"):
                    self._occupied = []
                self._occupied.append((a[0], a[2]))
                break
        return original(self, *args, **kw)
    setattr(Kit, name, wrapped)


for _name in _OCCUPY:
    _track_occupied(_name)
