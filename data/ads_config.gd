class_name AdsConfig
extends Resource
## Límites y cantidades configurables para anuncios con recompensa.

@export_range(1, 3600, 1) var cooldown_seconds: int = 300
@export_range(1, 20, 1) var max_per_chapter: int = 3
@export_range(1, 600, 1) var minimum_play_seconds: int = 60
@export_file("*.tres") var healing_item_path: String = "res://data/items/sushi.tres"


func get_healing_item() -> ItemData:
    if not ResourceLoader.exists(healing_item_path):
        return null
    return load(healing_item_path) as ItemData
