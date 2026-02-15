extends ColorRect

# Ссылка на SubViewport, в котором находится ваш игровой контент
@export var sub_viewport: SubViewport

# Экспортируем переменные шейдера для удобной настройки из инспектора
@export var curve_amount: float = 0.0 : set = set_curve
@export var mask_type_index: int = 0 : set = set_mask_type

# Внутренние переменные для математики варпа
var shader_aspect: float = 0.75

func _ready():
	update_aspect()
	
	if sub_viewport == null:
		var parent = get_parent()
		for child in parent.get_children():
			if child is SubViewport:
				sub_viewport = child
				break
	
	material = material.duplicate()
	update_shader_params()

func update_aspect():
	if get_window():
		var size = get_window().size
		# Защита от деления на ноль
		if size.x > 0:
			shader_aspect = float(size.y) / float(size.x)
			material.set_shader_parameter("aspect", shader_aspect)

func _notification(what):
	if what == NOTIFICATION_RESIZED:
		update_aspect()

# --- Обработка ввода ---

func _input(event: InputEvent):
	if not sub_viewport:
		return
		
	# Передаем события клавиатуры и джойстика напрямую
	if event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion:
		sub_viewport.push_input(event)
	
	# Обрабатываем мышь
	elif event is InputEventMouse:
		var new_event = event.duplicate()
		
		var local_pos = get_local_mouse_position()
		
		# ИСПРАВЛЕНИЕ: Явно приводим size к Vector2
		var vp_size = Vector2(sub_viewport.size)
		
		# Проверка на нулевой размер ректа
		var rect_size = get_rect().size
		if rect_size.x == 0 or rect_size.y == 0:
			return

		var uv = local_pos / rect_size
		
		# Применяем обратный варп
		uv = unwarp(uv)
		
		# Преобразуем обратно в пиксели SubViewport
		new_event.position = uv * vp_size
		new_event.global_position = new_event.position
		
		sub_viewport.push_input(new_event)
		
		if get_rect().has_point(local_pos) and event is InputEventMouseButton and event.pressed:
			accept_event()

# Функция обратного варпа
func unwarp(uv: Vector2) -> Vector2:
	var _curve = curve_amount
	if _curve == 0.0:
		return uv

	var centered_uv = uv - Vector2(0.5, 0.5)
	centered_uv.x /= shader_aspect
	
	var dist_sq = centered_uv.dot(centered_uv)
	var warping = dist_sq * _curve
	warping -= _curve * 0.25
	
	var scale = 1.0 - warping
	centered_uv *= scale
	
	centered_uv.x *= shader_aspect
	return centered_uv + Vector2(0.5, 0.5)

# --- Сеттеры ---

func set_curve(value: float):
	curve_amount = value
	if material:
		material.set_shader_parameter("curve", curve_amount)

func set_mask_type(value: int):
	mask_type_index = value
	if material:
		material.set_shader_parameter("mask_type", mask_type_index)

func update_shader_params():
	if material:
		material.set_shader_parameter("curve", curve_amount)
		material.set_shader_parameter("mask_type", mask_type_index)
		material.set_shader_parameter("aspect", shader_aspect)
