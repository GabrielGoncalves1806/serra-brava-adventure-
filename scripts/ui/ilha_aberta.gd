extends PanelContainer
class_name IlhaAberta
# Do lado da pausa: abrir a ilha pra um amigo, quem está nela, o endereço, e fechar. Quem está na mesma rede, com a mesma versão, entra direto.

signal mudou

const REGRA := "Quem estiver na mesma rede, com a mesma versão do jogo, entra direto. A ilha fecha quando você sair da partida"
const PESA := "Se der, abram a ilha do computador: hospedar pesa mais no aparelho"
const NAO_ABRIU := "Não deu pra abrir. Tem outro jogo aberto neste aparelho?"

var nome := LineEdit.new()
var caixa: Control   # o que sobe quando o teclado do celular abre
var teclado := TelaJunto.tapa_o_teclado
var porta := Junto.PORTA  # os testes põem outra: vários rodam juntos
var _coluna := VBoxContainer.new()
var _visto := []

func _init() -> void:
	size_flags_vertical = Control.SIZE_SHRINK_CENTER

func _ready() -> void:
	if Toque.usando:
		add_theme_stylebox_override("panel", Estilo.painel(14))
	_coluna.custom_minimum_size.x = 470.0 if Toque.usando else 400.0
	_coluna.add_theme_constant_override("separation", 10)
	add_child(_coluna)
	TelaJunto.campo(nome, Junto.NOME_ATE)
	nome.placeholder_text = "Seu nome"
	nome.text_changed.connect(func(t: String) -> void: Opcoes.mudar("nome_junto", Junto.limpo(t)))
	atualizar()

func _exit_tree() -> void:
	if nome.get_parent() == null:
		nome.queue_free()

func _process(_dt: float) -> void:
	if not is_visible_in_tree():
		return
	if _visto != _o_que_ha():
		atualizar()
		mudou.emit()
	if caixa != null:
		TelaJunto.fugir_do_teclado(caixa, [nome], get_viewport_rect().size.y, teclado.call())

func _o_que_ha() -> Array:
	return [Junto.estado, Junto.gente.keys().map(func(id: int) -> Array: return [id, Junto.gente[id]["nome"]])]

func atualizar() -> void:
	_visto = _o_que_ha()
	if nome.get_parent() != null:
		nome.get_parent().remove_child(nome)
	for c in _coluna.get_children():
		_coluna.remove_child(c)
		c.queue_free()
	if Junto.estado == Junto.Estado.HOSPEDA:
		_aberta()
	else:
		_fechada()

func _fechada() -> void:
	_coluna.add_child(Estilo.titulo("Abrir pra um amigo"))
	nome.text = Opcoes.pegar("nome_junto")
	_coluna.add_child(nome)
	_coluna.add_child(_texto(REGRA))
	if OS.has_feature("mobile"):
		_coluna.add_child(_texto(PESA))
	_coluna.add_child(TelaJunto.botao("Abrir a ilha", 200.0, abrir))

func abrir() -> void:
	if Junto.limpo(nome.text) == "":
		nome.grab_focus()
		Eventos.aviso.emit(TelaJunto.SEM_NOME)
		return
	Opcoes.guardar()
	if Junto.hospedar(porta) != OK:
		Eventos.aviso.emit(NAO_ABRIU)
	atualizar()
	mudou.emit()

func _aberta() -> void:
	var topo := TelaJunto._linha(_coluna)
	var titulo := Estilo.titulo("Ilha aberta")
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(titulo)
	topo.add_child(TelaJunto.lugares(Junto.gente.size(), Junto.cabem))
	var placa := PanelContainer.new()
	var borda := Estilo.caixa(Estilo.BURACO, Estilo.OURO, 2, 9)
	borda.set_content_margin_all(8)
	placa.add_theme_stylebox_override("panel", borda)
	var dentro := VBoxContainer.new()
	dentro.add_theme_constant_override("separation", 0)
	dentro.add_child(_texto("Se ela não aparecer pro seu amigo, passe este endereço", 13))
	var meus := Anuncio.meus()
	var onde := TelaQuadro.letra(24, Estilo.OURO)
	onde.text = "  ou  ".join(meus.slice(0, 2)) if not meus.is_empty() else "Sem rede agora"
	onde.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dentro.add_child(onde)
	placa.add_child(dentro)
	_coluna.add_child(placa)
	for id: int in Junto.gente:
		if id != 1:
			_coluna.add_child(_pessoa(id))
	if Junto.gente.size() == 1:
		_coluna.add_child(_texto("Ninguém entrou ainda"))
	var pe := TelaJunto._linha(_coluna)  # a chave do fogo amigo entra nesta linha, na R15b: no celular, com três amigos, não cabe outra
	var fecha := TelaJunto.botao("Fechar a ilha", 200.0, func() -> void:
		Junto.sair()
		atualizar()
		mudou.emit())
	fecha.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pe.add_child(fecha)

func _pessoa(id: int) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	linha.add_child(TelaJunto.aparelho(Junto.gente[id].get("forte", false), 24.0))
	var quem := TelaQuadro.letra(18, Estilo.CREME)
	quem.text = Junto.gente[id]["nome"]
	quem.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	quem.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(quem)
	var tira := TelaJunto.botao("Tirar", 110.0, Callable())
	tira.pressed.connect(func() -> void:
		if tira.text == "Tirar":
			tira.text = "Certeza?"
		else:
			Junto.tirar(id))
	linha.add_child(tira)
	return linha

static func _texto(t: String, tamanho := 15) -> Label:
	var l := TelaQuadro.letra(tamanho, Estilo.FRACO)
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l
