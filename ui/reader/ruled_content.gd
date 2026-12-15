extends MarginContainer
## Contenedor del texto del documento: dibuja detrás las reglas (renglones o cuadrícula) y se
## desplaza junto con el texto. Solo dibuja con primitivas: no crea recursos.

var kind := "none"
var lead := 40.0
var rule_dy := 28.0
var pad_top := 10.0
var rule_color := Color(0.4, 0.5, 0.7, 0.5)
var grid := 24.0


func configure(new_kind: String, new_lead: float, new_rule_dy: float, new_pad_top: float, color: Color, new_grid: float) -> void:
    kind = new_kind
    lead = maxf(new_lead, 8.0)
    rule_dy = new_rule_dy
    pad_top = new_pad_top
    rule_color = color
    grid = maxf(new_grid, 8.0)
    queue_redraw()


func _draw() -> void:
    if kind == "none":
        return
    if kind == "ruled":
        var y := fposmod(pad_top + rule_dy, lead)
        while y < size.y:
            draw_line(Vector2(0, y), Vector2(size.x, y), rule_color, 1.5)
            y += lead
    elif kind == "grid":
        var gy := fposmod(pad_top + rule_dy, grid)
        while gy < size.y:
            draw_line(Vector2(0, gy), Vector2(size.x, gy), rule_color, 1.0)
            gy += grid
        var gx := 0.0
        while gx < size.x:
            draw_line(Vector2(gx, 0), Vector2(gx, size.y), rule_color, 1.0)
            gx += grid
