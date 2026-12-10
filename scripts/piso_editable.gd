@tool
class_name PisoEditable
extends CSGBox3D

@export var color_piso: Color = Color("#4f0a0a"):
	set(value):
		color_piso = value
		_actualizar_material()

@export_range(0.0, 1.0) var rugosidad: float = 0.65:
	set(value):
		rugosidad = value
		_actualizar_material()

func _ready() -> void:
	use_collision = true
	# Solo le da forma de piso si es un bloque recién creado (1x1x1),
	# así no reinicia el tamaño cuando guardes y vuelvas a abrir la escena.
	if size.is_equal_approx(Vector3.ONE):
		size = Vector3(6.0, 0.2, 6.0)
	_actualizar_material()

func _actualizar_material() -> void:
	var mat: StandardMaterial3D
	if material is StandardMaterial3D:
		mat = material
	else:
		mat = StandardMaterial3D.new()
		material = mat
	
	mat.albedo_color = color_piso
	mat.roughness = rugosidad
