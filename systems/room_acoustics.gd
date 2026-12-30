extends RefCounted
## Eco de cada sala. Cada tipo de sala tiene su bus fijo en default_bus_layout.tres (con su reverberación,
## que va al bus Sfx); al cambiar de sala solo cambia a qué bus mandan los efectos. Los buses no se crean ni
## se modifican mientras se juega: Godot 4.7.2 puede caerse si se tocan mientras suena algo (ver tests/mix_wait.gd).

const SMALL := "SfxSalaChica"     # oficinas, bodega, casetas, cabina, vagón
const MEDIUM := "SfxSalaMediana"  # sala de espera, pasillos
const TUNNEL := "SfxTunel"        # paso bajo nivel, drenaje
const HALL := "SfxGalpon"         # galpón de carga
const OUTSIDE := "SfxAfuera"      # andenes y vías

## Por ambiente de la sala (Room.ambience).
const BY_AMBIENCE := {
    "office": SMALL, "storeroom": SMALL, "switch_house": SMALL, "train_interior": SMALL,
    "waiting_room": MEDIUM, "service_corridor": MEDIUM,
    "underpass": TUNNEL,
    "barn": HALL,
    "station_night": OUTSIDE, "tracks_night": OUTSIDE, "fire_wreck": OUTSIDE, "day_fields": OUTSIDE,
    "bridge_river": OUTSIDE, "military": OUTSIDE,
}

## Salas cuyo ambiente no dice bien cómo suenan (por nombre de escena).
const BY_SCENE := {
    "sala_locomotora": SMALL,   # cabina de la locomotora, con el ambiente del tren quemado
    "vagon_reventado": SMALL,
    "cuarto_drenaje": TUNNEL,
}


static func bus_for(scene_path: String, ambience: String) -> String:
    var scene := scene_path.get_file().get_basename()
    if BY_SCENE.has(scene):
        return BY_SCENE[scene]
    return BY_AMBIENCE.get(ambience, "Sfx")
