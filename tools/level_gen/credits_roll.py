import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tscn import *
# Créditos que suben al terminar el último capítulo publicado. El texto está en ui/chapter_end/credits_text.gd.
s = Scene()
FULL = dict(anchors_preset="15", anchor_right="1.0", anchor_bottom="1.0", grow_horizontal="2", grow_vertical="2")
CREAM, RED = (0.94, 0.9, 0.82), (0.59, 0.1, 0.086)
s.node("CreditsRoll", "Control", script=s.res("res://ui/chapter_end/credits_roll.gd", "Script"), clip_contents="true", **FULL)
s.node("Background", "ColorRect", ".", color=col((0, 0, 0)), **FULL)
for name in ("PictureA", "PictureB"):
    s.node(name, "TextureRect", ".", mouse_filter="2", expand_mode="1", stretch_mode="0", texture_filter="2")
# De izquierda (se ve la sala) a derecha (casi negro, para que el texto se lea).
fade = s.subres("Gradient", {"offsets": "PackedFloat32Array(0, 0.3, 0.6, 1)",
                             "colors": "PackedColorArray(0, 0, 0, 0.12, 0, 0, 0, 0.04, 0, 0, 0, 0.89, 0, 0, 0, 0.94)"})
s.node("Shade", "TextureRect", ".", mouse_filter="2", expand_mode="1",
       texture=s.subres("GradientTexture2D", {"gradient": fade, "width": "256", "height": "4"}), **FULL)
s.node("Dark", "ColorRect", ".", mouse_filter="2", color=col((0, 0, 0, 0)), **FULL)
s.node("Column", "Control", ".", mouse_filter="2", texture_filter="2", clip_contents="true", anchor_left="0.575", anchor_right="0.965", anchor_bottom="1.0",
       grow_horizontal="2", grow_vertical="2")
s.node("Text", "VBoxContainer", "Column", mouse_filter="2", theme_override_constants_separation="0")
s.node("Closing", "Control", ".", mouse_filter="2", **FULL)
FONT = s.res("res://assets/fonts/JosefinSans.ttf", "FontFile")
def font(weight, spacing):
    return s.subres("FontVariation", {"base_font": FONT, "variation_opentype": "{\n2003265652: %d\n}" % weight, "spacing_glyph": str(spacing)})
def centered(name, top, bottom, text, size, color, face):
    s.node(name, "Label", "Closing", anchors_preset="14", anchor_top="0.5", anchor_right="1.0", anchor_bottom="0.5", grow_horizontal="2",
           offset_top=fmt(float(top)), offset_bottom=fmt(float(bottom)), horizontal_alignment="1", vertical_alignment="1", text='"%s"' % text,
           theme_override_fonts_font=face, theme_override_font_sizes_font_size=str(size), theme_override_colors_font_color=col(color))
centered("Name", -86, 14, "PAINE QUEST", 84, CREAM, font(400, 12))
s.node("Line", "ColorRect", "Closing", mouse_filter="2", anchors_preset="8", anchor_left="0.5", anchor_top="0.5", anchor_right="0.5", anchor_bottom="0.5",
       offset_left="-338.0", offset_top="16.0", offset_right="332.0", offset_bottom="18.0", color=col(RED))
centered("Thanks", 34, 78, "Gracias por jugar", 28, (0.85, 0.68, 0.42), font(450, 2))
centered("Studio", 78, 114, "Doc Games · Paine, Chile", 22, (0.74, 0.71, 0.66), font(450, 1))
def box(alpha):
    return s.subres("StyleBoxFlat", {"bg_color": col((0.02, 0.02, 0.025, alpha)), "border_width_left": "1", "border_width_top": "1", "border_width_right": "1",
                                     "border_width_bottom": "1", "border_color": col((0.75, 0.7, 0.62, 0.55))})
plain, bright = box(0.55), box(0.85)
s.node("Skip", "Button", ".", anchors_preset="2", anchor_top="1.0", anchor_bottom="1.0", grow_vertical="0", offset_left="40.0", offset_top="-96.0",
       offset_right="200.0", offset_bottom="-40.0", focus_mode="0", text='"SALTAR"', theme_override_fonts_font=font(500, 1), theme_override_font_sizes_font_size="22",
       theme_override_colors_font_color=col((0.9, 0.87, 0.8)), theme_override_styles_normal=plain, theme_override_styles_hover=bright, theme_override_styles_pressed=bright)
s.save(REPO + "/ui/chapter_end/credits_roll.tscn")
print("credits roll ok")
