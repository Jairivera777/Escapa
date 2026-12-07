@tool
class_name PuertaSalon
extends Node3D

@export_group("Dimensiones")
@export var ancho_hoja: float = 0.94:
	set(v):
		ancho_hoja = max(0.5, v)
		_reconstruir()
@export var alto_hoja: float = 2.05:
	set(v):
		alto_hoja = max(1.5, v)
		_reconstruir()
@export var grosor_hoja: float = 0.045:
	set(v):
		grosor_hoja = max(0.02, v)
		_reconstruir()
@export var grosor_marco: float = 0.055:
	set(v):
		grosor_marco = max(0.02, v)
		_reconstruir()
@export var profundidad_marco: float = 0.24:
	set(v):
		profundidad_marco = max(0.08, v)
		_reconstruir()
@export var mostrar_dintel_blanco: bool = true:
	set(v):
		mostrar_dintel_blanco = v
		_reconstruir()

@export_group("Configuración de Apertura")
## False = bisagra a la derecha viendo desde el pasillo (ej. salón 313).
## True = bisagra a la izquierda (ej. salón 317).
@export var bisagra_izquierda: bool = false:
	set(v):
		bisagra_izquierda = v
		_reconstruir()
@export var abrir_hacia_adentro: bool = true:
	set(v):
		abrir_hacia_adentro = v
		_reconstruir()
@export_range(45.0, 120.0, 1.0) var angulo_apertura: float = 95.0:
	set(v):
		angulo_apertura = v
		_actualizar_rotacion_inmediata()
@export var duracion_animacion: float = 0.55
@export var abierta: bool = false:
	set(v):
		if abierta == v and _listo:
			return
		abierta = v
		if not _listo or not is_instance_valid(_pivote):
			return
		if Engine.is_editor_hint():
			_actualizar_rotacion_inmediata()
		else:
			_animar_puerta()

@export_group("Interacción")
## Permite abrir/cerrar presionando la tecla E al acercarse con un CharacterBody3D.
## Desactívalo si usas tu propio sistema de RayCast llamando a alternar_puerta().
@export var usar_tecla_e: bool = true
@export var bloqueada: bool = false

@export_group("Colores")
@export var color_madera: Color = Color(0.56, 0.34, 0.16):
	set(v):
		color_madera = v
		_reconstruir()
@export var color_marco: Color = Color(0.06, 0.06, 0.07):
	set(v):
		color_marco = v
		_reconstruir()
@export var color_dintel: Color = Color(0.88, 0.89, 0.90):
	set(v):
		color_dintel = v
		_reconstruir()
@export var color_herrajes: Color = Color(0.76, 0.78, 0.80):
	set(v):
		color_herrajes = v
		_reconstruir()

var _listo: bool = false
var _contenedor: Node3D
var _pivote: Node3D
var _tween: Tween
var _jugador_cerca: bool = false

const HOLGURA: float = 0.008


func _ready() -> void:
	_listo = true
	_construir_puerta()


func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not usar_tecla_e or not _jugador_cerca:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_E:
			alternar_puerta()


## Métodos públicos para llamar desde un RayCast o sistema de llaves
func alternar_puerta() -> void:
	if bloqueada:
		return
	abierta = not abierta


func abrir() -> void:
	if bloqueada:
		return
	abierta = true


func cerrar() -> void:
	abierta = false


func _reconstruir() -> void:
	if _listo:
		_construir_puerta()


func _construir_puerta() -> void:
	if is_instance_valid(_contenedor):
		remove_child(_contenedor)
		_contenedor.queue_free()

	_contenedor = Node3D.new()
	_contenedor.name = "_EstructuraGenerada"
	add_child(_contenedor)

	var mat_madera := _crear_material(color_madera, 0.0, 0.45)
	var mat_marco := _crear_material(color_marco, 0.35, 0.38)
	var mat_dintel := _crear_material(color_dintel, 0.0, 0.85)
	var mat_metal := _crear_material(color_herrajes, 0.85, 0.25)

	var luz_ancho: float = ancho_hoja + HOLGURA * 2.0
	var luz_alto: float = alto_hoja + HOLGURA * 2.0
	var ancho_total_marco: float = luz_ancho + grosor_marco * 2.0

	# --- 1. MARCO METÁLICO Y COLISIONES ---
	var marco_body := StaticBody3D.new()
	marco_body.name = "Marco"
	_contenedor.add_child(marco_body)

	var alto_jamba: float = luz_alto + grosor_marco
	# Jamba izquierda
	_agregar_caja_con_colision(
		marco_body,
		"JambaIzquierda",
		Vector3(grosor_marco, alto_jamba, profundidad_marco),
		Vector3(-(luz_ancho * 0.5 + grosor_marco * 0.5), alto_jamba * 0.5, 0.0),
		mat_marco
	)
	# Jamba derecha
	_agregar_caja_con_colision(
		marco_body,
		"JambaDerecha",
		Vector3(grosor_marco, alto_jamba, profundidad_marco),
		Vector3(luz_ancho * 0.5 + grosor_marco * 0.5, alto_jamba * 0.5, 0.0),
		mat_marco
	)
	# Travesaño superior
	_agregar_caja_con_colision(
		marco_body,
		"MarcoSuperior",
		Vector3(luz_ancho, grosor_marco, profundidad_marco),
		Vector3(0.0, luz_alto + grosor_marco * 0.5, 0.0),
		mat_marco
	)

	# Tope interior del marco (batiente donde cierra la hoja)
	var z_hoja: float = (-profundidad_marco * 0.5 + grosor_hoja * 0.5 + 0.012) if abrir_hacia_adentro else (profundidad_marco * 0.5 - grosor_hoja * 0.5 - 0.012)
	var z_tope: float = z_hoja + (grosor_hoja * 0.5 + 0.012) if abrir_hacia_adentro else z_hoja - (grosor_hoja * 0.5 + 0.012)
	_agregar_caja_visual(marco_body, "TopeIzq", Vector3(0.015, luz_alto, 0.02), Vector3(-luz_ancho * 0.5 + 0.0075, luz_alto * 0.5, z_tope), mat_marco)
	_agregar_caja_visual(marco_body, "TopeDer", Vector3(0.015, luz_alto, 0.02), Vector3(luz_ancho * 0.5 - 0.0075, luz_alto * 0.5, z_tope), mat_marco)
	_agregar_caja_visual(marco_body, "TopeSup", Vector3(luz_ancho, 0.015, 0.02), Vector3(0.0, luz_alto - 0.0075, z_tope), mat_marco)

	# Dintel blanco superior (como en las fotos)
	if mostrar_dintel_blanco:
		var alto_dintel: float = 0.13
		_agregar_caja_con_colision(
			marco_body,
			"DintelBlanco",
			Vector3(ancho_total_marco + 0.06, alto_dintel, profundidad_marco + 0.015),
			Vector3(0.0, alto_jamba + alto_dintel * 0.5, 0.0),
			mat_dintel
		)

	# --- 2. PIVOTE DE BISAGRA ---
	_pivote = Node3D.new()
	_pivote.name = "PivoteBisagra"
	var x_pivote: float = -ancho_hoja * 0.5 if bisagra_izquierda else ancho_hoja * 0.5
	_pivote.position = Vector3(x_pivote, HOLGURA, z_hoja)
	_contenedor.add_child(_pivote)

	# --- 3. HOJA DE LA PUERTA ---
	var hoja_body := StaticBody3D.new()
	hoja_body.name = "HojaPuerta"
	hoja_body.set_meta("puerta", self)
	_pivote.add_child(hoja_body)

	var dir_x: float = 1.0 if bisagra_izquierda else -1.0
	var centro_hoja := Vector3(dir_x * ancho_hoja * 0.5, alto_hoja * 0.5, 0.0)

	_agregar_caja_con_colision(
		hoja_body,
		"HojaMadera",
		Vector3(ancho_hoja, alto_hoja, grosor_hoja),
		centro_hoja,
		mat_madera
	)

	# Bisagras cilíndricas (3 piezas en el borde de giro)
	for altura_bisagra in [0.25, alto_hoja * 0.5, alto_hoja - 0.25]:
		var bisagra := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.008
		cyl.bottom_radius = 0.008
		cyl.height = 0.09
		bisagra.mesh = cyl
		bisagra.material_override = mat_metal
		var z_bis: float = -grosor_hoja * 0.5 - 0.004 if abrir_hacia_adentro else grosor_hoja * 0.5 + 0.004
		bisagra.position = Vector3(0.0, altura_bisagra, z_bis)
		hoja_body.add_child(bisagra)

	# --- 4. CERRADURA Y POMOS (AMBAS CARAS) ---
	var x_cerradura: float = dir_x * (ancho_hoja - 0.095)
	var y_cerradura: float = 0.98
	_construir_cerradura(hoja_body, Vector3(x_cerradura, y_cerradura, 0.0), mat_metal)

	# --- 5. ÁREA DE DETECCIÓN PARA TECLA E ---
	if not Engine.is_editor_hint():
		var area := Area3D.new()
		area.name = "AreaInteraccion"
		var col_area := CollisionShape3D.new()
		var box_area := BoxShape3D.new()
		box_area.size = Vector3(ancho_hoja + 0.8, alto_hoja, 2.2)
		col_area.shape = box_area
		col_area.position = Vector3(0.0, alto_hoja * 0.5, 0.0)
		area.add_child(col_area)
		area.body_entered.connect(_on_body_entered)
		area.body_exited.connect(_on_body_exited)
		_contenedor.add_child(area)

	_actualizar_rotacion_inmediata()


func _construir_cerradura(padre: Node3D, pos: Vector3, mat_metal: Material) -> void:
	var cerradura := Node3D.new()
	cerradura.name = "Cerradura"
	cerradura.position = pos
	padre.add_child(cerradura)

	for lado in [-1.0, 1.0]:
		var z_superficie: float = lado * (grosor_hoja * 0.5)

		# Placa metálica vertical (escudo)
		_agregar_caja_visual(
			cerradura,
			"Placa_" + str(lado),
			Vector3(0.058, 0.17, 0.008),
			Vector3(0.0, 0.02, z_superficie + lado * 0.004),
			mat_metal
		)

		# Cilindro del seguro superior
		var seguro := MeshInstance3D.new()
		var cyl_seg := CylinderMesh.new()
		cyl_seg.top_radius = 0.015
		cyl_seg.bottom_radius = 0.017
		cyl_seg.height = 0.022
		seguro.mesh = cyl_seg
		seguro.material_override = mat_metal
		seguro.rotation_degrees.x = 90.0
		seguro.position = Vector3(0.0, 0.065, z_superficie + lado * 0.014)
		cerradura.add_child(seguro)

		# Cuello del pomo inferior
		var cuello := MeshInstance3D.new()
		var cyl_cuello := CylinderMesh.new()
		cyl_cuello.top_radius = 0.012
		cyl_cuello.bottom_radius = 0.014
		cyl_cuello.height = 0.045
		cuello.mesh = cyl_cuello
		cuello.material_override = mat_metal
		cuello.rotation_degrees.x = 90.0
		cuello.position = Vector3(0.0, -0.025, z_superficie + lado * 0.024)
		cerradura.add_child(cuello)

		# Cabeza del pomo
		var pomo := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.028
		esf.height = 0.044
		pomo.mesh = esf
		pomo.material_override = mat_metal
		pomo.rotation_degrees.x = 90.0
		pomo.position = Vector3(0.0, -0.025, z_superficie + lado * 0.052)
		cerradura.add_child(pomo)


func _obtener_angulo_objetivo() -> float:
	if not abierta:
		return 0.0
	var dir_bisagra: float = 1.0 if bisagra_izquierda else -1.0
	var dir_apertura: float = 1.0 if abrir_hacia_adentro else -1.0
	return deg_to_rad(angulo_apertura) * dir_bisagra * dir_apertura


func _actualizar_rotacion_inmediata() -> void:
	if is_instance_valid(_pivote):
		_pivote.rotation.y = _obtener_angulo_objetivo()


func _animar_puerta() -> void:
	if not is_instance_valid(_pivote):
		return
	if _tween and _tween.is_running():
		_tween.kill()
	_tween = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_pivote, "rotation:y", _obtener_angulo_objetivo(), duracion_animacion)


func _on_body_entered(body: Node3D) -> void:
	if body is CharacterBody3D:
		_jugador_cerca = true


func _on_body_exited(body: Node3D) -> void:
	if body is CharacterBody3D:
		_jugador_cerca = false


func _crear_material(color: Color, metalico: float, rugosidad: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.metallic = metalico
	mat.roughness = rugosidad
	return mat


func _agregar_caja_visual(padre: Node3D, nombre: String, tamano: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var box := BoxMesh.new()
	box.size = tamano
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)


func _agregar_caja_con_colision(padre: StaticBody3D, nombre: String, tamano: Vector3, pos: Vector3, mat: Material) -> void:
	_agregar_caja_visual(padre, nombre, tamano, pos, mat)
	var col := CollisionShape3D.new()
	col.name = "Col_" + nombre
	var shape := BoxShape3D.new()
	shape.size = tamano
	col.shape = shape
	col.position = pos
	padre.add_child(col)
