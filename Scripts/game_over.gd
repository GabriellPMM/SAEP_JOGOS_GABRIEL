extends Control
# TELA DE FIM DE JOGO: motivo (vitória/game over), pontuação final e Jogar Novamente.

const Estrelas := preload("res://scripts/estrelas.gd")
const CENA_JOGO := "res://scenes/game.tscn"
const CENA_MENU := "res://scenes/menu.tscn"


func _ready() -> void:
	add_child(Estrelas.new())

	if Global.venceu:
		add_child(Global.criar_label("VITÓRIA!", 56, Global.COR_VERDE, 130))
		add_child(Global.criar_label("VOCÊ AFASTOU TODAS AS PRAGAS E SALVOU A HORTA!", 16, Global.COR_BRANCO, 230, 460.0, 40.0))
		_sprite("res://sprites/player.png", Vector2(270, 400), 8.0)
	else:
		add_child(Global.criar_label("GAME OVER", 56, Global.COR_VERMELHO, 130))
		add_child(Global.criar_label("AS PRAGAS DEVORARAM A HORTA...", 16, Global.COR_BRANCO, 230, 460.0, 40.0))
		_sprite("res://sprites/pest1.png", Vector2(270, 400), 8.0)

	add_child(Global.criar_label("PONTUAÇÃO FINAL", 16, Global.COR_CINZA, 540))
	add_child(Global.criar_label(str(Global.pontuacao), 44, Global.COR_AMARELO, 575))
	add_child(Global.criar_label("RECORDE: %d" % Global.recorde, 16, Global.COR_CIANO, 650))

	var jogar := Global.criar_botao("JOGAR NOVAMENTE", 20, Vector2(70, 720), Vector2(400, 80))
	jogar.pressed.connect(_jogar_novamente)
	add_child(jogar)
	jogar.grab_focus()

	var menu := Global.criar_botao("MENU", 16, Vector2(170, 825), Vector2(200, 60))
	menu.pressed.connect(_ir_menu)
	add_child(menu)


func _jogar_novamente() -> void:
	get_tree().change_scene_to_file(CENA_JOGO)


func _ir_menu() -> void:
	get_tree().change_scene_to_file(CENA_MENU)


func _sprite(caminho: String, pos: Vector2, escala: float) -> void:
	var s := Sprite2D.new()
	s.texture = load(caminho)
	s.position = pos
	s.scale = Vector2(escala, escala)
	add_child(s)
