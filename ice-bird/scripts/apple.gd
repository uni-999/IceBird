extends Area3D

func _on_body_entered(body):
	print("Apple eaten!")

	if body.is_in_group("snake"):
		# Если у змеи есть функция grow_tail или сигнал apple
		if body.has_node("TailNode"):
			body.get_node("TailNode").snake_length += 3
		queue_free()
