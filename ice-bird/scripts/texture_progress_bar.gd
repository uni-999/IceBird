extends TextureProgressBar

@export var target_node_path: NodePath  # Path to the moving object
@export var max_speed: float = 100.0    # Maximum speed for the bar
@export var smooth_speed: float = 5.0   # Optional smoothing factor

var target: Node3D
var current_value: float = 0.0

func _ready():
	if target_node_path:
		target = get_node(target_node_path)
	else:
		# Fallback: try to find an autoload or a specific node
		target = get_tree().get_first_node_in_group("snake")  # if you use groups

func _process(delta):
	if not target:
		return
	
	var speed = 0.0
	if target is CharacterBody3D:
		speed = target.velocity.length()
	elif target is RigidBody3D:
		speed = target.linear_velocity.length()
	# Add other types as needed

	# Optional conversion (e.g., to km/h)
	# speed *= 3.6

	# Clamp the speed to the bar's max
	var target_value = clamp(speed, 0.0, max_speed)

	# Smoothly interpolate the bar value for a nicer effect
	current_value = lerp(current_value, target_value, smooth_speed * delta)
	value = current_value

	# If you have a label for numeric display
	if has_node("SpeedLabel"):
		$SpeedLabel.text = "%d km/h" % speed
