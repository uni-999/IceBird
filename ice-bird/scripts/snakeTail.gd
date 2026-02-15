extends Node3D

# --- Настройки ---
@export var snake_length: int = 3 : set = set_snake_length

# Сцены
@export var body_segment_scene: PackedScene 
@export var tail_segment_scene: PackedScene 

# Расстояния
@export var head_spacing: float = 0.6
@export var body_spacing: float = 1.0
@export var tail_spacing: float = 0.8

@export var head_node: Node3D 

var tail_segments = []
var path_history = []
var record_distance = 0.05

func _ready():
	if head_node == null:
		var parent = get_parent()
		if parent.has_node("SMesh"):
			head_node = parent.get_node("SMesh")
			
	
	rebuild_tail()


func set_snake_length(value):
	snake_length = value
	if is_inside_tree():
		rebuild_tail()

func rebuild_tail():
	for seg in tail_segments:
		seg.queue_free()
	tail_segments.clear()
	
	if body_segment_scene == null or tail_segment_scene == null:
		return
	
	for i in range(snake_length):
		var instance
		if i == snake_length - 1:
			instance = tail_segment_scene.instantiate()
		else:
			instance = body_segment_scene.instantiate()
			
		add_child(instance)
		
		if head_node:
			instance.global_position = head_node.global_position
		
		tail_segments.append(instance)

# Используем _physics_process для работы с физикой
func _physics_process(_delta):
	if head_node == null:
		return
		
	update_path_history()
	move_tail()

func update_path_history():
	var current_pos = head_node.global_position
	
	if path_history.is_empty() or current_pos.distance_to(path_history.back()) > record_distance:
		path_history.append(current_pos)
		
	if path_history.size() > 500:
		path_history.pop_front()

func move_tail():
	if tail_segments.is_empty():
		return
		
	# Движение первого сегмента
	move_segment(tail_segments[0], head_node.global_position, head_node.global_basis.z, head_spacing)
	
	# Движение остальных
	for i in range(1, tail_segments.size()):
		var current_seg = tail_segments[i]
		var prev_seg = tail_segments[i-1]
		var spacing = body_spacing
		
		if i == tail_segments.size() - 1:
			spacing = tail_spacing
			
		move_segment(current_seg, prev_seg.global_position, prev_seg.global_basis.z, spacing)

func move_segment(segment_node, target_pos, target_back_dir, spacing):
	var desired_pos = target_pos + (target_back_dir * spacing)
	
	# === НОВАЯ ЛОГИКА ДЛЯ ФИЗИКИ ===
	
	# Проверяем, является ли узел CharacterBody3D
	if segment_node is CharacterBody3D:
		# Вычисляем направление движения
		var direction = (desired_pos - segment_node.global_position)
		
		# Вычисляем скорость. 
		# distance * 10.0 означает: чем дальше цель, тем быстрее движемся.
		# Если нужно чтобы змея двигалась с постоянной скоростью головы, 
		# можно передавать скорость головы в этот скрипт, но этот способ проще.
		var velocity = direction * 10.0 
		
		# Применяем скорость
		segment_node.velocity = velocity
		
		# Боготовская функция столкновений. 
		# Она сама остановит сегмент, если он врежется в стену.
		segment_node.move_and_slide()
		
		# Поворот (только если есть движение, чтобы не дергался)
		if direction.length() > 0.1:
			segment_node.look_at(target_pos)
	else:
		# Старый метод (если вдруг узел не CharacterBody3D)
		segment_node.global_position = segment_node.global_position.lerp(desired_pos, 0.2)
		segment_node.look_at(target_pos)


func _on_snake_boost() -> void:
	snake_length -= 1


func _on_snake_apple() -> void:
	snake_length += 1
