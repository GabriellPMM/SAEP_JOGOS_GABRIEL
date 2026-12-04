extends Control
# TELA INICIAL: nome, protocolo e botão Jogar.

const Estrelas := preload("res://scripts/estrelas.gd")
const CENA_JOGO := "res://scenes/game.tscn"


func _ready() -> void:
	add_child(Estrelas.new())

	# Título
	add_child(Global.criar_label("DEFENSOR", 52, Global.COR_AMARELO, 90))
	add_child(Global.criar_label("DA HORTA", 52, Global.COR_VERDE, 160))

	# Personagens decorativos
	var heroi := _sprite("res://sprites/player.png", Vector2(270, 370), 8.0)
	_flutuar(heroi, 12.0, 0.7)
	_flutuar(_sprite("res://sprites/pest1.png", Vector2(100, 330), 4.0), 10.0, 0.9)
	_flutuar(_sprite("res://sprites/pest2.png", Vector2(440, 310), 4.0), 14.0, 0.8)
	_flutuar(_sprite("res://sprites/pest3.png", Vector2(430, 430), 3.0), 8.0, 1.0)

	# Identificação obrigatória (nome + protocolo)
	add_child(Global.criar_label("ALUNO", 14, Global.COR_CINZA, 520))
	add_child(Global.criar_label(Global.NOME_ALUNO.to_upper(), 18, Global.COR_BRANCO, 548, 500.0, 20.0))
	add_child(Global.criar_label("PROTOCOLO", 14, Global.COR_CINZA, 636))
	add_child(Global.criar_label(Global.PROTOCOLO, 22, Global.COR_CIANO, 664))

	# Botão Jogar
	var botao := Global.criar_botao("JOGAR", 30, Vector2(120, 740), Vector2(300, 80))
	botao.pressed.connect(_jogar)
	add_child(botao)
	botao.grab_focus()

	var dica := Global.criar_label("SETAS OU A/D: MOVER\nESPAÇO: ATIRAR\n(NO CELULAR: ARRASTE O DEDO)", 12, Global.COR_CINZA, 850)
	add_child(dica)


func _jogar() -> void:
	Global.tocar("bonus")
	get_tree().change_scene_to_file(CENA_JOGO)


func _sprite(caminho: String, pos: Vector2, escala: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load(caminho)
	s.position = pos
	s.scale = Vector2(escala, escala)
	add_child(s)
	return s


func _flutuar(s: Sprite2D, amplitude: float, tempo: float) -> void:
	var tw := create_tween().set_loops()
	tw.tween_property(s, "position:y", s.position.y - amplitude, tempo).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(s, "position:y", s.position.y + amplitude, tempo * 2.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
