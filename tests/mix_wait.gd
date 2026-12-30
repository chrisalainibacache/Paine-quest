extends RefCounted
## Espera a que termine la mezcla de sonido en curso, una vez por cuadro. Godot 4.7.2 bota el volumen viejo de cada sonido un
## cuadro después de cambiarlo, sin fijarse si el hilo del sonido todavía lo está leyendo, y ahí el programa se cierra (señal 11
## en AudioServer, reportado en Godot como 124217). En las pruebas los cuadros duran menos de 1 ms y pasa de verdad; en el
## teléfono duran 16 ms. Cuando Godot lo corrija, este archivo sobra.


static func every_frame(tree: SceneTree) -> void:
    tree.process_frame.connect(_wait)


static func _wait() -> void:
    AudioServer.lock()     # el hilo del sonido lo tiene tomado mientras mezcla
    AudioServer.unlock()
