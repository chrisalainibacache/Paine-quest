extends RefCounted

## Resuelve secuencias de palancas con el orden y los IDs de PuzzleData.
static func solve_lever_sequences(room: Node) -> bool:
    var groups: Dictionary = {}
    for lever: Lever in room.find_children("*", "Lever", true, false):
        if lever.puzzle == null or not lever.puzzle.is_valid():
            continue
        if not lever.required_flag.is_empty() and not GameState.has_flag(lever.required_flag):
            continue
        var puzzle_id: String = lever.puzzle.id
        if not groups.has(puzzle_id):
            groups[puzzle_id] = {"puzzle": lever.puzzle, "levers": {}}
        groups[puzzle_id]["levers"][lever.lever_id] = lever

    var changed := false
    for puzzle_id: String in groups:
        var definition: PuzzleData = groups[puzzle_id]["puzzle"]
        var solved_flag := "puzzle:" + puzzle_id + ":lever_solved"
        if GameState.has_flag(solved_flag):
            continue
        PuzzleState.set_lever_sequence_progress(puzzle_id, 0)
        var sequence_valid := true
        for expected_id: String in definition.sequence:
            var lever: Lever = groups[puzzle_id]["levers"].get(expected_id)
            if lever == null:
                sequence_valid = false
                break
            if not lever.required_flag.is_empty() and not GameState.has_flag(lever.required_flag):
                sequence_valid = false
                break
            LeverSequence.register_lever(definition, lever.lever_id, lever.unlock_id)
        if sequence_valid and GameState.has_flag(solved_flag):
            changed = true
    return changed
