extends "res://tests/test_case.gd"
## Mochila: cada tipo de munición y cada comida ocupan una sola casilla, sin tope y sin perder nada (mochila, baúl y partidas viejas).
## Uso: godot --headless --path . -s res://tests/bag_slots_test.gd

const AMMO_9MM := preload("res://data/items/ammo_9mm.tres")
const SHELLS := preload("res://data/items/ammo_shells.tres")
const SUSHI := preload("res://data/items/sushi.tres")
const HANDROLL := preload("res://data/items/handroll.tres")
const PISTOL := preload("res://data/items/pistol.tres")
const CRANK := preload("res://data/items/manivela.tres")   # ocupa una casilla por unidad: sirve para llenar la mochila
const ITEMS_DIR := "res://data/items/"


func _run() -> void:
    _every_supply_uses_one_slot()
    _types_stay_apart()
    _icons_leave_room_for_the_count()
    _full_bag_still_takes_known_supplies()
    _old_save_merges_repeated()
    await _start_game("user://test_bag_slots.json")
    await _pickup_with_full_bag()
    await _chest_and_labels()
    await _eat_from_the_stack()
    _finish()


func _all_of(kind: ItemData.Kind) -> Array[ItemData]:
    var found: Array[ItemData] = []
    for file in ResourceLoader.list_directory(ITEMS_DIR):
        if file.ends_with(".tres"):
            var item := load(ITEMS_DIR + file) as ItemData
            if item != null and item.kind == kind:
                found.append(item)
    return found


## Casillas de la mochila que tienen ese ítem.
func _slots_of(bag: Inventory, item: ItemData) -> int:
    var used := 0
    for i in bag.capacity:
        if bag.get_item(i) == item:
            used += 1
    return used


func _every_supply_uses_one_slot() -> void:
    var ammo := _all_of(ItemData.Kind.AMMO)
    var food := _all_of(ItemData.Kind.HEALING)
    _check(ammo.size() >= 5 and food.has(SUSHI) and food.has(HANDROLL), "hay cinco tipos de munición, sushi y handroll (%d y %d)" % [ammo.size(), food.size()])
    for item: ItemData in ammo + food:
        var bag := Inventory.new()
        var left := 0
        for i in 10:
            left += bag.add(item, 50)
        _check(left == 0 and bag.count_of(item) == 500 and _slots_of(bag, item) == 1,
            "%s: 500 en una sola casilla (casillas: %d, cantidad: %d)" % [item.id, _slots_of(bag, item), bag.count_of(item)])
        _check(item.is_stackable(), "%s: la casilla muestra la cantidad" % item.id)
        _check(bag.take(item, 130) == 130 and bag.count_of(item) == 370, "%s: gastar descuenta de esa casilla" % item.id)


func _types_stay_apart() -> void:
    var bag := Inventory.new()
    var types := _all_of(ItemData.Kind.AMMO) + _all_of(ItemData.Kind.HEALING)
    for item: ItemData in types:
        bag.add(item, 100)
    var used := 0
    for i in bag.capacity:
        if bag.get_item(i) != null:
            used += 1
    _check(used == types.size(), "cada munición y cada comida tiene su propia casilla (%d de %d)" % [used, types.size()])
    bag.add(PISTOL, 2)
    _check(_slots_of(bag, PISTOL) == 2, "las armas siguen ocupando una casilla cada una")


## El número va abajo a la derecha: ahí el ícono no dibuja nada, para que se lean los dos en un teléfono.
func _icons_leave_room_for_the_count() -> void:
    for item: ItemData in _all_of(ItemData.Kind.AMMO) + _all_of(ItemData.Kind.HEALING):
        var icon := (load("res://assets/ui/icons/%s.png" % item.id) as Texture2D).get_image()
        icon.decompress()
        var side := icon.get_width()
        var covered := 0
        for x in range(int(side * 0.53), side, 4):
            for y in range(int(side * 0.74), side, 4):
                if icon.get_pixel(x, y).a > 0.1:
                    covered += 1
        _check(covered == 0, "%s: el ícono deja libre la esquina de la cantidad (%d puntos encima)" % [item.id, covered])


func _full_bag_still_takes_known_supplies() -> void:
    var bag := Inventory.new()
    bag.add(AMMO_9MM, 60)
    bag.add(SUSHI, 1)
    bag.add(CRANK, Inventory.SIZE)
    _check(bag.space_for(HANDROLL) == 0 and bag.add(HANDROLL) == 1, "mochila llena: una comida nueva no cabe y no se pierde")
    _check(bag.add(SUSHI, 3) == 0 and bag.count_of(SUSHI) == 4 and _slots_of(bag, SUSHI) == 1, "mochila llena: el sushi que ya lleva se suma a su casilla")
    _check(bag.space_for(AMMO_9MM) >= 40 and bag.add(AMMO_9MM, 40) == 0 and bag.count_of(AMMO_9MM) == 100,
        "mochila llena: las balas que ya lleva se suman a su casilla")
    _check(bag.space_for(SHELLS) == 0 and bag.add(SHELLS, 6) == 6 and bag.count_of(SHELLS) == 0,
        "mochila llena: una munición nueva no cabe y no se pierde")


## Una partida guardada antes del cambio puede traer la misma munición o la misma comida en varias casillas.
func _old_save_merges_repeated() -> void:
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
    data[9] = [HANDROLL.resource_path, 1]
    data[10] = [HANDROLL.resource_path, 1]
    data[11] = [SUSHI.resource_path, 1]
    data[12] = [CRANK.resource_path, 1]
    var bag := Inventory.new()
    bag.from_data(data)
    _check(bag.count_of(AMMO_9MM) == 137 and _slots_of(bag, AMMO_9MM) == 1 and bag.get_count(1) == 137,
        "partida vieja: las 137 balas quedan juntas en la primera casilla (%d en %d)" % [bag.count_of(AMMO_9MM), _slots_of(bag, AMMO_9MM)])
    _check(bag.count_of(SHELLS) == 34 and _slots_of(bag, SHELLS) == 1, "partida vieja: los 34 cartuchos también")
    _check(bag.count_of(SUSHI) == 3 and _slots_of(bag, SUSHI) == 1 and bag.get_count(2) == 3
        and bag.count_of(HANDROLL) == 2 and _slots_of(bag, HANDROLL) == 1, "partida vieja: los 3 sushi quedan juntos y los 2 handrolls también")
    var free := true
    for i: int in [4, 5, 6, 7, 8, 10, 11, 13, 14, 15]:
        free = free and bag.get_item(i) == null
    _check(free, "partida vieja: las casillas repetidas quedan libres")
    _check(bag.get_item(0) == PISTOL and bag.get_item(12) == CRANK, "partida vieja: lo demás no se mueve")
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
    GameState.inventory.add(CRANK, Inventory.SIZE)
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
    GameState.equipped = load("res://data/items/shotgun.tres")   # aunque lleve otra arma en la mano
    menu.select(0)
    menu._move_selected()
    menu.discard_button.pressed.emit()
    _check(GameState.inventory.has_id("pistol") and not GameState.chest.has_id("pistol") and menu.discard_button.disabled,
        "la pistola no se deja en el baúl ni se bota: la saca en la escena del vagón")
    GameState.equipped = PISTOL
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


## Comer descuenta uno; con el último, la casilla queda libre. Un solo sushi se recoge con el mismo texto de siempre.
func _eat_from_the_stack() -> void:
    GameState.inventory.clear()
    GameState.give_pistol(20)
    GameState.inventory.add(SUSHI, 3)
    var menu: CanvasLayer = main.get_node("InventoryMenu")
    menu.open(main.player)
    await _frames(2)
    menu.select(2)
    _check(menu._counts[2].text == "3" and menu.use_button.text == "COMER", "la casilla del sushi muestra 3 (%s)" % menu._counts[2].text)
    for left: int in [2, 1, 0]:
        main.player.health = 40
        menu.select(2)
        menu._use_selected()
        _check(GameState.inventory.count_of(SUSHI) == left and main.player.health == 40 + SUSHI.heal_amount, "comer un sushi deja %d (hay %d)" % [left, GameState.inventory.count_of(SUSHI)])
    _check(GameState.inventory.get_item(2) == null and menu._counts[2].text == "", "con el último, la casilla queda libre")
    menu.close()
    main.player.health = Player.MAX_HEALTH
    _check(SUSHI.amount_text(1) == "" and SUSHI.amount_text(2) == " (2)" and AMMO_9MM.amount_text(1) == " (1)" and PISTOL.amount_text(1) == "",
        "al recoger: un sushi se nombra sin número, dos con (2) y las balas siempre con su cantidad")
    await _frames(2)
