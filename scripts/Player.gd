extends CharacterBody3D

var snap_vector : Vector3 = Vector3.DOWN
var speed : float

@export_group("Movement variables")
@export var walk_speed : float = 2.0
@export var run_speed : float = 5
@export var jump_strength : float = 6
@export var gravity : float = 20
@export var sensibilidad : float = 0.002 
@export var min_pitch : float = deg_to_rad(-89.0) 
@export var max_pitch : float = deg_to_rad(89.0)
var rotacionVertical : float = 0  
@export_category("Inventario")
@export var tamano : int = 9
var inventario : Array = [null, null, null, null, null, null, null, null, null]
@export_category("Vida")
@export var vida_maxima : int = 100
@onready var barra_vida = $CanvasLayer/HUD/ContenedorVida/BarraVida
var vida_actual : int = 100
@onready var player_mesh : Node3D = $Mesh
@onready var camera = $Camera3D
@onready var anim_player = $AnimationPlayer 
@onready var rayCast = $Camera3D/RayCast3D
@onready var hotbar =$CanvasLayer/hotBar
@onready var pantalla_game_over: ColorRect = $CanvasLayer/PantallaGameOver
@onready var btn_reintentar: Button = $CanvasLayer/PantallaGameOver/VBoxContainer/BtnReintentar
@onready var btn_menu: Button = $CanvasLayer/PantallaGameOver/VBoxContainer/BtnMenu
@onready var sonido_muerte: AudioStreamPlayer = $SonidoMuerte
var esta_muerto: bool = false
@onready var luzLinterna = $Camera3D/SpotLight3D
var tieneLinterna : bool = false
var linternaEncendida : bool = false
var tiempo : float = 0
var puerta : Node3D = null
func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	rayCast.add_exception(self)
	inventario.resize(tamano)
	inventario.fill(null)
	luzLinterna.visible = false
	if hotbar == null:
		hotbar = find_child("hotBar", true, false)
	print("Hotbar encontrada en player: ", hotbar)
	vida_actual = vida_maxima
	if barra_vida:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual
	if pantalla_game_over:
		pantalla_game_over.visible = false
	if btn_reintentar:
		btn_reintentar.pressed.connect(_al_presionar_reintentar)
	if btn_menu:
		btn_menu.pressed.connect(_al_presionar_menu)
func agregarInventario(nombreItem : String, imagen : Texture2D) -> bool:
	for i in range (inventario.size()):
		if inventario[i] == null:
			inventario[i] = {
				"nombre" = nombreItem,
				"imagen" = imagen
			}
			return true
	return false
func _unhandled_input(event):
	if esta_muerto: return
	if event is InputEventMouseMotion:
		rotate_y(-event.relative.x * sensibilidad)
		rotacionVertical -= event.relative.y * sensibilidad
		rotacionVertical = clamp(rotacionVertical, min_pitch, max_pitch)
		camera.rotation.x = rotacionVertical
		camera.rotation.z = 0

func _physics_process(delta : float):
	if esta_muerto: return
	var input_dir : Vector3 = Vector3.ZERO
	input_dir.x = Input.get_action_strength("derecha") - Input.get_action_strength("izquierda")
	input_dir.z = Input.get_action_strength("abajo") - Input.get_action_strength("arriba")
	
	velocity.y -= gravity * delta
	
	var move_direction := (global_transform.basis * Vector3(input_dir.x, 0, input_dir.z)).normalized()
	
	if Input.is_action_pressed("correr"):
		speed = run_speed
	else:
		speed = walk_speed
	
	velocity.x = move_direction.x * speed
	velocity.z = move_direction.z * speed
	
	var just_landed := is_on_floor() and snap_vector == Vector3.ZERO
	var is_jumping := is_on_floor() and Input.is_action_just_pressed("ui_accept")
	if is_jumping:
		velocity.y = jump_strength
		snap_vector = Vector3.ZERO
	elif just_landed:
		snap_vector = Vector3.DOWN
	
	apply_floor_snap()
	move_and_slide()
	animate()
	interactuarObjeto(delta)
	manejarLinterna()
func interactuarObjeto(delta : float):
	rayCast.force_raycast_update()
	var objeto = null
	if rayCast.is_colliding():
		objeto = rayCast.get_collider()
		if objeto != null:
			if Input.is_action_just_pressed("Interactuar") and objeto.has_method("recogerLinterna"):
				objeto.recogerLinterna(self)
				return
			var puertaValida = objeto and objeto.is_in_group("puertas") and objeto.has_method("interactuar")
			if Input.is_action_just_pressed("Interactuar") and objeto.is_in_group("Items") and objeto.has_method("interactuar"):
				var seGuardo = objeto.interactuar(self)
				if !seGuardo:
					$CanvasLayer/hotBar.mostrarMensajeLleno()
			if Input.is_action_just_pressed("Interactuar") and  puertaValida:
				puerta = objeto
				tiempo = 0
			if Input.is_action_pressed("Interactuar") and puerta != null:
				tiempo += delta
				if tiempo >= 0.25:
					var slotSeleccionado = inventario[hotbar.slotActivo] if hotbar else null
					puerta.interactuar(true, slotSeleccionado, self)
					puerta = null
			if Input.is_action_pressed("Interactuar") and objeto.has_method("interactuar") and objeto.is_in_group("Curativos"):
				objeto.interactuar(self)
			if Input.is_action_just_released("Interactuar"):
				if puerta != null:
					if tiempo < 0.25:
						var slotSeleccionado = inventario[hotbar.slotActivo] if hotbar else null
						puerta.interactuar(false, slotSeleccionado, self)
					puerta = null
					tiempo = 0.0
func manejarLinterna() -> void:
	if Input.is_action_just_pressed("Linterna") and tieneLinterna:
		linternaEncendida = !linternaEncendida
		if luzLinterna:
			luzLinterna.visible = linternaEncendida
func obtenerLinterna() -> void:
	tieneLinterna = true
	linternaEncendida = false
	luzLinterna.visible = false
	mostrarAviso("Recogiste la linterna (Presiona F para encender)")
func consumirItem() -> void:
	if hotbar:
		inventario[hotbar.slotActivo] = null
		hotbar.actualizarSlots()
func animate():
	var velocidad_horizontal = Vector2(velocity.x, velocity.z).length()
	var nueva_animacion = "Idle"
	
	if is_on_floor():
		if velocidad_horizontal > 0.1:
			if speed == run_speed:
				nueva_animacion = "Run"
			else:
				nueva_animacion = "Walk"
	else:
		nueva_animacion = "Air"
	
	if anim_player.current_animation != nueva_animacion:
		anim_player.play(nueva_animacion, 0.2)
func mostrarAviso(texto: String) -> void:
	if hotbar:
		hotbar.mostrarMensaje(texto)
func recibir_dano(cantidad: int, atacante: Node3D = null) -> void:
	if esta_muerto:
		return
	
	vida_actual = clamp(vida_actual - cantidad, 0, vida_maxima)
	if barra_vida:
		barra_vida.value = vida_actual
	
	if vida_actual <= 0:
		_iniciar_secuencia_muerte(atacante)
func curar(cantidad: int) -> void:
	# Evita valores negativos accidentales y limita la vida al máximo permitido
	if cantidad <= 0:
		return
	
	vida_actual = clamp(vida_actual + cantidad, 0, vida_maxima)
	
	# Actualiza visualmente la ProgressBar en pantalla
	if barra_vida:
		barra_vida.value = vida_actual
func aumentar_vida_maxima(extra: int) -> void:
	vida_maxima += extra
	vida_actual = clamp(vida_actual + extra, 0, vida_maxima)
	if barra_vida:
		barra_vida.max_value = vida_maxima
		barra_vida.value = vida_actual
func _iniciar_secuencia_muerte(atacante: Node3D) -> void:
	esta_muerto = true
	velocity = Vector3.ZERO
	if sonido_muerte:
		sonido_muerte.play()
	# 1. Gira la cámara hacia la cara del perseguidor y simula caer al suelo
	if atacante and is_instance_valid(atacante):
		var punto_cara: Vector3 = atacante.global_position + Vector3(0, 1.5, 0)
		var tween := create_tween().set_parallel(true)
		# Apunta la cámara hacia el enemigo en 0.25 segundos
		var transform_objetivo : Transform3D = camera.global_transform.looking_at(punto_cara, Vector3.UP)
		tween.tween_property(camera, "global_transform", transform_objetivo, 0.25)
		# Baja la altura de la cámara (como cayendo de rodillas) e inclínala
		tween.tween_property(camera, "position:y", 0.4, 0.6).set_delay(0.2)
		tween.tween_property(camera, "rotation_degrees:z", 25.0, 0.6).set_delay(0.2)
	
	# 2. Espera 1.2 segundos para que el jugador vea el susto y la caída
	await get_tree().create_timer(1.2).timeout
	
	# 3. Libera el cursor del mouse y muestra la pantalla de Game Over
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if pantalla_game_over:
		pantalla_game_over.visible = true
func _al_presionar_reintentar() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	get_tree().reload_current_scene()
func _al_presionar_menu() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	# Cambia esta ruta por la ruta exacta de tu escena de menú principal:
	get_tree().change_scene_to_file("res://Escenas/Menu_Inicio.tscn")
