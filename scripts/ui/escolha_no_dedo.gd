extends Control
class_name EscolhaNoDedo
# No dedo, mexer nos itens é marcar: o item fica no lugar dele e só anda, de uma vez, quando o gesto termina. Gesto interrompido não tem o que devolver.
# Uma por tela, por cima de tudo. O que ela decide vai por `levar` (de um lugar pro outro) e pelo `clicado` com Shift do slot (dois toques).

signal disse(texto: String)  # por que não deu, ou o que vai no lugar vazio

enum Fase {TOQUE, SEGURA, ARRASTA}

const SEGURA_S := 0.35
const DUPLO_S := 0.35
const ANDOU := 18.0     # pixels: menos que isso é tremida
const ACIMA := 46.0     # quanto o que se arrasta fica acima do dedo
const COR := Color("#fff1c4")

var marcado: Slot       # null = nada
var item: StringName = &""
var quantos := 0        # a parte dividida; 0 = a pilha inteira
var escondida := false  # tocaram na ficha pra ver o que há embaixo
var _levar: Callable    # (de: Slot, pra: Slot, n: int) -> String
var _aqui: Slot         # onde o dedo encostou; null = sem dedo
var _fase := Fase.TOQUE
var _de := Vector2.ZERO
var _onde := Vector2.ZERO
var _ha := 0.0          # s com o dedo encostado
var _marcou_ha := INF   # s desde o toque que marcou
var _agora_marcou := false
var _duplo := false

func _init(levar: Callable) -> void:
	_levar = levar
	add_to_group("escolha")
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 10
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	set_anchors_preset(Control.PRESET_FULL_RECT)

func marcar(s: Slot, n := 0) -> void:
	marcado = s
	item = s.item
	quantos = n
	escondida = false
	queue_redraw()

func limpar() -> void:
	marcado = null
	item = &""
	quantos = 0
	_aqui = null
	_marcou_ha = INF
	queue_redraw()

# Arrastando ou com uma parte dividida, a pessoa já sabe o que é e quer ver pra onde levar.
func mostra_ficha() -> bool:
	return marcado != null and not escondida and quantos == 0 and (_aqui == null or _fase == Fase.TOQUE)

# Tocou fora dos lugares: desmarca. Em cima da ficha quem responde é ela.
func _input(event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if marcado == null or clique == null or not clique.pressed or clique.button_index != MOUSE_BUTTON_LEFT or not is_visible_in_tree():
		return
	for f: FichaDoItem in get_tree().get_nodes_in_group("ficha"):
		if f.is_visible_in_tree() and f.get_global_rect().has_point(clique.position):
			return
	if _em(clique.position) == null:
		limpar()

func dedo(s: Slot, event: InputEvent) -> void:
	var clique := event as InputEventMouseButton
	if clique != null and clique.button_index == MOUSE_BUTTON_LEFT:
		if clique.pressed:
			_encostou(s, s.get_global_transform() * clique.position)
		elif _aqui == s:
			if clique.canceled:
				limpar()
			else:
				_soltou(s.get_global_transform() * clique.position)
	elif event is InputEventMouseMotion and _aqui == s:
		_andou(s.get_global_transform() * (event as InputEventMouseMotion).position)

static func _pega(s: Slot) -> bool:
	return s.item != &"" and not s.lugar.get("so_mostra", false)

func _encostou(s: Slot, onde: Vector2) -> void:
	_aqui = s
	_fase = Fase.TOQUE
	_de = onde
	_onde = onde
	_ha = 0.0
	_duplo = marcado == s and _marcou_ha <= DUPLO_S
	_agora_marcou = marcado == null and _pega(s)
	if _agora_marcou:  # na hora, sem esperar soltar nem um segundo toque
		marcar(s)

func _andou(onde: Vector2) -> void:
	_onde = onde
	if _fase != Fase.ARRASTA and onde.distance_to(_de) > ANDOU and _pega(_aqui):
		if marcado != _aqui:
			marcar(_aqui)
		_fase = Fase.ARRASTA
	queue_redraw()

func _soltou(onde: Vector2) -> void:
	var s := _aqui
	_aqui = null
	_marcou_ha = INF
	queue_redraw()
	if _fase == Fase.ARRASTA:
		var pra := _em(onde)
		if pra == null or pra == s:
			limpar()
		else:
			_mandar_pra(pra)
	elif _fase == Fase.SEGURA:
		if quantos >= s.quanto:
			quantos = 0
	elif _agora_marcou:
		_marcou_ha = 0.0
	elif marcado == s:
		limpar()
		if _duplo:
			s.clicado.emit(false, true)
	elif marcado != null:
		_mandar_pra(s)
	elif s.lugar.get("so_mostra", false):  # o filtro, de mão vazia: limpa o escolhido
		s.clicado.emit(false, false)
	elif s.item == &"" and s.diz != "":
		disse.emit(s.diz)

func _mandar_pra(pra: Slot) -> void:
	var problema: String = _levar.call(marcado, pra, quantos)
	if problema == "":
		limpar()
	else:
		disse.emit(problema)

func _em(onde: Vector2) -> Slot:
	for s: Slot in get_tree().get_nodes_in_group("slot"):
		if s.cobre(onde):
			return s
	return null

# Segurando, a conta vai de 1 até a pilha inteira; pilha grande demora mais, pra dar tempo de escolher.
static func quantos_em(s: float, tem: int) -> int:
	return clampi(1 + floori(s / clampf(0.8 + tem * 0.02, 0.8, 2.8) * (tem - 1)), 1, tem)

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	_marcou_ha += dt
	if _aqui != null and not is_instance_valid(_aqui) or marcado != null and (not is_instance_valid(marcado) or marcado.item != item):  # o item saiu dali sem ser por ela
		limpar()
	if marcado != null and _aqui == null and quantos >= marcado.quanto:  # a pilha encolheu com a parte marcada: desmaiar leva metade
		quantos = 0
		queue_redraw()
	if _aqui == null or _fase == Fase.ARRASTA:
		return
	_ha += dt
	if _fase == Fase.TOQUE and _ha >= SEGURA_S and _pega(_aqui) and _aqui.quanto > 1:
		_fase = Fase.SEGURA
		marcar(_aqui, 1)
	if _fase == Fase.SEGURA:
		quantos = quantos_em(_ha - SEGURA_S, _aqui.quanto)
		queue_redraw()

func _draw() -> void:
	if not is_instance_valid(marcado):
		return
	var r := marcado.get_global_rect()
	draw_style_box(_moldura(), r.grow(4))
	if quantos > 0:
		_desenhar_parte(r)
	if _aqui != null and _fase == Fase.ARRASTA:
		var alvo := _em(_onde)
		if alvo != null and alvo != marcado:
			draw_style_box(_moldura(), alvo.get_global_rect().grow(3))
		var f := Rect2(_onde - Vector2(r.size.x / 2.0, r.size.y / 2.0 + ACIMA), r.size).grow(-6)
		draw_texture_rect(Dados.icone(item), f, false)
		MarcaDeNivel.tracar(self, f, Ficha.nivel(item))
		var n := marcado.quanto if quantos == 0 else quantos
		if n > 1:
			_escrever(str(n), Vector2(f.position.x, f.end.y), f.size.x, Tamanhos.letra(18))

static func _moldura() -> StyleBoxFlat:
	var c := Estilo.caixa(Color.TRANSPARENT, COR, 5, 11)
	c.draw_center = false
	return c

# "12 de 40" e a barrinha, em cima do item: embaixo está o dedo.
func _desenhar_parte(r: Rect2) -> void:
	var tam := Vector2(maxf(r.size.x * 1.5, 128.0), 62.0)
	var canto := Vector2(r.get_center().x - tam.x / 2.0, r.position.y - tam.y - 10.0)
	canto = canto.clamp(Vector2(4, 4), size - tam - Vector2(4, 4))
	var caixa := Rect2(canto, tam)
	draw_style_box(Estilo.placa(true), caixa)
	_escrever("%d de %d" % [quantos, marcado.quanto], canto + Vector2(0, 34), tam.x, Tamanhos.letra(17))
	var trilho := Rect2(canto + Vector2(12, 43), Vector2(tam.x - 24.0, 9))
	draw_rect(trilho, Estilo.BURACO)
	draw_rect(Rect2(trilho.position, Vector2(trilho.size.x * quantos / float(maxi(1, marcado.quanto)), trilho.size.y)), Estilo.OURO)

func _escrever(texto: String, onde: Vector2, largura: float, tamanho: int) -> void:
	var fonte := get_theme_default_font()
	draw_string_outline(fonte, onde, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, 6, Color(0.07, 0.04, 0.02, 0.85))
	draw_string(fonte, onde, texto, HORIZONTAL_ALIGNMENT_CENTER, largura, tamanho, Color.WHITE)
