extends Node2D
# FASE ÚNICA: Defensor da Horta.
# Regras: derrote 15 pragas para vencer. Cada praga que chega na base tira 1 vida (3 vidas).

const Estrelas := preload("res://scripts/estrelas.gd")
const PRAGA := preload("res://scenes/pest.tscn")
const TIRO := preload("res://scenes/bullet.tscn")
const BONUS := preload("res://scenes/bonus.tscn")
const TEX_CORACAO := preload("res://sprites/heart.png")
const TEX_PLANTA := preload("res://sprites/plant.png")

const CENA_FIM := "res://scenes/game_over.tscn"
const CENA_MENU := "res://scenes/menu.tscn"

const META_PRAGAS := 15
const VIDAS_MAX := 3
const PONTOS_PRAGA := 10
const PONTOS_BONUS := 20  # dobro de pontos
const TOPO_CHAO := 880.0

var pontos := 0
var vidas := VIDAS_MAX
var derrotadas := 0
var acabou := false

var tempo_praga := 1.0
var tempo_bonus := 9.0
var rng := RandomNumberGenerator.new()

var label_pontos: Label
var label_pragas: Label
var coracoes: Array = []

@onready var player = $Player
@onready var tiros = $Tiros
@onready var pragas = $Pragas
@onready var extras = $Extras


func _ready() -> void:
	rng.randomize()
	Global.pontuacao = 0
	Global.venceu = false

	add_child(Estrelas.new())
	_criar_chao()
	_criar_hud()
	_atualizar_hud()

	player.atirou.connect(_ao_atirar)
	_aviso("DEFENDA A HORTA!", Global.COR_AMARELO, 1.6)


# ---------------------------------------------------------------- loop principal
func _process(delta: float) -> void:
	if acabou:
		return

	tempo_praga -= delta
	if tempo_praga <= 0.0:
		_criar_praga()
		# fica mais rápido conforme o jogador avança
		tempo_praga = maxf(0.6, 1.4 - derrotadas * 0.05)

	tempo_bonus -= delta
	if tempo_bonus <= 0.0:
		_criar_bonus()
		tempo_bonus = rng.randf_range(10.0, 16.0)


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_tree().change_scene_to_file(CENA_MENU)


# ---------------------------------------------------------------- criação de objetos
func _criar_praga() -> void:
	var p = PRAGA.instantiate()
	p.position = Vector2(rng.randf_range(80.0, 460.0), -40.0)
	p.tipo = rng.randi_range(0, 2)
	p.velocidade = rng.randf_range(85.0, 115.0) + derrotadas * 4.0
	p.derrotada.connect(_ao_derrotar_praga)
	p.chegou_na_base.connect(_ao_praga_chegar)
	pragas.add_child(p)


func _criar_bonus() -> void:
	var b = BONUS.instantiate()
	b.position = Vector2(rng.randf_range(80.0, 460.0), -40.0)
	b.coletado.connect(_ao_coletar_bonus)
	extras.add_child(b)


func _ao_atirar(pos: Vector2) -> void:
	var t = TIRO.instantiate()
	t.position = pos
	tiros.add_child(t)
	Global.tocar("tiro")


# ---------------------------------------------------------------- eventos de jogo
func _ao_derrotar_praga(pos: Vector2) -> void:
	if acabou:
		return
	derrotadas += 1
	pontos += PONTOS_PRAGA
	_explosao(pos, Global.COR_AMARELO)
	_texto_flutuante("+%d" % PONTOS_PRAGA, pos, Global.COR_AMARELO)
	Global.tocar("acerto")
	_atualizar_hud()
	if derrotadas >= META_PRAGAS:
		_terminar(true)


func _ao_praga_chegar(pos: Vector2) -> void:
	if acabou:
		return
	vidas -= 1
	_explosao(pos, Global.COR_VERMELHO)
	_tremer()
	player.piscar()
	Global.tocar("dano")
	_atualizar_hud()
	if vidas <= 0:
		_terminar(false)


func _ao_coletar_bonus(pos: Vector2) -> void:
	if acabou:
		return
	if vidas < VIDAS_MAX:
		vidas += 1
		_texto_flutuante("+1 VIDA", pos, Global.COR_VERDE)
	else:
		pontos += PONTOS_BONUS
		_texto_flutuante("+%d" % PONTOS_BONUS, pos, Global.COR_CIANO)
	_explosao(pos, Global.COR_AMARELO)
	Global.tocar("bonus")
	_atualizar_hud()


func _terminar(venceu: bool) -> void:
	acabou = true
	Global.venceu = venceu
	Global.pontuacao = pontos
	Global.recorde = maxi(Global.recorde, pontos)
	player.ativo = false
	pragas.process_mode = Node.PROCESS_MODE_DISABLED
	tiros.process_mode = Node.PROCESS_MODE_DISABLED
	extras.process_mode = Node.PROCESS_MODE_DISABLED
	if venceu:
		Global.tocar("vitoria")
		_aviso("VITÓRIA!", Global.COR_VERDE, 1.4)
	else:
		Global.tocar("derrota")
		_aviso("GAME OVER", Global.COR_VERMELHO, 1.4)
	await get_tree().create_timer(1.6).timeout
	get_tree().change_scene_to_file(CENA_FIM)


# ---------------------------------------------------------------- cenário e HUD
func _criar_chao() -> void:
	var chao := ColorRect.new()
	chao.color = Color("5a3a22")
	chao.position = Vector2(0, TOPO_CHAO)
	chao.size = Vector2(540, 960.0 - TOPO_CHAO)
	chao.z_index = -5
	add_child(chao)

	var grama := ColorRect.new()
	grama.color = Color("3f9b3f")
	grama.position = Vector2(0, TOPO_CHAO)
	grama.size = Vector2(540, 9)
	grama.z_index = -5
	add_child(grama)

	# pontinhos de terra
	for i in 30:
		var t := ColorRect.new()
		t.color = Color("43291a")
		t.size = Vector2(6, 6)
		t.position = Vector2(rng.randi_range(0, 89) * 6, TOPO_CHAO + 18 + rng.randi_range(0, 10) * 6)
		t.z_index = -5
		add_child(t)

	# plantas que precisamos proteger (a "base")
	for i in 8:
		var planta := Sprite2D.new()
		planta.texture = TEX_PLANTA
		planta.scale = Vector2(3, 3)
		planta.position = Vector2(34.0 + i * 67.5, TOPO_CHAO + 4)
		planta.z_index = -4
		add_child(planta)


func _criar_hud() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 10
	add_child(camada)

	var barra := ColorRect.new()
	barra.color = Color(0.03, 0.04, 0.12, 0.75)
	barra.size = Vector2(540, 66)
	camada.add_child(barra)

	var linha := ColorRect.new()
	linha.color = Global.COR_AMARELO
	linha.position = Vector2(0, 66)
	linha.size = Vector2(540, 3)
	camada.add_child(linha)

	label_pontos = Global.criar_label("PONTOS: 0", 14, Global.COR_AMARELO, 24, 200.0, 14.0, HORIZONTAL_ALIGNMENT_LEFT)
	camada.add_child(label_pontos)

	label_pragas = Global.criar_label("PRAGAS: 15", 14, Global.COR_BRANCO, 24, 200.0, 185.0, HORIZONTAL_ALIGNMENT_LEFT)
	camada.add_child(label_pragas)

	for i in VIDAS_MAX:
		var c := Sprite2D.new()
		c.texture = TEX_CORACAO
		c.scale = Vector2(3, 3)
		c.position = Vector2(400.0 + i * 44.0, 33.0)
		camada.add_child(c)
		coracoes.append(c)


func _atualizar_hud() -> void:
	label_pontos.text = "PONTOS: %d" % pontos
	label_pragas.text = "PRAGAS: %d" % maxi(META_PRAGAS - derrotadas, 0)
	for i in coracoes.size():
		coracoes[i].modulate = Color.WHITE if i < vidas else Color(0.2, 0.2, 0.3)


# ---------------------------------------------------------------- efeitos visuais
func _aviso(texto: String, cor: Color, duracao: float) -> void:
	var camada := CanvasLayer.new()
	camada.layer = 20
	add_child(camada)
	var l := Global.criar_label(texto, 36, cor, 400)
	camada.add_child(l)
	var tw := create_tween()
	tw.tween_interval(duracao * 0.6)
	tw.tween_property(l, "modulate:a", 0.0, duracao * 0.4)
	tw.tween_callback(camada.queue_free)


func _texto_flutuante(texto: String, pos: Vector2, cor: Color) -> void:
	var l := Global.criar_label(texto, 18, cor, pos.y - 30.0, 140.0, pos.x - 70.0)
	l.z_index = 5
	add_child(l)
	var tw := create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", l.position.y - 60.0, 0.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.chain().tween_callback(l.queue_free)


func _explosao(pos: Vector2, cor: Color) -> void:
	for i in 8:
		var q := ColorRect.new()
		q.size = Vector2(9, 9)
		q.color = cor
		q.position = pos
		q.z_index = 4
		add_child(q)
		var ang := TAU * i / 8.0 + rng.randf() * 0.4
		var destino := pos + Vector2(cos(ang), sin(ang)) * rng.randf_range(40.0, 80.0)
		var tw := create_tween().set_parallel(true)
		tw.tween_property(q, "position", destino, 0.4)
		tw.tween_property(q, "modulate:a", 0.0, 0.4)
		tw.chain().tween_callback(q.queue_free)


func _tremer() -> void:
	var tw := create_tween()
	for i in 4:
		tw.tween_property(self, "position", Vector2(rng.randf_range(-8.0, 8.0), rng.randf_range(-8.0, 8.0)), 0.04)
	tw.tween_property(self, "position", Vector2.ZERO, 0.04)
