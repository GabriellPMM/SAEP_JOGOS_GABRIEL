extends Area2D
# A semente lançada pelo espantalho.

const VELOCIDADE := 700.0

var usado := false


func _ready() -> void:
	add_to_group("tiro")


func _process(delta: float) -> void:
	position.y -= VELOCIDADE * delta
	if position.y < -40.0:
		queue_free()
