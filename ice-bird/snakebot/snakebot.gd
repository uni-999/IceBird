extends RigidBody3D

# --- Настройки Бота ---
@export var checkpoints: Array[NodePath] = []
@export var checkpoint_radius: float = 5.0

# Настройки физики
var sphere_offset = Vector3.DOWN
@export var acceleration = 50.0 
@export var snake_Tail: Node
var steering = 19.0
var turn_speed = 10.0
var turn_stop_limit = 0.75
var body_tilt = 35

var boost_timer = 0.0
var boost_duration = 1.0

var speed_input = 0
var turn_input = 0

signal boost

@onready var snake_mesh = $SMesh
@onready var body_sprite = $SMesh/Sprite3D
@onready var ground_ray = $RayCast3D

@onready var ray_front = $SMesh/RayFront
@onready var ray_left = $SMesh/RayLeft
@onready var ray_right = $SMesh/RayRight

var current_checkpoint_index = 0
var target_position: Vector3

var reverse_timer = 0.0
var is_reversing = false
var reverse_cooldown = 0.0

func _ready():
	if checkpoints.size() > 0:
		var first_cp = get_node(checkpoints[0])
		if first_cp:
			target_position = first_cp.global_position
			
	if snake_Tail:
		snake_Tail.head_node = snake_mesh
		# === ВАЖНО: Соединяем сигнал буста с хвостом в коде ===
		# Это гарантирует, что хвост получит сигнал и уменьшит длину
		if snake_Tail.has_method("_on_snake_boost"):
			self.boost.connect(snake_Tail._on_snake_boost)

func _physics_process(_delta):
	if ground_ray.is_colliding():
		var force_dir = -snake_mesh.global_transform.basis.z
		if is_reversing:
			force_dir = snake_mesh.global_transform.basis.z
		apply_central_force(force_dir * speed_input)

func _process(delta):
	if not ground_ray.is_colliding():
		return
		
	# === 1. ОБНОВЛЕНИЕ ТАЙМЕРОВ (ЭТОГО НЕ ХВАТАЛО) ===
	if boost_timer > 0:
		boost_timer -= delta
	if reverse_timer > 0:
		reverse_timer -= delta
	if reverse_cooldown > 0:
		reverse_cooldown -= delta

	ai_think(delta)
	
	if linear_velocity.length() > turn_stop_limit or is_reversing:
		var new_basis = snake_mesh.global_transform.basis.rotated(snake_mesh.global_transform.basis.y, turn_input)
		snake_mesh.global_transform.basis = snake_mesh.global_transform.basis.slerp(new_basis, turn_speed * delta)
		snake_mesh.global_transform = snake_mesh.global_transform.orthonormalized()
		
		var t = -turn_input * linear_velocity.length() / body_tilt
		body_sprite.rotation.z = lerp(body_sprite.rotation.z, t, 5.0 * delta)
		
		var n = ground_ray.get_collision_normal()
		var xform = align_with_y(snake_mesh.global_transform, n)
		snake_mesh.global_transform = snake_mesh.global_transform.interpolate_with(xform, 10.0 * delta)

func ai_think(_delta):
	
	# Логика заднего хода (разворот)
	if is_reversing:
		speed_input = acceleration * 0.8
		if ray_left.is_colliding():
			turn_input = -deg_to_rad(steering)
		else:
			turn_input = deg_to_rad(steering)
			
		if reverse_timer <= 0:
			is_reversing = false
			reverse_cooldown = 1.0
		return

	# Логика застревания
	if linear_velocity.length() < 1.0 and speed_input > 0 and reverse_cooldown <= 0:
		if ray_front.is_colliding() or (ray_left.is_colliding() and ray_right.is_colliding()):
			is_reversing = true
			reverse_timer = 1.5
			return

	# Определение цели
	speed_input = acceleration
	
	if checkpoints.is_empty():
		turn_input = 0
		return
		
	var current_cp_node = get_node(checkpoints[current_checkpoint_index])
	if not is_instance_valid(current_cp_node):
		return

	var dist_to_target = global_position.distance_to(current_cp_node.global_position)
	
	if dist_to_target < checkpoint_radius:
		current_checkpoint_index = (current_checkpoint_index + 1) % checkpoints.size()
		var next_cp_node = get_node(checkpoints[current_checkpoint_index])
		if is_instance_valid(next_cp_node):
			target_position = next_cp_node.global_position
	else:
		target_position = current_cp_node.global_position

	# Расчет поворота
	var target_dir = (target_position - snake_mesh.global_position)
	var forward = -snake_mesh.global_transform.basis.z
	var cross = forward.cross(target_dir)
	var angle_to_target = atan2(cross.y, forward.dot(target_dir))
	
	var desired_turn = clamp(angle_to_target, -deg_to_rad(steering), deg_to_rad(steering))

	# Уклонение от препятствий
	var front_blocked = ray_front.is_colliding()
	var left_blocked = ray_left.is_colliding()
	var right_blocked = ray_right.is_colliding()
	
	if front_blocked or left_blocked or right_blocked:
		if desired_turn < 0 and right_blocked:
			turn_input = deg_to_rad(steering) 
		elif desired_turn > 0 and left_blocked:
			turn_input = -deg_to_rad(steering)
		elif front_blocked:
			if not left_blocked:
				turn_input = deg_to_rad(steering)
			elif not right_blocked:
				turn_input = -deg_to_rad(steering)
			else:
				speed_input = 0 
		else:
			if left_blocked:
				turn_input = -deg_to_rad(steering) * 0.5
			elif right_blocked:
				turn_input = deg_to_rad(steering) * 0.5
		
		if front_blocked:
			speed_input = acceleration * 0.4
	else:
		turn_input = desired_turn

	# === 2. ЛОГИКА БУСТА (ИСПРАВЛЕНА) ===
	# Проверяем: таймер готов? путь чист? не разворачиваемся? длина > 2?
	if boost_timer <= 0 and not front_blocked and not is_reversing:
		if snake_Tail and snake_Tail.snake_length > 2:
			# Увеличил угол с 0.2 до 0.5 (примерно 28 градусов), чтобы бустовал чаще
			if abs(angle_to_target) < 0.5:
				boost_timer = boost_duration
				emit_signal("boost")
				# Для отладки можно раскомментировать:
				# print("BOT BOOST! Length: ", snake_Tail.snake_length)

func align_with_y(xform, new_y):
	xform.basis.y = new_y
	xform.basis.x = -xform.basis.z.cross(new_y)
	return xform.orthonormalized()
