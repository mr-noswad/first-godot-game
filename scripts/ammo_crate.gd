extends Area2D
signal ammo_picked_up
func _on_area_entered(area: Area2D) -> void:
	LoggerGlobal.info("has entered AMMO")
	if area.is_in_group("player"):
		area.ammo += 10
		area.no_ammo_bool = false
		area.current_ammo_main.emit(area.ammo)
		ammo_picked_up.emit()
		queue_free()
