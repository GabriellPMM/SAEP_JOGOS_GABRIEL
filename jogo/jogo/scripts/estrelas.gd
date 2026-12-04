extends Node2D
# Fundo de estrelas pixeladas descendo (efeito de movimento vertical).

var estrelas: Array = []
var velocidade := 45.0


func _ready() -> void:
	z_index = -10
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	for i in 70:
		estrelas.append({
			"x": rng.randi_range(0, 179) * 3,
			"y": rng.randf_range(0.0, 960.0),
			"v": rng.randf_range(0.3, 1.0),
			"t": rng.randi_range(1, 2),
		})


func _process(delta: float) -> void:
	for e in estrelas:
		e["y"] += velocidade * e["v"] * delta
		if e["y"] > 960.0:
			e["y"] -= 960.0
	queue_redraw()


func _draw() -> void:
	for e in estrelas:
		var tam: float = 3.0 * e["t"]
		var cor := Color(1, 1, 1, 0.35 + 0.5 * e["v"])
		draw_rect(Rect2(e["x"], floorf(e["y"] / 3.0) * 3.0, tam, tam), cor)
