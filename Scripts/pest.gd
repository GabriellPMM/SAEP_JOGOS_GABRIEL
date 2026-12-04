extends Area2D
# Uma praga: desce balançando. Precisa de N hits para morrer (vida definida pelo game.gd).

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
var vida := 1  # game.gd sobrescreve para 1/2/3/4
var x_base := 0.0
var tempo := 0.0
var morta := false
var piscando := false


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
		vida -= 1
		if vida <= 0:
			morta = true
			derrotada.emit(position)
			queue_free()
		else:
			_flash_hit()
	elif area.is_in_group("player"):
		_chegar()


func _flash_hit() -> void:
	if piscando:
		return
	piscando = true
	$Sprite2D.modulate = Color(2.5, 0.6, 0.6)
	var tw := create_tween()
	tw.tween_interval(0.08)
	tw.tween_property($Sprite2D, "modulate", Color.WHITE, 0.12)
	tw.tween_callback(_reset_flash)


func _reset_flash() -> void:
	piscando = false
	if is_instance_valid($Sprite2D):
		$Sprite2D.modulate = Color.WHITE


func _chegar() -> void:
	if morta:
		return
	morta = true
	chegou_na_base.emit(position)
	queue_free()
