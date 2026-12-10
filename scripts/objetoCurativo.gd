extends StaticBody3D # O Area3D / RigidBody3D según cómo tengas tus ítems

@export var nombre_objeto: String = "Botiquín"
@export var cantidad_curacion: int = 40
@export var aumenta_vida_maxima: int = 0 # Déjalo en 0 si solo cura; pon > 0 si sube el límite

# Llama a esta función desde el RayCast3D del Player cuando presione interactuar
func interactuar(jugador: Node) -> void:
	if aumenta_vida_maxima > 0 and jugador.has_method("aumentar_vida_maxima"):
		jugador.aumentar_vida_maxima(aumenta_vida_maxima)
	
	if jugador.has_method("curar"):
		# Si ya tiene la vida al 100% y no sube el máximo, no gasta el objeto
		if jugador.vida_actual >= jugador.vida_maxima and aumenta_vida_maxima == 0:
			print("Ya tienes la vida al máximo")
			return
		jugador.curar(cantidad_curacion)
	
	queue_free() # Elimina el objeto de la escena tras usarlo
