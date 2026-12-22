import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tscn import *
s = Scene()
panel = s.subres("StyleBoxFlat", {"bg_color": col((0.04, 0.045, 0.05, 0.85)), "border_width_left": "2", "border_width_top": "2",
    "border_width_right": "2", "border_width_bottom": "2", "border_color": col((0.4, 0.37, 0.3, 0.8))})
TXT = col((0.9, 0.87, 0.8)); DIM = col((0.6, 0.57, 0.5))
def rect(**kw):
    d = {}
    for k in ("left", "top", "right", "bottom"):
        if k in kw: d["offset_" + k] = fmt(float(kw[k]))
    return d
def label(name, parent, text, size, color=TXT, **kw):
    s.node(name, "Label", parent, text='"%s"' % text, theme_override_font_sizes_font_size=str(size),
           theme_override_colors_font_color=color, **kw)
def button(name, parent, text, size=24, **kw):
    s.node(name, "Button", parent, text='"%s"' % text, theme_override_font_sizes_font_size=str(size), focus_mode="0", **kw)

s.node("InventoryMenu", "CanvasLayer", script=s.res("res://ui/inventory/inventory_menu.gd", "Script"), layer="20")
s.node("Root", "Control", ".", anchors_preset="15", anchor_right="1.0", anchor_bottom="1.0", grow_horizontal="2", grow_vertical="2")
s.node("Shade", "TextureRect", "Root", anchors_preset="15", anchor_right="1.0", anchor_bottom="1.0", grow_horizontal="2", grow_vertical="2",
       texture=s.res("res://assets/ui/kit/background.png", "Texture2D"), expand_mode="1", stretch_mode="0", modulate=col((1, 1, 1, 0.97)))
# Encabezado: título, pestañas y cerrar.
s.node("Header", "HBoxContainer", "Root", anchors_preset="10", anchor_right="1.0", grow_horizontal="2",
       theme_override_constants_separation="10", **rect(left=40, top=22, right=-40, bottom=92))
label("Title", "Root/Header", "MOCHILA", 38, col((0.85, 0.72, 0.5)), size_flags_horizontal="3", vertical_alignment="1")
# Interruptor de gráficos (Retro / Moderno): se compara en la misma sala.
button("Graphics", "Root/Header", "GRÁFICOS: RETRO", 20, custom_minimum_size="Vector2(190, 64)",
       script=s.res("res://ui/graphics_toggle.gd", "Script"))
button("Brightness", "Root/Header", "BRILLO 3/5", 20, custom_minimum_size="Vector2(112, 64)",
       script=s.res("res://ui/brightness_toggle.gd", "Script"))
button("Diag", "Root/Header", "DIAG", 20, custom_minimum_size="Vector2(70, 64)",
       script=s.res("res://ui/diag_toggle.gd", "Script"))
button("Options", "Root/Header", "OPCIONES", 20, custom_minimum_size="Vector2(128, 64)")
button("ItemsTab", "Root/Header", "OBJETOS", 22, toggle_mode="true", custom_minimum_size="Vector2(124, 64)")
button("NotesTab", "Root/Header", "NOTAS", 22, toggle_mode="true", custom_minimum_size="Vector2(106, 64)")
button("KeysTab", "Root/Header", "LLAVES", 22, toggle_mode="true", custom_minimum_size="Vector2(106, 64)")
button("MapTab", "Root/Header", "MAPA", 22, toggle_mode="true", custom_minimum_size="Vector2(90, 64)")
button("ChestTab", "Root/Header", "BAÚL", 22, toggle_mode="true", custom_minimum_size="Vector2(96, 64)")
button("Close", "Root/Header", "CERRAR", 22, custom_minimum_size="Vector2(116, 64)")
# Estado de Isabella.
s.node("Status", "Panel", "Root", **rect(left=40, top=118, right=330, bottom=430))
label("Label", "Root/Status", "ESTADO", 22, DIM, **rect(left=18, top=12, right=270, bottom=42))
s.node("Ecg", "Control", "Root/Status", script=s.res("res://ui/inventory/ecg.gd", "Script"), **rect(left=18, top=48, right=272, bottom=150))
label("Condition", "Root/Status", "BIEN", 30, TXT, **rect(left=18, top=158, right=272, bottom=198))
label("WeaponTitle", "Root/Status", "ARMA", 22, DIM, **rect(left=18, top=214, right=272, bottom=242))
label("Weapon", "Root/Status", "Pistola", 22, TXT, autowrap_mode="3", **rect(left=18, top=244, right=272, bottom=306))
# Casillas.
s.node("Grid", "GridContainer", "Root", columns="8", theme_override_constants_h_separation="10",
       theme_override_constants_v_separation="10", **rect(left=360, top=118, right=1240, bottom=450))
# Información del ítem.
s.node("Info", "Panel", "Root", **rect(left=360, top=404, right=1240, bottom=694))
label("Name", "Root/Info", "", 30, col((0.85, 0.72, 0.5)), **rect(left=24, top=14, right=840, bottom=54))
label("Description", "Root/Info", "", 24, TXT, autowrap_mode="3", **rect(left=24, top=60, right=600, bottom=210))
s.node("Buttons", "VBoxContainer", "Root/Info", theme_override_constants_separation="8", **rect(left=640, top=60, right=856, bottom=280))
button("Use", "Root/Info/Buttons", "USAR", 24, custom_minimum_size="Vector2(0, 50)")
button("Examine", "Root/Info/Buttons", "EXAMINAR", 24, custom_minimum_size="Vector2(0, 50)")
button("Combine", "Root/Info/Buttons", "COMBINAR", 24, custom_minimum_size="Vector2(0, 50)")
button("Discard", "Root/Info/Buttons", "DESCARTAR", 24, custom_minimum_size="Vector2(0, 50)")
button("Move", "Root/Info/Buttons", "GUARDAR", 24, custom_minimum_size="Vector2(0, 50)")
s.node("RewardButtons", "HBoxContainer", "Root/Info", theme_override_constants_separation="14", **rect(left=24, top=220, right=856, bottom=276))
button("RewardAmmo", "Root/Info/RewardButtons", "VER ANUNCIO: +MUNICIÓN", 19, size_flags_horizontal="3", custom_minimum_size="Vector2(0, 56)")
button("RewardHeal", "Root/Info/RewardButtons", "VER ANUNCIO: +1 CURATIVO", 19, size_flags_horizontal="3", custom_minimum_size="Vector2(0, 56)")
# Notas.
s.node("Notes", "ScrollContainer", "Root", **rect(left=360, top=118, right=1240, bottom=694))
# Cuadrícula de 2 columnas: caben 18 notas sin tener que arrastrar (con 10 en una
# sola columna, las 3 más nuevas quedaban fuera de la pantalla).
s.node("List", "GridContainer", "Root/Notes", columns="2", size_flags_horizontal="3",
       theme_override_constants_h_separation="12", theme_override_constants_v_separation="10")
# Llaves: lista separada, no consume casillas de la mochila.
s.node("Keys", "ScrollContainer", "Root", **rect(left=360, top=118, right=1240, bottom=694))
s.node("List", "VBoxContainer", "Root/Keys", size_flags_horizontal="3",
       theme_override_constants_separation="12")
# Mapa de zona: se activa solo cuando Isabella encuentra el mapa correspondiente.
# Más ancho que las otras pestañas y sin título ni leyenda de texto: el plano ocupa todo
# el espacio y la leyenda la dibuja zone_map_view.gd (3c769fe).
s.node("Map", "ScrollContainer", "Root", vertical_scroll_mode="0", **rect(left=360, top=118, right=1580, bottom=694))
s.node("Content", "VBoxContainer", "Root/Map", size_flags_horizontal="3",
       theme_override_constants_separation="12")
s.node("MapView", "Control", "Root/Map/Content", script=s.res("res://ui/inventory/zone_map_view.gd", "Script"),
       custom_minimum_size="Vector2(1220, 560)", size_flags_horizontal="3", size_flags_vertical="3", mouse_filter="1")
# Examinar: el ítem en grande, se gira con el dedo.
s.node("Examine", "Control", "Root", anchors_preset="15", anchor_right="1.0", anchor_bottom="1.0", grow_horizontal="2", grow_vertical="2")
s.node("Shade", "ColorRect", "Root/Examine", anchors_preset="15", anchor_right="1.0", anchor_bottom="1.0", grow_horizontal="2", grow_vertical="2",
       color=col((0, 0, 0, 0.92)))
s.node("View", "SubViewportContainer", "Root/Examine", script=s.res("res://ui/inventory/item_view.gd", "Script"),
       anchors_preset="5", anchor_left="0.5", anchor_right="0.5", grow_horizontal="2", spin_speed="0.25", draggable="true",
       **rect(left=-330, top=30, right=330, bottom=500))
label("Name", "Root/Examine", "", 32, col((0.85, 0.72, 0.5)), anchors_preset="5", anchor_left="0.5", anchor_right="0.5",
      horizontal_alignment="1", **rect(left=-500, top=505, right=500, bottom=545))
label("Description", "Root/Examine", "", 24, TXT, anchors_preset="5", anchor_left="0.5", anchor_right="0.5",
      horizontal_alignment="1", autowrap_mode="3", **rect(left=-500, top=548, right=500, bottom=650))
label("Hint", "Root/Examine", "Arrastra para girar", 18, DIM, **rect(left=40, top=660, right=400, bottom=690))
button("Close", "Root/Examine", "VOLVER", 24, anchors_preset="1", anchor_left="1.0", anchor_right="1.0", grow_horizontal="0",
       custom_minimum_size="Vector2(170, 64)", **rect(left=-210, top=22, right=-40, bottom=86))
s.save(REPO + "/ui/inventory/inventory_menu.tscn")
print("inventory ok")
