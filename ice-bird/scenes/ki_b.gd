extends Area3D

@export var finish: Node
func _on_body_entered(body):
	print("lap detected!11111")
	if body.is_in_group("snake"):
		get_tree().change_scene_to_file("res://scenes/track.tscn")
