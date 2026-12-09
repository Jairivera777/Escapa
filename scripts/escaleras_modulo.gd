@tool
extends Node3D

@export_group("Dimensiones Generales")
@export var altura_piso: float = 3.6
@export var ancho_tramo: float = 1.6
@export var largo_tramo: float = 3.0
@export var largo_descanso: float = 2.0
@export var escalones_por_tramo: int = 9
@export var grosor_muro: float = 0.25
@export var altura_baranda: float = 0.95

@export_group("Controles")
@export var regenerar: bool = false:
	set(value):
		if value:
			construir_escaleras()
		regenerar = false

var mat_ladrillo: StandardMaterial3D
var mat_escalon: StandardMaterial3D
var mat_antideslizante: StandardMaterial3D
var mat_tableta_roja: StandardMaterial3D
var mat_remate_verde: StandardMaterial3D
var mat_losa_blanca: StandardMaterial3D
var mat_negro: StandardMaterial3D


func _ready() -> void:
	if get_child_count() == 0:
		construir_escaleras()


func construir_escaleras() -> void:
	for child in get_children():
		child.queue_free()

	_crear_materiales()

	var mitad_altura := altura_piso * 0.5
	var offset_x := (ancho_tramo + grosor_muro) * 0.5
	var ancho_total := ancho_tramo * 2.0 + grosor_muro * 3.0

	# =========================================================
	# PRIMERA PLANTA
	# =========================================================
	var p1 := _crear_grupo_piso("Planta_1")
	var y1 := 0.0
	var y1_mid := y1 + mitad_altura

	_crear_descanso(p1, "Descanso_P1", Vector3(0, y1_mid, 0), Vector3(ancho_total, 0.25, largo_descanso))
	_crear_tramo(p1, "Tramo_P1_Entrante_SupIzq", Vector3(-offset_x, y1, -largo_descanso * 0.5 - largo_tramo), mitad_altura, 1)
	_crear_tramo(p1, "Tramo_P1_Salida_SupDer", Vector3(offset_x, y1_mid, -largo_descanso * 0.5), mitad_altura, -1)
	_crear_tramo(p1, "Tramo_P1_Entrante_InfDer", Vector3(offset_x, y1, largo_descanso * 0.5 + largo_tramo), mitad_altura, -1)
	_crear_tramo(p1, "Tramo_P1_Salida_InfIzq", Vector3(-offset_x, y1_mid, largo_descanso * 0.5), mitad_altura, 1)

	_crear_muro_inclinado(p1, "Muro_P1_Central_Sup", Vector3(0, y1, -largo_descanso * 0.5 - largo_tramo), mitad_altura, 1)
	_crear_muro_inclinado(p1, "Muro_P1_Central_Inf", Vector3(0, y1, largo_descanso * 0.5 + largo_tramo), mitad_altura, -1)

	# =========================================================
	# SEGUNDA PLANTA
	# =========================================================
	var p2 := _crear_grupo_piso("Planta_2")
	var y2 := altura_piso
	var y2_mid := y2 + mitad_altura

	_crear_descanso(p2, "Descanso_P2", Vector3(0, y2_mid, 0), Vector3(ancho_total, 0.25, largo_descanso))
	_crear_baranda_recta(
		p2, "Baranda_P2_Descanso",
		Vector3(-offset_x, y2_mid, largo_descanso * 0.5 - grosor_muro * 0.5),
		Vector3(ancho_tramo + grosor_muro, altura_baranda, grosor_muro)
	)
	_crear_tramo(p2, "Tramo_P2_SupIzq", Vector3(-offset_x, y2, -largo_descanso * 0.5 - largo_tramo), mitad_altura, 1)
	_crear_tramo(p2, "Tramo_P2_SubidaP3_SupDer", Vector3(offset_x, y2_mid, -largo_descanso * 0.5), mitad_altura, -1)
	_crear_tramo(p2, "Tramo_P2_InfDer", Vector3(offset_x, y2, largo_descanso * 0.5 + largo_tramo), mitad_altura, -1)

	_crear_muro_inclinado(p2, "Muro_P2_Central_Sup", Vector3(0, y2, -largo_descanso * 0.5 - largo_tramo), mitad_altura, 1)
	_crear_muro_inclinado(p2, "Muro_P2_Lateral_InfDer", Vector3(offset_x + ancho_tramo * 0.5 + grosor_muro * 0.5, y2, largo_descanso * 0.5 + largo_tramo), mitad_altura, -1)

	# =========================================================
	# TERCERA PLANTA
	# =========================================================
	var p3 := _crear_grupo_piso("Planta_3")
	var y3 := altura_piso * 2.0
	var y3_mid := y3 + mitad_altura

	_crear_descanso(p3, "Descanso_P3", Vector3(0, y3_mid, 0), Vector3(ancho_total, 0.25, largo_descanso))
	_crear_baranda_recta(
		p3, "Baranda_P3_Frontal",
		Vector3(0, y3_mid, largo_descanso * 0.5 - grosor_muro * 0.5),
		Vector3(ancho_total, altura_baranda, grosor_muro)
	)
	_crear_baranda_recta(
		p3, "Baranda_P3_LateralDer",
		Vector3(ancho_total * 0.5 - grosor_muro * 0.5, y3_mid, 0),
		Vector3(grosor_muro, altura_baranda, largo_descanso)
	)
	_crear_tramo(p3, "Tramo_P3_SupIzq", Vector3(-offset_x, y3, -largo_descanso * 0.5 - largo_tramo), mitad_altura, 1)
	_crear_tramo(p3, "Tramo_P3_SubidaP4_SupDer", Vector3(offset_x, y3_mid, -largo_descanso * 0.5), mitad_altura, -1)
	_crear_muro_inclinado(p3, "Muro_P3_Central_Sup", Vector3(0, y3, -largo_descanso * 0.5 - largo_tramo), mitad_altura, 1)


# --- HELPERS DE JERARQUÍA ---

func _crear_grupo_piso(nombre: String) -> Node3D:
	var n := Node3D.new()
	n.name = nombre
	add_child(n)
	_asignar_owner(n)
	return n


func _crear_pieza(padre: Node3D, nombre: String, pos: Vector3) -> CSGCombiner3D:
	var c := CSGCombiner3D.new()
	c.name = nombre
	c.position = pos
	c.use_collision = true
	c.set_meta("_edit_group_", true) # Permite seleccionar todo el trozo con un clic
	padre.add_child(c)
	_asignar_owner(c)
	return c


func _agregar_caja(padre: Node3D, tam: Vector3, pos: Vector3, mat: StandardMaterial3D, rot_x: float = 0.0) -> void:
	var box := CSGBox3D.new()
	box.size = tam
	box.position = pos
	box.rotation.x = rot_x
	box.material = mat
	padre.add_child(box)
	_asignar_owner(box)


func _asignar_owner(nodo: Node) -> void:
	if Engine.is_editor_hint() and get_tree() and get_tree().edited_scene_root:
		nodo.owner = get_tree().edited_scene_root


# --- FUNCIONES DE CONSTRUCCIÓN POR PIEZA ---

func _crear_tramo(padre: Node3D, nombre: String, origen: Vector3, altura: float, dir_z: int) -> void:
	var pieza := _crear_pieza(padre, nombre, origen)
	var paso_y := altura / float(escalones_por_tramo)
	var paso_z := largo_tramo / float(escalones_por_tramo)

	for i in range(escalones_por_tramo):
		var esc_y := (i + 0.5) * paso_y
		var esc_z := dir_z * (i + 0.5) * paso_z

		_agregar_caja(pieza, Vector3(ancho_tramo, paso_y, paso_z + 0.02), Vector3(0, esc_y, esc_z), mat_escalon)
		_agregar_caja(pieza, Vector3(ancho_tramo * 0.85, 0.012, 0.05), Vector3(0, (i + 1) * paso_y + 0.005, esc_z - dir_z * (paso_z * 0.35)), mat_antideslizante)

	var hipotenusa := sqrt(largo_tramo * largo_tramo + altura * altura)
	var angulo := atan2(altura, largo_tramo) * dir_z
	_agregar_caja(pieza, Vector3(ancho_tramo, 0.22, hipotenusa), Vector3(0, altura * 0.5 - 0.18, dir_z * (largo_tramo * 0.5)), mat_losa_blanca, -angulo)


func _crear_descanso(padre: Node3D, nombre: String, pos: Vector3, tam: Vector3) -> void:
	var pieza := _crear_pieza(padre, nombre, pos)
	_agregar_caja(pieza, tam, Vector3(0, -tam.y * 0.5, 0), mat_tableta_roja)
	_agregar_caja(pieza, Vector3(tam.x, 0.04, tam.z), Vector3(0, -tam.y - 0.02, 0), mat_losa_blanca)


func _crear_baranda_recta(padre: Node3D, nombre: String, pos_base: Vector3, tam: Vector3) -> void:
	var pieza := _crear_pieza(padre, nombre, pos_base)
	_agregar_caja(pieza, tam, Vector3(0, tam.y * 0.5, 0), mat_ladrillo)
	_agregar_caja(pieza, Vector3(tam.x + 0.04, 0.12, tam.z + 0.04), Vector3(0, 0.06, 0), mat_negro)
	_agregar_caja(pieza, Vector3(tam.x + 0.06, 0.08, tam.z + 0.06), Vector3(0, tam.y + 0.04, 0), mat_remate_verde)


func _crear_muro_inclinado(padre: Node3D, nombre: String, origen: Vector3, altura: float, dir_z: int) -> void:
	var pieza := _crear_pieza(padre, nombre, origen)
	var hipotenusa := sqrt(largo_tramo * largo_tramo + altura * altura)
	var angulo := atan2(altura, largo_tramo) * dir_z

	_agregar_caja(pieza, Vector3(grosor_muro, altura_baranda, hipotenusa), Vector3(0, altura * 0.5 + altura_baranda * 0.35, dir_z * (largo_tramo * 0.5)), mat_ladrillo, -angulo)
	_agregar_caja(pieza, Vector3(grosor_muro + 0.06, 0.08, hipotenusa + 0.05), Vector3(0, altura * 0.5 + altura_baranda * 0.85, dir_z * (largo_tramo * 0.5)), mat_remate_verde, -angulo)


func _crear_materiales() -> void:
	mat_ladrillo = _nuevo_mat(Color(0.62, 0.36, 0.24), 0.85)
	mat_escalon = _nuevo_mat(Color(0.76, 0.74, 0.69), 0.7)
	mat_antideslizante = _nuevo_mat(Color(0.12, 0.12, 0.12), 0.9)
	mat_tableta_roja = _nuevo_mat(Color(0.46, 0.21, 0.16), 0.45)
	mat_remate_verde = _nuevo_mat(Color(0.52, 0.56, 0.52), 0.55)
	mat_losa_blanca = _nuevo_mat(Color(0.90, 0.90, 0.88), 0.8)
	mat_negro = _nuevo_mat(Color(0.08, 0.08, 0.08), 0.6)


func _nuevo_mat(color: Color, roughness: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	return m
