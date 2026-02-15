extends Node2D

@onready var play = $CenterContainer/MainButtons/play
var button_type = null
	
func _ready():
	$fade_transition/AnimationPlayer.play("fade_out_black")
	play.grab_focus()
	
func _on_play_pressed() -> void:
	button_type = "play"
	$fade_transition.show()
	$fade_transition/fade_timer.start()
	$fade_transition/AnimationPlayer.play("fade_in_black")
	
func _on_quit_pressed() -> void:
	button_type = "quit"
	$fade_transition.show()
	$fade_transition/fade_timer.start()
	$fade_transition/AnimationPlayer.play("fade_in_black")

func _on_settings_pressed() -> void:
	pass # Replace with function body.

func _on_credits_pressed() -> void:
	pass # Replace with function body.


func _on_fade_timer_timeout():
	if button_type == "play" :
		get_tree().change_scene_to_file("res://scenes/track.tscn")
		
	elif button_type == "quit" :
		get_tree().quit()
