extends Node3D

@export_group("Cigarrillos (cglls)")
@export var escena_cigarrillo: PackedScene
@export var prefijo_cigarrillo: String = "spawn_cglls"
@export var cantidad_cigarrillos: int = 4

@export_group("Cervezas (crvz)")
@export var escena_cerveza: PackedScene
@export var prefijo_cerveza: String = "spawn_crvz"
@export var cantidad_cervezas: int = 3

@export_group("Linterna (ltrn)")
@export var escena_linterna: PackedScene
@export var prefijo_linterna: String = "spawn_ltrn"
@export var cantidad_linterna: int = 1

@export_group("Llave (llv)")
@export var escena_llave: PackedScene
@export var prefijo_llave: String = "spawn_llv"
@export var cantidad_llaves: int = 1

func _ready() -> void:
	randomize()
	_spawnear_grupo(escena_cigarrillo, prefijo_cigarrillo, cantidad_cigarrillos)
	_spawnear_grupo(escena_cerveza, prefijo_cerveza, cantidad_cervezas)
	_spawnear_grupo(escena_linterna, prefijo_linterna, cantidad_linterna)
	_spawnear_grupo(escena_llave, prefijo_llave, cantidad_llaves)

func _spawnear_grupo(escena: PackedScene, prefijo: String, cantidad: int) -> void:
	if escena == null or cantidad <= 0 or prefijo.is_empty():
		return

	var marcadores := _buscar_markers(self, prefijo.to_lower())
	if marcadores.is_empty():
		push_warning("No se encontraron Marker3D con prefijo '%s' bajo %s" % [prefijo, name])
		return

	marcadores.shuffle()
	var total := mini(cantidad, marcadores.size())

	for i in range(total):
		var marcador := marcadores[i]
		if marcador == null or not is_instance_valid(marcador):
			continue

		var instancia := escena.instantiate()
		add_child(instancia)
		if instancia is Node3D:
			(instancia as Node3D).global_transform = marcador.global_transform

func _buscar_markers(nodo: Node, prefijo_minuscula: String) -> Array[Marker3D]:
	var resultado: Array[Marker3D] = []
	for hijo in nodo.get_children():
		if hijo is Marker3D and String(hijo.name).to_lower().begins_with(prefijo_minuscula):
			resultado.append(hijo)
		if hijo.get_child_count() > 0:
			resultado.append_array(_buscar_markers(hijo, prefijo_minuscula))
	return resultado
