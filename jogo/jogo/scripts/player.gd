extends Area2D
# O espantalho: move com setas/A-D (ou arrastando o dedo/mouse) e atira com ESPAÇO.

signal atirou(posicao: Vector2)

const VELOCIDADE := 400.0
const INTERVALO_TIRO := 0.28
const MARGEM := 32.0

var cooldown := 0.0
var ativo := true


func _ready() -> void:
	add_to_group("player")


func _process(delta: float) -> void:
	if not ativo:
		return

	# --- Movimento ---
	var esquerda := Input.is_action_pressed("ui_left") or Input.is_physical_key_pressed(KEY_A)
	var direita := Input.is_action_pressed("ui_right") or Input.is_physical_key_pressed(KEY_D)
	var direcao := 0.0
	if esquerda:
		direcao -= 1.0
	if direita:
		direcao += 1.0
	position.x += direcao * VELOCIDADE * delta

	# --- Toque / mouse: segue o dedo e atira sozinho ---
	var atirando := Input.is_action_pressed("ui_select") or Input.is_action_pressed("ui_accept")
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var alvo_x := get_global_mouse_position().x
		position.x = move_toward(position.x, alvo_x, VELOCIDADE * 1.8 * delta)
		atirando = true

	position.x = clampf(position.x, MARGEM, 540.0 - MARGEM)

	# --- Tiro ---
	cooldown -= delta
	if atirando and cooldown <= 0.0:
		cooldown = INTERVALO_TIRO
		atirou.emit(global_position + Vector2(0, -34))
		_recuo()


func _recuo() -> void:
	$Sprite2D.scale = Vector2(3.4, 2.6)
	create_tween().tween_property($Sprite2D, "scale", Vector2(3, 3), 0.1)


func piscar() -> void:
	var tw := create_tween()
	for i in 3:
		tw.tween_property($Sprite2D, "modulate", Color(1, 0.3, 0.3), 0.08)
		tw.tween_property($Sprite2D, "modulate", Color.WHITE, 0.08)
