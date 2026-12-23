extends "res://tests/test_case.gd"
## Mochila: cada tipo de munición ocupa una sola casilla, sin tope y sin perder balas (mochila, baúl y partidas viejas).
## Uso: godot --headless --path . -s res://tests/ammo_slots_test.gd

const AMMO_9MM := preload("res://data/items/ammo_9mm.tres")
const SHELLS := preload("res://data/items/ammo_shells.tres")
const SUSHI := preload("res://data/items/sushi.tres")
const PISTOL := preload("res://data/items/pistol.tres")
const ITEMS_DIR := "res://data/items/"


func _run() -> void:
    _every_ammo_uses_one_slot()
    _types_stay_apart()
    _full_bag_still_takes_known_ammo()
    _old_save_merges_repeated_ammo()
    await _start_game("user://test_ammo_slots.json")
    await _pickup_with_full_bag()
    await _chest_and_labels()
    _finish()


func _all_ammo() -> Array[ItemData]:
    var found: Array[ItemData] = []
    for file in ResourceLoader.list_directory(ITEMS_DIR):
        if file.ends_with(".tres"):
            var item := load(ITEMS_DIR + file) as ItemData
            if item != null and item.kind == ItemData.Kind.AMMO:
                found.append(item)
    return found


## Casillas de la mochila que tienen ese ítem.
func _slots_of(bag: Inventory, item: ItemData) -> int:
    var used := 0
    for i in bag.capacity:
        if bag.get_item(i) == item:
            used += 1
    return used


func _every_ammo_uses_one_slot() -> void:
    var types := _all_ammo()
    _check(types.size() >= 5, "hay al menos cinco tipos de munición (%d)" % types.size())
    for item in types:
        var bag := Inventory.new()
        var left := 0
        for i in 10:
            left += bag.add(item, 50)
        _check(left == 0 and bag.count_of(item) == 500 and _slots_of(bag, item) == 1,
            "%s: 500 en una sola casilla (casillas: %d, cantidad: %d)" % [item.id, _slots_of(bag, item), bag.count_of(item)])
        _check(item.is_stackable(), "%s: la casilla muestra la cantidad" % item.id)
        _check(bag.take(item, 130) == 130 and bag.count_of(item) == 370, "%s: recargar descuenta de esa casilla" % item.id)


func _types_stay_apart() -> void:
    var bag := Inventory.new()
    var types := _all_ammo()
    for item in types:
        bag.add(item, 100)
    var used := 0
    for i in bag.capacity:
        if bag.get_item(i) != null:
            used += 1
    _check(used == types.size(), "cada tipo de munición tiene su propia casilla (%d de %d)" % [used, types.size()])
    bag.add(SUSHI, 2)
    _check(_slots_of(bag, SUSHI) == 2, "la comida sigue ocupando una casilla cada una")


func _full_bag_still_takes_known_ammo() -> void:
    var bag := Inventory.new()
    bag.add(AMMO_9MM, 60)
    bag.add(SUSHI, Inventory.SIZE)
    _check(bag.space_for(SUSHI) == 0, "mochila llena: no cabe más comida")
    _check(bag.space_for(AMMO_9MM) >= 40 and bag.add(AMMO_9MM, 40) == 0 and bag.count_of(AMMO_9MM) == 100,
        "mochila llena: las balas que ya lleva se suman a su casilla")
    _check(bag.space_for(SHELLS) == 0 and bag.add(SHELLS, 6) == 6 and bag.count_of(SHELLS) == 0,
        "mochila llena: una munición nueva no cabe y no se pierde")


## Una partida guardada antes del cambio puede traer la misma munición en dos o más casillas.
func _old_save_merges_repeated_ammo() -> void:
    var data: Array = []
    for i in Inventory.SIZE:
        data.append([])
    data[0] = [PISTOL.resource_path, 1]
    data[1] = [AMMO_9MM.resource_path, 60]
    data[2] = [SUSHI.resource_path, 1]
    data[3] = [SHELLS.resource_path, 30]
    data[5] = [AMMO_9MM.resource_path, 60]
    data[6] = [SUSHI.resource_path, 1]
    data[7] = [AMMO_9MM.resource_path, 17]
    data[8] = [SHELLS.resource_path, 4]
    var bag := Inventory.new()
    bag.from_data(data)
    _check(bag.count_of(AMMO_9MM) == 137 and _slots_of(bag, AMMO_9MM) == 1 and bag.get_count(1) == 137,
        "partida vieja: las 137 balas quedan juntas en la primera casilla (%d en %d)" % [bag.count_of(AMMO_9MM), _slots_of(bag, AMMO_9MM)])
    _check(bag.count_of(SHELLS) == 34 and _slots_of(bag, SHELLS) == 1, "partida vieja: los 34 cartuchos también")
    _check(bag.get_item(5) == null and bag.get_item(7) == null and bag.get_item(8) == null, "partida vieja: las casillas repetidas quedan libres")
    _check(bag.get_item(0) == PISTOL and bag.get_item(2) == SUSHI and bag.get_item(6) == SUSHI, "partida vieja: lo demás no se mueve")
    var again := Inventory.new()
    again.from_data(bag.to_data())
    _check(again.count_of(AMMO_9MM) == 137 and _slots_of(again, AMMO_9MM) == 1, "guardar y volver a abrir no cambia las balas")

    var before: Dictionary = GameState.to_data()
    var old_game: Dictionary = before.duplicate(true)
    old_game["inventory"] = data
    old_game["chest"] = [[AMMO_9MM.resource_path, 60], [AMMO_9MM.resource_path, 25]]
    GameState.from_data(old_game)
    _check(GameState.inventory.count_of(AMMO_9MM) == 137 and _slots_of(GameState.inventory, AMMO_9MM) == 1, "partida vieja: la mochila del juego carga junta")
    _check(GameState.chest.count_of(AMMO_9MM) == 85 and _slots_of(GameState.chest, AMMO_9MM) == 1, "partida vieja: el baúl también")
    GameState.from_data(before)


## Con la mochila llena y más de 60 balas, las del suelo se recogen todas y la caja desaparece.
func _pickup_with_full_bag() -> void:
    GameState.inventory.clear()
    GameState.give_pistol(60)
    GameState.inventory.add(SUSHI, Inventory.SIZE)
    var box: Pickup = main.room.get_node("Interactables/Ammo")
    var amount := box.count
    box.interact(main.player)
    await _close_dialogues()
    _check(GameState.inventory.count_of(AMMO_9MM) == 60 + amount and _slots_of(GameState.inventory, AMMO_9MM) == 1,
        "andén: con la mochila llena recoge las %d balas en la misma casilla (hay %d)" % [amount, GameState.inventory.count_of(AMMO_9MM)])
    _check(int(GameState.get_flag("left:" + "platform:Interactables/Ammo", -1)) == 0, "andén: no quedan balas en el suelo")
    await _frames(2)


## GUARDAR y RETIRAR en el baúl mueven toda la munición a una sola casilla, y la cantidad se lee entera.
func _chest_and_labels() -> void:
    GameState.inventory.clear()
    GameState.chest.clear()
    GameState.give_pistol(344)
    GameState.chest.add(AMMO_9MM, 100)
    var menu: CanvasLayer = main.get_node("InventoryMenu")
    menu.open_chest(main.player)
    await _frames(2)
    menu.select(1)
    var label: Label = menu._counts[1]
    _check(label.text == "344", "la casilla muestra 344 (%s)" % label.text)
    var width: float = label.get_theme_font("font").get_string_size("9999", HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
    _check(width + 6.0 <= label.size.x and label.size.x < menu.SLOT_SIZE.x, "hasta cuatro cifras caben en la casilla (%.0f de %.0f)" % [width, label.size.x])
    menu._move_selected()
    _check(GameState.chest.count_of(AMMO_9MM) == 444 and _slots_of(GameState.chest, AMMO_9MM) == 1 and GameState.inventory.count_of(AMMO_9MM) == 0,
        "baúl: GUARDAR suma las 344 en una casilla (%d en %d)" % [GameState.chest.count_of(AMMO_9MM), _slots_of(GameState.chest, AMMO_9MM)])
    menu._show_chest()
    menu.select(0)
    menu._move_selected()
    _check(GameState.inventory.count_of(AMMO_9MM) == 444 and _slots_of(GameState.inventory, AMMO_9MM) == 1 and GameState.chest.count_of(AMMO_9MM) == 0,
        "baúl: RETIRAR devuelve las 444 en una casilla (%d en %d)" % [GameState.inventory.count_of(AMMO_9MM), _slots_of(GameState.inventory, AMMO_9MM)])
    menu.close()
    await _frames(2)
