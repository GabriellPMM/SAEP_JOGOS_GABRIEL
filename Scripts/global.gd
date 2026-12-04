extends Node
# Autoload "Global": dados compartilhados entre as telas + funções de ajuda.

const NOME_ALUNO := "Gabriel Pereira de Melo Mendes"
const PROTOCOLO := "SAEP-JOG-1MP45T"

# Cores principais
const COR_FUNDO := Color("0d1030")
const COR_AMARELO := Color("ffd23f")
const COR_VERDE := Color("5ee06b")
const COR_VERMELHO := Color("ff5d5d")
const COR_CIANO := Color("6fe7ff")
const COR_BRANCO := Color("f4f4ff")
const COR_CINZA := Color("9aa0c8")

# Cores dos boosts
const COR_LARANJA := Color("ff9f43")
const COR_AZUL := Color("4d96ff")
const COR_ROXO := Color("b366ff")
const COR_CINZA_CLARO := Color("c0c8d5")

# >>> NOVO: cor dos corações temporários e da tela de etapa
const COR_VERDE_PASTEL := Color(0.62, 1.0, 0.78)

var pontuacao := 0
var venceu := false
var recorde := 0

var fonte: Font = null
var _sons := {}


func _ready() -> void:
	RenderingServer.set_default_clear_color(COR_FUNDO)
	# Fonte pixelada opcional: baixe "Press Start 2P" e coloque em res://fonts/
	var caminho := "res://fonts/PressStart2P-Regular.ttf"
	if ResourceLoader.exists(caminho):
		fonte = load(caminho)


func tocar(nome: String, volume_db := -8.0) -> void:
	if not _sons.has(nome):
		var caminho := "res://audio/%s.wav" % nome
		if ResourceLoader.exists(caminho):
			_sons[nome] = load(caminho)
		else:
			_sons[nome] = null
	var som = _sons[nome]
	if som == null:
		return
	var p := AudioStreamPlayer.new()
	p.stream = som
	p.volume_db = volume_db
	add_child(p)
	p.finished.connect(p.queue_free)
	p.play()


func criar_label(texto: String, tamanho: int, cor: Color, y: float, largura := 540.0, x := 0.0, alinhamento: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER) -> Label:
	var l := Label.new()
	l.text = texto
	l.position = Vector2(x, y)
	l.size = Vector2(largura, 10)
	l.horizontal_alignment = alinhamento
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", tamanho)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color("0a0a1e"))
	l.add_theme_constant_override("outline_size", int(tamanho / 6.0) + 2)
	if fonte:
		l.add_theme_font_override("font", fonte)
	return l


func criar_botao(texto: String, tamanho: int, posicao: Vector2, dimensao: Vector2) -> Button:
	var b := Button.new()
	b.text = texto
	b.position = posicao
	b.size = dimensao
	var escuro := Color("1a1a3a")
	b.add_theme_font_size_override("font_size", tamanho)
	b.add_theme_color_override("font_color", escuro)
	b.add_theme_color_override("font_hover_color", escuro)
	b.add_theme_color_override("font_pressed_color", escuro)
	b.add_theme_color_override("font_focus_color", escuro)
	if fonte:
		b.add_theme_font_override("font", fonte)
	b.add_theme_stylebox_override("normal", _estilo(COR_AMARELO))
	b.add_theme_stylebox_override("hover", _estilo(Color("fff08a")))
	b.add_theme_stylebox_override("pressed", _estilo(Color("e0a800")))
	b.add_theme_stylebox_override("focus", _estilo(Color("fff08a")))
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b


func _estilo(cor: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_border_width_all(6)
	s.border_color = Color("0a0a1e")
	s.set_content_margin_all(12)
	s.shadow_color = Color(0, 0, 0, 0.5)
	s.shadow_offset = Vector2(0, 6)
	return s
