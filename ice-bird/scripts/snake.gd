extends Area2D

# Exported variables for tuning
@export var base_speed: float = 200.0
@export var min_speed: float = 50.0
@export var max_speed: float = 600.0
@export var brake_deceleration: float = 300.0
@export var friction: float = 200.0          # return to base speed when no brake
@export var boost_speed_increase: float = 200.0   # added to current speed during boost
@export var boost_duration: float = 1.0
@export var steer_strength: float = 4.0
@export var min_steer_factor: float = 0.5
@export var segment_delay_frames: int = 5     # frames between consecutive segments
@export var max_body_segments: int = 9        # total body + tail (head excluded)
@export var body_scene: PackedScene
@export var tail_scene: PackedScene

# Internal variables
var _steer: float = 0.0
var _input_brake: float = 0.0
var _input_boost: bool = false
var _current_speed: float
var _boost_timer: float = 0.0

# Snake segments management
var _segments: Array = []          # ordered list of body/tail nodes (excluding head)
var _history: Array = []            # circular buffer of head transforms: each element {pos: Vector2, rot: float}
var _history_size: int
var _history_index: int = 0

func _ready() -> void:
	_current_speed = base_speed
	# History buffer size: enough for max segments plus a little extra
	_history_size = (max_body_segments + 2) * segment_delay_frames + 10
	_history.resize(_history_size)
	# Fill history with initial head position/rotation (so new segments have data)
	for i in range(_history_size):
		_history[i] = {"pos": global_position, "rot": global_rotation}
	# Create the initial snake: head + 4 bodies + tail
	_create_initial_snake()

func _process(_delta: float) -> void:
	# Read input
	_steer = Input.get_axis("ui_left", "ui_right")
	_input_brake = Input.get_action_strength("ui_down")
	# Boost on press (not hold)
	if Input.is_action_just_pressed("ui_up"):
		_input_boost = true

func _physics_process(delta: float) -> void:
	# Handle boost timer
	if _boost_timer > 0:
		_boost_timer -= delta
		if _boost_timer <= 0:
			_boost_timer = 0
			_current_speed = base_speed   # boost ended, return to base

	# Apply brake or friction to speed
	if _input_brake > 0:
		_current_speed -= brake_deceleration * delta
	else:
		# Gradually return to base speed
		if _current_speed > base_speed:
			_current_speed -= friction * delta
		elif _current_speed < base_speed:
			_current_speed += friction * delta
	_current_speed = clamp(_current_speed, min_speed, max_speed)

	# Handle boost consumption
	if _input_boost:
		_consume_body_for_boost()
	_input_boost = false   # reset

	# Move head
	position += transform.x * _current_speed * delta

	# Apply steering
	apply_rotation(delta)

	# Record current head transform in history (circular buffer)
	_history[_history_index] = {"pos": global_position, "rot": global_rotation}
	_history_index = (_history_index + 1) % _history_size

	# Update all segments positions based on history
	_update_segments()

func apply_rotation(delta: float) -> void:
	var steer_factor = clampf(
		1.0 - pow(_current_speed / max_speed, 2.0),
		min_steer_factor,
		1.0
	) * steer_strength
	rotate(steer_factor * delta * _steer)

# ------------------------------------------------------------------
# Snake segment management
# ------------------------------------------------------------------
func _create_initial_snake() -> void:
	# Create 4 body segments
	for i in range(4):
		_add_segment(body_scene, i)
	# Create tail
	_add_segment(tail_scene, 4)   # index 4 (after 4 bodies)
	# After creation, assign delay frames based on order
	_reassign_delays()

func _add_segment(scene: PackedScene, index: int) -> void:
	var segment = scene.instantiate()
	# Add as child of the same parent as head (to keep world coordinates)
	get_parent().add_child(segment)
	# Insert at the correct position in the array
	_segments.insert(index, segment)
	# Position it initially at the head (or at the previous segment's position)
	if index == 0:
		segment.global_position = global_position
		segment.global_rotation = global_rotation
	else:
		# Place it at the same spot as the segment ahead (index-1) to avoid popping
		segment.global_position = _segments[index-1].global_position
		segment.global_rotation = _segments[index-1].global_rotation

func _remove_segment(index: int) -> void:
	var segment = _segments[index]
	_segments.remove_at(index)
	segment.queue_free()

func _reassign_delays() -> void:
	# Assign delay_frames to each segment based on its position in the array
	for i in range(_segments.size()):
		_segments[i].delay_frames = (i + 1) * segment_delay_frames

func _update_segments() -> void:
	# For each segment, read history from (current_index - delay_frames) modulo size
	for segment in _segments:
		var history_needed = _history_index - segment.delay_frames
		# Ensure positive modulo
		while history_needed < 0:
			history_needed += _history_size
		history_needed %= _history_size
		var entry = _history[history_needed]
		segment.global_position = entry.pos
		segment.global_rotation = entry.rot

func _consume_body_for_boost() -> void:
	# We need at least one body segment (i.e., more than just the tail)
	if _segments.size() <= 1:
		return   # only head and tail, no body to consume
	# Remove the first body (closest to head)
	_remove_segment(0)
	# Reassign delays for remaining segments
	_reassign_delays()
	# Apply boost
	_boost_timer = boost_duration
	_current_speed = min(_current_speed + boost_speed_increase, max_speed)

# ------------------------------------------------------------------
# Growth when eating an apple
# ------------------------------------------------------------------
func grow() -> void:
	# Check if we have reached max body segments (head + max_body_segments total)
	if _segments.size() >= max_body_segments:
		return   # cannot grow further
	# Insert a new body just before the tail
	var insert_index = _segments.size() - 1   # before tail
	_add_segment(body_scene, insert_index)
	# Reassign delays
	_reassign_delays()

# ------------------------------------------------------------------
# Apple collection detection
# ------------------------------------------------------------------
func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("apple"):
		grow()
		area.queue_free()
