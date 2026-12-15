import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
REPO = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
from tscn import *
# Papel del lector de documentos (ui/reader/document_view.gd): fondo dibujado por código, texto con scroll táctil.
s = Scene()
s.node("DocumentView", "Control", script=s.res("res://ui/reader/document_view.gd", "Script"), anchors_preset="8",
       anchor_left="0.5", anchor_top="0.5", anchor_right="0.5", anchor_bottom="0.5",
       offset_left="-400.0", offset_top="-255.0", offset_right="400.0", offset_bottom="255.0", grow_horizontal="2", grow_vertical="2",
       mouse_filter="2")
s.node("Scroll", "ScrollContainer", ".", offset_right="800.0", offset_bottom="510.0", horizontal_scroll_mode="0")
s.node("Content", "MarginContainer", "Scroll", script=s.res("res://ui/reader/ruled_content.gd", "Script"), size_flags_horizontal="3",
       mouse_filter="2")
s.node("Body", "RichTextLabel", "Scroll/Content", size_flags_horizontal="3", mouse_filter="2", bbcode_enabled="true", fit_content="true",
       scroll_active="false", autowrap_mode="3", text='"..."')
s.save(REPO + "/ui/reader/document_view.tscn")
print("document_view ok")
