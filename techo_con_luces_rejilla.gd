@tool
extends Node3D

# ==============================================================================
# ACCIONES DE GENERACIÓN
# ==============================================================================
@export_group("Acciones")
@export var generar_todo: bool = false:
	set(v):
		if v and is_inside_tree():
			construir_todo()
		generar_todo = false

@export var regenerar_solo_techo: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_techo()
		regenerar_solo_techo = false

@export var regenerar_solo_luces: bool = false:
	set(v):
		if v and is_inside_tree():
			_asegurar_materiales()
			_construir_luces()
		regenerar_solo_luces = false

@export var limpiar_todo: bool = false:
	set(v):
		if v and is_inside_tree():
			_limpiar_grupo("01_Techo")
			_limpiar_grupo("02_Luces_Rejilla")
		limpiar_todo = false

## Permite editar o mover cada lámpara y sección del techo desde el árbol de escena
@export var nodos_editables_en_escena: bool = true

# ==============================================================================
# DIMENSIONES DEL TECHO
# ==============================================================================
@export_group("Dimensiones del Techo")
@export var largo_techo: float = 11.0
@export var ancho_techo_plano: float = 4.0
@export var ancho_techo_inclinado: float = 5.4
@export var altura_techo_plano: float = 3.45
@export var altura_borde_inclinado: float = 1.15
@export var grosor_techo: float = 0.18
@export var ancho_viga_transicion: float = 0.26
@export var alto_viga_transicion: float = 0.30
@export var activar_colision_techo: bool = true

# ==============================================================================
# DISTRIBUCIÓN DE LUCES
# ==============================================================================
@export_group("Distribución de Luces")
@export_range(0, 10) var columnas_luces_plano: int = 1
@export_range(0, 15) var filas_luces_plano: int = 3
@export_range(0, 10) var columnas_luces_inclinado: int = 2
@export_range(0, 15) var filas_luces_inclinado: int = 3
@export var margen_extremos_z: float = 0.55
@export var margen_bordes_x: float = 0.50
## Si está activo, las lámparas corren a lo largo del techo (eje Z); si no, perpendiculares (eje X)
@export var orientar_lamparas_en_z: bool = true

# ==============================================================================
# DISEÑO DE LA LÁMPARA DE REJILLA E ILUMINACIÓN
# ==============================================================================
@export_group("Diseño de Lámpara y SpotLight")
## Opcional: arrastra aquí tu propia escena .tscn de lámpara si ya la tienes guardada
@export var escena_lampara_custom: PackedScene
@export var largo_lampara: float = 1.25
@export var ancho_lampara: float = 0.36
@export var alto_lampara: float = 0.075
@export_range(2, 16) var cantidad_rejillas: int = 8

@export var activar_spotlights: bool = true
@export var color_luz: Color = Color(0.96, 0.98, 1.0)
@export var energia_luz: float = 1.8
@export var rango_luz: float = 8.5
@export_range(15.0, 85.0) var angulo_cono: float = 62.0
@export var proyectar_sombras: bool = false

# ==============================================================================
# MATERIALES Y COLOR DE MADERA
# ==============================================================================
@export_group("Materiales Personalizados (Opcional)")
@export var mat_techo_madera_custom: Material
@export var mat_viga_custom: Material
## Ajustados al tono café oscuro mate (puedes afinarlos desde el Inspector)
@export var color_madera_base: Color = Color(0.32, 0.23, 0.17)
@export var color_ranura_madera: Color = Color(0.18, 0.13, 0.09)
@export var color_viga_base: Color = Color(0.28, 0.20, 0.15)

# Caché interno de materiales
var _mat_techo: Material
var _mat_viga: Material
var _mat_carcasa: StandardMaterial3D
var _mat_reflector: StandardMaterial3D
var _mat_rejilla: StandardMaterial3D
var _mat_tubo_emisivo: StandardMaterial3D

func _ready() -> void:
	if Engine.is_editor_hint() and get_child_count() == 0:
		construir_todo()

func construir_todo() -> void:
	_asegurar_materiales()
	_construir_techo()
	_construir_luces()

# ==============================================================================
# 01. TECHO (Plano + Viga de transición + Inclinado)
# ==============================================================================
func _construir_techo() -> void:
	var grupo = _recrear_grupo("01_Techo")
	var angulo_rad = _obtener_angulo_rad()
	var normal_arriba = Vector2(sin(angulo_rad), cos(angulo_rad))

	# Tramo plano (lado -X)
	_crear_caja(
		grupo, "Techo_Plano_Madera",
		Vector3(ancho_techo_plano, grosor_techo, largo_techo),
		Vector3(-ancho_techo_plano * 0.5, altura_techo_plano + grosor_techo * 0.5, 0.0),
		_mat_techo, activar_colision_techo
	)

	# Viga longitudinal en la unión
	_crear_caja(
		grupo, "Viga_Transicion_Madera",
		Vector3(ancho_viga_transicion, alto_viga_transicion, largo_techo),
		Vector3(0.0, altura_techo_plano - alto_viga_transicion * 0.35, 0.0),
		_mat_viga, activar_colision_techo
	)

	# Tramo inclinado (lado +X)
	var dy = altura_techo_plano - altura_borde_inclinado
	var largo_pendiente = sqrt(ancho_techo_inclinado * ancho_techo_inclinado + dy * dy)
	var centro_cara_inf = Vector2(ancho_techo_inclinado * 0.5, (altura_techo_plano + altura_borde_inclinado) * 0.5)
	var centro_slab = centro_cara_inf + normal_arriba * (grosor_techo * 0.5)

	_crear_caja(
		grupo, "Techo_Inclinado_Madera",
		Vector3(largo_pendiente, grosor_techo, largo_techo),
		Vector3(centro_slab.x, centro_slab.y, 0.0),
		_mat_techo, activar_colision_techo,
		Vector3(0.0, 0.0, -rad_to_deg(angulo_rad))
	)

# ==============================================================================
# 02. LUCES DE REJILLA BIEN DISTRIBUIDAS
# ==============================================================================
func _construir_luces() -> void:
	var grupo = _recrear_grupo("02_Luces_Rejilla")
	var z_min = -largo_techo * 0.5 + margen_extremos_z
	var z_max = largo_techo * 0.5 - margen_extremos_z

	# --- A. Cuadrícula en el Techo Plano ---
	if columnas_luces_plano > 0 and filas_luces_plano > 0:
		var x_min_p = -ancho_techo_plano + margen_bordes_x
		var x_max_p = -(ancho_viga_transicion * 0.5 + margen_bordes_x)
		for col in range(columnas_luces_plano):
			var tx = (float(col) + 0.5) / float(columnas_luces_plano)
			var x_pos = lerp(x_min_p, x_max_p, tx)
			for fila in range(filas_luces_plano):
				var tz = (float(fila) + 0.5) / float(filas_luces_plano)
				var z_pos = lerp(z_min, z_max, tz)
				var nombre = "Lampara_Plana_C%d_F%d" % [col + 1, fila + 1]
				_colocar_lampara(grupo, nombre, Vector3(x_pos, altura_techo_plano, z_pos), 0.0)

	# --- B. Cuadrícula en el Techo Inclinado ---
	if columnas_luces_inclinado > 0 and filas_luces_inclinado > 0:
		var angulo_rad = _obtener_angulo_rad()
		var angulo_deg = rad_to_deg(angulo_rad)
		var x_min_i = ancho_viga_transicion * 0.5 + margen_bordes_x
		var x_max_i = ancho_techo_inclinado - margen_bordes_x

		for col in range(columnas_luces_inclinado):
			var tx = (float(col) + 0.5) / float(columnas_luces_inclinado)
			var x_pos = lerp(x_min_i, x_max_i, tx)
			var y_pos = altura_techo_plano - x_pos * tan(angulo_rad)
			for fila in range(filas_luces_inclinado):
				var tz = (float(fila) + 0.5) / float(filas_luces_inclinado)
				var z_pos = lerp(z_min, z_max, tz)
				var nombre = "Lampara_Inclinada_C%d_F%d" % [col + 1, fila + 1]
				_colocar_lampara(grupo, nombre, Vector3(x_pos, y_pos, z_pos), -angulo_deg)

func _colocar_lampara(padre: Node, nombre: String, pos: Vector3, inclinacion_z_deg: float) -> void:
	# Ancla alineada a la pendiente del techo (su -Y apunta perpendicular hacia la sala)
	var ancla = Node3D.new()
	ancla.name = nombre
	ancla.position = pos
	ancla.rotation_degrees = Vector3(0.0, 0.0, inclinacion_z_deg)
	padre.add_child(ancla)
	_asignar_owner(ancla)

	var cuerpo = Node3D.new()
	cuerpo.name = "Orientacion"
	cuerpo.rotation_degrees = Vector3(0.0, 0.0 if orientar_lamparas_en_z else 90.0, 0.0)
	ancla.add_child(cuerpo)
	_asignar_owner(cuerpo)

	if escena_lampara_custom:
		var inst = escena_lampara_custom.instantiate()
		cuerpo.add_child(inst)
		_asignar_owner_recursivo(inst)
		return

	# Construcción procedural de la lámpara de rejilla parabólica
	var grosor_marco = 0.025
	var ancho_int = max(ancho_lampara - grosor_marco * 2.0, 0.08)
	var largo_int = max(largo_lampara - grosor_marco * 2.0, 0.20)
	var alto_rejilla = max(alto_lampara - 0.02, 0.03)

	# 1. Tapa superior y marco exterior blanco/gris claro
	_crear_caja(cuerpo, "Tapa_Superior", Vector3(ancho_lampara, 0.015, largo_lampara), Vector3(0.0, -0.0075, 0.0), _mat_carcasa, false)
	_crear_caja(cuerpo, "Marco_Izq", Vector3(grosor_marco, alto_lampara, largo_lampara), Vector3(-(ancho_lampara - grosor_marco) * 0.5, -alto_lampara * 0.5, 0.0), _mat_carcasa, false)
	_crear_caja(cuerpo, "Marco_Der", Vector3(grosor_marco, alto_lampara, largo_lampara), Vector3((ancho_lampara - grosor_marco) * 0.5, -alto_lampara * 0.5, 0.0), _mat_carcasa, false)
	_crear_caja(cuerpo, "Marco_Frente", Vector3(ancho_int, alto_lampara, grosor_marco), Vector3(0.0, -alto_lampara * 0.5, (largo_lampara - grosor_marco) * 0.5), _mat_carcasa, false)
	_crear_caja(cuerpo, "Marco_Atras", Vector3(ancho_int, alto_lampara, grosor_marco), Vector3(0.0, -alto_lampara * 0.5, -(largo_lampara - grosor_marco) * 0.5), _mat_carcasa, false)

	# 2. Fondo reflector oscuro interno
	_crear_caja(cuerpo, "Reflector_Interior", Vector3(ancho_int, 0.01, largo_int), Vector3(0.0, -0.018, 0.0), _mat_reflector, false)

	# 3. Dos tubos fluorescentes paralelos luminosos
	var offset_tubo_x = ancho_int * 0.25
	_crear_cilindro(cuerpo, "Tubo_Luz_1", 0.017, largo_int - 0.02, 10, Vector3(-offset_tubo_x, -0.042, 0.0), _mat_tubo_emisivo, Vector3(90.0, 0.0, 0.0))
	_crear_cilindro(cuerpo, "Tubo_Luz_2", 0.017, largo_int - 0.02, 10, Vector3(offset_tubo_x, -0.042, 0.0), _mat_tubo_emisivo, Vector3(90.0, 0.0, 0.0))

	# 4. Rejilla metálica (divisor central + lamas transversales)
	var y_rejilla = -(alto_lampara + 0.018) * 0.5
	_crear_caja(cuerpo, "Rejilla_Divisor_Central", Vector3(0.014, alto_rejilla, largo_int), Vector3(0.0, y_rejilla, 0.0), _mat_rejilla, false)

	for i in range(1, cantidad_rejillas + 1):
		var z_lama = lerp(-largo_int * 0.5, largo_int * 0.5, float(i) / float(cantidad_rejillas + 1))
		_crear_caja(cuerpo, "Rejilla_Lama_%d" % i, Vector3(ancho_int, alto_rejilla, 0.012), Vector3(0.0, y_rejilla, z_lama), _mat_rejilla, false)

	# 5. SpotLight3D apuntando perpendicular al techo hacia abajo
	if activar_spotlights:
		var spot = SpotLight3D.new()
		spot.name = "SpotLight3D"
		spot.position = Vector3(0.0, -alto_lampara - 0.05, 0.0)
		spot.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
		spot.light_color = color_luz
		spot.light_energy = energia_luz
		spot.spot_range = rango_luz
		spot.spot_angle = angulo_cono
		spot.spot_attenuation = 1.15
		spot.shadow_enabled = proyectar_sombras
		cuerpo.add_child(spot)
		_asignar_owner(spot)

# ==============================================================================
# UTILIDADES DE GEOMETRÍA Y ESCENA
# ==============================================================================
func _obtener_angulo_rad() -> float:
	return atan2(altura_techo_plano - altura_borde_inclinado, max(ancho_techo_inclinado, 0.1))

func _limpiar_grupo(nombre: String) -> void:
	var n = get_node_or_null(nombre)
	if n:
		remove_child(n)
		n.queue_free()

func _recrear_grupo(nombre: String) -> Node3D:
	_limpiar_grupo(nombre)
	var nuevo = Node3D.new()
	nuevo.name = nombre
	add_child(nuevo)
	_asignar_owner(nuevo)
	return nuevo

func _asignar_owner(nodo: Node) -> void:
	if Engine.is_editor_hint() and nodos_editables_en_escena and get_tree() and get_tree().edited_scene_root:
		nodo.owner = get_tree().edited_scene_root

func _asignar_owner_recursivo(nodo: Node) -> void:
	_asignar_owner(nodo)
	for hijo in nodo.get_children():
		_asignar_owner_recursivo(hijo)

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

func _crear_cilindro(padre: Node, nombre: String, radio: float, altura: float, lados: int, pos: Vector3, mat: Material, rot_deg: Vector3 = Vector3.ZERO) -> CSGCylinder3D:
	var cyl = CSGCylinder3D.new()
	cyl.name = nombre
	cyl.radius = radio
	cyl.height = altura
	cyl.sides = lados
	cyl.position = pos
	cyl.rotation_degrees = rot_deg
	cyl.material = mat
	cyl.use_collision = false
	padre.add_child(cyl)
	_asignar_owner(cyl)
	return cyl

# ==============================================================================
# MATERIALES PROCEDURALES
# ==============================================================================
func _asegurar_materiales() -> void:
	_mat_techo = mat_techo_madera_custom if mat_techo_madera_custom else _generar_material_madera_listones()
	if mat_viga_custom:
		_mat_viga = mat_viga_custom
	else:
		var mv = StandardMaterial3D.new()
		mv.albedo_color = color_viga_base
		mv.roughness = 0.82
		_mat_viga = mv

	_mat_carcasa = StandardMaterial3D.new()
	_mat_carcasa.albedo_color = Color(0.84, 0.85, 0.87)
	_mat_carcasa.roughness = 0.45
	_mat_carcasa.metallic = 0.2

	_mat_reflector = StandardMaterial3D.new()
	_mat_reflector.albedo_color = Color(0.24, 0.25, 0.27)
	_mat_reflector.roughness = 0.35
	_mat_reflector.metallic = 0.55

	_mat_rejilla = StandardMaterial3D.new()
	_mat_rejilla.albedo_color = Color(0.32, 0.34, 0.37)
	_mat_rejilla.roughness = 0.30
	_mat_rejilla.metallic = 0.65

	_mat_tubo_emisivo = StandardMaterial3D.new()
	_mat_tubo_emisivo.albedo_color = Color(1.0, 1.0, 1.0)
	_mat_tubo_emisivo.emission_enabled = true
	_mat_tubo_emisivo.emission = Color(0.95, 0.98, 1.0)
	_mat_tubo_emisivo.emission_energy_multiplier = 3.2

func _generar_material_madera_listones() -> StandardMaterial3D:
	var img = Image.create_empty(256, 128, false, Image.FORMAT_RGB8)
	var ancho_liston = 16
	var rng = RandomNumberGenerator.new()

	for x in range(256):
		var id_liston = x / ancho_liston
		var x_local = x % ancho_liston
		rng.seed = id_liston * 53 + 11
		var tono = rng.randf_range(-0.025, 0.025)
		for y in range(128):
			if x_local == 0 or x_local == 1:
				img.set_pixel(x, y, color_ranura_madera)
			else:
				var veta = sin(float(y) * 0.16 + float(id_liston)) * 0.008
				var r = clampf(color_madera_base.r + tono + veta, 0.0, 1.0)
				var g = clampf(color_madera_base.g + tono * 0.75 + veta, 0.0, 1.0)
				var b = clampf(color_madera_base.b + tono * 0.55 + veta, 0.0, 1.0)
				img.set_pixel(x, y, Color(r, g, b))

	# Mipmaps para evitar patrones ondulados a distancia
	img.generate_mipmaps()

	var tex = ImageTexture.create_from_image(img)
	var mat = StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.roughness = 0.82
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.75, 0.75, 0.75)
	return mat
