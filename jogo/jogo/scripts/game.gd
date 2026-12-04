extends Node2D
# FASE: Defensor da Horta — v3.4
# Tela de etapa redesenhada: painel de fazenda com horta animada,
# abóboras/tomates/milho, insetos voando, espantalho e botões grandes.

const Estrelas := preload("res://scripts/estrelas.gd")
const PRAGA := preload("res://scenes/pest.tscn")
const TIRO := preload("res://scenes/bullet.tscn")
const BONUS := preload("res://scenes/bonus.tscn")

const TEX_CORACAO := preload("res://sprites/heart.png")
const TEX_PLANTA_BASE := preload("res://sprites/plant.png")

const CENA_FIM := "res://scenes/game_over.tscn"
const CENA_MENU := "res://scenes/menu.tscn"
const CENA_VITORIA := "res://scenes/vitoria.tscn"

const ETAPA_INTERMEDIARIA := 15
const META_PRAGAS := 175
const VIDAS_MAX := 3
const CORACOES_MAX := 5
const DURACAO_CORACAO_TEMP := 60.0
const CHANCE_DROP_BOOST := 0.15
const CHANCE_DROP_CORACAO := 0.05
const PONTOS_BONUS := 20
const PONTOS_PRAGA := 10
const TOPO_CHAO := 880.0
const ALTURA_ESCUDO := TOPO_CHAO - 60.0

const X_CORACOES := 488.0
const ESPACO_CORACAO := 44.0

const FAIXA_2_HITS := 40
const FAIXA_3_HITS := 90
const FAIXA_4_HITS := 155

const COR_VERDE_PASTEL := Color(0.62, 1.0, 0.78)

const CAMINHOS_HORTA := [
	"res://sprites/horta/cenoura.png",
	"res://sprites/horta/tomate.png",
	"res://sprites/horta/alface.png",
	"res://sprites/horta/milho.png",
	"res://sprites/horta/girassol.png"
]
const MUS_FASE := "res://audio/fase_horta.ogg"
const MUS_GAMEOVER := "res://audio/gameover.ogg"
const MUS_VITORIA := "res://audio/vitoria.ogg"

var pontos := 0
var vidas := VIDAS_MAX
var derrotadas := 0
var pragas_nascidas := 0
var acabou := false
var pausado := false

var tempo_praga := 1.0
var tempo_bonus := 9.0
var rng := RandomNumberGenerator.new()

var boost_tiro_duplo_tempo := 0.0
var boost_escudo_ativo := false
var boost_clone_tempo := 0.0
var clone_instance = null
var escudo_node = null
var drops: Array = []
var coracoes_temporarios: Array = []

var label_pontos: Label
var label_pragas: Label
var label_boost_status: Label
var icon_tiro_duplo: Node2D
var icon_escudo: Node2D
var icon_clone: Node2D
var coracoes: Array = []
var plantas_horta: Array = []
var overlay_pause: CanvasLayer
var tela_etapa: CanvasLayer = null
var estrelas_node = null


@onready var player = $Player
@onready var tiros = $Tiros
@onready var pragas = $Pragas
@onready var extras = $Extras
@onready var music_player = get_node_or_null("MusicPlayer")


func _ready() -> void:
	rng.randomize()
	Global.pontuacao = 0
	Global.venceu = false

	_tocar_musica(MUS_FASE)

	estrelas_node = Estrelas.new()
	add_child(estrelas_node)
	_criar_chao()
	_criar_hud()
	_criar_overlay_pause()
	_atualizar_hud()

	player.atirou.connect(_ao_atirar)
	_aviso("DEFENDA A HORTA!", Global.COR_AMARELO, 1.6)


# ---------------------------------------------------------------- loop principal
func _process(delta: float) -> void:
	if acabou or pausado:
		return

	tempo_praga -= delta
	if tempo_praga <= 0.0:
		_criar_praga()
		tempo_praga = maxf(0.5, 1.4 - pragas_nascidas * 0.004)

	tempo_bonus -= delta
	if tempo_bonus <= 0.0:
		_criar_bonus()
		tempo_bonus = rng.randf_range(10.0, 16.0)

	if boost_tiro_duplo_tempo > 0.0:
		boost_tiro_duplo_tempo -= delta
		if boost_tiro_duplo_tempo <= 0.0:
			icon_tiro_duplo.modulate.a = 0.3

	if boost_clone_tempo > 0.0:
		boost_clone_tempo -= delta
		if boost_clone_tempo <= 0.0:
			if is_instance_valid(clone_instance):
				clone_instance.queue_free()
			clone_instance = null
			icon_clone.modulate.a = 0.3

	var t := Time.get_ticks_msec() / 1000.0
	for d in drops:
		if not is_instance_valid(d):
			continue
		d.position.y += 70.0 * delta
		d.rotation = sin(t * 2.5 + d.position.x * 0.05) * 0.15
		if d.position.y >= TOPO_CHAO - 30.0:
			_pegar_drop(d)
	drops = drops.filter(func(d): return is_instance_valid(d))

	for planta in plantas_horta:
		if not is_instance_valid(planta):
			continue
		var base: Vector2 = planta.get_meta("base_pos")
		var fase: float = planta.get_meta("fase")
		var amp: float = planta.get_meta("amplitude")
		var vel: float = planta.get_meta("velocidade")
		planta.position.y = base.y + sin(t * vel + fase + base.x * 0.02) * amp
		planta.position.x = base.x + cos(t * vel * 0.7 + fase) * amp * 0.5
		planta.rotation = sin(t * vel * 0.5 + fase) * 0.08


# ---------------------------------------------------------------- pause
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_toggle_pause()


func _criar_overlay_pause() -> void:
	overlay_pause = CanvasLayer.new()
	overlay_pause.layer = 30
	overlay_pause.visible = false
	add_child(overlay_pause)

	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.72)
	fundo.size = Vector2(540, 960)
	overlay_pause.add_child(fundo)

	var titulo := Global.criar_label("PAUSADO", 34, Global.COR_AMARELO, 430)
	overlay_pause.add_child(titulo)

	var dica := Global.criar_label("Pressione ESC para continuar", 16, Global.COR_BRANCO, 490)
	overlay_pause.add_child(dica)


func _toggle_pause() -> void:
	if acabou:
		return
	if tela_etapa != null:
		return
	pausado = !pausado
	overlay_pause.visible = pausado
	_congelar_jogo(pausado)


func _congelar_jogo(congelado: bool) -> void:
	var modo = Node.PROCESS_MODE_DISABLED if congelado else Node.PROCESS_MODE_INHERIT
	for n in [player, tiros, pragas, extras, estrelas_node, escudo_node]:
		if is_instance_valid(n):
			n.process_mode = modo
	if is_instance_valid(clone_instance):
		clone_instance.process_mode = modo


# ---------------------------------------------------------------- criação de objetos
func _criar_praga() -> void:
	pragas_nascidas += 1
	var p = PRAGA.instantiate()
	p.position = Vector2(rng.randf_range(80.0, 460.0), -40.0)
	p.tipo = rng.randi_range(0, 2)
	p.velocidade = rng.randf_range(85.0, 115.0) + pragas_nascidas * 0.6

	if pragas_nascidas <= FAIXA_2_HITS:
		p.vida = 1
	elif pragas_nascidas <= FAIXA_3_HITS:
		p.vida = 2
	elif pragas_nascidas <= FAIXA_4_HITS:
		p.vida = 3
	else:
		p.vida = 4

	p.derrotada.connect(_ao_derrotar_praga)
	p.chegou_na_base.connect(_ao_praga_chegar)
	pragas.add_child(p)


func _criar_bonus() -> void:
	var b = BONUS.instantiate()
	b.position = Vector2(rng.randf_range(80.0, 460.0), -40.0)
	b.coletado.connect(_ao_coletar_bonus)
	extras.add_child(b)


func _ao_atirar(pos: Vector2) -> void:
	var qtd_tiros = 2 if boost_tiro_duplo_tempo > 0.0 else 1
	for i in range(qtd_tiros):
		var t = TIRO.instantiate()
		t.position = pos + Vector2(i * 12.0 - (qtd_tiros - 1) * 6.0, 0)
		t.add_to_group("tiro")
		tiros.add_child(t)
	Global.tocar("tiro")


# ---------------------------------------------------------------- eventos
func _ao_derrotar_praga(pos: Vector2) -> void:
	if acabou:
		return
	derrotadas += 1
	pontos += PONTOS_PRAGA
	_explosao(pos, Global.COR_AMARELO)
	_texto_flutuante("+%d" % PONTOS_PRAGA, pos, Global.COR_AMARELO)
	Global.tocar("acerto")
	_atualizar_hud()

	var sorteio = rng.randf()
	if sorteio < CHANCE_DROP_CORACAO:
		call_deferred("_criar_coracao_drop", pos)
	elif sorteio < CHANCE_DROP_CORACAO + CHANCE_DROP_BOOST:
		call_deferred("_criar_boost_drop", pos)

	if derrotadas == ETAPA_INTERMEDIARIA:
		call_deferred("_mostrar_tela_etapa")
	elif derrotadas >= META_PRAGAS:
		_terminar(true)


func _ao_praga_chegar(pos: Vector2) -> void:
	if acabou:
		return
	if boost_escudo_ativo:
		_ao_derrotar_praga(pos)
		_quebrar_escudo(pos)
		return

	if coracoes_temporarios.size() > 0:
		_consumir_coracao_temporario(pos)
	else:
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
	pontos += PONTOS_BONUS
	_texto_flutuante("+%d" % PONTOS_BONUS, pos, Global.COR_CIANO)
	_explosao(pos, Global.COR_AMARELO)
	Global.tocar("bonus")
	_atualizar_hud()


# ---------------------------------------------------------------- ícones desenhados em código
func _montar_icone_boost(tipo: int) -> Node2D:
	var ic := Node2D.new()
	var cores = [Global.COR_LARANJA, Global.COR_AZUL, Global.COR_ROXO]
	var cor: Color = cores[tipo]

	var glow := ColorRect.new()
	glow.size = Vector2(20, 20)
	glow.position = Vector2(-10, -10)
	glow.rotation_degrees = 45
	glow.color = Color(cor.r, cor.g, cor.b, 0.25)
	ic.add_child(glow)

	match tipo:
		0:
			var caule := ColorRect.new()
			caule.color = Color("4a8f3c")
			caule.size = Vector2(3, 12)
			caule.position = Vector2(-1.5, -5)
			ic.add_child(caule)
			var folha_e := Polygon2D.new()
			folha_e.color = Global.COR_VERDE
			folha_e.polygon = PackedVector2Array([Vector2(0,-3), Vector2(-10,-8), Vector2(-2,-11)])
			ic.add_child(folha_e)
			var folha_d := Polygon2D.new()
			folha_d.color = Global.COR_VERDE
			folha_d.polygon = PackedVector2Array([Vector2(0,-3), Vector2(10,-8), Vector2(2,-11)])
			ic.add_child(folha_d)
			var semente := ColorRect.new()
			semente.color = Global.COR_AMARELO
			semente.size = Vector2(4, 4)
			semente.position = Vector2(-2, -13)
			ic.add_child(semente)
		1:
			var corpo := Polygon2D.new()
			corpo.color = Global.COR_CIANO
			corpo.polygon = PackedVector2Array([
				Vector2(0,-11), Vector2(8,-7), Vector2(7,3),
				Vector2(0,11), Vector2(-7,3), Vector2(-8,-7)
			])
			ic.add_child(corpo)
			var brilho := ColorRect.new()
			brilho.color = Color(1, 1, 1, 0.85)
			brilho.size = Vector2(2, 9)
			brilho.position = Vector2(-1, -7)
			ic.add_child(brilho)
		2:
			_desenhar_espancalho(ic, Vector2(-5, 0), cor)
			_desenhar_espancalho(ic, Vector2(5, 0), Color(cor.r, cor.g, cor.b, 0.55))
	return ic


func _montar_icone_coracao() -> Node2D:
	var ic := Node2D.new()

	var glow := ColorRect.new()
	glow.size = Vector2(22, 22)
	glow.position = Vector2(-11, -11)
	glow.rotation_degrees = 45
	glow.color = Color(1.0, 0.3, 0.4, 0.25)
	ic.add_child(glow)

	var corpo := Polygon2D.new()
	corpo.color = Color(1.0, 0.35, 0.45)
	corpo.polygon = PackedVector2Array([
		Vector2(0, 8), Vector2(-9, 2), Vector2(-9, -4),
		Vector2(-4, -9), Vector2(0, -6), Vector2(4, -9),
		Vector2(9, -4), Vector2(9, 2)
	])
	ic.add_child(corpo)

	var brilho := ColorRect.new()
	brilho.color = Color(1, 1, 1, 0.9)
	brilho.size = Vector2(2, 5)
	brilho.position = Vector2(-3, -6)
	ic.add_child(brilho)

	return ic


func _desenhar_espancalho(pai: Node2D, off: Vector2, cor: Color) -> void:
	var cabeca := ColorRect.new()
	cabeca.color = cor
	cabeca.size = Vector2(6, 6)
	cabeca.position = off + Vector2(-3, -11)
	pai.add_child(cabeca)
	var corpo := ColorRect.new()
	corpo.color = cor
	corpo.size = Vector2(5, 9)
	corpo.position = off + Vector2(-2.5, -5)
	pai.add_child(corpo)
	var bracos := ColorRect.new()
	bracos.color = cor
	bracos.size = Vector2(12, 2)
	bracos.position = off + Vector2(-6, -3)
	pai.add_child(bracos)


func _desenhar_espancalho_grande(pai: Node2D, pos: Vector2) -> void:
	var esp := Node2D.new()
	esp.position = pos
	pai.add_child(esp)

	var sombra := ColorRect.new()
	sombra.color = Color(0, 0, 0, 0.25)
	sombra.size = Vector2(40, 8)
	sombra.position = Vector2(-20, 48)
	esp.add_child(sombra)

	var chapeu := ColorRect.new()
	chapeu.color = Color("8b6f47")
	chapeu.size = Vector2(24, 8)
	chapeu.position = Vector2(-12, -28)
	esp.add_child(chapeu)
	var copa := ColorRect.new()
	copa.color = Color("8b6f47")
	copa.size = Vector2(16, 12)
	copa.position = Vector2(-8, -40)
	esp.add_child(copa)

	var cabeca := ColorRect.new()
	cabeca.color = Color("f4c28a")
	cabeca.size = Vector2(18, 18)
	cabeca.position = Vector2(-9, -20)
	esp.add_child(cabeca)

	var olho_e := ColorRect.new()
	olho_e.color = Color("2a2a2a")
	olho_e.size = Vector2(4, 4)
	olho_e.position = Vector2(-6, -16)
	esp.add_child(olho_e)
	var olho_d := ColorRect.new()
	olho_d.color = Color("2a2a2a")
	olho_d.size = Vector2(4, 4)
	olho_d.position = Vector2(2, -16)
	esp.add_child(olho_d)

	var sorriso := ColorRect.new()
	sorriso.color = Color("2a2a2a")
	sorriso.size = Vector2(10, 2)
	sorriso.position = Vector2(-5, -8)
	esp.add_child(sorriso)

	var corpo := ColorRect.new()
	corpo.color = Color("c0392b")
	corpo.size = Vector2(22, 28)
	corpo.position = Vector2(-11, -2)
	esp.add_child(corpo)
	var x1 := ColorRect.new()
	x1.color = Color("8b2a1f")
	x1.size = Vector2(6, 6)
	x1.position = Vector2(-8, 2)
	esp.add_child(x1)
	var x2 := ColorRect.new()
	x2.color = Color("8b2a1f")
	x2.size = Vector2(6, 6)
	x2.position = Vector2(2, 10)
	esp.add_child(x2)

	var braco_e := ColorRect.new()
	braco_e.color = Color("f4c28a")
	braco_e.size = Vector2(20, 4)
	braco_e.position = Vector2(-30, 4)
	braco_e.rotation_degrees = -15
	esp.add_child(braco_e)
	var braco_d := ColorRect.new()
	braco_d.color = Color("f4c28a")
	braco_d.size = Vector2(20, 4)
	braco_d.position = Vector2(10, 4)
	braco_d.rotation_degrees = 15
	esp.add_child(braco_d)

	var perna_e := ColorRect.new()
	perna_e.color = Color("2c3e50")
	perna_e.size = Vector2(6, 20)
	perna_e.position = Vector2(-8, 26)
	esp.add_child(perna_e)
	var perna_d := ColorRect.new()
	perna_d.color = Color("2c3e50")
	perna_d.size = Vector2(6, 20)
	perna_d.position = Vector2(2, 26)
	esp.add_child(perna_d)

	var tw := esp.create_tween().set_loops()
	tw.tween_property(esp, "rotation", 0.04, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(esp, "rotation", -0.04, 1.2).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


# ---------------------------------------------------------------- decorativos da fazenda
func _desenhar_abobora(pai: Node2D, pos: Vector2, escala := 1.0) -> void:
	var ab := Node2D.new()
	ab.position = pos
	ab.scale = Vector2(escala, escala)
	pai.add_child(ab)

	var corpo := Polygon2D.new()
	corpo.color = Color("e67e22")
	corpo.polygon = PackedVector2Array([
		Vector2(0,12), Vector2(-10,8), Vector2(-12,0), Vector2(-8,-8),
		Vector2(0,-10), Vector2(8,-8), Vector2(12,0), Vector2(10,8)
	])
	ab.add_child(corpo)

	var g1 := ColorRect.new()
	g1.color = Color("b35a10")
	g1.size = Vector2(2, 16)
	g1.position = Vector2(-4, -7)
	ab.add_child(g1)
	var g2 := ColorRect.new()
	g2.color = Color("b35a10")
	g2.size = Vector2(2, 16)
	g2.position = Vector2(2, -7)
	ab.add_child(g2)

	var cabo := ColorRect.new()
	cabo.color = Color("6b4f2a")
	cabo.size = Vector2(4, 6)
	cabo.position = Vector2(-2, -14)
	ab.add_child(cabo)
	var folha := Polygon2D.new()
	folha.color = Color("4a8f3c")
	folha.polygon = PackedVector2Array([Vector2(2,-12), Vector2(10,-16), Vector2(8,-10)])
	ab.add_child(folha)


func _desenhar_tomate(pai: Node2D, pos: Vector2, escala := 1.0) -> void:
	var tm := Node2D.new()
	tm.position = pos
	tm.scale = Vector2(escala, escala)
	pai.add_child(tm)

	var corpo := ColorRect.new()
	corpo.color = Color("e74c3c")
	corpo.size = Vector2(16, 14)
	corpo.position = Vector2(-8, -7)
	tm.add_child(corpo)
	var borda := ColorRect.new()
	borda.color = Color("c0392b")
	borda.size = Vector2(16, 3)
	borda.position = Vector2(-8, 4)
	tm.add_child(borda)

	var folha := Polygon2D.new()
	folha.color = Color("4a8f3c")
	folha.polygon = PackedVector2Array([
		Vector2(0,-7), Vector2(-6,-11), Vector2(-2,-10), Vector2(0,-13),
		Vector2(2,-10), Vector2(6,-11)
	])
	tm.add_child(folha)
	var brilho := ColorRect.new()
	brilho.color = Color(1, 1, 1, 0.5)
	brilho.size = Vector2(3, 3)
	brilho.position = Vector2(-5, -4)
	tm.add_child(brilho)


func _desenhar_milho(pai: Node2D, pos: Vector2, escala := 1.0) -> void:
	var ml := Node2D.new()
	ml.position = pos
	ml.scale = Vector2(escala, escala)
	pai.add_child(ml)

	var espiga := ColorRect.new()
	espiga.color = Color("f1c40f")
	espiga.size = Vector2(10, 22)
	espiga.position = Vector2(-5, -11)
	ml.add_child(espiga)

	for i in 4:
		var graos := ColorRect.new()
		graos.color = Color("d4a017")
		graos.size = Vector2(10, 2)
		graos.position = Vector2(-5, -9 + i * 5)
		ml.add_child(graos)

	var casca_e := Polygon2D.new()
	casca_e.color = Color("7cb342")
	casca_e.polygon = PackedVector2Array([Vector2(-5,-11), Vector2(-12,2), Vector2(-5,8)])
	ml.add_child(casca_e)
	var casca_d := Polygon2D.new()
	casca_d.color = Color("7cb342")
	casca_d.polygon = PackedVector2Array([Vector2(5,-11), Vector2(12,2), Vector2(5,8)])
	ml.add_child(casca_d)
	var topo := ColorRect.new()
	topo.color = Color("7cb342")
	topo.size = Vector2(4, 8)
	topo.position = Vector2(-2, -18)
	ml.add_child(topo)


func _desenhar_joaninha(pai: Node2D, pos: Vector2, escala := 1.0) -> void:
	var j := Node2D.new()
	j.position = pos
	j.scale = Vector2(escala, escala)
	pai.add_child(j)

	var corpo := ColorRect.new()
	corpo.color = Color("e74c3c")
	corpo.size = Vector2(12, 10)
	corpo.position = Vector2(-6, -5)
	j.add_child(corpo)
	var cabeca := ColorRect.new()
	cabeca.color = Color("2a2a2a")
	cabeca.size = Vector2(8, 5)
	cabeca.position = Vector2(-4, -8)
	j.add_child(cabeca)
	var linha := ColorRect.new()
	linha.color = Color("2a2a2a")
	linha.size = Vector2(2, 10)
	linha.position = Vector2(-1, -5)
	j.add_child(linha)
	var p1 := ColorRect.new()
	p1.color = Color("2a2a2a")
	p1.size = Vector2(3, 3)
	p1.position = Vector2(-5, -3)
	j.add_child(p1)
	var p2 := ColorRect.new()
	p2.color = Color("2a2a2a")
	p2.size = Vector2(3, 3)
	p2.position = Vector2(2, 1)
	j.add_child(p2)

	# voo em zigue-zague (dono = j)
	var tw := j.create_tween().set_loops()
	tw.tween_property(j, "position", pos + Vector2(rng.randf_range(-30, 30), rng.randf_range(-25, -10)), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(j, "position", pos + Vector2(rng.randf_range(-30, 30), rng.randf_range(5, 20)), 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(j, "position", pos, 1.0).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _desenhar_borboleta(pai: Node2D, pos: Vector2, cor_asa: Color, escala := 1.0) -> void:
	var b := Node2D.new()
	b.position = pos
	b.scale = Vector2(escala, escala)
	pai.add_child(b)

	var asa_e := Polygon2D.new()
	asa_e.color = cor_asa
	asa_e.polygon = PackedVector2Array([Vector2(0,0), Vector2(-10,-8), Vector2(-8,6)])
	b.add_child(asa_e)
	var asa_d := Polygon2D.new()
	asa_d.color = cor_asa
	asa_d.polygon = PackedVector2Array([Vector2(0,0), Vector2(10,-8), Vector2(8,6)])
	b.add_child(asa_d)
	var corpo := ColorRect.new()
	corpo.color = Color("2a2a2a")
	corpo.size = Vector2(2, 8)
	corpo.position = Vector2(-1, -4)
	b.add_child(corpo)

	# bater asas (dono = asa_e e asa_d)
	var tw := asa_e.create_tween().set_loops()
	tw.tween_property(asa_e, "scale", Vector2(0.3, 1), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(asa_e, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var tw2 := asa_d.create_tween().set_loops()
	tw2.tween_property(asa_d, "scale", Vector2(0.3, 1), 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw2.tween_property(asa_d, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# deriva lenta
	var tw3 := b.create_tween().set_loops()
	tw3.tween_property(b, "position", pos + Vector2(rng.randf_range(-25, 25), rng.randf_range(-20, 15)), 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw3.tween_property(b, "position", pos, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _criar_horta_decorativa(pai: Node2D, y_base: float, largura: float) -> void:
	# canteiro de terra
	var terra := ColorRect.new()
	terra.color = Color("5a3a22")
	terra.size = Vector2(largura, 34)
	terra.position = Vector2(0, y_base)
	pai.add_child(terra)
	var grama := ColorRect.new()
	grama.color = Color("3f9b3f")
	grama.size = Vector2(largura, 6)
	grama.position = Vector2(0, y_base)
	pai.add_child(grama)

	# fileira de mudas animadas (mesma técnica do vento da fase)
	for i in 10:
		var muda := Node2D.new()
		muda.position = Vector2(18.0 + i * (largura - 36.0) / 9.0, y_base - 6)
		pai.add_child(muda)

		var talo := ColorRect.new()
		talo.color = Color("4a8f3c")
		talo.size = Vector2(3, 14)
		talo.position = Vector2(-1.5, -14)
		muda.add_child(talo)
		var fl := Polygon2D.new()
		fl.color = Global.COR_VERDE
		fl.polygon = PackedVector2Array([Vector2(0,-10), Vector2(-8,-13), Vector2(-2,-16)])
		muda.add_child(fl)
		var fr := Polygon2D.new()
		fr.color = Global.COR_VERDE
		fr.polygon = PackedVector2Array([Vector2(0,-10), Vector2(8,-13), Vector2(2,-16)])
		muda.add_child(fr)
		var topo := ColorRect.new()
		topo.color = Color("7cb342")
		topo.size = Vector2(5, 5)
		topo.position = Vector2(-2.5, -19)
		muda.add_child(topo)

		muda.set_meta("base_x", muda.position.x)
		muda.set_meta("fase", rng.randf() * TAU)
		muda.set_meta("vel", rng.randf_range(1.2, 2.0))

	# abóboras, tomates e milho espalhados na terra
	_desenhar_abobora(pai, Vector2(largura * 0.16, y_base + 16), 0.9)
	_desenhar_tomate(pai, Vector2(largura * 0.38, y_base + 18), 0.9)
	_desenhar_milho(pai, Vector2(largura * 0.62, y_base + 12), 0.85)
	_desenhar_abobora(pai, Vector2(largura * 0.84, y_base + 16), 0.75)


# ---------------------------------------------------------------- drops
func _criar_boost_drop(pos: Vector2) -> void:
	var tipo = rng.randi_range(0, 2)

	var drop := Area2D.new()
	drop.position = pos
	drop.collision_mask = -1
	drop.set_meta("tipo", "boost")
	drop.set_meta("subtipo", tipo)
	drop.set_meta("pego", false)

	var ic := _montar_icone_boost(tipo)
	ic.z_index = 3
	drop.add_child(ic)

	var tw := ic.create_tween().set_loops()
	tw.tween_property(ic, "scale", Vector2(1.25, 1.25), 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ic, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 16.0
	col.shape = shape
	drop.add_child(col)

	drop.area_entered.connect(_on_drop_alcanca.bind(drop))
	drop.body_entered.connect(_on_drop_alcanca.bind(drop))
	extras.add_child(drop)
	drops.append(drop)


func _criar_coracao_drop(pos: Vector2) -> void:
	var drop := Area2D.new()
	drop.position = pos
	drop.collision_mask = -1
	drop.set_meta("tipo", "coracao")
	drop.set_meta("subtipo", 0)
	drop.set_meta("pego", false)

	var ic := _montar_icone_coracao()
	ic.z_index = 3
	drop.add_child(ic)

	var tw := ic.create_tween().set_loops()
	tw.tween_property(ic, "scale", Vector2(1.18, 1.18), 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(ic, "scale", Vector2.ONE, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 16.0
	col.shape = shape
	drop.add_child(col)

	drop.area_entered.connect(_on_drop_alcanca.bind(drop))
	drop.body_entered.connect(_on_drop_alcanca.bind(drop))
	extras.add_child(drop)
	drops.append(drop)


func _on_drop_alcanca(algo: Node, drop: Area2D) -> void:
	if algo.is_in_group("tiro"):
		_pegar_drop(drop)


func _pegar_drop(drop: Area2D) -> void:
	if not is_instance_valid(drop) or drop.get_meta("pego"):
		return
	drop.set_meta("pego", true)
	var tipo: String = drop.get_meta("tipo")
	var subtipo: int = drop.get_meta("subtipo")
	var pos: Vector2 = drop.position
	drop.queue_free()

	if tipo == "boost":
		_ao_coletar_boost(subtipo, pos)
	elif tipo == "coracao":
		_ao_coletar_coracao(pos)


# ---------------------------------------------------------------- boosts
func _ao_coletar_boost(tipo: int, pos: Vector2) -> void:
	if acabou:
		return
	match tipo:
		0:
			boost_tiro_duplo_tempo = 8.0
			icon_tiro_duplo.modulate.a = 1.0
			_texto_flutuante("TIRO DUPLO!", pos, Global.COR_LARANJA)
		1:
			boost_escudo_ativo = true
			icon_escudo.modulate.a = 1.0
			_texto_flutuante("ESCUDO!", pos, Global.COR_AZUL)
			call_deferred("_criar_escudo")
		2:
			boost_clone_tempo = 6.0
			icon_clone.modulate.a = 1.0
			_texto_flutuante("CLONE!", pos, Global.COR_ROXO)
			call_deferred("_criar_clone")
	Global.tocar("powerup")
	_atualizar_hud()


# ---------------------------------------------------------------- coração drop
func _ao_coletar_coracao(pos: Vector2) -> void:
	if acabou:
		return
	if vidas < VIDAS_MAX:
		vidas += 1
		_texto_flutuante("+1 VIDA", pos, Global.COR_VERDE)
		Global.tocar("bonus")
	else:
		if coracoes.size() < CORACOES_MAX:
			_adicionar_coracao_temporario(pos)
		else:
			_texto_flutuante("VIDAS CHEIAS!", pos, Global.COR_CINZA)
	_atualizar_hud()


# ---------------------------------------------------------------- corações temporários
func _adicionar_coracao_temporario(pos: Vector2) -> void:
	if coracoes.size() >= CORACOES_MAX:
		return

	var hud_camada: CanvasLayer = null
	for child in get_children():
		if child is CanvasLayer and child.layer == 10:
			hud_camada = child
			break
	if hud_camada == null:
		return

	var sprite := Sprite2D.new()
	sprite.texture = TEX_CORACAO
	sprite.scale = Vector2(3, 3)
	sprite.modulate = COR_VERDE_PASTEL
	sprite.z_index = 5
	sprite.set_meta("consumido", false)

	sprite.position = _pos_coracao(coracoes.size())
	hud_camada.add_child(sprite)

	var tw := sprite.create_tween().set_loops()
	tw.tween_property(sprite, "scale", Vector2(3.3, 3.3), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(sprite, "scale", Vector2(3.0, 3.0), 0.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var tw2 := sprite.create_tween().set_loops()
	tw2.tween_property(sprite, "modulate", Color(0.75, 1.0, 0.85), 0.6)
	tw2.tween_property(sprite, "modulate", COR_VERDE_PASTEL, 0.6)

	coracoes.append(sprite)

	var timer := get_tree().create_timer(DURACAO_CORACAO_TEMP)
	timer.timeout.connect(_expirar_coracao_temporario.bind(sprite))

	coracoes_temporarios.append({"sprite": sprite, "timer": timer})

	_texto_flutuante("+1 CORACAO TEMP", pos, COR_VERDE_PASTEL)
	Global.tocar("powerup")


func _consumir_coracao_temporario(pos: Vector2) -> void:
	if coracoes_temporarios.size() == 0:
		return
	var item = coracoes_temporarios[0]
	var sprite: Sprite2D = item["sprite"]

	if is_instance_valid(sprite):
		sprite.set_meta("consumido", true)

	coracoes_temporarios.remove_at(0)
	var idx = coracoes.find(sprite)
	if idx >= 0:
		coracoes.remove_at(idx)

	if is_instance_valid(sprite):
		var tw := sprite.create_tween()
		tw.tween_property(sprite, "modulate", Color(1.0, 0.3, 0.3), 0.1)
		tw.tween_property(sprite, "modulate", Color(1, 1, 1, 0), 0.3)
		tw.tween_property(sprite, "scale", Vector2(1.5, 1.5), 0.3)
		tw.tween_callback(sprite.queue_free)

	_texto_flutuante("CORACAO TEMPORARIO!", pos, COR_VERDE_PASTEL)
	Global.tocar("escudo_break")
	_reposicionar_coracoes()


func _expirar_coracao_temporario(sprite: Sprite2D) -> void:
	if not is_instance_valid(sprite) or sprite.get_meta("consumido", false):
		return

	var idx = coracoes.find(sprite)
	if idx >= 0:
		coracoes.remove_at(idx)

	for i in range(coracoes_temporarios.size() - 1, -1, -1):
		var item = coracoes_temporarios[i]
		if item["sprite"] == sprite:
			coracoes_temporarios.remove_at(i)
			break

	var tw := sprite.create_tween()
	tw.tween_property(sprite, "modulate:a", 0.0, 0.4)
	tw.tween_property(sprite, "scale", Vector2(1.5, 1.5), 0.4)
	tw.tween_callback(sprite.queue_free)

	_reposicionar_coracoes()
	_atualizar_hud()


func _reposicionar_coracoes() -> void:
	for i in range(coracoes.size()):
		var c = coracoes[i]
		if is_instance_valid(c):
			c.position = _pos_coracao(i)


func _pos_coracao(i: int) -> Vector2:
	return Vector2(X_CORACOES - i * ESPACO_CORACAO, 33.0)


# ---------------------------------------------------------------- escudo-barreira
func _criar_escudo() -> void:
	if is_instance_valid(escudo_node):
		escudo_node.queue_free()

	escudo_node = Node2D.new()
	escudo_node.z_index = 2
	add_child(escudo_node)

	var glow := ColorRect.new()
	glow.color = Color(0.44, 0.91, 1.0, 0.12)
	glow.size = Vector2(540, 70)
	glow.position = Vector2(0, ALTURA_ESCUDO - 35)
	escudo_node.add_child(glow)

	var barra := ColorRect.new()
	barra.color = Color(0.44, 0.91, 1.0, 0.6)
	barra.size = Vector2(540, 8)
	barra.position = Vector2(0, ALTURA_ESCUDO - 4)
	escudo_node.add_child(barra)

	var tw := barra.create_tween().set_loops()
	tw.tween_property(barra, "modulate:a", 0.3, 0.5)
	tw.tween_property(barra, "modulate:a", 0.75, 0.5)

	var area := Area2D.new()
	area.collision_mask = -1
	area.position = Vector2(270.0, ALTURA_ESCUDO)
	escudo_node.add_child(area)

	var col := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(540, 60)
	col.shape = rect
	area.add_child(col)

	area.area_entered.connect(_on_escudo_alcanca)


func _on_escudo_alcanca(outra: Node) -> void:
	if acabou or not boost_escudo_ativo:
		return
	if not outra.is_in_group("praga"):
		return
	outra.set("morta", true)
	_ao_derrotar_praga(outra.position)
	_quebrar_escudo(outra.position)
	outra.queue_free()


func _quebrar_escudo(pos: Vector2) -> void:
	boost_escudo_ativo = false
	icon_escudo.modulate.a = 0.3
	_texto_flutuante("ESCUDO QUEBRADO!", pos, Global.COR_CIANO)
	Global.tocar("escudo_break")
	_explosao(Vector2(pos.x, ALTURA_ESCUDO), Global.COR_CIANO)

	if is_instance_valid(escudo_node):
		var alvo: Node = escudo_node
		escudo_node = null
		var tw := create_tween()
		tw.tween_property(alvo, "modulate", Color(3, 3, 3, 1), 0.08)
		tw.tween_property(alvo, "modulate:a", 0.0, 0.3)
		tw.tween_callback(alvo.queue_free)
	_atualizar_hud()


func _criar_clone() -> void:
	if is_instance_valid(clone_instance):
		clone_instance.queue_free()
	var cena = load("res://scenes/player.tscn")
	if cena == null:
		return
	clone_instance = cena.instantiate()
	clone_instance.position = player.position + Vector2(40, 0)
	clone_instance.scale.x *= -1
	clone_instance.z_index = -1
	add_child(clone_instance)
	if clone_instance.has_signal("atirou"):
		clone_instance.atirou.connect(_ao_atirar_clone)


func _ao_atirar_clone(pos: Vector2) -> void:
	var t = TIRO.instantiate()
	t.position = pos
	t.add_to_group("tiro")
	tiros.add_child(t)


# ---------------------------------------------------------------- tela intermediária de etapa
func _mostrar_tela_etapa() -> void:
	pausado = true
	_congelar_jogo(true)

	tela_etapa = CanvasLayer.new()
	tela_etapa.layer = 25
	tela_etapa.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(tela_etapa)

	# escurece o jogo atrás
	var dark := ColorRect.new()
	dark.color = Color(0.02, 0.03, 0.08, 0.78)
	dark.size = Vector2(540, 960)
	tela_etapa.add_child(dark)

	# painel central (céu de fazenda em degradê falso com 2 faixas)
	var px := 30.0
	var pw := 480.0
	var py := 150.0
	var ph := 660.0

	var painel := ColorRect.new()
	painel.color = Color("1b2a4a")
	painel.size = Vector2(pw, ph)
	painel.position = Vector2(px, py)
	tela_etapa.add_child(painel)

	# céu (faixa superior clara)
	var ceu := ColorRect.new()
	ceu.color = Color("2e4a7a")
	ceu.size = Vector2(pw, 300)
	ceu.position = Vector2(px, py)
	tela_etapa.add_child(ceu)

	# sol
	var sol := ColorRect.new()
	sol.color = Color("ffd23f")
	sol.size = Vector2(26, 26)
	sol.position = Vector2(px + pw - 60, py + 26)
	sol.rotation_degrees = 45
	tela_etapa.add_child(sol)

	# nuvens simples
	for i in 2:
		var nuvem := ColorRect.new()
		nuvem.color = Color(1, 1, 1, 0.7)
		nuvem.size = Vector2(46, 12)
		nuvem.position = Vector2(px + 60 + i * 190, py + 50 + i * 34)
		tela_etapa.add_child(nuvem)
		var n2 := ColorRect.new()
		n2.color = Color(1, 1, 1, 0.7)
		n2.size = Vector2(24, 10)
		n2.position = Vector2(px + 70 + i * 190, py + 42 + i * 34)
		tela_etapa.add_child(n2)

	# cercas de madeira nas laterais
	for i in 3:
		var poste_e := ColorRect.new()
		poste_e.color = Color("8b6f47")
		poste_e.size = Vector2(6, 46)
		poste_e.position = Vector2(px + 10, py + 330 + i * 60)
		tela_etapa.add_child(poste_e)
		var poste_d := ColorRect.new()
		poste_d.color = Color("8b6f47")
		poste_d.size = Vector2(6, 46)
		poste_d.position = Vector2(px + pw - 16, py + 330 + i * 60)
		tela_etapa.add_child(poste_d)
		var travessa := ColorRect.new()
		travessa.color = Color("6b4f2a")
		travessa.size = Vector2(6, 3)
		travessa.position = Vector2(px + 10, py + 350 + i * 60)
		tela_etapa.add_child(travessa)
		var travessa2 := ColorRect.new()
		travessa2.color = Color("6b4f2a")
		travessa2.size = Vector2(6, 3)
		travessa2.position = Vector2(px + pw - 16, py + 350 + i * 60)
		tela_etapa.add_child(travessa2)

	# moldura do painel (madeira)
	var borda_t := ColorRect.new()
	borda_t.color = Color("8b6f47")
	borda_t.size = Vector2(pw + 16, 10)
	borda_t.position = Vector2(px - 8, py - 8)
	tela_etapa.add_child(borda_t)
	var borda_b := ColorRect.new()
	borda_b.color = Color("8b6f47")
	borda_b.size = Vector2(pw + 16, 10)
	borda_b.position = Vector2(px - 8, py + ph - 2)
	tela_etapa.add_child(borda_b)
	var borda_l := ColorRect.new()
	borda_l.color = Color("6b4f2a")
	borda_l.size = Vector2(10, ph + 16)
	borda_l.position = Vector2(px - 8, py - 8)
	tela_etapa.add_child(borda_l)
	var borda_r := ColorRect.new()
	borda_r.color = Color("6b4f2a")
	borda_r.size = Vector2(10, ph + 16)
	borda_r.position = Vector2(px + pw - 2, py - 8)
	tela_etapa.add_child(borda_r)

	# container Node2D para os elementos desenhados
	var container := Node2D.new()
	tela_etapa.add_child(container)

	# horta decorativa na base do painel
	_criar_horta_decorativa(container, py + ph - 44, pw)

	# espantalho grande
	_desenhar_espancalho_grande(container, Vector2(px + 88, py + ph - 70))

	# vegetais decorativos nas laterais superiores
	_desenhar_abobora(container, Vector2(px + 40, py + 120), 0.8)
	_desenhar_tomate(container, Vector2(px + pw - 44, py + 118), 0.9)
	_desenhar_milho(container, Vector2(px + 36, py + 210), 0.8)
	_desenhar_tomate(container, Vector2(px + pw - 40, py + 205), 0.7)

	# insetos voando
	_desenhar_joaninha(container, Vector2(px + 170, py + 150), 0.9)
	_desenhar_borboleta(container, Vector2(px + 320, py + 170), Color("ff7eb9"), 0.9)
	_desenhar_borboleta(container, Vector2(px + 240, py + 90), Color("6fe7ff"), 0.8)

	# textos (centralizados no painel)
	var centro := px + pw / 2.0

	var titulo := Global.criar_label("ETAPA 1 CONCLUÍDA!", 30, Global.COR_AMARELO, py + 24, pw, px)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tela_etapa.add_child(titulo)

	var sub := Global.criar_label("Parabéns, defensor da horta!", 18, Global.COR_BRANCO, py + 66, pw, px)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tela_etapa.add_child(sub)

	var sub2 := Global.criar_label("Você derrotou as 15 primeiras pragas.", 14, Global.COR_VERDE_PASTEL, py + 96, pw, px)
	sub2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tela_etapa.add_child(sub2)

	var sub3 := Global.criar_label("A próxima etapa: 175 pragas!", 14, Global.COR_CIANO, py + 120, pw, px)
	sub3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tela_etapa.add_child(sub3)

	# botões grandes
	var btn_avancar := Global.criar_botao("AVANÇAR", 22, Vector2(centro - 130, py + ph - 190), Vector2(260, 62))
	btn_avancar.pressed.connect(_ao_avancar)
	tela_etapa.add_child(btn_avancar)

	var btn_sair := Global.criar_botao("SAIR", 22, Vector2(centro - 130, py + ph - 116), Vector2(260, 56))
	btn_sair.pressed.connect(_ao_sair)
	tela_etapa.add_child(btn_sair)


func _ao_avancar() -> void:
	if is_instance_valid(tela_etapa):
		tela_etapa.queue_free()
	tela_etapa = null
	pausado = false
	_congelar_jogo(false)


func _ao_sair() -> void:
	tela_etapa = null
	get_tree().change_scene_to_file(CENA_MENU)


# ---------------------------------------------------------------- fim de jogo
func _terminar(venceu: bool) -> void:
	acabou = true
	Global.venceu = venceu
	Global.pontuacao = pontos
	Global.recorde = maxi(Global.recorde, pontos)
	player.ativo = false

	pragas.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	tiros.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)
	extras.set_deferred("process_mode", Node.PROCESS_MODE_DISABLED)

	if is_instance_valid(escudo_node):
		escudo_node.queue_free()
		escudo_node = null

	if venceu:
		_tocar_musica(MUS_VITORIA)
		Global.tocar("vitoria")
		_aviso("VITÓRIA!", Global.COR_VERDE, 1.4)
	else:
		_tocar_musica(MUS_GAMEOVER)
		Global.tocar("derrota")
		_aviso("GAME OVER", Global.COR_VERMELHO, 1.4)

	await get_tree().create_timer(2.0).timeout
	var alvo = CENA_VITORIA if venceu and ResourceLoader.exists(CENA_VITORIA) else CENA_FIM
	get_tree().change_scene_to_file(alvo)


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

	for i in 30:
		var t := ColorRect.new()
		t.color = Color("43291a")
		t.size = Vector2(6, 6)
		t.position = Vector2(rng.randi_range(0, 89) * 6, TOPO_CHAO + 18 + rng.randi_range(0, 10) * 6)
		t.z_index = -5
		add_child(t)

	for i in 12:
		var planta := Sprite2D.new()
		planta.texture = _pegar_sprite_horta()
		planta.scale = Vector2(rng.randf_range(2.5, 3.5), rng.randf_range(2.5, 3.5))
		planta.position = Vector2(25.0 + i * 45.0, TOPO_CHAO + rng.randf_range(-5.0, 5.0))
		planta.z_index = -4
		planta.set_meta("base_pos", planta.position)
		planta.set_meta("fase", rng.randf() * TAU)
		planta.set_meta("amplitude", rng.randf_range(1.5, 3.0))
		planta.set_meta("velocidade", rng.randf_range(0.8, 1.2))
		add_child(planta)
		plantas_horta.append(planta)


func _pegar_sprite_horta() -> Texture2D:
	var idx = rng.randi_range(0, CAMINHOS_HORTA.size() - 1)
	var caminho = CAMINHOS_HORTA[idx]
	if ResourceLoader.exists(caminho):
		return load(caminho)
	return TEX_PLANTA_BASE


func _criar_hud() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 10
	camada.name = "CanvasLayerHUD"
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

	label_pragas = Global.criar_label("PRAGAS: 175", 14, Global.COR_BRANCO, 24, 200.0, 185.0, HORIZONTAL_ALIGNMENT_LEFT)
	camada.add_child(label_pragas)

	for i in VIDAS_MAX:
		var c := Sprite2D.new()
		c.texture = TEX_CORACAO
		c.scale = Vector2(3, 3)
		c.position = _pos_coracao(i)
		camada.add_child(c)
		coracoes.append(c)

	icon_tiro_duplo = _criar_icon_boost(0, 24, camada)
	icon_escudo = _criar_icon_boost(1, 52, camada)
	icon_clone = _criar_icon_boost(2, 80, camada)

	label_boost_status = Global.criar_label("", 10, Global.COR_CINZA_CLARO, 24, 300.0, 68.0, HORIZONTAL_ALIGNMENT_LEFT)
	camada.add_child(label_boost_status)


func _criar_icon_boost(tipo: int, x: float, camada: CanvasLayer) -> Node2D:
	var ic := _montar_icone_boost(tipo)
	ic.position = Vector2(x, 50)
	ic.scale = Vector2(0.7, 0.7)
	ic.modulate.a = 0.3
	camada.add_child(ic)
	return ic


func _atualizar_hud() -> void:
	label_pontos.text = "PONTOS: %d" % pontos
	label_pragas.text = "PRAGAS: %d" % maxi(META_PRAGAS - derrotadas, 0)

	var temporarios = _sprites_temporarios()
	for i in coracoes.size():
		var c = coracoes[i]
		if not is_instance_valid(c):
			continue
		if c in temporarios:
			c.modulate = COR_VERDE_PASTEL
		elif i < vidas:
			c.modulate = Color.WHITE
		else:
			c.modulate = Color(0.2, 0.2, 0.3)

	var partes = []
	if boost_tiro_duplo_tempo > 0.0:
		partes.append("TIRO DUPLO %.1fs" % boost_tiro_duplo_tempo)
	if boost_escudo_ativo:
		partes.append("ESCUDO")
	if boost_clone_tempo > 0.0:
		partes.append("CLONE %.1fs" % boost_clone_tempo)
	label_boost_status.text = "  |  ".join(partes)


func _sprites_temporarios() -> Array:
	var arr := []
	for item in coracoes_temporarios:
		if is_instance_valid(item["sprite"]):
			arr.append(item["sprite"])
	return arr


# ---------------------------------------------------------------- áudio
func _tocar_musica(caminho: String) -> void:
	if music_player == null:
		return
	music_player.stop()
	if ResourceLoader.exists(caminho):
		music_player.stream = load(caminho)
		music_player.play()


# ---------------------------------------------------------------- efeitos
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
