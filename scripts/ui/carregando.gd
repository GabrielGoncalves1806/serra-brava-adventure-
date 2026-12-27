extends CanvasLayer
class_name Carregando
# A tela de quem espera a ilha ficar pronta: a capa, uma barra que só anda pra frente e uma frase que muda com o que está sendo feito.
# Quem abre é o menu; quem diz em que pé está, e fecha, é quem monta a partida. Fica na raiz, porque a cena troca embaixo dela.

const FICA_S := 2.2     # a mesma parte demorando: muda a frase
const MINIMO_S := 0.9   # e parte que passa voando não pisca frase que ninguém leu
const SOME_S := 0.5
const ENCOSTA := 0.9    # até onde a barra se arrasta sozinha dentro de uma parte
const LOGO := Vector2(584, 130) * 0.8
const SO_NA_PRIMEIRA := "Só na primeira vez depois de instalar"
# parte -> [ícone, frase]; a primeira de cada uma diz o que ela é
const FALAS := {
	"terreno": [["picareta2", "Preparando o terreno..."], ["terra", "Empilhando os morros, bloco por bloco..."], ["calha", "Cavando os rios..."], ["areia", "Peneirando a areia da praia..."],
		["carvao_pedra", "Escondendo o minério bem no fundo..."], ["ui_serra", "Pondo neve no alto da serra..."], ["patinho", "Enchendo o mar. Falta pouco..."]],
	"mata": [["muda_arvore", "Plantando as árvores..."], ["cenoura", "Penteando o capim..."], ["cogumelo", "Espalhando os cogumelos..."], ["cristal", "Pendurando os cristais da caverna..."]],
	"bichos": [["ui_lobo", "Acordando os bichos..."], ["ui_javali", "Pedindo calma pro javali..."], ["ui_coelho", "Contando os coelhos. De novo..."], ["ui_ogro", "Deixando o ogro dormir mais um pouco..."]],
	"partida": [["bau", "Tirando o pó dos baús..."], ["cama", "Arrumando a sua cama..."], ["ui_mapa", "Desenrolando o mapa..."], ["fornalha", "Conferindo a lenha da fornalha..."]],
	"lugares": [["lampiao", "Escorando a mina antiga..."], ["bau", "Escondendo os baús..."], ["ui_porta", "Trancando as portas e sumindo com a chave..."], ["ui_goblin", "Mandando os goblins pros lugares deles..."],
		["ui_mimico", "Pondo dentes num dos baús..."], ["teia", "Esticando as teias..."]],
	"chao": [["bloco_tabua", "Assentando os últimos blocos..."], ["graveto", "Varrendo a entrada..."]],
	"efeitos": [["fogueira", "Acendendo as fogueiras..."], ["espada_ferro", "Afiando as espadas..."], ["tocha", "Testando as faíscas, uma por uma..."], ["ui_dragao", "Aquecendo a garganta do dragão..."],
		["ui_sapo", "Enrolando a língua do sapo..."], ["escudo_ferro", "Polindo o escudo..."]],
}

static var atual: Carregando  # a que está na tela; null = ninguém espera nada
static var arquivo := "user://preparado.txt" if DisplayServer.get_name() != "headless" else ""  # a última versão do jogo que já preparou os efeitos neste aparelho

var quanto := 0.0  # 0..1, o que a barra mostra
var _de := 0.0     # o que já está feito
var _ate := 0.0    # e onde acaba a parte de agora
var _parte := "terreno"
var _falada := ""  # a parte da frase que está na tela
var _ditas: Array = []
var _ha := 0.0
var _abriu := 0.0
var _visto := Time.get_ticks_msec()
var _fechando := false
var _sorte := RandomNumberGenerator.new()  # só dela: o sorteio do jogo não pode sentir que ela existe
var _tela := Control.new()
var _foto: TextureRect
var _escala := 1.0
var _frase := Label.new()
var _icone: Texture2D
var _barra := Control.new()

static func abrir(onde: Node, primeira := false, capa: Capa = null) -> Carregando:
	atual = Carregando.new()
	atual._montar(primeira, capa)
	onde.add_child(atual)
	return atual

# Esta versão ainda vai preparar os efeitos neste aparelho? Onde não há preparo, nunca.
static func primeira_vez(versao := Salvar.do_jogo, precisa := Aquecimento.precisa()) -> bool:
	return precisa and versao != "" and (not FileAccess.file_exists(arquivo) or FileAccess.get_file_as_string(arquivo) != versao)

static func preparou(versao := Salvar.do_jogo) -> void:
	var f := FileAccess.open(arquivo, FileAccess.WRITE) if arquivo != "" and versao != "" else null
	if f != null:
		f.store_string(versao)

# Começou esta parte: o que está feito vai até `de`, e ela termina em `ate` (0..1).
func parte(qual: String, de: float, ate: float) -> void:
	_parte = qual
	_de = clampf(maxf(_de, de), 0.0, 1.0)
	_ate = clampf(maxf(_ate, ate), _de, 1.0)

# A ilha está pronta: a barra enche, a tela some e o jogo já é de quem joga.
func fechar() -> void:
	if _fechando:
		return
	_fechando = true
	quanto = 1.0
	_barra.queue_redraw()
	_tela.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if atual == self:
		atual = null
	var some := create_tween()
	some.tween_property(_tela, "modulate:a", 0.0, SOME_S)
	some.tween_callback(queue_free)

func _exit_tree() -> void:
	if atual == self:
		atual = null

# Pelo relógio: o motor corta o tempo de um quadro comprido em 0,13 s, e aqui eles são quase todos compridos.
func _process(_dt: float) -> void:
	var agora := Time.get_ticks_msec()
	passar((agora - _visto) / 1000.0)
	_visto = agora

func passar(dt: float) -> void:
	_abriu += dt
	_foto.scale = Vector2.ONE * minf(_escala + 0.0012 * _abriu, 1.14)
	if _fechando:
		return
	var atras := _de - quanto > 0.002
	var alvo := _de if atras else lerpf(_de, _ate, ENCOSTA)
	quanto += maxf(0.0, alvo - quanto) * (1.0 - exp(-dt * (9.0 if atras else 0.35)))
	_ha += dt
	if _ha >= FICA_S or (_parte != _falada and _ha >= MINIMO_S):
		_falar()
	_barra.queue_redraw()

func _falar() -> void:
	_ha = 0.0
	if _falada != _parte:
		_falada = _parte
		_ditas.clear()
	var lista: Array = FALAS[_parte]
	if _ditas.size() == lista.size():
		_ditas = [_ditas.back()]  # de novo, sem repetir a que acabou de sair
	var livres := range(lista.size()).filter(func(k: int) -> bool: return not _ditas.has(k))
	var qual: int = livres[_sorte.randi_range(0, livres.size() - 1)] if not _ditas.is_empty() else 0
	_ditas.append(qual)
	_frase.text = lista[qual][1]
	_icone = load("res://assets/icones/%s.png" % lista[qual][0])

# Ninguém mexe no jogo que ainda não existe. Soltar passa, senão o dedo que já estava na tela ficava preso.
func _input(event: InputEvent) -> void:
	if not _fechando and event.is_pressed():
		get_viewport().set_input_as_handled()

func _montar(primeira: bool, capa: Capa) -> void:
	layer = 50
	process_mode = Node.PROCESS_MODE_ALWAYS
	_sorte.randomize()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_tela)
	var cena: String = Capa.CENAS[capa.vez if capa != null else maxi(Capa._ultima, 0)]
	_foto = _imagem(load("res://assets/capa/%s.jpg" % cena), TextureRect.STRETCH_KEEP_ASPECT_COVERED)
	_foto.set_anchors_preset(Control.PRESET_FULL_RECT)
	_foto.resized.connect(func() -> void: _foto.pivot_offset = _foto.size * Vector2(0.62, 0.5))
	_escala = capa._fotos.scale.x if capa != null else 1.0  # de onde a do menu parou
	_foto.scale = Vector2.ONE * _escala
	_tela.add_child(_foto)
	var sombra := GradientTexture2D.new()
	sombra.gradient = Gradient.new()
	sombra.gradient.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	sombra.gradient.colors = PackedColorArray([Color(0.05, 0.04, 0.07, 0.0), Color(0.05, 0.04, 0.07, 0.55), Color(0.05, 0.04, 0.07, 0.88)])
	sombra.fill_to = Vector2(0, 1)
	var escuro := _imagem(sombra, TextureRect.STRETCH_SCALE)
	escuro.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	escuro.offset_top = -330
	_tela.add_child(escuro)
	var pe := VBoxContainer.new()
	pe.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	pe.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var lado := maxf(80.0, Toque.recuo() + 24.0) if Toque.usando else 80.0
	pe.offset_left = lado
	pe.offset_right = -lado
	pe.offset_bottom = -30
	pe.add_theme_constant_override("separation", 10)
	_tela.add_child(pe)
	var logo := _imagem(load("res://assets/capa/logo_%s.png" % cena), TextureRect.STRETCH_KEEP_ASPECT)
	logo.custom_minimum_size = LOGO
	logo.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	pe.add_child(logo)
	_frase.add_theme_font_size_override("font_size", Tamanhos.letra(26))
	Estilo.contorno(_frase, 8)
	pe.add_child(_frase)
	_barra.custom_minimum_size.y = 30
	_barra.draw.connect(_desenhar)
	pe.add_child(_barra)
	var aviso := Label.new()  # vazia, o lugar dela fica: a barra não muda de altura
	aviso.text = SO_NA_PRIMEIRA if primeira else ""
	aviso.add_theme_font_size_override("font_size", Tamanhos.letra(17))
	aviso.add_theme_color_override("font_color", Estilo.FRACO)
	Estilo.contorno(aviso)
	pe.add_child(aviso)
	for no: Control in [pe, logo, _frase, _barra, aviso]:  # quem segura o toque é só o fundo, que solta tudo ao fechar
		no.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_falar()

func _desenhar() -> void:
	var t := _barra.size
	var fundo := Estilo.caixa(Color(Estilo.BURACO, 0.92), Estilo.BORDA, 3, 12)
	fundo.shadow_color = Color(0, 0, 0, 0.4)
	fundo.shadow_size = 8
	_barra.draw_style_box(fundo, Rect2(Vector2.ZERO, t))
	var dentro := Rect2(Vector2(5, 5), Vector2(maxf(18.0, (t.x - 10.0) * quanto), t.y - 10.0))
	_barra.draw_style_box(Estilo.caixa(Color("#e09a35"), Estilo.OURO, 0, 8), dentro)
	_barra.draw_style_box(Estilo.caixa(Estilo.OURO, Estilo.OURO, 0, 6), Rect2(dentro.position + Vector2(3, 2), Vector2(dentro.size.x - 6.0, dentro.size.y * 0.42)))
	var lado := 54.0  # o que está sendo feito vai na ponta, aos pulinhos
	var pulo := absf(sin(_abriu * 5.0)) * 7.0
	var onde := Vector2(clampf(dentro.end.x, lado * 0.5, t.x - lado * 0.5), t.y * 0.5 - pulo)
	_barra.draw_texture_rect(_icone, Rect2(onde - Vector2.ONE * lado * 0.5, Vector2.ONE * lado), false)

func _imagem(textura: Texture2D, jeito: TextureRect.StretchMode) -> TextureRect:
	var i := TextureRect.new()
	i.texture = textura
	i.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	i.stretch_mode = jeito
	i.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	i.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return i
