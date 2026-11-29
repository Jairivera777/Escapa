EscapaVideojuego 3D en primera persona de sigilo y escape desarrollado en Godot Engine 4 con GDScript, ambientado en el Edificio 453 (Aulas de Ingeniería "Guillermina Uribe Bone") de la Universidad Nacional de Colombia, Sede Bogotá.Este proyecto fue desarrollado para la asignatura de Estructuras de Datos con el objetivo de aplicar estructuras implementadas desde cero para controlar la inteligencia artificial de un agente perseguidor, la dinámica de sigilo acústico y la gestión del inventario del jugador en tiempo real.Características principalesExploración en primera persona: Recorrido por escenarios modulares del edificio e interacción con puertas, llaves y herramientas mediante RayCast3D.Sigilo acústico conectado a la IA: Las puertas distinguen entre apertura/cierre rápido o lento y emiten alertas reales de ruido al perseguidor (85 abrir rápido, 80 cerrar rápido, 20 abrir/cerrar lento). Además, las puertas bloqueadas requieren tener equipada la llave correspondiente (idLlave).Expansión dinámica de patrullaje: Al abrir puertas que habilitan nuevas zonas (markers_de_esta_zona), se desbloquean y encolan dinámicamente nuevos puntos de patrullaje en la ruta del enemigo.Sistema de inventario rápido (Hotbar): Barra de 9 espacios para recolectar, equipar y consumir ítems (como llaves o la linterna), con navegación circular mediante la rueda del ratón.IA perseguidora gobernada por estructuras de datos propias: Agente autónomo con detección visual (distancia, ángulo y línea de vista mediante raycast) y navegación 3D (NavigationAgent3D) coordinado por un Árbol Binario de Decisión, un Max-Heap y una Cola Circular.Estructuras de datos implementadasEl núcleo académico del proyecto reside en la carpeta scripts/, donde tres estructuras principales implementadas desde cero trabajan de forma integrada para gobernar el comportamiento del perseguidor, complementadas por el sistema de inventario:EstructuraArchivo(s)Aplicación en el juegoComplejidad principalÁrbol Binario de Decisiónscripts/DecisionTree.gdscripts/PerseguidorAI.gd | Actúa como el "cerebro" del perseguidor (brain_tree). Evalúa condiciones booleanas (make_decision) mediante Callable hasta ejecutar una hoja de acción (make_action). | evaluate(): $O(h)$ por tick ($h = 3$, máximo 3 evaluaciones) |
| Cola de Prioridad (Max-Heap Binario) | scripts/PriorityQueue.gd | Prioriza estímulos (AlertEvent) por urgencia (ruidos de puertas y última posición vista del jugador) con desempate determinístico por timestamp e interrupción (preemption) en tiempo constante. | insert (_sift_up): $O(\log n)$extract_max (_sift_down): $O(\log n)$peek_max: $O(1)$ |
| Cola Circular Enlazada | scripts/CircularQueue.gd | Gestiona el recorrido cíclico infinito de los puntos de patrullaje (Marker3D) y permite encolar nuevos waypoints al abrir zonas. Rompe el ciclo (tail.next = null) en clear() para evitar fugas de memoria bajo RefCounted. | enqueue: $O(1)$get_next_waypoint: $O(1)$peek_current: $O(1)$ |
| Arreglo de tamaño fijo + Diccionarios | scripts/Player.gdscripts/hot_bar.gd | Inventario de $k = 9$ ranuras con metadatos ("nombre", "imagen") por objeto y selección cíclica en la barra rápida. | Acceso por slot: $O(1)$Inserción en hueco libre: $O(k)$ |Flujo de decisión de la IA (DecisionTree + PriorityQueue + CircularQueue)En cada ciclo físico (_physics_process), PerseguidorAI.gd evalúa brain_tree.evaluate() desde la raíz hasta una única hoja de acción, con las condiciones ordenadas por prioridad de reacción:                    [¿Ve al jugador? (_can_see_player)]
                        /                         \
                     (Sí)                         (No)
                     /                              \
           [HOJA: Perseguir]          [¿Estaba persiguiendo? (_cond_estaba_persiguiendo)]
                                          /                                   \
                                       (Sí)                                   (No)
                                       /                                        \
                          [HOJA: Registrar última pos.]         [¿Hay alertas? (_cond_tiene_alertas)]
                                (PriorityQueue: 100)               /                           \
                                                                (Sí)                           (No)
                                                                /                                \
                                                      [HOJA: Investigar]                  [HOJA: Patrullar]
                                                       (PriorityQueue)                    (CircularQueue)
Perseguir: Si hay línea de vista directa con el jugador, limpia las alertas acumuladas (alert_pq.clear()), aumenta la velocidad a persecución (4.6) y sigue al jugador.Registrar última posición: Si acaba de perder de vista al jugador, inserta su última posición conocida en la PriorityQueue con prioridad 100 y pasa a investigarla.Investigar: Si existen alertas activas o pendientes en el Max-Heap, se mueve a velocidad intermedia (3.2) y verifica con peek_max() en $O(1)$ si llega un estímulo más urgente para interrumpir su recorrido actual.Patrullar: Si no ve al jugador y no hay alertas pendientes, avanza a velocidad de patrulla (2.0) solicitando el siguiente Marker3D a la CircularQueue en $O(1)$.Estructura del proyectoEscapa-main/
├── Assets/               # Modelos 3D (.glb, .blend), animaciones, texturas, tipografías y audios
├── Escenas/              # Niveles ensamblados, menú de pausa y mobiliario
│   ├── edificio_juego.tscn
│   ├── Edificio completo.tscn
│   ├── piso_1.tscn
│   ├── piso_2.tscn
│   └── pausa.tscn
├── Nodos/                # Escenas modulares reutilizables
│   ├── Objetos/          # Menu_Inicio.tscn, llave.tscn, Linterna.tscn, candado_gris.tscn
│   ├── Personaje/        # player.tscn, perseguidor.tscn, hot_bar.tscn
│   ├── Piso/             # Paredes, suelos, techos y variantes de puertas
│   └── Sitios/           # Módulos armados (Pasillo Auditorios, pasillo_central, salones)
├── scripts/              # Estructuras de datos propias y lógica en GDScript
│   ├── DecisionTree.gd   # Árbol Binario de Decisión (DTNode)
│   ├── PriorityQueue.gd  # Cola de Prioridad (Max-Heap Binario)
│   ├── CircularQueue.gd  # Cola Circular Enlazada
│   ├── PerseguidorAI.gd  # Integración de la IA y navegación 3D
│   ├── puerta_1.gd       # Puertas interactivas, emisión de ruido y desbloqueo de waypoints
│   ├── Player.gd         # Control en primera persona e inventario
│   ├── hot_bar.gd        # Interfaz de barra rápida
│   ├── llave.gd          # Objeto recolectable llave
│   ├── linterna.gd       # Objeto interactivo linterna
│   ├── menu_inicio.gd    # Lógica del menú principal
│   ├── pausa.gd          # Lógica del menú de pausa
│   └── reticula.gd       # Retícula de interacción en pantalla
├── project.godot         # Configuración principal de Godot 4
└── README.md
Requisitos y ejecuciónRequisitosGodot Engine 4.x (renderizador Forward Plus).Cómo ejecutar el proyectoClona o descarga este repositorio en tu equipo:git clone <URL-DEL-REPOSITORIO>
Abre Godot Engine 4 y haz clic en Importar (Import).Selecciona el archivo project.godot dentro de la carpeta Escapa-main/.Ejecuta el proyecto con F5 para iniciar desde el menú principal (Nodos/Objetos/Menu_Inicio.tscn), o prueba directamente una escena de nivel con F6 (por ejemplo, Escenas/edificio_juego.tscn o Nodos/Sitios/Pasillo Auditorios.tscn).
Autores
Jaime Alejandro Rivera Calderon
Manuel Esteban Miranda Avilés
Santiago Lopez murcia
Asignatura: Estructuras de Datos — Universidad Nacional de Colombia, Sede Bogotá.
