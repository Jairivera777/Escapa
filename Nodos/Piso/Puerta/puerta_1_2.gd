@tool
extends Node3D

@export_group("Acciones del Editor")
@export var regenerar_sillon: bool = false:
	set(value):
		if value:
			construir_sillon()

@export_group("Colores y Materiales")
@export var color_estructura: Color = Color(0.22, 0.35, 0.48) # Azul pizarra
@export var color_cojin: Color = Color(0.85, 0.45, 0.25)      # Terracota / Naranja quemado
@export var color_madera: Color = Color(0.36, 0.22, 0.12)     # Madera oscura

@export_group("Dimensiones")
@export var ancho_asiento: float = 1.0
@export var profundidad_asiento: float = 0.85
@export var altura_patas: float = 0.25

func _ready() -> void:
	# Genera el sillón automáticamente si el nodo está vacío al instanciarse
	if get_child_count() == 0:
		construir_sillon()

func construir_sillon() -> void:
	# 1. Limpiar nodos previos para evitar duplicados en el editor
	for child in get_children():
		child.queue_free()

	# 2. Crear materiales StandardMaterial3D con acabado mate (low-poly)
	var mat_estructura := _crear_material(color_estructura, 0.85)
	var mat_cojin := _crear_material(color_cojin, 0.9)
	var mat_madera := _crear_material(color_madera, 0.7)

	# 3. Crear el nodo principal CSGCombiner3D
	var combiner := CSGCombiner3D.new()
	combiner.name = "SillonCSG"
	combiner.use_collision = true
	add_child(combiner)
	_asignar_propietario(combiner)

	# Medidas de referencia
	var grosor_base: float = 0.16
	var grosor_brazos: float = 0.16
	var altura_brazos: float = 0.48
	var grosor_respaldo: float = 0.18
	var altura_respaldo: float = 0.72
	var grosor_cojin: float = 0.14
	var ancho_total: float = ancho_asiento + (grosor_brazos * 2.0)

	# 4. Base inferior del sillón
	var base := _crear_caja(
		"Base",
		Vector3(ancho_total, grosor_base, profundidad_asiento),
		Vector3(0.0, altura_patas + grosor_base * 0.5, 0.0),
		mat_estructura,
		combiner
	)

	# 5. Cojín del asiento
	var prof_cojin: float = profundidad_asiento - grosor_respaldo + 0.02
	var pos_z_cojin: float = (grosor_respaldo * 0.5) + 0.01
	_crear_caja(
		"Cojin",
		Vector3(ancho_asiento - 0.02, grosor_cojin, prof_cojin),
		Vector3(0.0, altura_patas + grosor_base + (grosor_cojin * 0.5), pos_z_cojin),
		mat_cojin,
		combiner
	)

	# 6. Respaldo (ligeramente inclinado para un mejor acabado estético)
	var pos_y_respaldo: float = altura_patas + grosor_base + (altura_respaldo * 0.5) - 0.02
	var pos_z_respaldo: float = -(profundidad_asiento * 0.5) + (grosor_respaldo * 0.5)
	var respaldo := _crear_caja(
		"Respaldo",
		Vector3(ancho_asiento, altura_respaldo, grosor_respaldo),
		Vector3(0.0, pos_y_respaldo, pos_z_respaldo),
		mat_estructura,
		combiner
	)
	respaldo.rotation_degrees.x = -6.0

	# 7. Reposabrazos (Izquierdo y Derecho)
	var pos_x_brazo: float = (ancho_asiento * 0.5) + (grosor_brazos * 0.5)
	var pos_y_brazo: float = altura_patas + grosor_base + (altura_brazos * 0.5)
	var tam_brazo := Vector3(grosor_brazos, altura_brazos, profundidad_asiento)

	_crear_caja("ReposabrazosIzq", tam_brazo, Vector3(-pos_x_brazo, pos_y_brazo, 0.0), mat_estructura, combiner)
	_crear_caja("ReposabrazosDer", tam_brazo, Vector3(pos_x_brazo, pos_y_brazo, 0.0), mat_estructura, combiner)

	# 8. Cuatro patas de madera
	var tam_pata := Vector3(0.09, altura_patas, 0.09)
	var margen_x: float = (ancho_total * 0.5) - 0.1
	var margen_z: float = (profundidad_asiento * 0.5) - 0.1
	var pos_y_pata: float = altura_patas * 0.5

	var posiciones_patas: Array[Vector3] = [
		Vector3(-margen_x, pos_y_pata, -margen_z), # Trasera Izquierda
		Vector3(margen_x, pos_y_pata, -margen_z),  # Trasera Derecha
		Vector3(-margen_x, pos_y_pata, margen_z),  # Delantera Izquierda
		Vector3(margen_x, pos_y_pata, margen_z)    # Delantera Derecha
	]

	for i in range(posiciones_patas.size()):
		var pata := _crear_caja(
			"Pata_" + str(i + 1),
			tam_pata,
			posiciones_patas[i],
			mat_madera,
			combiner
		)
		# Ligera inclinación estilo nórdico/low-poly
		pata.rotation_degrees.z = -5.0 if posiciones_patas[i].x < 0 else 5.0
		pata.rotation_degrees.x = 5.0 if posiciones_patas[i].z < 0 else -5.0


func _crear_caja(nombre: String, tamano: Vector3, pos: Vector3, mat: StandardMaterial3D, padre: Node) -> CSGBox3D:
	var caja := CSGBox3D.new()
	caja.name = nombre
	caja.size = tamano
	caja.position = pos
	caja.material = mat
	padre.add_child(caja)
	_asignar_propietario(caja)
	return caja


func _crear_material(color: Color, rugosidad: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = rugosidad
	return mat


func _asignar_propietario(nodo: Node) -> void:
	# Necesario para que los nodos creados por código sean visibles y guardables en el árbol de escena del editor
	if Engine.is_editor_hint() and get_tree() != null:
		nodo.owner = get_tree().edited_scene_root
