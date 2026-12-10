@tool
extends Node3D

@export_group("Acciones")
@export var regenerar: bool = false:
	set(value):
		regenerar = false
		if Engine.is_editor_hint():
			_construir_salon()

@export var hacer_editable_y_quitar_script: bool = false:
	set(value):
		hacer_editable_y_quitar_script = false
		if Engine.is_editor_hint():
			if get_child_count() == 0:
				_construir_salon()
			_set_owner_recursivo(self)
			set_script(null)

@export_group("Dimensiones")
@export var ancho: float = 6.8
@export var largo: float = 9.6
@export var alto: float = 3.2

@export_group("Partes a Generar")
@export var incluir_estructura: bool = true
@export var incluir_frente_tableros: bool = true
@export var incluir_lamparas: bool = true
@export var incluir_escritorio_profesor: bool = true
@export var incluir_pupitres: bool = true

@export_group("Iluminación")
@export var energia_luz: float = 1.4
@export var rango_luz: float = 7.5
@export var sombras_luces: bool = false

@export_group("Mobiliario")
@export var filas_pupitres: int = 6
@export var columnas_pupitres: int = 5
@export var desorden_sutil: bool = true

var mat_piso: StandardMaterial3D
var mat_techo: StandardMaterial3D
var mat_pared_blanca: StandardMaterial3D
var mat_ladrillo: StandardMaterial3D
var mat_madera_puerta: StandardMaterial3D
var mat_marco_gris: StandardMaterial3D
var mat_vidrio: StandardMaterial3D
var mat_tablero: StandardMaterial3D
var mat_negro: StandardMaterial3D
var mat_gris_silla: StandardMaterial3D
var mat_metal_claro: StandardMaterial3D
var mat_carcasa_lampara: StandardMaterial3D
var mat_blanco_mueble: StandardMaterial3D
var mat_tubo_luz: StandardMaterial3D

func _ready() -> void:
	if get_child_count() == 0:
		call_deferred("_construir_salon")

func _construir_salon() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

	_crear_materiales()

	if incluir_estructura:
		_construir_estructura(self)
	if incluir_frente_tableros:
		_construir_frente(self)
	if incluir_lamparas:
		_construir_lamparas(self)
	if incluir_escritorio_profesor:
		_construir_escritorio_profesor(self)
	if incluir_pupitres:
		_construir_pupitres(self)

	_set_owner_recursivo(self)

func _crear_materiales() -> void:
	mat_piso = _mat(Color(0.76, 0.78, 0.80), 0.35, 0.05)
	mat_techo = _mat(Color(0.92, 0.92, 0.90), 0.85, 0.0)
	mat_pared_blanca = _mat(Color(0.90, 0.90, 0.88), 0.85, 0.0)
	mat_ladrillo = _mat(Color(0.56, 0.25, 0.16), 0.9, 0.0)
	mat_madera_puerta = _mat(Color(0.38, 0.21, 0.11), 0.65, 0.0)
	mat_marco_gris = _mat(Color(0.32, 0.34, 0.32), 0.6, 0.2)
	mat_tablero = _mat(Color(0.96, 0.97, 0.98), 0.15, 0.0)
	mat_negro = _mat(Color(0.08, 0.08, 0.09), 0.4, 0.1)
	mat_gris_silla = _mat(Color(0.45, 0.47, 0.50), 0.45, 0.05)
	mat_metal_claro = _mat(Color(0.78, 0.80, 0.82), 0.3, 0.7)
	mat_carcasa_lampara = _mat(Color(0.68, 0.70, 0.72), 0.35, 0.5)
	mat_blanco_mueble = _mat(Color(0.93, 0.94, 0.95), 0.35, 0.0)

	mat_vidrio = StandardMaterial3D.new()
	mat_vidrio.albedo_color = Color(0.75, 0.88, 0.95, 0.22)
	mat_vidrio.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_vidrio.roughness = 0.05
	mat_vidrio.metallic = 0.1

	mat_tubo_luz = StandardMaterial3D.new()
	mat_tubo_luz.albedo_color = Color(1.0, 1.0, 1.0)
	mat_tubo_luz.emission_enabled = true
	mat_tubo_luz.emission = Color(0.96, 0.98, 1.0)
	mat_tubo_luz.emission_energy_multiplier = 3.5

func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

func _construir_estructura(padre: Node3D) -> void:
	var est = Node3D.new()
	est.name = "Estructura"
	padre.add_child(est)

	var grosor = 0.2
	var mx = ancho / 2.0
	var mz = largo / 2.0

	_crear_csg_caja(est, "Piso", Vector3(ancho, grosor, largo), Vector3(0, -grosor / 2.0, 0), mat_piso, true)
	_crear_csg_caja(est, "Techo", Vector3(ancho, grosor, largo), Vector3(0, alto + grosor / 2.0, 0), mat_techo, true)

	_crear_csg_caja(est, "ParedFrontal", Vector3(ancho, alto, grosor), Vector3(0, alto / 2.0, mz + grosor / 2.0), mat_pared_blanca, true)
	_crear_csg_caja(est, "ZocaloFrontalLadrillo", Vector3(ancho, 0.14, 0.03), Vector3(0, 0.07, mz - 0.015), mat_ladrillo, false)

	_crear_csg_caja(est, "ParedTrasera", Vector3(ancho, alto, grosor), Vector3(0, alto / 2.0, -mz - grosor / 2.0), mat_pared_blanca, true)
	_crear_csg_caja(est, "ZocaloTrasero", Vector3(ancho, 0.12, 0.03), Vector3(0, 0.06, -mz + 0.015), mat_negro, false)

	var ancho_puerta = 1.05
	var alto_puerta = 2.25
	var z_puerta_fin = mz - 0.35
	var z_puerta_inicio = z_puerta_fin - ancho_puerta

	var l1 = mz - z_puerta_fin
	_crear_csg_caja(est, "ParedLadrilloFrente", Vector3(grosor, alto, l1), Vector3(-mx - grosor / 2.0, alto / 2.0, z_puerta_fin + l1 / 2.0), mat_ladrillo, true)
	var h_dintel = alto - alto_puerta
	_crear_csg_caja(est, "ParedLadrilloDintel", Vector3(grosor, h_dintel, ancho_puerta), Vector3(-mx - grosor / 2.0, alto_puerta + h_dintel / 2.0, z_puerta_inicio + ancho_puerta / 2.0), mat_ladrillo, true)
	var l2 = z_puerta_inicio - (-mz)
	_crear_csg_caja(est, "ParedLadrilloLarga", Vector3(grosor, alto, l2), Vector3(-mx - grosor / 2.0, alto / 2.0, -mz + l2 / 2.0), mat_ladrillo, true)

	var pivote_puerta = Node3D.new()
	pivote_puerta.name = "PuertaMadera"
	pivote_puerta.position = Vector3(-mx, 0, z_puerta_fin)
	pivote_puerta.rotation_degrees.y = -75.0
	est.add_child(pivote_puerta)
	_crear_csg_caja(pivote_puerta, "HojaPuerta", Vector3(0.05, alto_puerta, ancho_puerta), Vector3(0.025, alto_puerta / 2.0, -ancho_puerta / 2.0), mat_madera_puerta, true)
	_crear_caja_mesh(pivote_puerta, "Manija", Vector3(0.12, 0.04, 0.12), Vector3(0.025, 1.0, -(ancho_puerta - 0.12)), mat_metal_claro)

	var ventanal = Node3D.new()
	ventanal.name = "Ventanal"
	est.add_child(ventanal)

	var alto_antepecho = 0.85
	var alto_viga_sup = 0.30
	var alto_ventana = alto - alto_antepecho - alto_viga_sup

	_crear_csg_caja(ventanal, "Antepecho", Vector3(grosor, alto_antepecho, largo), Vector3(mx + grosor / 2.0, alto_antepecho / 2.0, 0), mat_pared_blanca, true)
	_crear_csg_caja(ventanal, "VigaSuperior", Vector3(grosor, alto_viga_sup, largo), Vector3(mx + grosor / 2.0, alto - alto_viga_sup / 2.0, 0), mat_marco_gris, true)
	_crear_csg_caja(ventanal, "Repisa", Vector3(0.28, 0.05, largo), Vector3(mx + 0.04, alto_antepecho, 0), mat_marco_gris, true)

	var num_secciones = 4
	var paso_z = largo / num_secciones
	for i in range(num_secciones + 1):
		var z_col = -mz + i * paso_z
		_crear_csg_caja(ventanal, "Columna_%d" % i, Vector3(0.22, alto_ventana, 0.18), Vector3(mx + 0.06, alto_antepecho + alto_ventana / 2.0, z_col), mat_marco_gris, true)

	_crear_caja_mesh(ventanal, "Vidrio", Vector3(0.02, alto_ventana, largo - 0.1), Vector3(mx + 0.12, alto_antepecho + alto_ventana / 2.0, 0), mat_vidrio)

func _construir_frente(padre: Node3D) -> void:
	var frente = Node3D.new()
	frente.name = "ElementosFrente"
	padre.add_child(frente)

	var z_frente = (largo / 2.0) - 0.03

	_crear_tablero(frente, "TableroIzquierdo", Vector3(-1.95, 1.65, z_frente), 2.1, 1.2)
	_crear_tablero(frente, "TableroDerecho", Vector3(1.85, 1.65, z_frente), 2.4, 1.2)
	_crear_caja_mesh(frente, "Televisor", Vector3(1.45, 0.85, 0.06), Vector3(-0.1, 2.0, z_frente - 0.04), mat_negro)
	_crear_caja_mesh(frente, "CajaControlAV", Vector3(0.18, 0.24, 0.04), Vector3(0.15, 1.35, z_frente - 0.02), mat_marco_gris)

func _crear_tablero(padre: Node3D, nombre: String, pos: Vector3, w: float, h: float) -> void:
	var nodo = Node3D.new()
	nodo.name = nombre
	nodo.position = pos
	nodo.rotation_degrees.y = 180.0
	padre.add_child(nodo)

	_crear_caja_mesh(nodo, "Marco", Vector3(w + 0.06, h + 0.06, 0.02), Vector3(0, 0, -0.005), mat_negro)
	_crear_caja_mesh(nodo, "Superficie", Vector3(w, h, 0.02), Vector3(0, 0, 0.005), mat_tablero)

func _construir_lamparas(padre: Node3D) -> void:
	var lamparas = Node3D.new()
	lamparas.name = "LamparasTecho"
	padre.add_child(lamparas)

	var posiciones_x = [-1.45, 1.45]
	var posiciones_z = [-2.8, 0.0, 2.8]

	for ix in range(posiciones_x.size()):
		for iz in range(posiciones_z.size()):
			var lamp = Node3D.new()
			lamp.name = "Lampara_%d_%d" % [ix, iz]
			lamp.position = Vector3(posiciones_x[ix], alto - 0.04, posiciones_z[iz])
			lamparas.add_child(lamp)

			_crear_caja_mesh(lamp, "Carcasa", Vector3(0.38, 0.08, 1.35), Vector3.ZERO, mat_carcasa_lampara)
			_crear_caja_mesh(lamp, "TuboIzq", Vector3(0.055, 0.025, 1.24), Vector3(-0.085, -0.042, 0), mat_tubo_luz)
			_crear_caja_mesh(lamp, "TuboDer", Vector3(0.055, 0.025, 1.24), Vector3(0.085, -0.042, 0), mat_tubo_luz)

			for r in range(7):
				var rz = -0.54 + r * 0.18
				_crear_caja_mesh(lamp, "Rejilla_%d" % r, Vector3(0.36, 0.03, 0.015), Vector3(0, -0.048, rz), mat_metal_claro)

			var luz = OmniLight3D.new()
			luz.name = "OmniLight3D"
			luz.position = Vector3(0, -0.18, 0)
			luz.light_color = Color(0.96, 0.98, 1.0)
			luz.light_energy = energia_luz
			luz.omni_range = rango_luz
			luz.shadow_enabled = sombras_luces
			lamp.add_child(luz)

func _construir_escritorio_profesor(padre: Node3D) -> void:
	var escritorio = Node3D.new()
	escritorio.name = "EscritorioProfesor"
	escritorio.position = Vector3(ancho / 2.0 - 1.15, 0, (largo / 2.0) - 1.1)
	escritorio.rotation_degrees.y = 180.0
	padre.add_child(escritorio)

	_crear_csg_caja(escritorio, "TapaMesa", Vector3(1.35, 0.05, 0.70), Vector3(0, 0.74, 0), mat_blanco_mueble, true)
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			_crear_caja_mesh(escritorio, "Pata", Vector3(0.05, 0.72, 0.05), Vector3(sx * 0.62, 0.36, sz * 0.30), mat_metal_claro)

	var silla = Node3D.new()
	silla.name = "SillaProfesor"
	silla.position = Vector3(0.0, 0, -0.45)
	escritorio.add_child(silla)
	_crear_caja_mesh(silla, "Asiento", Vector3(0.45, 0.04, 0.44), Vector3(0, 0.45, 0), mat_blanco_mueble)
	_crear_caja_mesh(silla, "Espaldar", Vector3(0.45, 0.38, 0.04), Vector3(0, 0.68, -0.20), mat_blanco_mueble)
	for sx in [-0.20, 0.20]:
		for sz in [-0.19, 0.19]:
			_crear_caja_mesh(silla, "PataSilla", Vector3(0.025, 0.45, 0.025), Vector3(sx, 0.225, sz), mat_metal_claro)

func _construir_pupitres(padre: Node3D) -> void:
	var grupo_pupitres = Node3D.new()
	grupo_pupitres.name = "Pupitres"
	padre.add_child(grupo_pupitres)

	var rng = RandomNumberGenerator.new()
	rng.seed = 45301

	var inicio_x = -2.15
	var paso_x = 0.96
	var inicio_z = 2.3
	var paso_z = -1.08

	var idx = 0
	for fila in range(filas_pupitres):
		for col in range(columnas_pupitres):
			var pos = Vector3(inicio_x + col * paso_x, 0, inicio_z + fila * paso_z)
			var rot_y = 180.0

			if desorden_sutil:
				pos.x += rng.randf_range(-0.07, 0.07)
				pos.z += rng.randf_range(-0.06, 0.06)
				rot_y += rng.randf_range(-6.0, 6.0)

			_crear_pupitre(grupo_pupitres, "Pupitre_%d" % idx, pos, rot_y, rng.randf() < 0.35)
			idx += 1

	for i in range(6):
		var pos_v = Vector3(ancho / 2.0 - 0.55, 0, 1.8 - i * 1.05)
		_crear_pupitre(grupo_pupitres, "PupitreVentana_%d" % i, pos_v, 180.0 + rng.randf_range(-3.0, 3.0), (i % 3 == 0))

func _crear_pupitre(padre: Node3D, nombre: String, pos: Vector3, rot_y_deg: float, es_gris: bool) -> void:
	var p = Node3D.new()
	p.name = nombre
	p.position = pos
	p.rotation_degrees.y = rot_y_deg
	padre.add_child(p)

	var mat_cuerpo = mat_gris_silla if es_gris else mat_negro

	_crear_caja_mesh(p, "Asiento", Vector3(0.46, 0.04, 0.44), Vector3(0, 0.44, 0), mat_cuerpo)
	_crear_caja_mesh(p, "Espaldar", Vector3(0.46, 0.36, 0.04), Vector3(0, 0.68, 0.21), mat_cuerpo)

	for sx in [-0.20, 0.20]:
		for sz in [-0.19, 0.19]:
			_crear_caja_mesh(p, "Pata", Vector3(0.025, 0.44, 0.025), Vector3(sx, 0.22, sz), mat_metal_claro)

	_crear_caja_mesh(p, "SoporteBrazo", Vector3(0.025, 0.26, 0.025), Vector3(0.22, 0.56, -0.14), mat_metal_claro)
	_crear_caja_mesh(p, "SoporteBrazoTras", Vector3(0.025, 0.26, 0.025), Vector3(0.22, 0.56, 0.14), mat_metal_claro)

	_crear_caja_mesh(p, "Paleta", Vector3(0.32, 0.025, 0.52), Vector3(0.18, 0.70, -0.16), mat_blanco_mueble)
	_crear_caja_mesh(p, "ExtensionPaleta", Vector3(0.22, 0.025, 0.26), Vector3(0.0, 0.70, -0.29), mat_blanco_mueble)

func _crear_csg_caja(padre: Node3D, nombre: String, tamano: Vector3, pos: Vector3, mat: Material, colision: bool) -> CSGBox3D:
	var c = CSGBox3D.new()
	c.name = nombre
	c.size = tamano
	c.position = pos
	c.material = mat
	c.use_collision = colision
	padre.add_child(c)
	return c

func _crear_caja_mesh(padre: Node3D, nombre: String, tamano: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi = MeshInstance3D.new()
	mi.name = nombre
	var box = BoxMesh.new()
	box.size = tamano
	mi.mesh = box
	mi.material_override = mat
	mi.position = pos
	padre.add_child(mi)
	return mi

func _set_owner_recursivo(nodo: Node) -> void:
	if not Engine.is_editor_hint():
		return
	var raiz = get_tree().edited_scene_root
	if raiz == null:
		return
	for child in nodo.get_children():
		child.owner = raiz
		_set_owner_recursivo(child)
