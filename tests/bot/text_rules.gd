extends RefCounted
## Qué tiene que ser verdad cuando el juego dice cada frase. El jugador automático mira aquí todo lo que lee, y también las
## pistas de Leo que estén activas aunque no las pida.
## Al escribir un texto que afirme algo sobre lo que Isabella tiene, hizo o vio, agrega su regla.
## Condiciones: "flag:x", "item:x" (con ! adelante = que NO).

const RULES := [
    # Pistola y barra de la bodega
    [["Sin arma no, Isabella", "manos vacías", "La pistola está en la boletería", "Recoge la pistola", "Rosa dejó un arma", "Ahí quedó su pistola", "Esa pistola era de don Héctor"], ["!flag:found:pistol"]],
    [["Aparta la barra"], ["!flag:unlocked:station_latch_removed"]],
    # Llave de la rampa
    [["La llave está en la mesa de Raúl", "Abre el cajón de la mesa", "La llave de la reja está en el cajón", "La llave del candado está en el cajón", "La llave también tiene que estar cerca"], ["!item:gate_key"]],
    [["Ya tienes la llave", "Usa la llave en la reja", "usa la llave en la reja", "¿Encontró la llave de la reja?"], ["item:gate_key"]],
    [["El portón del andén sur. Está trancado", "Ese portón se abre desde el andén sur"], ["!flag:one_way_open:station_shortcut_1"]],
    # Casillero de don Héctor
    [["Rosa guardó ahí el arma larga", "Prueba 0712"], ["!flag:puzzle:station_locker:container_searched"]],
    # Llave del maquinista y galpón
    [["Ahí está la llave del galpón", "La llave quedó en el vagón", "El conductor guardó una en el vagón", "Vuelve al vagón. El estuche"], ["!item:engineer_key", "!flag:unlocked:shed_gate"]],
    [["Tu llave es de EFE", "Usa la llave del maquinista"], ["item:engineer_key"]],
    [["El galpón tiene candado", "Tiene un candado de EFE"], ["!flag:unlocked:shed_gate"]],
    [["La reja del fondo no se abre desde aquí", "Se trancó al cerrarse"], ["!flag:one_way_open:underpass_gate"]],
    [["De aquí se abre; de abajo, no"], ["!flag:one_way_open:tracks_shortcut_drain"]],
    # Skull: el fierro, la puerta del coche y el convoy
    [["Por fuera no se pasa. Hay que cruzar", "La puerta del coche está trabada"], ["!flag:unlocked:wagon_west"]],
    [["Espera. La caseta de al lado tiene luz"], ["!flag:visited:sala_locomotora"]],
    [["¡Al vagón! ¡Al vagón, corre!"], ["flag:train:bar", "!flag:train:barred"]],
    [["Se calló. Eso es peor"], ["flag:train:barred"]],
    [["¡Al galpón, Isabella!"], ["item:engineer_key"]],
    [["Lo perdimos. Por ahora", "¡Nos viene siguiendo!", "¡No se muere!"], ["flag:stalker:mode"]],
    # Gente: nadie habla de quien Isabella no conoció, ni con quien ya se fue
    [["El hombre de la oficina de Raúl", "La encontró, Isabella"], ["flag:met:hernan"]],
    [["La andaba buscando, Isabella"], ["!flag:met:hernan"]],
    [["El caballero del andén", "Iba a Buin, a buscar a su hija"], ["flag:met:arturo"]],
    [["Llegó, sargento. Me pidió decirle"], ["flag:talked:fuentes"]],
    [["Había un miliciano en la bodega, sargento"], ["!flag:talked:fuentes"]],
    [["Ese hombre todavía respira", "Háblale. Y cuando se calle"], ["!flag:talked:fuentes"]],
    [["El sargento dejó su arma arriba"], ["!flag:found:mauser"]],
    [["Ahí adentro hay alguien vivo"], ["!flag:talked:raul"]],
    [["Don Raúl quedó al otro lado"], ["flag:talked:raul"]],
    # Lo que Isabella le contesta a la muchacha
    [["No he visto a nadie así"], ["!flag:met:arturo", "!flag:seen:arturo_dead"]],
    [["Se fue por la vía. Te anda buscando"], ["flag:met:arturo", "!flag:seen:arturo_dead"]],
    [["Va a pasar al lado de él"], ["flag:met:muchacha", "flag:seen:arturo_dead"]],
    # Mensajes de Paz, en orden
    [["Otro mensaje. Paz, 00:31"], ["flag:beat:paz_1"]],
    [["Lo último de Paz: «No vengas a Alameda"], ["flag:beat:paz_2"]],
]
## Lo que se dice una sola vez por partida (también si se cierra el juego).
const ONCE := ["Paz, 23:52", "Otro mensaje. Paz, 00:31", "Viernes, 23:40", "Detrás, el túnel se vino abajo", "¡No dispare! Estoy vivo",
    "Desde la pasarela se ve todo el patio", "Arriba, sobre el techo, algo enorme camina", "Lo del techo se detuvo", "Espera. La caseta de al lado tiene luz", "Se calló. Eso es peor", "¡Al galpón, Isabella!"]


## Condiciones que no se cumplen para esta frase (vacío = todo calza).
static func broken(line: String) -> PackedStringArray:
    var out := PackedStringArray()
    for rule: Array in RULES:
        for part: String in rule[0]:
            if part in line:
                for condition: String in rule[1]:
                    if not holds(condition):
                        out.append(condition)
    return out


static func holds(condition: String) -> bool:
    var wanted := not condition.begins_with("!")
    var body := condition.trim_prefix("!")
    var found := GameState.inventory.has_id(body.trim_prefix("item:")) if body.begins_with("item:") else GameState.has_flag(body.trim_prefix("flag:"))
    return found == wanted
