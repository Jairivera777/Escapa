extends Node3D
@export_file("*.tscn") var escena_juego: String = "res://Escenas/edificio_juego.tscn"


# Called when the node enters the scene tree for the first time.
func _on_btn_salir_pressed() -> void:
	get_tree().quit()


func _on_boton_jugar_pressed() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(escena_juego)
