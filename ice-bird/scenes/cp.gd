extends Area3D

@export var finish: Node
func _on_body_entered(body):
	print("lap detected!11111")
	if body.is_in_group("snake"):
		print("lap detected!22222")
		# Если у змеи есть функция grow_tail или сигнал apple
		finish.flag = 0
