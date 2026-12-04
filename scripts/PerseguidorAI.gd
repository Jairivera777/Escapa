class_name PerseguidorAI
extends CharacterBody3D

@export_category("References")
@export var nav_agent: NavigationAgent3D
@export var player: Node3D
@export var anim_player: AnimationPlayer

@export_category("AI Settings")
@export var move_speed_patrol: float = 2.0
@export var move_speed_investigate: float = 3.2
@export var move_speed_chase: float = 4.6
@export var rotation_speed: float = 10.0
@export var view_distance: float = 12.0
@export var view_angle_degrees: float = 45.0

@export_category("Patrol Waypoints")
@export var patrol_markers: Array[Node3D] = []
@onready var ray_puerta: RayCast3D = $RayPuerta
@export_category("Daño")
@export var dano_ataque: int = 100
@export var rango_ataque: float = 1.4
@export var tiempo_pausa_golpe: float = 2.0
var esta_en_pausa_ataque: bool = false
# Estructuras de datos
var patrol_queue: CircularQueue = CircularQueue.new()
var alert_pq: PriorityQueue = PriorityQueue.new()
var brain_tree: DecisionTree.DTNode = null

var current_alert: PriorityQueue.AlertEvent = null
var current_speed: float = 2.0
var is_chasing: bool = false
var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

func _ready() -> void:
	add_to_group("perseguidor")
	
	if not nav_agent:
		nav_agent = $NavigationAgent3D
	if not anim_player:
		anim_player = $AnimationPlayer
		
	for marker in patrol_markers:
		if marker != null:
			patrol_queue.enqueue(marker)
			
	_construir_arbol_decision()
	
	await get_tree().physics_frame
	await get_tree().physics_frame
	if not patrol_queue.is_empty():
		_advance_patrol()

# --- CONSTRUCCIÓN DEL ÁRBOL BINARIO DE DECISIÓN ---

func _construir_arbol_decision() -> void:
	# 1. Nodos Hoja (Acciones finales)
	var hoja_perseguir = DecisionTree.DTNode.make_action(_accion_perseguir)
	var hoja_perdio_jugador = DecisionTree.DTNode.make_action(_accion_registrar_ultima_pos)
	var hoja_investigar = DecisionTree.DTNode.make_action(_accion_investigar)
	var hoja_patrullar = DecisionTree.DTNode.make_action(_accion_patrullar)
	
	# 2. Subárboles de decisión (de abajo hacia arriba)
	var nodo_hay_alertas = DecisionTree.DTNode.make_decision(
		_cond_tiene_alertas,
		hoja_investigar,
		hoja_patrullar
	)
	
	var nodo_estaba_persiguiendo = DecisionTree.DTNode.make_decision(
		_cond_estaba_persiguiendo,
		hoja_perdio_jugador,
		nodo_hay_alertas
	)
	
	# 3. Nodo Raíz
	brain_tree = DecisionTree.DTNode.make_decision(
		_can_see_player,
		hoja_perseguir,
		nodo_estaba_persiguiendo
	)

func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0
	if esta_en_pausa_ataque:
		velocity.x = 0.0
		velocity.z = 0.0
		move_and_slide()
		return
	# Evaluar el Árbol Binario de Decisión desde la raíz
	if brain_tree != null:
		brain_tree.evaluate()

	# Ejecución del movimiento
	if not nav_agent.is_navigation_finished():
		var next_path_position: Vector3 = nav_agent.get_next_path_position()
		var direction: Vector3 = next_path_position - global_position
		direction.y = 0
		direction = direction.normalized()
		
		velocity.x = direction.x * current_speed
		velocity.z = direction.z * current_speed
		
		if direction.length() > 0.1:
			var target_rotation = atan2(-velocity.x, -velocity.z)
			rotation.y = lerp_angle(rotation.y, target_rotation, rotation_speed * delta)
	else:
		velocity.x = move_toward(velocity.x, 0, current_speed)
		velocity.z = move_toward(velocity.z, 0, current_speed)
	_revisar_puerta_enfrente()
	_verificar_ataque_jugador()
	move_and_slide()
	_update_animations()

# --- CONDICIONES DEL ÁRBOL (Devuelven bool: true = izquierda, false = derecha) ---

func _cond_estaba_persiguiendo() -> bool:
	return is_chasing

func _cond_tiene_alertas() -> bool:
	return current_alert != null or not alert_pq.is_empty()

# --- ACCIONES DE LOS NODOS HOJA ---

func _accion_perseguir() -> void:
	if not is_chasing:
		print("[Árbol -> Hoja Perseguir] ¡Jugador avistado!")
	is_chasing = true
	current_alert = null
	alert_pq.clear()
	current_speed = move_speed_chase
	if player:
		nav_agent.set_target_position(player.global_position)

func _accion_registrar_ultima_pos() -> void:
	print("[Árbol -> Hoja Perdió Vista] Registrando última posición.")
	is_chasing = false
	register_stimulus(player.global_position, 100, "Última posición vista del jugador")
	_accion_investigar()

func _accion_investigar() -> void:
	current_speed = move_speed_investigate
	
	# Si no hay alerta activa o llegó una más urgente en la PriorityQueue
	var top_alert = alert_pq.peek_max()
	if current_alert == null or (top_alert != null and top_alert.priority > current_alert.priority):
		current_alert = alert_pq.extract_max()
		if current_alert != null:
			nav_agent.set_target_position(current_alert.position)
			print("[Árbol -> Hoja Investigar] ", current_alert.description, " (Prioridad: ", current_alert.priority, ")")
		return

	# Si ya llegó al punto del ruido
	if nav_agent.is_navigation_finished():
		print("[Árbol -> Hoja Investigar] Punto revisado.")
		current_alert = null
		if not alert_pq.is_empty():
			_accion_investigar()
		else:
			_advance_patrol()

func _accion_patrullar() -> void:
	current_speed = move_speed_patrol
	if not patrol_queue.is_empty() and nav_agent.is_navigation_finished():
		_advance_patrol()

# --- GESTIÓN DE COLAS Y ESTÍMULOS ---

func _advance_patrol() -> void:
	var next_marker = patrol_queue.get_next_waypoint()
	if next_marker:
		nav_agent.set_target_position(next_marker.global_position)

func register_stimulus(world_position: Vector3, priority: int, description: String = "Ruido") -> void:
	if is_chasing:
		return
	alert_pq.insert(world_position, priority, description)

func desbloquear_nuevos_waypoints(nuevos_markers: Array[Marker3D]) -> void:
	for marker in nuevos_markers:
		if marker != null:
			patrol_queue.enqueue(marker)

# --- VISIÓN Y ANIMACIONES ---

func _can_see_player() -> bool:
	if not player:
		print("FALLO VISIÓN: No asignaste el Player en el Inspector")
		return false
		
	var dist_to_player = global_position.distance_to(player.global_position)
	if dist_to_player > view_distance:
		return false
		
	var direction_to_player = (player.global_position - global_position).normalized()
	var forward_dir = -global_transform.basis.z
	var angle = rad_to_deg(forward_dir.angle_to(direction_to_player))
	
	if angle > view_angle_degrees:
		# Si te pones frente a él y sale esto, el modelo está mirando al revés (+Z)
		return false
		
	var space_state = get_world_3d().direct_space_state
	var query = PhysicsRayQueryParameters3D.create(
		global_position + Vector3(0, 1.2, 0),
		player.global_position + Vector3(0, 1.0, 0)
	)
	query.exclude = [self.get_rid()]
	var result = space_state.intersect_ray(query)
	
	if result:
		if result.collider == player:
			return true
		else:
			print("VISIÓN BLOQUEADA POR: ", result.collider.name)
	return false

func _update_animations() -> void:
	if not anim_player:
		return
	
	var vel_horizontal = Vector2(velocity.x, velocity.z).length()
	var target_anim = "Idle"
	
	if vel_horizontal > 0.15:
		if current_speed == move_speed_patrol:
			target_anim = "Walk"
		else:
			target_anim = "Run"
	
	if anim_player.current_animation != target_anim:
		anim_player.play(target_anim, 0.2)
func _revisar_puerta_enfrente() -> void:
	if ray_puerta and ray_puerta.is_colliding():
		var objeto = ray_puerta.get_collider()
		if objeto == null:
			return
		
		# Busca si el collider o alguno de sus nodos padres tiene el método de abrir puerta
		var nodo_actual: Node = objeto
		while nodo_actual != null:
			if nodo_actual.has_method("abrir_por_perseguidor"):
				nodo_actual.abrir_por_perseguidor()
				break
			nodo_actual = nodo_actual.get_parent()
func _verificar_ataque_jugador() -> void:
	if player == null or esta_en_pausa_ataque:
		return
	
	# Calcula la distancia real al jugador
	var distancia: float = global_position.distance_to(player.global_position)
	
	if distancia <= rango_ataque:
		_ejecutar_golpe()

func _ejecutar_golpe() -> void:
	if not is_inside_tree():
		return
	esta_en_pausa_ataque = true
	velocity.x = 0.0
	velocity.z = 0.0
	
	# Opcional: si tienes animación de ataque o recuperación, reprodúcela aquí
	# if anim_player and anim_player.has_animation("Atacar"):
	#     anim_player.play("Atacar")
	
	# Aplica los 100 puntos de daño al jugador
	if player and is_instance_valid(player) and player.has_method("recibir_dano"):
		player.recibir_dano(dano_ataque, self)
	
	# Espera los 2 segundos quieto antes de volver a perseguir
	await get_tree().create_timer(tiempo_pausa_golpe).timeout
	if is_inside_tree():
		esta_en_pausa_ataque = false
