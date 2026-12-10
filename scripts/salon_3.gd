@tool
extends Node3D

# ==============================================================================
# CONTROL DE GENERACIÓN EDITABLE
# ==============================================================================
@export_group("Generación Editable")
## Márcalo para crear o regenerar todo el salón (BORRA ediciones manuales previas)
@export var reconstruir_salon_desde_cero: bool = false:
	set(v):
		if v:
			reconstruir_salon_desde_cero = false
			if Engine.is_editor_hint() and is_inside_tree():
				construir_salon()

# ==============================================================================
# PARÁMETROS BASE (Se aplican al pulsar "Reconstruir Salon Desde Cero")
# ==============================================================================
@export_group("Dimensiones y Techo Inclinado")
@export_range(5.0, 12.0, 0.1) var ancho: float = 7.6
@export_range(6.0, 15.0, 0.1) var largo: float = 10.0
@export_range(2.2, 4.0, 0.05) var altura_lado_ventanas: float = 2.85
@export_range(3.2, 7.0, 0.05) var altura_lado_ladrillo: float = 5.15
@export var grosor_pared: float = 0.20
@export var grosor_techo: float = 0.25

@export_group("Iluminación y Mobiliario")
@export_range(2, 6, 1) var filas_lamparas: int = 4
@export var activar_luces_reales: bool = true
@export_range(3, 8, 1) var filas_sillas: int = 6
@export_range(3, 6, 1) var columnas_sillas: int = 5
@export_range(0.0, 0.15, 0.01) var desorden_sillas: float = 0.05
@export_range(0.0, 100.0, 1.0) var angulo_puerta_grados: float = 85.0
@export var activar_colisiones: bool = true

# ==============================================================================
# VARIABLES INTERNAS Y MATERIALES
# ==============================================================================
var _raiz: Node3D
var _angulo_techo: float = 0.0
var _pendiente: float = 0.0

var _mat_ladrillo: StandardMaterial3D
var _mat_pared_blanca: StandardMaterial3D
var _mat_techo_madera: StandardMaterial3D
var _mat_madera_remate: StandardMaterial3D
var _mat_piso_vinilo: StandardMaterial3D
var _mat_marco_gris: StandardMaterial3D
var _mat_vidrio: StandardMaterial3D
var _mat_persiana: StandardMaterial3D
var _mat_puerta: StandardMaterial3D
var _mat_metal_claro: StandardMaterial3D
var _mat_metal_oscuro: StandardMaterial3D
var _mat_tablero: StandardMaterial3D
var _mat_tv_marco: StandardMaterial3D
var _mat_tv_pantalla: StandardMaterial3D
var _mat_luz_emisiva: StandardMaterial3D
var _mat_silla_gris: StandardMaterial3D
var _mat_silla_negra: StandardMaterial3D
var _mat_paleta_blanca: StandardMaterial3D


func _ready() -> void:
	# En juego normal NO regenera nada: usa los nodos ya guardados y editados en tu escena.
	# En el editor solo genera automáticamente si el salón todavía no existe.
	if Engine.is_editor_hint() and get_node_or_null("SalonPiso3_Generado") == null:
		call_deferred("construir_salon")


# ==============================================================================
# MATEMÁTICA DEL TECHO INCLINADO
# ==============================================================================
func _calcular_geometria_techo() -> void:
	var h_alta: float = max(altura_lado_ladrillo, altura_lado_ventanas + 0.1)
	_pendiente = (h_alta - altura_lado_ventanas) / ancho
	_angulo_techo = atan2(h_alta - altura_lado_ventanas, ancho)


func _y_techo(x: float) -> float:
	return altura_lado_ventanas + (x + ancho * 0.5) * _pendiente


# ==============================================================================
# CONSTRUCCIÓN PRINCIPAL
# ==============================================================================
func construir_salon() -> void:
	var anterior := get_node_or_null("SalonPiso3_Generado")
	if anterior:
		remove_child(anterior)
		anterior.queue_free()

	_raiz = Node3D.new()
	_raiz.name = "SalonPiso3_Generado"
	add_child(_raiz)

	_calcular_geometria_techo()
	_inicializar_materiales()

	_construir_piso()
	_construir_techo_inclinado()
	_construir_pared_ladrillo_y_puerta()
	_construir_paredes_trapezoidales()
	_construir_pared_ventanas()
	_construir_lamparas_inclinadas()
	_construir_tableros_y_tv()
	_construir_escritorio_profesor()
	_construir_sillas_estudiantes()
	_construir_detalles_extra()

	# Clave para que TODAS las partes aparezcan en el Árbol de Escenas y sean editables
	if Engine.is_editor_hint():
		var escena_raiz := get_tree().edited_scene_root
		if escena_raiz:
			_asignar_owner_recursivo(_raiz, escena_raiz)


func _asignar_owner_recursivo(nodo: Node, propietario: Node) -> void:
	if nodo != propietario:
		nodo.owner = propietario
	for hijo in nodo.get_children():
		_asignar_owner_recursivo(hijo, propietario)


# ==============================================================================
# 1. PISO DE VINILO GRIS
# ==============================================================================
func _construir_piso() -> void:
	var piso := CSGBox3D.new()
	piso.name = "PisoVinilo"
	piso.size = Vector3(ancho + grosor_pared * 2.0, 0.20, largo + grosor_pared * 2.0)
	piso.position = Vector3(0.0, -0.10, 0.0)
	piso.material = _mat_piso_vinilo
	piso.use_collision = activar_colisiones
	_raiz.add_child(piso)


# ==============================================================================
# 2. TECHO INCLINADO DE MADERA + REMATES DIAGONALES
# ==============================================================================
func _construir_techo_inclinado() -> void:
	var cont := Node3D.new()
	cont.name = "TechoInclinado"
	_raiz.add_child(cont)

	var h_alta: float = max(altura_lado_ladrillo, altura_lado_ventanas + 0.1)
	var delta_h: float = h_alta - altura_lado_ventanas
	var ancho_inclinado: float = sqrt(ancho * ancho + delta_h * delta_h) + grosor_pared * 2.2

	var normal_arriba := Vector3(-sin(_angulo_techo), cos(_angulo_techo), 0.0)
	var punto_central := Vector3(0.0, (altura_lado_ventanas + h_alta) * 0.5, 0.0)

	var techo := CSGBox3D.new()
	techo.name = "LosaMaderaInclinada"
	techo.size = Vector3(ancho_inclinado, grosor_techo, largo + grosor_pared * 2.2)
	techo.position = punto_central + normal_arriba * (grosor_techo * 0.5)
	techo.rotation = Vector3(0.0, 0.0, _angulo_techo)
	techo.material = _mat_techo_madera
	techo.use_collision = activar_colisiones
	cont.add_child(techo)

	var normal_abajo := -normal_arriba
	var largo_remate: float = sqrt(ancho * ancho + delta_h * delta_h)
	for signo_z in [-1.0, 1.0]:
		var remate := _crear_caja_mesh(
			"RemateDiagonal_" + ("Frente" if signo_z < 0 else "Fondo"),
			Vector3(largo_remate, 0.05, 0.05),
			_mat_madera_remate
		)
		remate.position = punto_central + normal_abajo * 0.025 + Vector3(0.0, 0.0, signo_z * (largo * 0.5 - 0.025))
		remate.rotation = Vector3(0.0, 0.0, _angulo_techo)
		cont.add_child(remate)


# ==============================================================================
# 3. PARED DE LADRILLO (+X) CON VANO Y PUERTA
# ==============================================================================
func _construir_pared_ladrillo_y_puerta() -> void:
	var h_alta: float = max(altura_lado_ladrillo, altura_lado_ventanas + 0.1)
	var ancho_puerta: float = 0.95
	var alto_puerta: float = 2.15
	var margen_esquina: float = 0.10
	var z_puerta: float = -largo * 0.5 + margen_esquina + ancho_puerta * 0.5
	var x_muro: float = ancho * 0.5 + grosor_pared * 0.5

	var comb_ladrillo := CSGCombiner3D.new()
	comb_ladrillo.name = "ParedLadrilloAlta"
	comb_ladrillo.use_collision = activar_colisiones
	_raiz.add_child(comb_ladrillo)

	var pared := CSGBox3D.new()
	pared.name = "MuroLadrillo"
	pared.size = Vector3(grosor_pared, h_alta, largo + grosor_pared * 2.0)
	pared.position = Vector3(x_muro, h_alta * 0.5, 0.0)
	pared.material = _mat_ladrillo
	comb_ladrillo.add_child(pared)

	var hueco_puerta := CSGBox3D.new()
	hueco_puerta.name = "HuecoPuerta"
	hueco_puerta.operation = CSGShape3D.OPERATION_SUBTRACTION
	hueco_puerta.size = Vector3(grosor_pared + 0.16, alto_puerta, ancho_puerta)
	hueco_puerta.position = Vector3(x_muro, alto_puerta * 0.5, z_puerta)
	comb_ladrillo.add_child(hueco_puerta)

	var grupo_puerta := Node3D.new()
	grupo_puerta.name = "PuertaEntrada"
	_raiz.add_child(grupo_puerta)

	var jamba_frente := _crear_caja_mesh("JambaFrente", Vector3(grosor_pared + 0.02, alto_puerta, 0.05), _mat_metal_oscuro)
	jamba_frente.position = Vector3(x_muro, alto_puerta * 0.5, z_puerta - ancho_puerta * 0.5 + 0.025)
	grupo_puerta.add_child(jamba_frente)

	var jamba_fondo := _crear_caja_mesh("JambaFondo", Vector3(grosor_pared + 0.02, alto_puerta, 0.05), _mat_metal_oscuro)
	jamba_fondo.position = Vector3(x_muro, alto_puerta * 0.5, z_puerta + ancho_puerta * 0.5 - 0.025)
	grupo_puerta.add_child(jamba_fondo)

	var dintel := _crear_caja_mesh("Dintel", Vector3(grosor_pared + 0.02, 0.05, ancho_puerta), _mat_metal_oscuro)
	dintel.position = Vector3(x_muro, alto_puerta - 0.025, z_puerta)
	grupo_puerta.add_child(dintel)

	var pivote := Node3D.new()
	pivote.name = "BisagraPuerta"
	pivote.position = Vector3(ancho * 0.5, 0.0, z_puerta - ancho_puerta * 0.5 + 0.04)
	pivote.rotation = Vector3(0.0, -deg_to_rad(angulo_puerta_grados), 0.0)
	grupo_puerta.add_child(pivote)

	var ancho_hoja: float = ancho_puerta - 0.08
	var hoja := CSGBox3D.new()
	hoja.name = "HojaMadera"
	hoja.size = Vector3(0.045, alto_puerta - 0.05, ancho_hoja)
	hoja.position = Vector3(0.0, (alto_puerta - 0.05) * 0.5, ancho_hoja * 0.5)
	hoja.material = _mat_puerta
	hoja.use_collision = activar_colisiones
	pivote.add_child(hoja)

	var manija := _crear_caja_mesh("Manija", Vector3(0.09, 0.03, 0.11), _mat_metal_claro)
	manija.position = Vector3(0.0, 1.02, ancho_hoja - 0.10)
	pivote.add_child(manija)


# ==============================================================================
# 4. PAREDES TRAPEZOIDALES BLANCAS (FRENTE Y FONDO)
# ==============================================================================
func _construir_paredes_trapezoidales() -> void:
	var cont := Node3D.new()
	cont.name = "ParedesBlancas"
	_raiz.add_child(cont)

	var h_alta: float = max(altura_lado_ladrillo, altura_lado_ventanas + 0.1)
	var poligono_trapecio := PackedVector2Array([
		Vector2(-ancho * 0.5 - grosor_pared, 0.0),
		Vector2(ancho * 0.5 + grosor_pared, 0.0),
		Vector2(ancho * 0.5 + grosor_pared, h_alta),
		Vector2(-ancho * 0.5 - grosor_pared, altura_lado_ventanas),
	])

	var pared_fondo := CSGPolygon3D.new()
	pared_fondo.name = "ParedFondoTrapezoidal"
	pared_fondo.polygon = poligono_trapecio
	pared_fondo.mode = CSGPolygon3D.MODE_DEPTH
	pared_fondo.depth = grosor_pared
	pared_fondo.position = Vector3(0.0, 0.0, largo * 0.5 + grosor_pared)
	pared_fondo.material = _mat_pared_blanca
	pared_fondo.use_collision = activar_colisiones
	cont.add_child(pared_fondo)

	var pared_frente := CSGPolygon3D.new()
	pared_frente.name = "ParedFrenteTrapezoidal"
	pared_frente.polygon = poligono_trapecio
	pared_frente.mode = CSGPolygon3D.MODE_DEPTH
	pared_frente.depth = grosor_pared
	pared_frente.position = Vector3(0.0, 0.0, -largo * 0.5)
	pared_frente.material = _mat_pared_blanca
	pared_frente.use_collision = activar_colisiones
	cont.add_child(pared_frente)

	var guarda_frente := _crear_caja_mesh("GuardaescobaFrente", Vector3(ancho, 0.14, 0.02), _mat_ladrillo)
	guarda_frente.position = Vector3(0.0, 0.07, -largo * 0.5 + 0.01)
	cont.add_child(guarda_frente)


# ==============================================================================
# 5. PARED DE VENTANALES Y PERSIANAS (-X)
# ==============================================================================
func _construir_pared_ventanas() -> void:
	var cont := Node3D.new()
	cont.name = "ParedVentanalesBaja"
	_raiz.add_child(cont)

	var alto_antepecho: float = 0.95
	var alto_viga_sup: float = 0.28
	var alto_ventana: float = max(0.5, altura_lado_ventanas - alto_antepecho - alto_viga_sup)
	var x_muro: float = -ancho * 0.5 - grosor_pared * 0.5

	var antepecho := CSGBox3D.new()
	antepecho.name = "AntepechoVentanas"
	antepecho.size = Vector3(grosor_pared, alto_antepecho, largo)
	antepecho.position = Vector3(x_muro, alto_antepecho * 0.5, 0.0)
	antepecho.material = _mat_marco_gris
	antepecho.use_collision = activar_colisiones
	cont.add_child(antepecho)

	var guarda_vent := _crear_caja_mesh("GuardaescobaVentanas", Vector3(0.025, 0.16, largo), _mat_ladrillo)
	guarda_vent.position = Vector3(-ancho * 0.5 + 0.012, 0.08, 0.0)
	cont.add_child(guarda_vent)

	var viga_sup := CSGBox3D.new()
	viga_sup.name = "VigaSuperiorVentanas"
	viga_sup.size = Vector3(grosor_pared + 0.08, alto_viga_sup, largo)
	viga_sup.position = Vector3(x_muro + 0.04, altura_lado_ventanas - alto_viga_sup * 0.5, 0.0)
	viga_sup.material = _mat_marco_gris
	viga_sup.use_collision = activar_colisiones
	cont.add_child(viga_sup)

	var num_modulos: int = 4
	var ancho_columna: float = 0.14
	var paso_z: float = (largo - ancho_columna) / float(num_modulos)

	for i in range(num_modulos + 1):
		var col := CSGBox3D.new()
		col.name = "ColumnaVentana_%d" % i
		col.size = Vector3(grosor_pared, alto_ventana, ancho_columna)
		var z_col: float = -largo * 0.5 + ancho_columna * 0.5 + i * paso_z
		col.position = Vector3(x_muro, alto_antepecho + alto_ventana * 0.5, z_col)
		col.material = _mat_marco_gris
		col.use_collision = activar_colisiones
		cont.add_child(col)

		if i < num_modulos:
			var z_centro: float = z_col + paso_z * 0.5
			var ancho_pano: float = paso_z - ancho_columna

			var mod := Node3D.new()
			mod.name = "ModuloVentana_%d" % i
			mod.position = Vector3(x_muro, 0.0, z_centro)
			cont.add_child(mod)

			var vidrio := _crear_caja_mesh("Vidrio", Vector3(0.02, alto_ventana, ancho_pano), _mat_vidrio)
			vidrio.position = Vector3(0.0, alto_antepecho + alto_ventana * 0.5, 0.0)
			vidrio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mod.add_child(vidrio)

			var parante := _crear_caja_mesh("Parante", Vector3(0.05, alto_ventana, 0.04), _mat_marco_gris)
			parante.position = Vector3(0.0, alto_antepecho + alto_ventana * 0.5, ancho_pano * 0.22)
			mod.add_child(parante)

			var travesano := _crear_caja_mesh("Travesano", Vector3(0.05, 0.04, ancho_pano * 0.28), _mat_marco_gris)
			travesano.position = Vector3(0.0, alto_antepecho + alto_ventana * 0.55, ancho_pano * 0.36)
			mod.add_child(travesano)

			var alto_persiana: float = 0.24
			var persiana := _crear_caja_mesh("Persiana", Vector3(0.015, alto_persiana, ancho_pano - 0.04), _mat_persiana)
			persiana.position = Vector3(
				grosor_pared * 0.5 + 0.03,
				altura_lado_ventanas - alto_viga_sup - alto_persiana * 0.5,
				0.0
			)
			mod.add_child(persiana)

			var rodillo := MeshInstance3D.new()
			rodillo.name = "RodilloPersiana"
			var cyl := CylinderMesh.new()
			cyl.top_radius = 0.028
			cyl.bottom_radius = 0.028
			cyl.height = ancho_pano - 0.02
			rodillo.mesh = cyl
			rodillo.material_override = _mat_persiana
			rodillo.position = Vector3(grosor_pared * 0.5 + 0.04, altura_lado_ventanas - alto_viga_sup - 0.02, 0.0)
			rodillo.rotation = Vector3(PI * 0.5, 0.0, 0.0)
			mod.add_child(rodillo)


# ==============================================================================
# 6. LÁMPARAS FLUORESCENTES INCLINADAS
# ==============================================================================
func _construir_lamparas_inclinadas() -> void:
	var cont := Node3D.new()
	cont.name = "LamparasTecho"
	_raiz.add_child(cont)

	var posiciones_x := [-ancho * 0.24, ancho * 0.22]
	var z_inicio: float = -largo * 0.37
	var z_fin: float = largo * 0.37

	for fila in range(filas_lamparas):
		var t: float = float(fila) / float(max(1, filas_lamparas - 1))
		var lz: float = lerp(z_inicio, z_fin, t)

		for col_idx in range(posiciones_x.size()):
			var lx: float = posiciones_x[col_idx]
			var lampara := _crear_lampara_fluorescente()
			lampara.name = "Lampara_%d_%d" % [fila, col_idx]
			lampara.position = Vector3(lx, _y_techo(lx), lz)
			lampara.rotation = Vector3(0.0, 0.0, _angulo_techo)
			cont.add_child(lampara)


func _crear_lampara_fluorescente() -> Node3D:
	var pivote := Node3D.new()

	var carcasa := _crear_caja_mesh("Carcasa", Vector3(1.26, 0.075, 0.34), _mat_paleta_blanca)
	carcasa.position = Vector3(0.0, -0.0375, 0.0)
	pivote.add_child(carcasa)

	var idx_tubo: int = 1
	for sz in [-0.075, 0.075]:
		var tubo := _crear_caja_mesh("Tubo_%d" % idx_tubo, Vector3(1.18, 0.024, 0.042), _mat_luz_emisiva)
		tubo.position = Vector3(0.0, -0.068, sz)
		tubo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivote.add_child(tubo)
		idx_tubo += 1

	var num_rejillas: int = 7
	for i in range(num_rejillas):
		var rx: float = lerp(-0.54, 0.54, float(i) / float(num_rejillas - 1))
		var rejilla := _crear_caja_mesh("Rejilla_%d" % i, Vector3(0.012, 0.032, 0.30), _mat_metal_claro)
		rejilla.position = Vector3(rx, -0.070, 0.0)
		rejilla.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pivote.add_child(rejilla)

	if activar_luces_reales:
		var luz := OmniLight3D.new()
		luz.name = "Luz"
		luz.position = Vector3(0.0, -0.22, 0.0)
		luz.light_color = Color(0.95, 0.97, 1.0)
		luz.light_energy = 0.55
		luz.omni_range = 7.5
		luz.shadow_enabled = false
		pivote.add_child(luz)

	return pivote


# ==============================================================================
# 7. TABLEROS ACRÍLICOS, TELEVISOR Y TUBERÍA EMT
# ==============================================================================
func _construir_tableros_y_tv() -> void:
	var cont := Node3D.new()
	cont.name = "ZonaTablerosYTV"
	_raiz.add_child(cont)

	var z_frente: float = -largo * 0.5 + 0.02
	var x_tv: float = 0.10
	var ancho_tv: float = 1.48

	var x_inicio_izq: float = -ancho * 0.5 + 0.16
	var ancho_tab_izq: float = (x_tv - ancho_tv * 0.5 - 0.06) - x_inicio_izq
	_agregar_tablero(cont, "TableroIzquierdo", Vector3(x_inicio_izq + ancho_tab_izq * 0.5, 1.62, z_frente), ancho_tab_izq, 1.22)

	var x_inicio_der: float = x_tv + ancho_tv * 0.5 + 0.06
	var limite_der_x: float = ancho * 0.5 - 0.18
	var ancho_tab_der: float = max(0.8, limite_der_x - x_inicio_der)
	_agregar_tablero(cont, "TableroDerecho", Vector3(x_inicio_der + ancho_tab_der * 0.5, 1.62, z_frente), ancho_tab_der, 1.22)

	var tv := Node3D.new()
	tv.name = "Televisor"
	tv.position = Vector3(x_tv, 1.84, z_frente)
	cont.add_child(tv)

	var marco_tv := _crear_caja_mesh("MarcoTV", Vector3(ancho_tv, 0.86, 0.06), _mat_tv_marco)
	marco_tv.position = Vector3(0.0, 0.0, 0.04)
	tv.add_child(marco_tv)

	var pantalla_tv := _crear_caja_mesh("PantallaTV", Vector3(ancho_tv - 0.04, 0.82, 0.01), _mat_tv_pantalla)
	pantalla_tv.position = Vector3(0.0, 0.0, 0.072)
	tv.add_child(pantalla_tv)

	var caja_conex := _crear_caja_mesh("CajaConexiones", Vector3(0.16, 0.22, 0.03), _mat_metal_oscuro)
	caja_conex.position = Vector3(0.0, -0.66, 0.01)
	tv.add_child(caja_conex)

	var tuberia := Node3D.new()
	tuberia.name = "TuberiaEMT"
	cont.add_child(tuberia)

	var tubo_horiz := _crear_caja_mesh("TuboHorizontal", Vector3(ancho - 0.16, 0.035, 0.035), _mat_metal_claro)
	tubo_horiz.position = Vector3(0.0, 2.38, z_frente + 0.01)
	tuberia.add_child(tubo_horiz)

	var tubo_vert_izq := _crear_caja_mesh("TuboVertical", Vector3(0.035, 1.45, 0.035), _mat_metal_claro)
	tubo_vert_izq.position = Vector3(-ancho * 0.5 + 0.09, 1.65, z_frente + 0.01)
	tuberia.add_child(tubo_vert_izq)


func _agregar_tablero(padre: Node3D, nombre: String, pos: Vector3, w: float, h: float) -> void:
	var tab := Node3D.new()
	tab.name = nombre
	tab.position = pos
	padre.add_child(tab)

	var marco := _crear_caja_mesh("Marco", Vector3(w + 0.05, h + 0.05, 0.025), _mat_metal_oscuro)
	tab.add_child(marco)

	var superficie := _crear_caja_mesh("Superficie", Vector3(w, h, 0.03), _mat_tablero)
	superficie.position = Vector3(0.0, 0.0, 0.005)
	tab.add_child(superficie)

	var bandeja := _crear_caja_mesh("Bandeja", Vector3(w, 0.02, 0.07), _mat_metal_claro)
	bandeja.position = Vector3(0.0, -h * 0.5 - 0.015, 0.035)
	tab.add_child(bandeja)


# ==============================================================================
# 8. ESCRITORIO DEL PROFESOR
# ==============================================================================
func _construir_escritorio_profesor() -> void:
	var escritorio := Node3D.new()
	escritorio.name = "EscritorioProfesor"
	escritorio.position = Vector3(-ancho * 0.5 + 1.05, 0.0, -largo * 0.5 + 1.15)
	_raiz.add_child(escritorio)

	var w: float = 1.35
	var d: float = 0.65
	var h: float = 0.75

	var tabla := _crear_caja_mesh("Tabla", Vector3(w, 0.04, d), _mat_paleta_blanca)
	tabla.position = Vector3(0.0, h - 0.02, 0.0)
	escritorio.add_child(tabla)

	var idx: int = 1
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pata := _crear_caja_mesh("Pata_%d" % idx, Vector3(0.045, h - 0.04, 0.045), _mat_metal_claro)
			pata.position = Vector3(sx * (w * 0.5 - 0.06), (h - 0.04) * 0.5, sz * (d * 0.5 - 0.06))
			escritorio.add_child(pata)
			idx += 1

	if activar_colisiones:
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "Colision"
		var col := CollisionShape3D.new()
		col.name = "Forma"
		var forma := BoxShape3D.new()
		forma.size = Vector3(w, h, d)
		col.shape = forma
		col.position = Vector3(0.0, h * 0.5, 0.0)
		cuerpo.add_child(col)
		escritorio.add_child(cuerpo)


# ==============================================================================
# 9. SILLAS UNIVERSITARIAS (CADA UNA EDITABLE POR SEPARADO)
# ==============================================================================
func _construir_sillas_estudiantes() -> void:
	var cont := Node3D.new()
	cont.name = "SillasEstudiantes"
	_raiz.add_child(cont)

	var rng := RandomNumberGenerator.new()
	rng.seed = 45303

	var z_primera_fila: float = -largo * 0.5 + 2.55
	var z_ultima_fila: float = largo * 0.5 - 0.85
	var x_izq: float = -ancho * 0.5 + 0.80
	var x_der: float = ancho * 0.5 - 0.85

	for f in range(filas_sillas):
		var tz: float = float(f) / float(max(1, filas_sillas - 1))
		var base_z: float = lerp(z_primera_fila, z_ultima_fila, tz)

		for c in range(columnas_sillas):
			var tx: float = float(c) / float(max(1, columnas_sillas - 1))
			var base_x: float = lerp(x_izq, x_der, tx)

			if c == 0:
				base_x -= 0.15

			var es_negra: bool = rng.randf() < 0.28
			var silla := _crear_silla_universitaria(es_negra)
			silla.name = "Silla_%d_%d" % [f, c]

			var ox: float = rng.randf_range(-desorden_sillas, desorden_sillas)
			var oz: float = rng.randf_range(-desorden_sillas, desorden_sillas)
			silla.position = Vector3(base_x + ox, 0.0, base_z + oz)
			silla.rotation = Vector3(0.0, rng.randf_range(-0.08, 0.08), 0.0)
			cont.add_child(silla)


func _crear_silla_universitaria(es_negra: bool) -> Node3D:
	var silla := Node3D.new()
	var mat_plastico := _mat_silla_negra if es_negra else _mat_silla_gris

	var idx: int = 1
	for sx in [-0.21, 0.21]:
		for sz in [-0.20, 0.20]:
			var pata := _crear_caja_mesh("Pata_%d" % idx, Vector3(0.022, 0.44, 0.022), _mat_metal_claro)
			pata.position = Vector3(sx, 0.22, sz)
			silla.add_child(pata)
			idx += 1

	var asiento := _crear_caja_mesh("Asiento", Vector3(0.45, 0.035, 0.43), mat_plastico)
	asiento.position = Vector3(0.0, 0.45, 0.0)
	silla.add_child(asiento)

	var p_idx: int = 1
	for sx in [-0.17, 0.17]:
		var parante := _crear_caja_mesh("Parante_%d" % p_idx, Vector3(0.022, 0.38, 0.022), _mat_metal_claro)
		parante.position = Vector3(sx, 0.62, 0.21)
		parante.rotation = Vector3(-0.12, 0.0, 0.0)
		silla.add_child(parante)
		p_idx += 1

	var espaldar := _crear_caja_mesh("Espaldar", Vector3(0.45, 0.26, 0.03), mat_plastico)
	espaldar.position = Vector3(0.0, 0.72, 0.22)
	espaldar.rotation = Vector3(-0.12, 0.0, 0.0)
	silla.add_child(espaldar)

	var soporte_brazo := _crear_caja_mesh("SoporteBrazo", Vector3(0.024, 0.24, 0.024), _mat_metal_claro)
	soporte_brazo.position = Vector3(0.24, 0.56, -0.06)
	silla.add_child(soporte_brazo)

	var paleta_apoyo := _crear_caja_mesh("PaletaApoyo", Vector3(0.12, 0.022, 0.44), _mat_paleta_blanca)
	paleta_apoyo.position = Vector3(0.25, 0.68, -0.08)
	silla.add_child(paleta_apoyo)

	var paleta_escritura := _crear_caja_mesh("PaletaEscritura", Vector3(0.32, 0.022, 0.26), _mat_paleta_blanca)
	paleta_escritura.position = Vector3(0.15, 0.68, -0.25)
	silla.add_child(paleta_escritura)

	if activar_colisiones:
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "Colision"
		var col := CollisionShape3D.new()
		col.name = "Forma"
		var forma := BoxShape3D.new()
		forma.size = Vector3(0.58, 0.85, 0.62)
		col.shape = forma
		col.position = Vector3(0.05, 0.425, -0.05)
		cuerpo.add_child(col)
		silla.add_child(cuerpo)

	return silla


# ==============================================================================
# 10. DETALLES MENORES
# ==============================================================================
func _construir_detalles_extra() -> void:
	var cont := Node3D.new()
	cont.name = "DetallesExtra"
	_raiz.add_child(cont)

	var interruptor := _crear_caja_mesh("Interruptor", Vector3(0.02, 0.11, 0.075), _mat_paleta_blanca)
	interruptor.position = Vector3(ancho * 0.5 - 0.01, 1.25, -largo * 0.5 + 1.32)
	cont.add_child(interruptor)

	var caneca := _crear_caja_mesh("Caneca", Vector3(0.26, 0.34, 0.26), _mat_silla_negra)
	caneca.position = Vector3(ancho * 0.5 - 0.18, 0.17, -largo * 0.5 + 1.42)
	cont.add_child(caneca)


# ==============================================================================
# HELPERS Y TEXTURAS PROCEDURALES (LIGERAS PARA GUARDAR EN .TSCN)
# ==============================================================================
func _crear_caja_mesh(nombre: String, tamano: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var mesh := BoxMesh.new()
	mesh.size = tamano
	mi.mesh = mesh
	mi.material_override = mat
	return mi


func _inicializar_materiales() -> void:
	_mat_techo_madera = StandardMaterial3D.new()
	_mat_techo_madera.albedo_texture = _crear_textura_machihembrado()
	_mat_techo_madera.uv1_scale = Vector3(4.5, 2.5, 1.0)
	_mat_techo_madera.roughness = 0.62
	_mat_techo_madera.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	_mat_madera_remate = StandardMaterial3D.new()
	_mat_madera_remate.albedo_color = Color(0.22, 0.14, 0.09)
	_mat_madera_remate.roughness = 0.70

	_mat_ladrillo = StandardMaterial3D.new()
	_mat_ladrillo.albedo_texture = _crear_textura_ladrillo()
	_mat_ladrillo.uv1_triplanar = true
	_mat_ladrillo.uv1_scale = Vector3(0.65, 0.65, 0.65)
	_mat_ladrillo.roughness = 0.78
	_mat_ladrillo.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

	_mat_pared_blanca = StandardMaterial3D.new()
	_mat_pared_blanca.albedo_color = Color(0.90, 0.90, 0.89)
	_mat_pared_blanca.roughness = 0.88

	_mat_piso_vinilo = StandardMaterial3D.new()
	_mat_piso_vinilo.albedo_texture = _crear_textura_piso_vinilo()
	_mat_piso_vinilo.uv1_triplanar = true
	_mat_piso_vinilo.uv1_scale = Vector3(0.7, 0.7, 0.7)
	_mat_piso_vinilo.roughness = 0.36

	_mat_marco_gris = StandardMaterial3D.new()
	_mat_marco_gris.albedo_color = Color(0.36, 0.37, 0.36)
	_mat_marco_gris.roughness = 0.65

	_mat_vidrio = StandardMaterial3D.new()
	_mat_vidrio.albedo_color = Color(0.78, 0.88, 0.92, 0.22)
	_mat_vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_mat_vidrio.roughness = 0.08
	_mat_vidrio.metallic = 0.1

	_mat_persiana = StandardMaterial3D.new()
	_mat_persiana.albedo_color = Color(0.84, 0.85, 0.86)
	_mat_persiana.roughness = 0.85

	_mat_puerta = StandardMaterial3D.new()
	_mat_puerta.albedo_color = Color(0.38, 0.21, 0.11)
	_mat_puerta.roughness = 0.55

	_mat_metal_claro = StandardMaterial3D.new()
	_mat_metal_claro.albedo_color = Color(0.72, 0.74, 0.76)
	_mat_metal_claro.metallic = 0.55
	_mat_metal_claro.roughness = 0.38

	_mat_metal_oscuro = StandardMaterial3D.new()
	_mat_metal_oscuro.albedo_color = Color(0.18, 0.19, 0.20)
	_mat_metal_oscuro.metallic = 0.45
	_mat_metal_oscuro.roughness = 0.50

	_mat_tablero = StandardMaterial3D.new()
	_mat_tablero.albedo_color = Color(0.95, 0.96, 0.96)
	_mat_tablero.roughness = 0.22

	_mat_tv_marco = StandardMaterial3D.new()
	_mat_tv_marco.albedo_color = Color(0.08, 0.08, 0.09)
	_mat_tv_marco.roughness = 0.40

	_mat_tv_pantalla = StandardMaterial3D.new()
	_mat_tv_pantalla.albedo_color = Color(0.04, 0.045, 0.05)
	_mat_tv_pantalla.roughness = 0.12

	_mat_luz_emisiva = StandardMaterial3D.new()
	_mat_luz_emisiva.albedo_color = Color(1.0, 1.0, 1.0)
	_mat_luz_emisiva.emission_enabled = true
	_mat_luz_emisiva.emission = Color(0.95, 0.98, 1.0)
	_mat_luz_emisiva.emission_energy_multiplier = 2.8

	_mat_silla_gris = StandardMaterial3D.new()
	_mat_silla_gris.albedo_color = Color(0.52, 0.55, 0.58)
	_mat_silla_gris.roughness = 0.50

	_mat_silla_negra = StandardMaterial3D.new()
	_mat_silla_negra.albedo_color = Color(0.11, 0.11, 0.12)
	_mat_silla_negra.roughness = 0.45

	_mat_paleta_blanca = StandardMaterial3D.new()
	_mat_paleta_blanca.albedo_color = Color(0.91, 0.92, 0.91)
	_mat_paleta_blanca.roughness = 0.40


func _crear_textura_machihembrado() -> ImageTexture:
	var w: int = 256
	var h: int = 128
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 101

	var num_listones: int = 16
	var ancho_liston: int = w / num_listones
	var tonos_liston: Array[float] = []
	for i in range(num_listones):
		tonos_liston.append(rng.randf_range(0.84, 1.16))

	for y in range(h):
		for x in range(w):
			var idx: int = mini(x / ancho_liston, num_listones - 1)
			var local_x: int = x % ancho_liston
			var tono: float = tonos_liston[idx]
			var es_ranura: bool = (local_x == 0 or local_x == ancho_liston - 1)
			var veta: float = 1.0 + 0.06 * sin(float(x) * 1.4 + float(y) * 0.12)

			var r: float = 0.34 * tono * veta
			var g: float = 0.23 * tono * veta
			var b: float = 0.16 * tono * veta
			if es_ranura:
				r *= 0.35
				g *= 0.35
				b *= 0.35
			img.set_pixel(x, y, Color(clampf(r, 0.0, 1.0), clampf(g, 0.0, 1.0), clampf(b, 0.0, 1.0)))

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _crear_textura_ladrillo() -> ImageTexture:
	var w: int = 128
	var h: int = 128
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 202

	var filas: int = 16
	var cols: int = 4
	var alto_fila: int = h / filas
	var ancho_col: int = w / cols

	var tonos := {}
	for f in range(filas):
		for c in range(cols + 1):
			tonos[Vector2i(c, f)] = rng.randf_range(0.86, 1.12)

	for y in range(h):
		var fila: int = mini(y / alto_fila, filas - 1)
		var ly: int = y % alto_fila
		var desplazamiento: int = (ancho_col / 2) if (fila % 2 == 1) else 0

		for x in range(w):
			var x_off: int = (x + desplazamiento) % w
			var col: int = mini(x_off / ancho_col, cols - 1)
			var lx: int = x_off % ancho_col

			var es_mortero: bool = (ly == 0 or lx <= 1)
			if es_mortero:
				img.set_pixel(x, y, Color(0.48, 0.42, 0.37))
			else:
				var t: float = tonos.get(Vector2i(col, fila), 1.0)
				img.set_pixel(x, y, Color(clampf(0.68 * t, 0.0, 1.0), clampf(0.32 * t, 0.0, 1.0), clampf(0.17 * t, 0.0, 1.0)))

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _crear_textura_piso_vinilo() -> ImageTexture:
	var w: int = 128
	var h: int = 128
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 303

	var baldosas: int = 4
	var tam: int = w / baldosas
	var tonos := {}
	for fy in range(baldosas):
		for fx in range(baldosas):
			tonos[Vector2i(fx, fy)] = rng.randf_range(0.95, 1.05)

	for y in range(h):
		var fy: int = mini(y / tam, baldosas - 1)
		var ly: int = y % tam
		for x in range(w):
			var fx: int = mini(x / tam, baldosas - 1)
			var lx: int = x % tam
			var t: float = tonos[Vector2i(fx, fy)]
			var base: float = 0.43 * t
			if lx == 0 or ly == 0:
				base *= 0.85
			img.set_pixel(x, y, Color(base, base + 0.01, base + 0.02))

	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
