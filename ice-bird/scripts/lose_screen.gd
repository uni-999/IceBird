extends Node2D


@onready var goback = $Control/SubViewport/goback
@onready var restart = $Control/SubViewport/restart
var button_type = null

func _ready():
	goback.grab_focus()

func _on_goback_pressed() -> void:
	button_type = "goback"
	get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	
func _on_restart_pressed() -> void:
	button_type = "restart"
	get_tree().change_scene_to_file("res://scenes/track.tscn")
