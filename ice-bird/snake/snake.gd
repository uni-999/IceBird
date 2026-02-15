extends RigidBody3D

# Настройки физики
var sphere_offset = Vector3.DOWN
@export var acceleration = 50.0 
@export var snake_Tail: Node
var steering = 19.0
var turn_speed = 10.0
var turn_stop_limit = 0.75
var body_tilt = 35
var score: int = 0

var boost_timer = 0.0  # Таймер буста
var boost_duration = 1.0 # Длительность буста в секундах

var speed_input = 0
var turn_input = 0

signal boost


@onready var snake_mesh = $SMesh
@onready var body_sprite = $SMesh/Sprite3D
@onready var ground_ray = $RayCast3D

func _physics_process(_delta):
	# Применяем силу движения
	if ground_ray.is_colliding():
		apply_central_force(-snake_mesh.global_transform.basis.z * speed_input)
		

func _process(delta):
	if not ground_ray.is_colliding():
		return
		
	# 1. Управляем таймером буста
	if boost_timer > 0:
		boost_timer -= delta
	
	# 2. Включаем буст по нажатию
	if Input.is_action_just_pressed("boost"):
		if snake_Tail.snake_length > 1:
			# Логика буста, если сегментов нет
			boost_timer = boost_duration 
			emit_signal("boost")
			
		
	# 3. Логика ввода (базовая скорость)
	if Input.get_axis("brake", "accelerate") <-0.05:
		speed_input = -acceleration + 0.25 * acceleration
	else:
		speed_input = acceleration
	
	# 4. Применяем множитель буста, если таймер активен
	if boost_timer > 0:
		speed_input *= 2.0 # Ускорение в 2 раза (можно изменить)
		
	turn_input = Input.get_axis("steer_right", "steer_left") * deg_to_rad(steering)

	# Поворот машины
	if linear_velocity.length() > turn_stop_limit:
		var new_basis = snake_mesh.global_transform.basis.rotated(snake_mesh.global_transform.basis.y, turn_input)
		snake_mesh.global_transform.basis = snake_mesh.global_transform.basis.slerp(new_basis, turn_speed * delta)
		snake_mesh.global_transform = snake_mesh.global_transform.orthonormalized()
		
		# Наклон
		var t = -turn_input * linear_velocity.length() / body_tilt
		body_sprite.rotation.z = lerp(body_sprite.rotation.z, t, 5.0 * delta)
		
		# Выравнивание по поверхности
		var n = ground_ray.get_collision_normal()
		var xform = align_with_y(snake_mesh.global_transform, n)
		snake_mesh.global_transform = snake_mesh.global_transform.interpolate_with(xform, 10.0 * delta)

func align_with_y(xform, new_y):
	xform.basis.y = new_y
	xform.basis.x = -xform.basis.z.cross(new_y)
	return xform.orthonormalized()
