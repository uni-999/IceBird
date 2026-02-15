extends CanvasLayer

var lap = 0
var flag = 0
var max_laps = 3
var enemlap = 0


func _ready():
	$LapLabel.text = "Круг: %d/%d" % [lap, max_laps]

func _process(_delta):
	if lap == 4: 
		get_tree().change_scene_to_file("res://scenes/win_screen.tscn")
	if enemlap == 4: 
		get_tree().change_scene_to_file("res://scenes/lose_screen.tscn")
	$LapLabel.text = "Круг: %d/%d" % [lap, max_laps]

func complete_lap():
	if flag == 0:
		flag = 1
		lap += 1
	print("✓ КРУГ #%d ЗАВЕРШЁН" % lap)
	
func en_complete_lap():
	enemlap += 1
	print("✓ КРУГ #%d ЗАВЕРШЁН" % lap)
