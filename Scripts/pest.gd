extends Area2D
# Uma praga: desce balançando. Semente = derrotada (+10). Base/jogador = tira 1 vida.

signal derrotada(posicao: Vector2)
signal chegou_na_base(posicao: Vector2)

const LIMITE_Y := 840.0
const TEXTURAS := [
	preload("res://sprites/pest1.png"),
	preload("res://sprites/pest2.png"),
	preload("res://sprites/pest3.png"),
]
const MULT_VELOCIDADE := [1.0, 1.3, 0.8]
const BALANCO := [30.0, 18.0, 45.0]

var tipo := 0
var velocidade := 100.0
var x_base := 0.0
var tempo := 0.0
var morta := false


func _ready() -> void:
	add_to_group("praga")
	$Sprite2D.texture = TEXTURAS[tipo]
	x_base = position.x
	tempo = randf() * TAU
	area_entered.connect(_ao_colidir)


func _process(delta: float) -> void:
	if morta:
		return
	tempo += delta
	position.y += velocidade * MULT_VELOCIDADE[tipo] * delta
	position.x = x_base + sin(tempo * 2.0) * BALANCO[tipo]
	$Sprite2D.scale = Vector2(3.0, 3.0 + sin(tempo * 14.0) * 0.25)
	if position.y >= LIMITE_Y:
		_chegar()


func _ao_colidir(area) -> void:
	if morta:
		return
	if area.is_in_group("tiro"):
		if area.usado:
			return
		area.usado = true
		area.queue_free()
		morta = true
		derrotada.emit(position)
		queue_free()
	elif area.is_in_group("player"):
		_chegar()


func _chegar() -> void:
	if morta:
		return
	morta = true
	chegou_na_base.emit(position)
	queue_free()
