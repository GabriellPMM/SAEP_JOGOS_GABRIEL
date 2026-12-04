extends Area2D
# Item bônus dourado (girassol): atire nele para pegar.
# Vida < 3 -> recupera 1 vida. Vida cheia -> dobro de pontos (+20).

signal coletado(posicao: Vector2)

const VELOCIDADE := 130.0

var tempo := 0.0
var pego := false


func _ready() -> void:
	area_entered.connect(_ao_colidir)


func _process(delta: float) -> void:
	tempo += delta
	position.y += VELOCIDADE * delta
	var pulso := 3.3 + sin(tempo * 8.0) * 0.35
	$Sprite2D.scale = Vector2(pulso, pulso)
	$Sprite2D.rotation = sin(tempo * 3.0) * 0.2
	if position.y > 900.0:
		queue_free()


func _ao_colidir(area) -> void:
	if pego:
		return
	if area.is_in_group("tiro") and not area.usado:
		area.usado = true
		area.queue_free()
		pego = true
		coletado.emit(position)
		queue_free()
