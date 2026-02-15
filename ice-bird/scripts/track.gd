extends Node3D


func _ready():
	$fade_transition/AnimationPlayer.play("fade_out_black")
	

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta: float) -> void:
	pass
