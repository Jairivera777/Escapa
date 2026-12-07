@tool
extends Node3D

# ==============================================================================
# ACCIONES GENERALES Y POR PARTES (Activa la casilla para generar/actualizar)
# ==============================================================================
@export_group("Acciones de Generación")
@export var generar_todo: bool = false:
	set(v):
		if v and is_inside_tree():
			construir_todo()
		generar_todo = false

@export var limpiar_todo: bool = false:
	set(v):
		if v and is_inside_tree():
			_limpiar_todos_los_grupos()
		limpiar_todo = false

## Permite seleccionar, mover, redimensionar y borrar cada pieza desde el árbol de escena
@export var nodos_editables_en_escena: bool = true

@export_group("Regenerar Por Partes")
@export var regenerar_piso: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_piso()
		regenerar_piso = false

@export var regenerar_techo: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_techo()
		regenerar_techo = false

@export var regenerar_paredes: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_paredes()
		regenerar_paredes = false

@export var regenerar_puertas_y_ventanal: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_puertas_y_ventanal()
		regenerar_puertas_y_ventanal = false

@export var regenerar_mobiliario: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_mobiliario()
		regenerar_mobiliario = false

@export var regenerar_iluminacion: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_iluminacion()
		regenerar_iluminacion = false

@export var regenerar_detalles: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_detalles()
		regenerar_detalles = false

# ==============================================================================
# PARÁMETROS MODIFICABLES DE ARQUITECTURA
# ==============================================================================
@export_group("Dimensiones Generales")
@export var largo_sala: float = 10.6
@export var ancho_pasillo_plano: float = 3.8
@export var ancho_zona_inclinada: float = 5.2
@export var grosor_paredes: float = 0.28
@export var activar_colisiones: bool = true

@export_group("Techo y Pendiente")
@export var altura_techo_plano: float = 3.45
@export var altura_borde_inclinado: float = 1.15
@export var grosor_techo: float = 0.18
@export var ancho_viga_transicion: float = 0.26
@export var alto_viga_transicion: float = 0.30

@export_group("Pared Curva y Antepecho")
@export var radio_pared_curva: float = 1.55
@export var lados_pared_curva: int = 24
@export var altura_antepecho: float = 1.05
@export var ancho_foso_lateral: float = 1.65

@export_group("Iluminación")
@export var activar_luces_reales: bool = true
@export var energia_lamparas: float = 1.35
@export var energia_luz_ventana: float = 2.2

@export_group("Materiales Personalizados (Opcional)")
## Si los dejas vacíos, el script genera texturas procedurales automáticamente
@export var mat_ladrillo_custom: Material
@export var mat_techo_madera_custom: Material
@export var mat_piso_custom: Material

# ==============================================================================
# CACHÉ DE MATERIALES INTERNOS
# ==============================================================================
var _mat_ladrillo: Material
var _mat_techo: Material
var _mat_viga: Material
var _mat_piso: Material
var _mat_concreto_gris: StandardMaterial3D
var _mat_marco_oscuro: StandardMaterial3D
var _mat_puerta_cafe: StandardMaterial3D
var _mat_madera_clara: StandardMaterial3D
var _mat_metal_gris: StandardMaterial3D
var _mat_blanco_mate: StandardMaterial3D
var _mat_negro_mate: StandardMaterial3D
var _mat_luz_emisiva: StandardMaterial3D
var _mat_vidrio_ventana: StandardMaterial3D
var _mat_salida_verde: StandardMaterial3D
var _mat_rojo_alarma: StandardMaterial3D
var _mat_crema_foso: StandardMaterial3D

const GRUPOS := [
	"01_Piso",
	"02_Techo",
	"03_Paredes_y_Estructura",
	"04_Puertas_y_Ventanal",
	"05_Mobiliario",
	"06_Iluminacion",
	"07_Detalles_Pared"
]

func _ready() -> void:
	# Solo genera automáticamente en el editor si el nodo está vacío,
	# para no sobrescribir tus ediciones manuales al ejecutar el juego.
	if Engine.is_editor_hint() and get_child_count() == 0:
		construir_todo()

func construir_todo() -> void:
	_asegurar_materiales()
	_construir_piso()
	_construir_techo()
	_construir_paredes()
	_construir_puertas_y_ventanal()
	_construir_mobiliario()
	_construir_iluminacion()
	_construir_detalles()

func _limpiar_todos_los_grupos() -> void:
	for nombre in GRUPOS:
		var n = get_node_or_null(nombre)
		if n:
			remove_child(n)
			n.queue_free()

# ==============================================================================
# 01. PISO (Baldosa terracota con recorte real para el vacío lateral)
# ==============================================================================
func _construir_piso() -> void:
	var grupo = _recrear_grupo("01_Piso")
	var z_norte = -largo_sala * 0.5
	var z_sur = largo_sala * 0.5
	var x_oeste = -ancho_pasillo_plano
	var x_antepecho = ancho_zona_inclinada - ancho_foso_lateral
	var z_foso_norte = z_norte + 2.15
	var z_foso_sur = z_sur - 2.35
	var grosor_piso = 0.20

	# Piso principal (pasillo + zona de sillones)
	var ancho_principal = x_antepecho - x_oeste
	_crear_caja(
		grupo, "Piso_Principal",
		Vector3(ancho_principal, grosor_piso, largo_sala),
		Vector3((x_oeste + x_antepecho) * 0.5, -grosor_piso * 0.5, 0.0),
		_mat_piso, activar_colisiones
	)

	# Franja norte del piso (entre el antepecho y la pared de las canecas)
	var largo_norte = z_foso_norte - z_norte
	_crear_caja(
		grupo, "Piso_Franja_Norte",
		Vector3(ancho_foso_lateral, grosor_piso, largo_norte),
		Vector3(x_antepecho + ancho_foso_lateral * 0.5, -grosor_piso * 0.5, z_norte + largo_norte * 0.5),
		_mat_piso, activar_colisiones
	)

	# Franja sur del piso (debajo del sofá azul oscuro)
	var largo_sur = z_sur - z_foso_sur
	_crear_caja(
		grupo, "Piso_Franja_Sur",
		Vector3(ancho_foso_lateral, grosor_piso, largo_sur),
		Vector3(x_antepecho + ancho_foso_lateral * 0.5, -grosor_piso * 0.5, z_foso_sur + largo_sur * 0.5),
		_mat_piso, activar_colisiones
	)

	# Superficie inclinada crema visible dentro del foso/vacío (Foto 3)
	var foso_largo = z_foso_sur - z_foso_norte
	_crear_caja(
		grupo, "Cubierta_Inferior_Foso",
		Vector3(ancho_foso_lateral + 0.3, 0.14, foso_largo),
		Vector3(x_antepecho + ancho_foso_lateral * 0.55, -0.55, (z_foso_norte + z_foso_sur) * 0.5),
		_mat_crema_foso, false, Vector3(0.0, 0.0, -24.0)
	)

# ==============================================================================
# 02. TECHO (Plano + Viga de transición + Inclinado de listones de madera)
# ==============================================================================
func _construir_techo() -> void:
	var grupo = _recrear_grupo("02_Techo")
	var largo_total = largo_sala + grosor_paredes * 2.0

	# Techo plano sobre el pasillo oeste
	_crear_caja(
		grupo, "Techo_Plano_Madera",
		Vector3(ancho_pasillo_plano + grosor_paredes, grosor_techo, largo_total),
		Vector3(-ancho_pasillo_plano * 0.5 - grosor_paredes * 0.5, altura_techo_plano + grosor_techo * 0.5, 0.0),
		_mat_techo, activar_colisiones
	)

	# Viga longitudinal de madera en la unión (visible en Foto 3)
	_crear_caja(
		grupo, "Viga_Transicion_Madera",
		Vector3(ancho_viga_transicion, alto_viga_transicion, largo_total),
		Vector3(0.0, altura_techo_plano - alto_viga_transicion * 0.35, 0.0),
		_mat_viga, activar_colisiones
	)

	# Techo inclinado hacia el lado este (+X)
	var dx = ancho_zona_inclinada + grosor_paredes
	var dy = altura_techo_plano - altura_borde_inclinado
	var angulo_rad = _obtener_angulo_techo_rad()
	var largo_pendiente = sqrt(dx * dx + pow(dx * tan(angulo_rad), 2.0))
	var normal = Vector2(sin(angulo_rad), cos(angulo_rad))

	var y_final_ext = altura_techo_plano - dx * tan(angulo_rad)
	var centro_xy = Vector2(dx * 0.5, (altura_techo_plano + y_final_ext) * 0.5) + normal * (grosor_techo * 0.5)

	_crear_caja(
		grupo, "Techo_Inclinado_Madera",
		Vector3(largo_pendiente, grosor_techo, largo_total),
		Vector3(centro_xy.x, centro_xy.y, 0.0),
		_mat_techo, activar_colisiones,
		Vector3(0.0, 0.0, -rad_to_deg(angulo_rad))
	)

# ==============================================================================
# 03. PAREDES Y ESTRUCTURA (Ladrillo, pared curva, columna y antepecho)
# ==============================================================================
func _construir_paredes() -> void:
	var grupo = _recrear_grupo("03_Paredes_y_Estructura")
	var z_norte = -largo_sala * 0.5
	var z_sur = largo_sala * 0.5
	var x_oeste = -ancho_pasillo_plano
	var x_antepecho = ancho_zona_inclinada - ancho_foso_lateral
	var z_foso_norte = z_norte + 2.15
	var z_foso_sur = z_sur - 2.35

	# --- A. PARED OESTE (Segmentada para dejar los vanos de las 2 puertas) ---
	var alto_puerta = 2.20
	var ancho_puerta = 0.95
	var z_p1 = 1.45
	var z_p2 = 2.85

	# Tramo Norte (desde la ventana hasta la puerta 1)
	var z1_inicio = z_norte - grosor_paredes * 0.5
	var z1_fin = z_p1 - ancho_puerta * 0.5
	_crear_caja(
		grupo, "Pared_Oeste_Tramo_Norte",
		Vector3(grosor_paredes, altura_techo_plano, z1_fin - z1_inicio),
		Vector3(x_oeste, altura_techo_plano * 0.5, (z1_inicio + z1_fin) * 0.5),
		_mat_ladrillo, activar_colisiones
	)

	# Pilar intermedio entre las 2 puertas
	var z_mid_inicio = z_p1 + ancho_puerta * 0.5
	var z_mid_fin = z_p2 - ancho_puerta * 0.5
	_crear_caja(
		grupo, "Pared_Oeste_Pilar_Puertas",
		Vector3(grosor_paredes, altura_techo_plano, z_mid_fin - z_mid_inicio),
		Vector3(x_oeste, altura_techo_plano * 0.5, (z_mid_inicio + z_mid_fin) * 0.5),
		_mat_ladrillo, activar_colisiones
	)

	# Tramo Sur (después de la puerta 2)
	var z2_inicio = z_p2 + ancho_puerta * 0.5
	var z2_fin = z_sur + grosor_paredes * 0.5
	_crear_caja(
		grupo, "Pared_Oeste_Tramo_Sur",
		Vector3(grosor_paredes, altura_techo_plano, z2_fin - z2_inicio),
		Vector3(x_oeste, altura_techo_plano * 0.5, (z2_inicio + z2_fin) * 0.5),
		_mat_ladrillo, activar_colisiones
	)

	# Dintel superior sobre ambas puertas (con franja oscura superior como en Foto 3)
	var alto_dintel = altura_techo_plano - alto_puerta
	var z_dintel_ini = z1_fin
	var z_dintel_fin = z2_inicio
	_crear_caja(
		grupo, "Pared_Oeste_Dintel_Puertas",
		Vector3(grosor_paredes, alto_dintel, z_dintel_fin - z_dintel_ini),
		Vector3(x_oeste, alto_puerta + alto_dintel * 0.5, (z_dintel_ini + z_dintel_fin) * 0.5),
		_mat_ladrillo, activar_colisiones
	)

	# Viga oscura superior en pared oeste (franja horizontal de Foto 3)
	_crear_caja(
		grupo, "Franja_Viga_Oeste",
		Vector3(0.08, 0.24, largo_sala),
		Vector3(x_oeste + grosor_paredes * 0.5 + 0.02, altura_techo_plano - 0.14, 0.0),
		_mat_marco_oscuro, false
	)

	# --- B. PARED NORTE (Ventanal + muro canecas + muro inclinado) ---
	var x_vent_izq = x_oeste + 0.35
	var x_vent_der = -1.35
	var y_vent_inf = 0.72
	var y_vent_sup = 2.95

	# Pilar esquina noroeste
	_crear_caja(
		grupo, "Pared_Norte_Esquina_Oeste",
		Vector3(x_vent_izq - (x_oeste - grosor_paredes * 0.5), altura_techo_plano, grosor_paredes),
		Vector3(((x_oeste - grosor_paredes * 0.5) + x_vent_izq) * 0.5, altura_techo_plano * 0.5, z_norte),
		_mat_ladrillo, activar_colisiones
	)
	# Muro debajo del ventanal
	_crear_caja(
		grupo, "Pared_Norte_Bajo_Ventanal",
		Vector3(x_vent_der - x_vent_izq, y_vent_inf, grosor_paredes),
		Vector3((x_vent_izq + x_vent_der) * 0.5, y_vent_inf * 0.5, z_norte),
		_mat_ladrillo, activar_colisiones
	)
	# Muro encima del ventanal
	_crear_caja(
		grupo, "Pared_Norte_Sobre_Ventanal",
		Vector3(x_vent_der - x_vent_izq, altura_techo_plano - y_vent_sup, grosor_paredes),
		Vector3((x_vent_izq + x_vent_der) * 0.5, (y_vent_sup + altura_techo_plano) * 0.5, z_norte),
		_mat_ladrillo, activar_colisiones
	)
	# Muro entre el ventanal y la columna (donde van las canecas y carteles)
	_crear_caja(
		grupo, "Pared_Norte_Canecas",
		Vector3(0.0 - x_vent_der, altura_techo_plano, grosor_paredes),
		Vector3(x_vent_der * 0.5, altura_techo_plano * 0.5, z_norte),
		_mat_ladrillo, activar_colisiones
	)
	# Columna gris-verdosa justo donde inicia la pendiente del techo (Foto 1 y 2)
	_crear_caja(
		grupo, "Columna_Estructural_Norte",
		Vector3(0.28, altura_techo_plano, 0.34),
		Vector3(0.0, altura_techo_plano * 0.5, z_norte + 0.04),
		_mat_concreto_gris, activar_colisiones
	)
	# Muro norte recortado en diagonal siguiendo el techo inclinado
	var poly_norte = PackedVector2Array([
		Vector2(0.0, 0.0),
		Vector2(ancho_zona_inclinada, 0.0),
		Vector2(ancho_zona_inclinada, altura_borde_inclinado + 0.05),
		Vector2(0.0, altura_techo_plano + 0.05)
	])
	_crear_poligono(
		grupo, "Pared_Norte_Inclinada",
		poly_norte, grosor_paredes,
		Vector3(0.0, 0.0, z_norte + grosor_paredes * 0.5),
		_mat_ladrillo, activar_colisiones
	)

	# --- C. PARED CURVA SURESTE (Foto 2) + MURO DETRÁS DEL SOFÁ AZUL (Foto 1) ---
	var angulo_rad = _obtener_angulo_techo_rad()
	var combinador_curva = CSGCombiner3D.new()
	combinador_curva.name = "Pared_Curva_Sureste"
	combinador_curva.use_collision = activar_colisiones
	grupo.add_child(combinador_curva)
	_asignar_owner(combinador_curva)

	var x_centro_curva = radio_pared_curva + 0.35
	var z_centro_curva = z_sur - 0.15

	var cil_curva = CSGCylinder3D.new()
	cil_curva.name = "Cilindro_Ladrillo_Curvo"
	cil_curva.radius = radio_pared_curva
	cil_curva.height = altura_techo_plano + 0.4
	cil_curva.sides = lados_pared_curva
	cil_curva.material = _mat_ladrillo
	cil_curva.position = Vector3(x_centro_curva, (altura_techo_plano + 0.4) * 0.5, z_centro_curva)
	combinador_curva.add_child(cil_curva)
	_asignar_owner(cil_curva)

	# Recorte automático para que la pared curva nunca atraviese el techo inclinado
	var normal = Vector2(sin(angulo_rad), cos(angulo_rad))
	var centro_corte_xy = Vector2(ancho_zona_inclinada * 0.5, (altura_techo_plano + altura_borde_inclinado) * 0.5) + normal * 2.52
	var corte_techo = CSGBox3D.new()
	corte_techo.name = "Recorte_Pendiente_Curva"
	corte_techo.operation = CSGShape3D.OPERATION_SUBTRACTION
	corte_techo.size = Vector3(ancho_zona_inclinada + 6.0, 5.0, 6.0)
	corte_techo.position = Vector3(centro_corte_xy.x, centro_corte_xy.y, z_centro_curva)
	corte_techo.rotation_degrees = Vector3(0.0, 0.0, -rad_to_deg(angulo_rad))
	combinador_curva.add_child(corte_techo)
	_asignar_owner(corte_techo)

	# Muro inclinado en el costado Sur-Este (espalda del sofá azul oscuro en Foto 1)
	var x_ini_sur = x_centro_curva - 0.2
	var h_ini_sur = _altura_techo_en_x(x_ini_sur)
	var poly_sur = PackedVector2Array([
		Vector2(x_ini_sur, 0.0),
		Vector2(ancho_zona_inclinada, 0.0),
		Vector2(ancho_zona_inclinada, altura_borde_inclinado + 0.05),
		Vector2(x_ini_sur, h_ini_sur + 0.05)
	])
	_crear_poligono(
		grupo, "Pared_Sur_Sofa_Inclinada",
		poly_sur, grosor_paredes,
		Vector3(0.0, 0.0, z_foso_sur + 0.95),
		_mat_ladrillo, activar_colisiones
	)

	# Muro bajo exterior Este (cierra el extremo bajo del techo inclinado)
	_crear_caja(
		grupo, "Pared_Baja_Exterior_Este",
		Vector3(grosor_paredes, altura_borde_inclinado + 1.2, largo_sala),
		Vector3(ancho_zona_inclinada + grosor_paredes * 0.5, (altura_borde_inclinado - 1.2) * 0.5 + 0.6, 0.0),
		_mat_ladrillo, activar_colisiones
	)

	# --- D. ANTEPECHO DE LADRILLO EN "L" (Muro bajo del vacío lateral, Foto 1 y 3) ---
	var antepecho = Node3D.new()
	antepecho.name = "Muro_Bajo_Antepecho"
	grupo.add_child(antepecho)
	_asignar_owner(antepecho)

	var grosor_ant = 0.22
	var largo_ant_z = z_foso_sur - z_foso_norte
	var z_ant_centro = (z_foso_norte + z_foso_sur) * 0.5

	# Tramo largo (paralelo a los sillones)
	_crear_caja(
		antepecho, "Antepecho_Ladrillo_Largo",
		Vector3(grosor_ant, altura_antepecho, largo_ant_z),
		Vector3(x_antepecho, altura_antepecho * 0.5, z_ant_centro),
		_mat_ladrillo, activar_colisiones
	)
	_crear_caja(
		antepecho, "Antepecho_RemateGris_Largo",
		Vector3(grosor_ant + 0.08, 0.07, largo_ant_z + 0.08),
		Vector3(x_antepecho, altura_antepecho + 0.035, z_ant_centro),
		_mat_concreto_gris, activar_colisiones
	)

	# Tramo corto norte (visible en primer plano izquierdo de Foto 3)
	_crear_caja(
		antepecho, "Antepecho_Ladrillo_Norte",
		Vector3(ancho_foso_lateral, altura_antepecho, grosor_ant),
		Vector3(x_antepecho + ancho_foso_lateral * 0.5, altura_antepecho * 0.5, z_foso_norte),
		_mat_ladrillo, activar_colisiones
	)
	_crear_caja(
		antepecho, "Antepecho_RemateGris_Norte",
		Vector3(ancho_foso_lateral + 0.06, 0.07, grosor_ant + 0.08),
		Vector3(x_antepecho + ancho_foso_lateral * 0.5, altura_antepecho + 0.035, z_foso_norte),
		_mat_concreto_gris, activar_colisiones
	)

# ==============================================================================
# 04. PUERTAS Y VENTANAL PRINCIPAL
# ==============================================================================
func _construir_puertas_y_ventanal() -> void:
	var grupo = _recrear_grupo("04_Puertas_y_Ventanal")
	var x_oeste = -ancho_pasillo_plano
	var z_norte = -largo_sala * 0.5

	# Dos puertas cafés con marco oscuro en la pared oeste (Foto 3)
	_construir_puerta(grupo, "Puerta_Oeste_1", Vector3(x_oeste, 0.0, 1.45))
	_construir_puerta(grupo, "Puerta_Oeste_2", Vector3(x_oeste, 0.0, 2.85))

	# Ventanal grande del fondo (Foto 1 y 2)
	var ventanal = Node3D.new()
	ventanal.name = "Ventanal_Principal_Norte"
	grupo.add_child(ventanal)
	_asignar_owner(ventanal)

	var x_vent_izq = x_oeste + 0.35
	var x_vent_der = -1.35
	var ancho_v = x_vent_der - x_vent_izq
	var y_inf = 0.72
	var y_sup = 2.95
	var alto_v = y_sup - y_inf
	var x_centro_v = (x_vent_izq + x_vent_der) * 0.5
	var y_centro_v = (y_inf + y_sup) * 0.5

	# Marcos perimetrales
	_crear_caja(ventanal, "Marco_Inferior", Vector3(ancho_v + 0.08, 0.07, 0.16), Vector3(x_centro_v, y_inf + 0.035, z_norte), _mat_marco_oscuro, activar_colisiones)
	_crear_caja(ventanal, "Marco_Superior", Vector3(ancho_v + 0.08, 0.07, 0.16), Vector3(x_centro_v, y_sup - 0.035, z_norte), _mat_marco_oscuro, activar_colisiones)
	_crear_caja(ventanal, "Marco_Izquierdo", Vector3(0.07, alto_v, 0.16), Vector3(x_vent_izq + 0.035, y_centro_v, z_norte), _mat_marco_oscuro, activar_colisiones)
	_crear_caja(ventanal, "Marco_Derecho", Vector3(0.07, alto_v, 0.16), Vector3(x_vent_der - 0.035, y_centro_v, z_norte), _mat_marco_oscuro, activar_colisiones)
	_crear_caja(ventanal, "Divisor_Central", Vector3(0.05, alto_v, 0.10), Vector3(x_centro_v, y_centro_v, z_norte), _mat_marco_oscuro, false)

	# Vidrio luminoso simulando entrada de luz exterior
	_crear_caja(ventanal, "Vidrio_Ventanal", Vector3(ancho_v - 0.08, alto_v - 0.08, 0.04), Vector3(x_centro_v, y_centro_v, z_norte - 0.02), _mat_vidrio_ventana, activar_colisiones)

func _construir_puerta(padre: Node, nombre: String, pos: Vector3) -> void:
	var puerta = Node3D.new()
	puerta.name = nombre
	puerta.position = pos
	padre.add_child(puerta)
	_asignar_owner(puerta)

	var alto = 2.20
	var ancho = 0.95
	var prof_marco = grosor_paredes + 0.04

	# Marco metálico oscuro
	_crear_caja(puerta, "Marco_Izq", Vector3(prof_marco, alto, 0.06), Vector3(0.0, alto * 0.5, -ancho * 0.5 + 0.03), _mat_marco_oscuro, activar_colisiones)
	_crear_caja(puerta, "Marco_Der", Vector3(prof_marco, alto, 0.06), Vector3(0.0, alto * 0.5, ancho * 0.5 - 0.03), _mat_marco_oscuro, activar_colisiones)
	_crear_caja(puerta, "Marco_Sup", Vector3(prof_marco, 0.07, ancho), Vector3(0.0, alto - 0.035, 0.0), _mat_marco_oscuro, activar_colisiones)

	# Hoja de puerta café
	_crear_caja(puerta, "Hoja_Puerta", Vector3(0.05, alto - 0.08, ancho - 0.12), Vector3(0.02, (alto - 0.08) * 0.5, 0.0), _mat_puerta_cafe, activar_colisiones)

	# Manija metálica
	_crear_caja(puerta, "Manija", Vector3(0.08, 0.03, 0.12), Vector3(0.08, 1.02, -ancho * 0.34), _mat_metal_gris, false)

# ==============================================================================
# 05. MOBILIARIO (Sillones de colores, mesas redondas, bancas y punto ecológico)
# ==============================================================================
func _construir_mobiliario() -> void:
	var grupo = _recrear_grupo("05_Mobiliario")
	var z_norte = -largo_sala * 0.5
	var z_sur = largo_sala * 0.5
	var x_oeste = -ancho_pasillo_plano

	var color_verde = Color(0.55, 0.68, 0.40)
	var color_azul_medio = Color(0.24, 0.42, 0.56)
	var color_naranja = Color(0.76, 0.45, 0.27)
	var color_azul_oscuro = Color(0.14, 0.21, 0.33)

	# Dos sillones verdes cerca del fondo (Foto 1 y 3)
	_construir_sillon(grupo, "Sillon_Verde_1", Vector3(0.65, 0.0, -2.85), 15.0, 0.92, color_verde)
	_construir_sillon(grupo, "Sillon_Verde_2", Vector3(1.65, 0.0, -2.95), -10.0, 0.92, color_verde)

	# Sillones espalda con espalda en el centro: azul medio y naranja (Foto 1 y 2)
	_construir_sillon(grupo, "Sillon_Azul_Centro", Vector3(1.30, 0.0, -0.78), 180.0, 0.95, color_azul_medio)
	_construir_sillon(grupo, "Sillon_Naranja_Centro", Vector3(1.30, 0.0, 0.16), 0.0, 0.95, color_naranja)

	# Sofá doble azul oscuro pegado a la pared sur-este (Foto 1)
	_construir_sillon(grupo, "Sofa_AzulOscuro_Derecha", Vector3(2.45, 0.0, z_sur - 1.95), 180.0, 1.65, color_azul_oscuro)

	# 3 Mesas circulares con pata central (Foto 1)
	_construir_mesa_redonda(grupo, "Mesa_Redonda_1_Norte", Vector3(1.85, 0.0, -1.90))
	_construir_mesa_redonda(grupo, "Mesa_Redonda_2_Antepecho", Vector3(2.65, 0.0, -0.35))
	_construir_mesa_redonda(grupo, "Mesa_Redonda_3_Sur", Vector3(1.85, 0.0, 1.35))

	# Bancas de madera (bajo el ventanal y en la pared oeste, Foto 1 y 3)
	_construir_banca_madera(grupo, "Banca_Madera_Ventanal", Vector3(-2.45, 0.0, z_norte + 0.48), 0.0, 2.05)
	_construir_banca_madera(grupo, "Banca_Madera_ParedOeste", Vector3(x_oeste + 0.45, 0.0, z_norte + 2.25), 90.0, 1.95)

	# Punto ecológico de 2 canecas (blanca y negra) contra la pared norte (Foto 1, 2 y 3)
	_construir_punto_ecologico(grupo, "Punto_Ecologico_Canecas", Vector3(-0.72, 0.0, z_norte + 0.38), 0.0)

func _construir_sillon(padre: Node, nombre: String, pos: Vector3, rot_y: float, ancho: float, color: Color) -> void:
	var sillon = Node3D.new()
	sillon.name = nombre
	sillon.position = pos
	sillon.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	padre.add_child(sillon)
	_asignar_owner(sillon)

	var mat = _crear_material_color(color, 0.85)
	var prof = 0.82
	var grosor_brazo = 0.16
	var alto_asiento = 0.42
	var alto_brazo = 0.62
	var alto_respaldo = 0.80

	# Base / Asiento
	_crear_caja(sillon, "Asiento", Vector3(ancho - grosor_brazo * 2.0, alto_asiento, prof), Vector3(0.0, alto_asiento * 0.5, 0.0), mat, activar_colisiones)
	# Respaldo (en -Z local, el sillón mira hacia +Z local)
	_crear_caja(sillon, "Respaldo", Vector3(ancho - grosor_brazo * 2.0, alto_respaldo - alto_asiento, 0.18), Vector3(0.0, alto_asiento + (alto_respaldo - alto_asiento) * 0.5, -prof * 0.5 + 0.09), mat, activar_colisiones)
	# Brazos laterales
	_crear_caja(sillon, "Brazo_Izq", Vector3(grosor_brazo, alto_brazo, prof), Vector3(-ancho * 0.5 + grosor_brazo * 0.5, alto_brazo * 0.5, 0.0), mat, activar_colisiones)
	_crear_caja(sillon, "Brazo_Der", Vector3(grosor_brazo, alto_brazo, prof), Vector3(ancho * 0.5 - grosor_brazo * 0.5, alto_brazo * 0.5, 0.0), mat, activar_colisiones)

func _construir_mesa_redonda(padre: Node, nombre: String, pos: Vector3) -> void:
	var mesa = Node3D.new()
	mesa.name = nombre
	mesa.position = pos
	padre.add_child(mesa)
	_asignar_owner(mesa)

	var alto = 0.68
	# Tapa circular de madera
	_crear_cilindro(mesa, "Tapa_Madera", 0.42, 0.04, 24, Vector3(0.0, alto, 0.0), _mat_madera_clara, activar_colisiones)
	# Pedestal central metálico
	_crear_cilindro(mesa, "Columna_Metal", 0.04, alto - 0.05, 12, Vector3(0.0, (alto - 0.05) * 0.5 + 0.03, 0.0), _mat_metal_gris, activar_colisiones)
	# Base en cruz (X)
	_crear_caja(mesa, "Base_Pata_1", Vector3(0.58, 0.04, 0.05), Vector3(0.0, 0.02, 0.0), _mat_metal_gris, false, Vector3(0.0, 45.0, 0.0))
	_crear_caja(mesa, "Base_Pata_2", Vector3(0.58, 0.04, 0.05), Vector3(0.0, 0.02, 0.0), _mat_metal_gris, false, Vector3(0.0, -45.0, 0.0))

func _construir_banca_madera(padre: Node, nombre: String, pos: Vector3, rot_y: float, largo_banca: float) -> void:
	var banca = Node3D.new()
	banca.name = nombre
	banca.position = pos
	banca.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	padre.add_child(banca)
	_asignar_owner(banca)

	var alto = 0.45
	var ancho = 0.42
	_crear_caja(banca, "Tabla_Asiento", Vector3(largo_banca, 0.07, ancho), Vector3(0.0, alto - 0.035, 0.0), _mat_madera_clara, activar_colisiones)
	_crear_caja(banca, "Pata_Izq", Vector3(0.08, alto - 0.07, ancho - 0.04), Vector3(-largo_banca * 0.5 + 0.08, (alto - 0.07) * 0.5, 0.0), _mat_madera_clara, activar_colisiones)
	_crear_caja(banca, "Pata_Der", Vector3(0.08, alto - 0.07, ancho - 0.04), Vector3(largo_banca * 0.5 - 0.08, (alto - 0.07) * 0.5, 0.0), _mat_madera_clara, activar_colisiones)

func _construir_punto_ecologico(padre: Node, nombre: String, pos: Vector3, rot_y: float) -> void:
	var punto = Node3D.new()
	punto.name = nombre
	punto.position = pos
	punto.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	padre.add_child(punto)
	_asignar_owner(punto)

	# Caneca izquierda (Blanca - Aprovechables)
	_crear_caja(punto, "Caneca_Blanca", Vector3(0.36, 0.72, 0.34), Vector3(-0.20, 0.36, 0.0), _mat_blanco_mate, activar_colisiones)
	_crear_caja(punto, "Tapa_Blanca", Vector3(0.38, 0.06, 0.36), Vector3(-0.20, 0.75, 0.0), _mat_negro_mate, false)
	# Caneca derecha (Negra - No aprovechables)
	_crear_caja(punto, "Caneca_Negra", Vector3(0.36, 0.72, 0.34), Vector3(0.20, 0.36, 0.0), _mat_negro_mate, activar_colisiones)
	_crear_caja(punto, "Tapa_Negra", Vector3(0.38, 0.06, 0.36), Vector3(0.20, 0.75, 0.0), _mat_negro_mate, false)
	# Respaldo superior con señalización
	_crear_caja(punto, "Panel_Trasero", Vector3(0.80, 0.34, 0.04), Vector3(0.0, 0.94, -0.15), _mat_negro_mate, false)
	_crear_caja(punto, "Etiqueta_Blanca", Vector3(0.32, 0.24, 0.02), Vector3(-0.20, 0.94, -0.12), _mat_blanco_mate, false)
	_crear_caja(punto, "Etiqueta_Verde", Vector3(0.32, 0.24, 0.02), Vector3(0.20, 0.94, -0.12), _crear_material_color(Color(0.22, 0.55, 0.28), 0.5), false)

# ==============================================================================
# 06. ILUMINACIÓN (Lámparas techo plano + Lámparas alineadas a la pendiente)
# ==============================================================================
func _construir_iluminacion() -> void:
	var grupo = _recrear_grupo("06_Iluminacion")
	var angulo_rad = _obtener_angulo_techo_rad()
	var angulo_deg = rad_to_deg(angulo_rad)
	var normal = Vector3(sin(angulo_rad), cos(angulo_rad), 0.0)

	# Lámparas largas en el techo plano del pasillo (Foto 1, 2 y 3)
	_construir_lampara_techo(grupo, "Lampara_Plana_Sur", Vector3(-1.85, altura_techo_plano - 0.04, 2.2), Vector3.ZERO, 1.45, 0.28, true)
	_construir_lampara_techo(grupo, "Lampara_Plana_Norte", Vector3(-1.85, altura_techo_plano - 0.04, -2.5), Vector3.ZERO, 1.45, 0.28, true)

	# Lámparas en el techo inclinado (2 columnas siguiendo la pendiente, Foto 1)
	var x_col_alta = ancho_zona_inclinada * 0.26
	var x_col_media = ancho_zona_inclinada * 0.52
	var x_col_baja = ancho_zona_inclinada * 0.74

	var posiciones_inclinadas := [
		["Lampara_Inclinada_Alta_1", x_col_alta, -2.2, true],
		["Lampara_Inclinada_Alta_2", x_col_alta, 1.5, true],
		["Lampara_Inclinada_Media_1", x_col_media, -3.4, false],
		["Lampara_Inclinada_Media_2", x_col_media, -0.8, true],
		["Lampara_Inclinada_Media_3", x_col_media, 2.0, false],
		["Lampara_Inclinada_Baja_1", x_col_baja, -2.3, false],
		["Lampara_Inclinada_Baja_2", x_col_baja, 0.6, false]
	]

	for item in posiciones_inclinadas:
		var x_l: float = item[1]
		var z_l: float = item[2]
		var pos_base = Vector3(x_l, _altura_techo_en_x(x_l), z_l) - normal * 0.04
		_construir_lampara_techo(
			grupo, item[0], pos_base,
			Vector3(0.0, 0.0, -angulo_deg),
			0.95, 0.24, item[3]
		)

	# Luz natural entrando desde el ventanal norte
	if activar_luces_reales:
		var luz_vent = SpotLight3D.new()
		luz_vent.name = "Luz_Exterior_Ventanal"
		luz_vent.position = Vector3(-2.45, 2.2, -largo_sala * 0.5 + 0.25)
		luz_vent.rotation_degrees = Vector3(-18.0, 180.0, 0.0)
		luz_vent.light_color = Color(0.92, 0.96, 1.0)
		luz_vent.light_energy = energia_luz_ventana
		luz_vent.spot_range = 10.5
		luz_vent.spot_angle = 58.0
		grupo.add_child(luz_vent)
		_asignar_owner(luz_vent)

func _construir_lampara_techo(padre: Node, nombre: String, pos: Vector3, rot_deg: Vector3, largo_l: float, ancho_l: float, con_luz: bool) -> void:
	var lamp = Node3D.new()
	lamp.name = nombre
	lamp.position = pos
	lamp.rotation_degrees = rot_deg
	padre.add_child(lamp)
	_asignar_owner(lamp)

	# Carcasa blanca
	_crear_caja(lamp, "Carcasa", Vector3(ancho_l, 0.07, largo_l), Vector3.ZERO, _mat_blanco_mate, false)
	# Difusor emisivo
	_crear_caja(lamp, "Difusor_Luz", Vector3(ancho_l - 0.05, 0.02, largo_l - 0.06), Vector3(0.0, -0.04, 0.0), _mat_luz_emisiva, false)

	if con_luz and activar_luces_reales:
		var luz = OmniLight3D.new()
		luz.name = "OmniLight3D"
		luz.position = Vector3(0.0, -0.22, 0.0)
		luz.light_color = Color(0.96, 0.98, 1.0)
		luz.light_energy = energia_lamparas
		luz.omni_range = 6.5
		luz.omni_attenuation = 1.4
		lamp.add_child(luz)
		_asignar_owner(luz)

# ==============================================================================
# 07. DETALLES DE PARED (Cuadros, carteles, cámara, canaleta, soportes)
# ==============================================================================
func _construir_detalles() -> void:
	var grupo = _recrear_grupo("07_Detalles_Pared")
	var z_norte = -largo_sala * 0.5
	var z_sur = largo_sala * 0.5
	var x_oeste = -ancho_pasillo_plano
	var x_antepecho = ancho_zona_inclinada - ancho_foso_lateral
	var z_foso_norte = z_norte + 2.15
	var z_foso_sur = z_sur - 2.35

	# 1. Dos cuadros enmarcados en la pared oeste (Foto 2 y 3)
	_construir_cuadro(grupo, "Cuadro_ParedOeste_1", Vector3(x_oeste + grosor_paredes * 0.5 + 0.02, 1.85, -1.65), 90.0, Color(0.45, 0.65, 0.78))
	_construir_cuadro(grupo, "Cuadro_ParedOeste_2", Vector3(x_oeste + grosor_paredes * 0.5 + 0.02, 1.85, -0.15), 90.0, Color(0.62, 0.56, 0.45))

	# 2. Alarma roja contra incendios en la pared oeste (Foto 3)
	_crear_caja(grupo, "Alarma_Incendio_Roja", Vector3(0.06, 0.14, 0.10), Vector3(x_oeste + grosor_paredes * 0.5 + 0.03, 2.75, -2.95), _mat_rojo_alarma, false)

	# 3. Letrero verde luminoso de SALIDA y carteles en pared norte (Foto 1 y 3)
	_crear_caja(grupo, "Letrero_Salida_Verde", Vector3(0.36, 0.14, 0.04), Vector3(-1.12, 2.55, z_norte + grosor_paredes * 0.5 + 0.02), _mat_salida_verde, false)
	_crear_caja(grupo, "Cartel_Azul_Info", Vector3(0.24, 0.32, 0.02), Vector3(-0.75, 1.92, z_norte + grosor_paredes * 0.5 + 0.015), _crear_material_color(Color(0.22, 0.46, 0.72), 0.4), false)
	_crear_caja(grupo, "Cartel_Verde_Lista", Vector3(0.24, 0.34, 0.02), Vector3(-0.28, 1.92, z_norte + grosor_paredes * 0.5 + 0.015), _crear_material_color(Color(0.42, 0.68, 0.32), 0.4), false)

	# 4. Cámara de seguridad blanca cerca de la esquina superior norte (Foto 1 y 3)
	var cam = Node3D.new()
	cam.name = "Camara_Seguridad"
	cam.position = Vector3(-1.05, altura_techo_plano - 0.18, z_norte + grosor_paredes * 0.5 + 0.12)
	grupo.add_child(cam)
	_asignar_owner(cam)
	_crear_cilindro(cam, "Base_Camara", 0.07, 0.06, 12, Vector3(0.0, 0.05, 0.0), _mat_blanco_mate, false)
	_crear_cilindro(cam, "Domo_Camara", 0.065, 0.08, 12, Vector3(0.0, -0.02, 0.02), _mat_negro_mate, false, Vector3(30.0, 0.0, 0.0))

	# 5. Sensor de techo blanco con cable (visible en Foto 3)
	_crear_cilindro(grupo, "Sensor_Techo_Blanco", 0.06, 0.05, 12, Vector3(-1.85, altura_techo_plano - 0.03, -0.65), _mat_blanco_mate, false)

	# 6. Canaleta blanca con tomas eléctricas a lo largo del antepecho (Foto 1)
	var largo_ant = z_foso_sur - z_foso_norte - 0.2
	var z_ant_centro = (z_foso_norte + z_foso_sur) * 0.5
	var canaleta = Node3D.new()
	canaleta.name = "Canaleta_Tomas_Antepecho"
	grupo.add_child(canaleta)
	_asignar_owner(canaleta)

	_crear_caja(canaleta, "Canaleta_Blanca", Vector3(0.04, 0.10, largo_ant), Vector3(x_antepecho - 0.13, altura_antepecho - 0.15, z_ant_centro), _mat_blanco_mate, false)
	for i in range(4):
		var z_toma = lerp(z_foso_norte + 0.5, z_foso_sur - 0.5, float(i) / 3.0)
		_crear_caja(canaleta, "Toma_Electrica_%d" % (i + 1), Vector3(0.02, 0.06, 0.10), Vector3(x_antepecho - 0.155, altura_antepecho - 0.15, z_toma), _mat_marco_oscuro, false)

	# 7. Soporte metálico negro alto en pared sur-este (Foto 1, esquina superior derecha)
	var soporte = Node3D.new()
	soporte.name = "Soporte_Metalico_Derecha"
	soporte.position = Vector3(2.85, _altura_techo_en_x(2.85) - 0.45, z_foso_sur + 0.72)
	grupo.add_child(soporte)
	_asignar_owner(soporte)
	_crear_caja(soporte, "Barra_Vertical", Vector3(0.05, 0.55, 0.05), Vector3.ZERO, _mat_negro_mate, false)
	_crear_caja(soporte, "Brazo_Superior", Vector3(0.05, 0.05, 0.20), Vector3(0.0, 0.25, -0.08), _mat_negro_mate, false)

	# 8. Caja eléctrica blanca en el extremo sur del antepecho (Foto 3, izquierda)
	_crear_caja(grupo, "Caja_Electrica_Blanca", Vector3(0.10, 0.48, 0.34), Vector3(x_antepecho + 0.15, 1.25, z_foso_sur + 0.25), _mat_blanco_mate, false)

func _construir_cuadro(padre: Node, nombre: String, pos: Vector3, rot_y: float, color_imagen: Color) -> void:
	var cuadro = Node3D.new()
	cuadro.name = nombre
	cuadro.position = pos
	cuadro.rotation_degrees = Vector3(0.0, rot_y, 0.0)
	padre.add_child(cuadro)
	_asignar_owner(cuadro)

	_crear_caja(cuadro, "Marco_Exterior", Vector3(0.76, 0.54, 0.03), Vector3.ZERO, _mat_blanco_mate, false)
	_crear_caja(cuadro, "Imagen_Interior", Vector3(0.62, 0.40, 0.035), Vector3(0.0, 0.0, 0.005), _crear_material_color(color_imagen, 0.4), false)

# ==============================================================================
# UTILIDADES DE GEOMETRÍA Y PROPIEDAD DE ESCENA
# ==============================================================================
func _obtener_angulo_techo_rad() -> float:
	return atan2(altura_techo_plano - altura_borde_inclinado, ancho_zona_inclinada)

func _altura_techo_en_x(x: float) -> float:
	if x <= 0.0:
		return altura_techo_plano
	return altura_techo_plano - x * tan(_obtener_angulo_techo_rad())

func _recrear_grupo(nombre: String) -> Node3D:
	var existente = get_node_or_null(nombre)
	if existente:
		remove_child(existente)
		existente.queue_free()
	var nuevo = Node3D.new()
	nuevo.name = nombre
	add_child(nuevo)
	_asignar_owner(nuevo)
	return nuevo

func _asignar_owner(nodo: Node) -> void:
	if Engine.is_editor_hint() and nodos_editables_en_escena and get_tree() and get_tree().edited_scene_root:
		nodo.owner = get_tree().edited_scene_root

func _crear_caja(padre: Node, nombre: String, tam: Vector3, pos: Vector3, mat: Material, col: bool, rot_deg: Vector3 = Vector3.ZERO) -> CSGBox3D:
	var box = CSGBox3D.new()
	box.name = nombre
	box.size = tam
	box.position = pos
	box.rotation_degrees = rot_deg
	box.material = mat
	box.use_collision = col
	padre.add_child(box)
	_asignar_owner(box)
	return box

func _crear_cilindro(padre: Node, nombre: String, radio: float, altura: float, lados: int, pos: Vector3, mat: Material, col: bool, rot_deg: Vector3 = Vector3.ZERO) -> CSGCylinder3D:
	var cyl = CSGCylinder3D.new()
	cyl.name = nombre
	cyl.radius = radio
	cyl.height = altura
	cyl.sides = lados
	cyl.position = pos
	cyl.rotation_degrees = rot_deg
	cyl.material = mat
	cyl.use_collision = col
	padre.add_child(cyl)
	_asignar_owner(cyl)
	return cyl

func _crear_poligono(padre: Node, nombre: String, puntos: PackedVector2Array, prof: float, pos: Vector3, mat: Material, col: bool) -> CSGPolygon3D:
	var poly = CSGPolygon3D.new()
	poly.name = nombre
	poly.polygon = puntos
	poly.depth = prof
	poly.position = pos
	poly.material = mat
	poly.use_collision = col
	padre.add_child(poly)
	_asignar_owner(poly)
	return poly

# ==============================================================================
# MATERIALES Y TEXTURAS PROCEDURALES (Sin archivos externos)
# ==============================================================================
func _asegurar_materiales() -> void:
	_mat_ladrillo = mat_ladrillo_custom if mat_ladrillo_custom else _generar_material_ladrillo()
	_mat_techo = mat_techo_madera_custom if mat_techo_madera_custom else _generar_material_madera_listones()
	_mat_piso = mat_piso_custom if mat_piso_custom else _generar_material_piso_baldosa()

	_mat_viga = _crear_material_color(Color(0.54, 0.36, 0.21), 0.72)
	_mat_concreto_gris = _crear_material_color(Color(0.42, 0.44, 0.42), 0.85)
	_mat_marco_oscuro = _crear_material_color(Color(0.14, 0.14, 0.15), 0.55)
	_mat_puerta_cafe = _crear_material_color(Color(0.46, 0.30, 0.18), 0.65)
	_mat_madera_clara = _crear_material_color(Color(0.68, 0.52, 0.36), 0.58)
	_mat_metal_gris = _crear_material_color(Color(0.55, 0.57, 0.60), 0.35, 0.65)
	_mat_blanco_mate = _crear_material_color(Color(0.92, 0.92, 0.90), 0.65)
	_mat_negro_mate = _crear_material_color(Color(0.11, 0.11, 0.12), 0.70)
	_mat_rojo_alarma = _crear_material_color(Color(0.78, 0.12, 0.12), 0.45)
	_mat_crema_foso = _crear_material_color(Color(0.88, 0.83, 0.76), 0.75)

	_mat_luz_emisiva = StandardMaterial3D.new()
	_mat_luz_emisiva.albedo_color = Color(0.95, 0.98, 1.0)
	_mat_luz_emisiva.emission_enabled = true
	_mat_luz_emisiva.emission = Color(0.92, 0.97, 1.0)
	_mat_luz_emisiva.emission_energy_multiplier = 2.6

	_mat_vidrio_ventana = StandardMaterial3D.new()
	_mat_vidrio_ventana.albedo_color = Color(0.85, 0.94, 1.0)
	_mat_vidrio_ventana.emission_enabled = true
	_mat_vidrio_ventana.emission = Color(0.85, 0.93, 1.0)
	_mat_vidrio_ventana.emission_energy_multiplier = 1.6

	_mat_salida_verde = StandardMaterial3D.new()
	_mat_salida_verde.albedo_color = Color(0.15, 0.75, 0.32)
	_mat_salida_verde.emission_enabled = true
	_mat_salida_verde.emission = Color(0.18, 0.85, 0.38)
	_mat_salida_verde.emission_energy_multiplier = 1.8

func _crear_material_color(color: Color, roughness: float = 0.75, metallic: float = 0.0) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _generar_material_ladrillo() -> StandardMaterial3D:
	var img = Image.create_empty(128, 128, false, Image.FORMAT_RGB8)
	var filas = 8
	var cols = 4
	var h_fila = 128 / filas
	var w_col = 128 / cols
	var rng = RandomNumberGenerator.new()
	rng.seed = 45301

	for y in range(128):
		var fila = y / h_fila
		var y_local = y % h_fila
		var desfase = (w_col / 2) if (fila % 2 == 1) else 0
		for x in range(128):
			var x_shift = (x + desfase) % 128
			var col = x_shift / w_col
			var x_local = x_shift % w_col
			if y_local == 0 or x_local == 0:
				img.set_pixel(x, y, Color(0.36, 0.33, 0.30)) # Mortero
			else:
				rng.seed = fila * 31 + col * 17 + 7
				var v = rng.randf_range(-0.07, 0.07)
				img.set_pixel(x, y, Color(0.55 + v, 0.33 + v * 0.7, 0.23 + v * 0.5))

	var tex = ImageTexture.create_from_image(img)
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.88
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.85, 0.85, 0.85)
	return mat

func _generar_material_madera_listones() -> StandardMaterial3D:
	var img = Image.create_empty(128, 64, false, Image.FORMAT_RGB8)
	var ancho_liston = 8
	var rng = RandomNumberGenerator.new()

	for x in range(128):
		var id_liston = x / ancho_liston
		var x_local = x % ancho_liston
		rng.seed = id_liston * 53 + 11
		var tono = rng.randf_range(-0.06, 0.06)
		for y in range(64):
			if x_local == 0:
				img.set_pixel(x, y, Color(0.18, 0.11, 0.06)) # Ranura oscura entre listones
			else:
				var veta = sin(float(y) * 0.25 + float(id_liston)) * 0.015
				img.set_pixel(x, y, Color(0.56 + tono + veta, 0.37 + tono * 0.7 + veta, 0.22 + tono * 0.4))

	var tex = ImageTexture.create_from_image(img)
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.68
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.9, 0.9, 0.9)
	return mat

func _generar_material_piso_baldosa() -> StandardMaterial3D:
	var img = Image.create_empty(128, 128, false, Image.FORMAT_RGB8)
	var tam = 32
	var rng = RandomNumberGenerator.new()

	for y in range(128):
		for x in range(128):
			if (x % tam) == 0 or (y % tam) == 0:
				img.set_pixel(x, y, Color(0.24, 0.14, 0.12)) # Junta
			else:
				rng.seed = (x / tam) * 19 + (y / tam) * 41 + 3
				var v = rng.randf_range(-0.025, 0.025)
				img.set_pixel(x, y, Color(0.41 + v, 0.22 + v * 0.6, 0.19 + v * 0.6))

	var tex = ImageTexture.create_from_image(img)
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.36 # Brillo sutil como en las fotos
	mat.metallic = 0.05
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.65, 0.65, 0.65)
	return mat
