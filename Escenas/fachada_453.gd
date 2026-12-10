@tool
extends Node3D

## Activa esta casilla en el Inspector para construir o reconstruir toda la fachada
@export var generar_fachada: bool = false:
	set(value):
		if value:
			construir_fachada()
		generar_fachada = false

## Activa esta casilla para borrar la fachada generada
@export var limpiar_fachada: bool = false:
	set(value):
		if value:
			_limpiar_anterior()
		limpiar_fachada = false

@export_group("Dimensiones Base (metros)")
@export var altura_piso: float = 3.3
@export var altura_zocalo: float = 0.55
@export var generar_colisiones: bool = true

var _mat_muro_blanco: StandardMaterial3D
var _mat_zocalo_gris: StandardMaterial3D
var _mat_marco_gris: StandardMaterial3D
var _mat_vidrio: StandardMaterial3D
var _mat_ladrillo: StandardMaterial3D
var _mat_oscuro: StandardMaterial3D


func _ready() -> void:
	if not Engine.is_editor_hint() and get_node_or_null("Fachada453_Root") == null:
		construir_fachada()


func construir_fachada() -> void:
	_limpiar_anterior()
	_init_materiales()

	var raiz := Node3D.new()
	raiz.name = "Fachada453_Root"
	add_child(raiz)
	_set_owner(raiz)

	_construir_bloque_4_pisos(raiz)
	_construir_bloque_conector_patio(raiz)
	_construir_bloque_este_auditorio(raiz)
	_construir_bloque_suroeste_453(raiz)


func _limpiar_anterior() -> void:
	var existente := get_node_or_null("Fachada453_Root")
	if existente != null:
		remove_child(existente)
		existente.queue_free()


func _set_owner(nodo: Node) -> void:
	if Engine.is_editor_hint() and get_tree() != null and get_tree().edited_scene_root != null:
		nodo.owner = get_tree().edited_scene_root


func _init_materiales() -> void:
	_mat_muro_blanco = StandardMaterial3D.new()
	_mat_muro_blanco.albedo_color = Color(0.91, 0.92, 0.93)
	_mat_muro_blanco.roughness = 0.85

	_mat_zocalo_gris = StandardMaterial3D.new()
	_mat_zocalo_gris.albedo_color = Color(0.45, 0.46, 0.48)
	_mat_zocalo_gris.roughness = 0.9

	_mat_marco_gris = StandardMaterial3D.new()
	_mat_marco_gris.albedo_color = Color(0.36, 0.39, 0.42)
	_mat_marco_gris.metallic = 0.35
	_mat_marco_gris.roughness = 0.5

	_mat_vidrio = StandardMaterial3D.new()
	_mat_vidrio.albedo_color = Color(0.24, 0.33, 0.40)
	_mat_vidrio.metallic = 0.25
	_mat_vidrio.roughness = 0.12

	_mat_ladrillo = StandardMaterial3D.new()
	_mat_ladrillo.albedo_color = Color(0.58, 0.28, 0.20)
	_mat_ladrillo.roughness = 0.88

	_mat_oscuro = StandardMaterial3D.new()
	_mat_oscuro.albedo_color = Color(0.14, 0.15, 0.17)
	_mat_oscuro.roughness = 0.95


# ==============================================================================
# 1. BRAZO NORTE - 4 PISOS (X: -58 a 0, Z: -20 a -8)
# ==============================================================================
func _construir_bloque_4_pisos(raiz: Node3D) -> void:
	var bloque := Node3D.new()
	bloque.name = "Bloque_Norte_4Pisos"
	raiz.add_child(bloque)
	_set_owner(bloque)

	var h_total := altura_zocalo + (altura_piso * 4.0) + 0.55
	var h_muro := h_total - altura_zocalo
	var y_muro := altura_zocalo + h_muro * 0.5

	# Cuerpo principal (X: -54 a 0, Z: -20 a -8)
	_crear_caja(bloque, "CuerpoPrincipal", Vector3(54.0, h_muro, 12.0), Vector3(-27.0, y_muro, -14.0), _mat_muro_blanco)
	_crear_caja(bloque, "ZocaloPrincipal", Vector3(54.1, altura_zocalo, 12.1), Vector3(-27.0, altura_zocalo * 0.5, -14.0), _mat_zocalo_gris, false)

	# Extremo Oeste escalonado / con nicho central (X: -58 a -54)
	# Lóbulo Norte-Oeste (Z: -20 a -16)
	_crear_caja(bloque, "Oeste_LobuloNorte", Vector3(4.0, h_muro, 4.0), Vector3(-56.0, y_muro, -18.0), _mat_muro_blanco)
	_crear_caja(bloque, "Zocalo_OesteNorte", Vector3(4.1, altura_zocalo, 4.1), Vector3(-56.0, altura_zocalo * 0.5, -18.0), _mat_zocalo_gris, false)
	# Nicho central remetido 2 m (X: -56 a -54, Z: -16 a -12)
	_crear_caja(bloque, "Oeste_NichoCentral", Vector3(2.0, h_muro, 4.0), Vector3(-55.0, y_muro, -14.0), _mat_muro_blanco)
	_crear_caja(bloque, "Zocalo_OesteNicho", Vector3(2.1, altura_zocalo, 4.1), Vector3(-55.0, altura_zocalo * 0.5, -14.0), _mat_zocalo_gris, false)
	# Lóbulo Sur-Oeste (Z: -12 a -8)
	_crear_caja(bloque, "Oeste_LobuloSur", Vector3(4.0, h_muro, 4.0), Vector3(-56.0, y_muro, -10.0), _mat_muro_blanco)
	_crear_caja(bloque, "Zocalo_OesteSur", Vector3(4.1, altura_zocalo, 4.1), Vector3(-56.0, altura_zocalo * 0.5, -10.0), _mat_zocalo_gris, false)

	# Cubierta inclinada superior (extruida de X=0 a X=-58)
	var perfil_techo := PackedVector2Array([
		Vector2(-6.0, 0.0),
		Vector2(6.0, 0.0),
		Vector2(6.0, 0.40),
		Vector2(2.0, 1.15),
		Vector2(-6.0, 0.35),
	])
	_crear_prisma_extrusion(bloque, "Cubierta_4Pisos", perfil_techo, 58.0, Vector3(0.0, h_total, -14.0), 90.0, _mat_muro_blanco)

	# Ventanas de los 4 pisos
	for piso in range(4):
		var y_v := altura_zocalo + (float(piso) * altura_piso) + (altura_piso * 0.55)
		var alto_v := altura_piso * 0.56

		# Fachada Norte (hacia Anillo Vial, Z = -20): banda corrida completa
		_crear_ventana_corrida(bloque, "VentanaNorte_P%d" % (piso + 1), 53.0, alto_v,
			Vector3(-29.0, y_v, -20.02), 180.0, 26)

		# Fachada Sur (hacia patio interno, Z = -8): banda corrida + 2 columnas individuales al oeste
		_crear_ventana_corrida(bloque, "VentanaSur_P%d" % (piso + 1), 44.0, alto_v,
			Vector3(-26.5, y_v, -7.98), 0.0, 22)
		_crear_ventana_individual(bloque, "VentanaSurOesteA_P%d" % (piso + 1), 1.3, alto_v,
			Vector3(-56.2, y_v, -7.98), 0.0, piso == 0)
		_crear_ventana_individual(bloque, "VentanaSurOesteB_P%d" % (piso + 1), 1.3, alto_v,
			Vector3(-53.2, y_v, -7.98), 0.0, piso == 0)

		# Fachada Oeste escalonada (hacia Edificio 454, X = -58 / -56)
		_crear_ventana_individual(bloque, "VentanaOesteNorte_P%d" % (piso + 1), 1.5, alto_v,
			Vector3(-58.02, y_v, -18.0), -90.0, piso == 0)
		_crear_ventana_individual(bloque, "VentanaOesteNicho_P%d" % (piso + 1), 2.3, alto_v,
			Vector3(-56.02, y_v, -14.0), -90.0, piso == 0)
		_crear_ventana_individual(bloque, "VentanaOesteSur_P%d" % (piso + 1), 1.45, alto_v,
			Vector3(-58.02, y_v, -10.0), -90.0, piso == 0)

	# 2 ventanas altas en la cara Este que sobresale sobre el bloque de 2 pisos (X = 0, Z = -18.2)
	for p_alto in [2, 3]:
		var y_va := altura_zocalo + (float(p_alto) * altura_piso) + (altura_piso * 0.55)
		_crear_ventana_individual(bloque, "VentanaRemateEste_P%d" % (p_alto + 1), 1.1, 1.55,
			Vector3(0.02, y_va, -18.2), 90.0, false)


# ==============================================================================
# 2. CONECTOR DEL PATIO CON 4 VENTANALES ESCALONADOS (X: -4 a 0, Z: -8 a +8)
# ==============================================================================
func _construir_bloque_conector_patio(raiz: Node3D) -> void:
	var bloque := Node3D.new()
	bloque.name = "Bloque_Conector_Patio"
	raiz.add_child(bloque)
	_set_owner(bloque)

	var h_2p := altura_zocalo + (altura_piso * 2.0) + 0.4
	var h_muro := h_2p - altura_zocalo

	# Volumen base 2 pisos uniendo brazo Norte (Z=-8) con brazo Suroeste (Z=+8)
	_crear_caja(bloque, "CuerpoConector", Vector3(4.0, h_muro, 16.0),
		Vector3(-2.0, altura_zocalo + h_muro * 0.5, 0.0), _mat_muro_blanco)
	_crear_caja(bloque, "ZocaloConector", Vector3(4.1, altura_zocalo, 16.1),
		Vector3(-2.0, altura_zocalo * 0.5, 0.0), _mat_zocalo_gris, false)

	# Remate superior inclinado de Norte (alto, Z=-8) hacia Sur (bajo, Z=+8)
	# rot_y = -90 => local +X = mundo +Z, extrusión -Z = mundo +X (de X=-4 a X=0)
	var perfil_inclinado := PackedVector2Array([
		Vector2(-8.0, 0.0),
		Vector2(8.0, 0.0),
		Vector2(8.0, 0.45),
		Vector2(-8.0, 4.35),
	])
	_crear_prisma_extrusion(bloque, "RemateInclinado_Patio", perfil_inclinado, 4.0,
		Vector3(-4.0, h_2p, 0.0), -90.0, _mat_muro_blanco)

	# 4 ventanales verticales escalonados mirando al patio Oeste (X = -4.0)
	var z_ventanales: Array[float] = [-5.8, -3.2, -0.6, 2.0]
	var h_ventanales: Array[float] = [4.8, 4.15, 3.5, 2.85]
	for i in range(4):
		var h_v := h_ventanales[i]
		_crear_ventana_individual(bloque, "VentanalEscalonado_%d" % (i + 1), 1.9, h_v,
			Vector3(-4.03, altura_zocalo + altura_piso + 0.5 + h_v * 0.5, z_ventanales[i]), -90.0, false)

	# Galería/acceso acristalado en primer piso al fondo del patio
	_crear_ventana_corrida(bloque, "VentanaPatio_P1", 12.0, 2.6,
		Vector3(-4.03, altura_zocalo + 1.45, 0.0), -90.0, 6)


# ==============================================================================
# 3. MASA ESTE: FACHADA NORTE 6 VENTANAS + AUDITORIO Y TERRAZA (X: 0 a 36, Z: -16.5 a 12)
# ==============================================================================
func _construir_bloque_este_auditorio(raiz: Node3D) -> void:
	var bloque := Node3D.new()
	bloque.name = "Bloque_Este_Auditorio"
	raiz.add_child(bloque)
	_set_owner(bloque)

	var h_terraza := 0.64
	var h_p1 := altura_zocalo + altura_piso
	var h_p2 := altura_piso + 0.75
	var h_2p := h_p1 + h_p2

	# --- Piso 1 ---
	# Mitad Norte/Centro cerrada (X: 0 a 36, Z: -16.5 a +4.5)
	_crear_caja(bloque, "P1_MitadNorte", Vector3(36.0, h_p1 - altura_zocalo, 21.0),
		Vector3(18.0, altura_zocalo + (h_p1 - altura_zocalo) * 0.5, -6.0), _mat_muro_blanco)
	_crear_caja(bloque, "Zocalo_NorteEste", Vector3(36.1, altura_zocalo, 21.1),
		Vector3(18.0, altura_zocalo * 0.5, -6.0), _mat_zocalo_gris, false)

	# Mitad Sur (Auditorio P1): núcleo remetido bajo el voladizo (X: 0 a 33.4, Z: +4.5 a +9.4)
	_crear_caja(bloque, "P1_AuditorioRemetido", Vector3(33.4, h_p1 - h_terraza, 4.9),
		Vector3(16.7, h_terraza + (h_p1 - h_terraza) * 0.5, 6.95), _mat_muro_blanco)

	# Galería acristalada piso a techo del Auditorio (Sur Z=9.4 y esquina Este X=33.4)
	var alto_gal := h_p1 - h_terraza - 0.12
	var y_gal := h_terraza + alto_gal * 0.5
	_crear_ventana_corrida(bloque, "GaleriaVidrio_Sur", 24.0, alto_gal,
		Vector3(21.2, y_gal, 9.43), 0.0, 12)
	_crear_ventana_corrida(bloque, "GaleriaVidrio_Este", 4.6, alto_gal,
		Vector3(33.43, y_gal, 7.0), 90.0, 2)

	# Terraza de ladrillo con 4 escalones envolventes al Sur (Z: 9.4 a 18.0) y Este (X: 33.4 a 37.8)
	for e in range(4):
		var paso_h := h_terraza / 4.0
		var extra := float(3 - e) * 0.42
		var largo_x := 28.8 + extra
		var fondo_z := 13.5 + extra
		_crear_caja(bloque, "EscalonTerraza_%d" % (e + 1),
			Vector3(largo_x, paso_h, fondo_z),
			Vector3(9.0 + largo_x * 0.5, paso_h * (float(e) + 0.5), 4.5 + fondo_z * 0.5),
			_mat_ladrillo)

	# --- Piso 2 completo en voladizo sobre la galería (X: 0 a 36, Z: -16.5 a +12.0) ---
	_crear_caja(bloque, "P2_VolumenEsteCompleto", Vector3(36.0, h_p2, 28.5),
		Vector3(18.0, h_p1 + h_p2 * 0.5, -2.25), _mat_muro_blanco)
	# Borde inferior del voladizo sobre la terraza
	_crear_caja(bloque, "BordeVoladizo_Auditorio", Vector3(27.1, 0.22, 8.0),
		Vector3(22.5, h_p1 + 0.11, 8.05), _mat_zocalo_gris, false)

	# --- Cubierta asimétrica partida característica (visible desde el Este y el Norte) ---
	# rot_y = -90 => local +X = mundo +Z, extrusión de X=0 a X=36
	var perfil_cubierta_este := PackedVector2Array([
		Vector2(-16.5, 0.0),
		Vector2(12.0, 0.0),
		Vector2(12.0, 0.55),
		Vector2(1.5, 4.4),
		Vector2(1.5, 2.2),
		Vector2(-16.5, 0.40),
	])
	_crear_prisma_extrusion(bloque, "CubiertaPartida_Este", perfil_cubierta_este, 36.0,
		Vector3(0.0, h_2p, 0.0), -90.0, _mat_muro_blanco)

	# Claraboya continua mirando al Norte en el salto vertical de la cubierta (Z = +1.5)
	_crear_ventana_corrida(bloque, "Claraboya_MonitorNorte", 31.0, 1.55,
		Vector3(18.0, h_2p + 3.25, 1.46), 180.0, 18)

	# --- Ventanas de la Fachada Norte (6 ventanas arriba + 6 abajo, Z = -16.5) ---
	var x_norte: Array[float] = [4.2, 9.7, 15.2, 20.7, 26.2, 31.7]
	for i in range(x_norte.size()):
		_crear_ventana_individual(bloque, "VentanaNorteEste_P1_%d" % (i + 1), 1.8, 1.5,
			Vector3(x_norte[i], altura_zocalo + altura_piso * 0.54, -16.52), 180.0, true)
		_crear_ventana_individual(bloque, "VentanaNorteEste_P2_%d" % (i + 1), 1.8, 1.7,
			Vector3(x_norte[i], h_p1 + altura_piso * 0.56, -16.52), 180.0, true)

	# --- Ventanas del Auditorio P2 (4 en fachada Sur Z=12.0 + 1 en fachada Este X=36.0) ---
	var x_auditorio: Array[float] = [13.0, 19.5, 26.0, 32.5]
	for i in range(x_auditorio.size()):
		_crear_ventana_individual(bloque, "VentanaAuditorio_Sur_%d" % (i + 1), 2.15, 2.05,
			Vector3(x_auditorio[i], h_p1 + h_p2 * 0.56, 12.03), 0.0, true)

	_crear_ventana_individual(bloque, "VentanaAuditorio_Este", 1.85, 2.05,
		Vector3(36.03, h_p1 + h_p2 * 0.56, 9.2), 90.0, true)


# ==============================================================================
# 4. BRAZO SUROESTE: ACCESO "453 GUILLERMINA URIBE BONE" (X: -17 a +9, Z: +8 a +19.5)
# ==============================================================================
func _construir_bloque_suroeste_453(raiz: Node3D) -> void:
	var bloque := Node3D.new()
	bloque.name = "Bloque_Suroeste_Acceso453"
	raiz.add_child(bloque)
	_set_owner(bloque)

	var h_p1 := altura_zocalo + altura_piso
	var h_p2 := altura_piso + 0.65
	var h_2p := h_p1 + h_p2

	# --- Mitad Norte del brazo (sobresale más al Oeste: X: -17.0 a +9.0, Z: +8.0 a +13.8) ---
	_crear_caja(bloque, "CuerpoNorte_453", Vector3(26.0, h_2p - altura_zocalo, 5.8),
		Vector3(-4.0, altura_zocalo + (h_2p - altura_zocalo) * 0.5, 10.9), _mat_muro_blanco)
	_crear_caja(bloque, "ZocaloNorte_453", Vector3(26.1, altura_zocalo, 5.9),
		Vector3(-4.0, altura_zocalo * 0.5, 10.9), _mat_zocalo_gris, false)

	# --- Mitad Sur del brazo (remetida 1.8 m al Oeste: X: -15.2 a +9.0, Z: +13.8 a +19.5) ---
	# Piso 1 izquierdo cerrado (X: -15.2 a -2.0)
	_crear_caja(bloque, "P1_SurIzquierdo_453", Vector3(13.2, h_p1 - altura_zocalo, 5.7),
		Vector3(-8.6, altura_zocalo + (h_p1 - altura_zocalo) * 0.5, 16.65), _mat_muro_blanco)
	_crear_caja(bloque, "ZocaloSurIzq_453", Vector3(13.3, altura_zocalo, 5.8),
		Vector3(-8.6, altura_zocalo * 0.5, 16.65), _mat_zocalo_gris, false)

	# Piso 1 derecho: pórtico de acceso principal remetido (X: -2.0 a +9.0, fondo en Z = +15.2)
	_crear_caja(bloque, "P1_FondoPortico_453", Vector3(11.0, h_p1, 1.4),
		Vector3(3.5, h_p1 * 0.5, 14.5), _mat_muro_blanco)
	_crear_caja(bloque, "ColumnaEsquina_Portico", Vector3(0.55, h_p1, 0.55),
		Vector3(8.7, h_p1 * 0.5, 19.2), _mat_muro_blanco)
	_crear_ventana_corrida(bloque, "PuertasAccesoPrincipal", 9.6, 2.75,
		Vector3(3.5, 1.55, 15.23), 0.0, 6)
	_crear_caja(bloque, "EscalonesAcceso_453", Vector3(11.0, 0.32, 1.5),
		Vector3(3.5, 0.16, 18.75), _mat_ladrillo)

	# Piso 2 completo sobre toda la mitad Sur (X: -15.2 a +9.0, Z: +13.8 a +19.5)
	_crear_caja(bloque, "P2_SurCompleto_453", Vector3(24.2, h_p2, 5.7),
		Vector3(-3.1, h_p1 + h_p2 * 0.5, 16.65), _mat_muro_blanco)

	# --- Cubierta partida escalonada (coincide con el quiebre del extremo Oeste) ---
	var perfil_techo_norte := PackedVector2Array([
		Vector2(8.0, 0.0),
		Vector2(13.8, 0.0),
		Vector2(13.8, 2.35),
		Vector2(8.0, 0.45),
	])
	_crear_prisma_extrusion(bloque, "Cubierta_453_Norte", perfil_techo_norte, 26.0,
		Vector3(-17.0, h_2p, 0.0), -90.0, _mat_muro_blanco)

	var perfil_techo_sur := PackedVector2Array([
		Vector2(13.8, 0.0),
		Vector2(19.5, 0.0),
		Vector2(19.5, 0.35),
		Vector2(13.8, 2.15),
	])
	_crear_prisma_extrusion(bloque, "Cubierta_453_Sur", perfil_techo_sur, 24.2,
		Vector3(-15.2, h_2p, 0.0), -90.0, _mat_muro_blanco)

	# --- Fachada Sur (Acceso 453, Z = +19.5) ---
	_crear_ventana_corrida(bloque, "VentanaAcceso_P1", 11.4, 1.75,
		Vector3(-8.6, altura_zocalo + altura_piso * 0.52, 19.53), 0.0, 7)
	_crear_ventana_corrida(bloque, "VentanaAcceso_P2", 22.0, 1.8,
		Vector3(-3.1, h_p1 + altura_piso * 0.58, 19.53), 0.0, 13)

	# Letrero oficial "453 GUILLERMINA URIBE BONE"
	var lbl_num := Label3D.new()
	lbl_num.name = "Letrero_453"
	lbl_num.text = "453"
	lbl_num.font_size = 115
	lbl_num.pixel_size = 0.0055
	lbl_num.modulate = Color(0.10, 0.12, 0.16)
	lbl_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl_num.position = Vector3(-1.6, h_p1 + 0.58, 19.56)
	bloque.add_child(lbl_num)
	_set_owner(lbl_num)

	var lbl_nombre := Label3D.new()
	lbl_nombre.name = "Letrero_Nombre"
	lbl_nombre.text = "GUILLERMINA URIBE BONE"
	lbl_nombre.font_size = 42
	lbl_nombre.pixel_size = 0.0052
	lbl_nombre.modulate = Color(0.12, 0.14, 0.18)
	lbl_nombre.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	lbl_nombre.position = Vector3(-1.6, h_p1 + 0.20, 19.56)
	bloque.add_child(lbl_nombre)
	_set_owner(lbl_nombre)

	# --- Fachada Oeste escalonada (hacia el patio, X = -17.0 / -15.2) ---
	# Ventana vertical angosta en el quiebre (cara Sur del escalón)
	_crear_ventana_individual(bloque, "VentanaVertical_Quiebre", 0.55, 2.25,
		Vector3(-15.9, h_p1 + altura_piso * 0.55, 13.83), 0.0, false)
	# Ventanal inferior derecho en el paño remetido (X = -15.2)
	_crear_ventana_individual(bloque, "VentanalInferior_Oeste453", 2.9, 2.2,
		Vector3(-15.23, altura_zocalo + 1.35, 16.4), -90.0, true)

	# --- Fachada Norte del brazo (hacia el patio, Z = +8.0) ---
	_crear_ventana_corrida(bloque, "VentanaPatioSur_P1", 10.5, 2.2,
		Vector3(-10.5, altura_zocalo + altura_piso * 0.55, 7.98), 180.0, 6)
	_crear_ventana_corrida(bloque, "VentanaPatioSur_P2", 10.5, 2.2,
		Vector3(-10.5, h_p1 + altura_piso * 0.55, 7.98), 180.0, 6)


# ==============================================================================
# HELPERS DE GEOMETRÍA MODULAR
# ==============================================================================
func _crear_caja(padre: Node3D, nombre: String, tamano: Vector3, pos: Vector3, mat: Material, con_colision: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nombre
	var box := BoxMesh.new()
	box.size = tamano
	box.material = mat
	mi.mesh = box
	mi.position = pos
	padre.add_child(mi)
	_set_owner(mi)

	if generar_colisiones and con_colision:
		var cuerpo := StaticBody3D.new()
		cuerpo.name = "Colision"
		var forma := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = tamano
		forma.shape = shape
		cuerpo.add_child(forma)
		mi.add_child(cuerpo)
		_set_owner(cuerpo)
		_set_owner(forma)

	return mi


func _crear_prisma_extrusion(padre: Node3D, nombre: String, puntos: PackedVector2Array, profundidad: float, pos: Vector3, rot_y_deg: float, mat: Material) -> CSGPolygon3D:
	var poly := CSGPolygon3D.new()
	poly.name = nombre
	poly.polygon = puntos
	poly.mode = CSGPolygon3D.MODE_DEPTH
	poly.depth = profundidad
	poly.material = mat
	poly.use_collision = generar_colisiones
	poly.position = pos
	poly.rotation_degrees.y = rot_y_deg
	padre.add_child(poly)
	_set_owner(poly)
	return poly


func _crear_ventana_corrida(padre: Node3D, nombre: String, largo: float, alto: float, pos: Vector3, rot_y_deg: float, modulos: int) -> void:
	var grupo := Node3D.new()
	grupo.name = nombre
	grupo.position = pos
	grupo.rotation_degrees.y = rot_y_deg
	padre.add_child(grupo)
	_set_owner(grupo)

	_crear_caja(grupo, "Vidrio", Vector3(largo, alto, 0.08), Vector3.ZERO, _mat_vidrio, false)
	_crear_caja(grupo, "MarcoSup", Vector3(largo + 0.14, 0.12, 0.18), Vector3(0.0, alto * 0.5, 0.03), _mat_marco_gris, false)
	_crear_caja(grupo, "MarcoInf", Vector3(largo + 0.14, 0.12, 0.22), Vector3(0.0, -alto * 0.5, 0.05), _mat_marco_gris, false)
	_crear_caja(grupo, "Travesano", Vector3(largo, 0.06, 0.14), Vector3(0.0, alto * 0.12, 0.02), _mat_marco_gris, false)

	var paso := largo / float(maxi(modulos, 1))
	for i in range(modulos + 1):
		var x_m := (-largo * 0.5) + (float(i) * paso)
		var grosor := 0.11 if (i == 0 or i == modulos) else 0.07
		_crear_caja(grupo, "Paral_%d" % i, Vector3(grosor, alto, 0.16), Vector3(x_m, 0.0, 0.03), _mat_marco_gris, false)


func _crear_ventana_individual(padre: Node3D, nombre: String, ancho: float, alto: float, pos: Vector3, rot_y_deg: float, con_reja: bool = false) -> void:
	var grupo := Node3D.new()
	grupo.name = nombre
	grupo.position = pos
	grupo.rotation_degrees.y = rot_y_deg
	padre.add_child(grupo)
	_set_owner(grupo)

	_crear_caja(grupo, "Vidrio", Vector3(ancho, alto, 0.08), Vector3.ZERO, _mat_vidrio, false)
	_crear_caja(grupo, "MarcoSup", Vector3(ancho + 0.14, 0.11, 0.18), Vector3(0.0, alto * 0.5, 0.03), _mat_marco_gris, false)
	_crear_caja(grupo, "MarcoInf", Vector3(ancho + 0.18, 0.12, 0.24), Vector3(0.0, -alto * 0.5, 0.06), _mat_marco_gris, false)
	_crear_caja(grupo, "MarcoIzq", Vector3(0.11, alto, 0.18), Vector3(-ancho * 0.5, 0.0, 0.03), _mat_marco_gris, false)
	_crear_caja(grupo, "MarcoDer", Vector3(0.11, alto, 0.18), Vector3(ancho * 0.5, 0.0, 0.03), _mat_marco_gris, false)

	if con_reja:
		for b in range(1, 4):
			var xb := (-ancho * 0.5) + (ancho * float(b) / 4.0)
			_crear_caja(grupo, "RejaV_%d" % b, Vector3(0.03, alto, 0.04), Vector3(xb, 0.0, 0.09), _mat_oscuro, false)
