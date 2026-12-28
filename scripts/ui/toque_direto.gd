extends Node
class_name ToqueDireto
# O modo touch: a mira é o dedo no mundo. Toque rápido usa, coloca ou ataca, uma vez; segurar parado quebra ou come.
# Pôs um bloco e encostou de novo na hora, arrastando: põe em fila até onde o dedo for.
# Fica depois do jogador na cena: quando chega a vez daqui, ele já mirou onde o dedo está.

const SEGURA_S := 0.3
const BEIRA := 0.1    # da largura da tela: puxando o arco com o dedo aqui, a câmera gira
const GIRA := 420.0   # pixels de dedo por segundo

var _toque: Toque
var _dedo := -1       # o que mira; -1 = nenhum
var _ha := 0.0        # segundos parado, esperando pra saber se é toque ou segurada
var _batendo := false
var _rapido := false  # tocou e soltou: falta agir
var _acao := ""       # apertada pelo toque rápido, por um passo só

func _init(toque: Toque) -> void:
	_toque = toque

# sozinho = nenhum outro dedo no mundo; com dois é pinça, e ninguém mira.
func encostou(i: int, onde: Vector2, sozinho: bool) -> void:
	if _batendo:
		return
	parar()
	if sozinho:
		_dedo = i
		Toque.mira = onde
		Toque.apontando = true
		if _toque.jogador.fila.retomar():
			_batendo = true  # o dedo já tem o que fazer: não quebra nem gira
			_toque.apertar(i, "colocar")
		elif _toque.jogador.arco.tem_bicho_na_mira():  # ele corre: o dedo vai atrás, e já puxando
			_batendo = true
			_toque.apertar(i, "quebrar")
		elif _toque.jogador.pesca.fisgou():  # um segundo só: não espera o dedo sair
			_batendo = true
			_toque.apertar(i, "quebrar")

func arrastou(i: int, onde: Vector2, girando: bool) -> void:
	if i != _dedo:
		return
	Toque.mira = onde
	if girando and not _batendo:
		parar()

# Este dedo está pondo em fila, ou mirando com o arco? Então ele não gira a câmera.
func leva_a_mira(i: int) -> bool:
	return i == _dedo and (_toque.jogador.fila.ativa or _toque.jogador.arco.puxando())

func _girar_na_beira(dt: float) -> void:
	var u := Toque.mira.x / _toque.get_viewport().get_visible_rect().size.x
	var fora := maxf(0.0, BEIRA - u) - maxf(0.0, u - 1.0 + BEIRA)
	if fora != 0.0:
		_toque.jogador.camera_rig.girar(Vector2(-fora / BEIRA * GIRA * dt, 0))

func soltou(i: int) -> void:
	if i != _dedo:
		return
	_rapido = not _batendo
	_dedo = -1
	_batendo = false
	Toque.apontando = _rapido

func parar() -> void:
	if _acao != "":
		Input.action_release(_acao)
	_acao = ""
	_dedo = -1
	_ha = 0.0
	_batendo = false
	_rapido = false
	Toque.apontando = false

func _physics_process(dt: float) -> void:
	if Jogo.pausado:
		return
	if _acao != "":  # o jogador acabou de agir com ela
		parar()
	elif _rapido:
		_agir()
	elif _dedo != -1 and not _batendo:
		_ha += dt
		if _ha >= SEGURA_S:
			_batendo = true
			_toque.apertar(_dedo, "quebrar")
	elif _dedo != -1 and _toque.jogador.arco.puxando():
		_girar_na_beira(dt)

func _agir() -> void:
	var j := _toque.jogador
	var acao := _qual(j)
	if acao == "interagir":
		j.interacao.interagir()
	if acao == "" or acao == "interagir":
		parar()
	elif (j._espera_golpe if acao == "quebrar" else j._espera_bloco) <= 0:  # senão espera a vez do próximo golpe
		_acao = acao
		Input.action_press(acao)

# O que o toque rápido faz com o que está debaixo do dedo. "" = nada.
func _qual(j: Jogador) -> String:
	var id := j.mao()
	var item := Dados.item(id)
	if j.pesca.ativo():
		return "quebrar"
	var e := j.alvo.get("objeto") as Estrutura
	if id == Fiacao.FIO and e != null and e.dados().has("fio"):
		return "colocar"
	if item.has("aduba") and j.interacao.da_pra_semear():  # antes de recolher a muda
		return "quebrar"
	var no := j.interacao.alvo()
	if no is Barco:  # estar perto não basta: tem que ser em cima dele. E descer é só pelo botão, senão se cai no mar olhando em volta
		if j.barco == null and (no as Barco).caixa().intersects_ray(j.raio["origem"], j.raio["dir"]) != null:
			return "interagir"
		if j.barco != null:
			return ""
	elif no is Caido:
		if j.barco == null and j.alvo.get("bicho") == null and (no as Caido).caixa().intersects_ray(j.raio["origem"], j.raio["dir"]) != null:
			return "interagir"
		if j.barco != null:  # de dentro dele, só pelo botão
			return ""
	elif no is TorreDoMoinho and id != Moinho.PA:  # tirar a pá é só pelo botão
		return "quebrar" if item.get("tool", "") == "axe" else ""
	elif no != null:
		return "interagir"
	if j.alvo.get("bicho") != null:
		return "" if item.has("food") or Arco.e_arco(id) else "quebrar"  # arco se segura
	if j.interacao.da_pra_semear() or id == &"enxada" and j.alvo.get("normal") == Vector3i.UP:
		return "quebrar"
	if Pesca.e_vara(id) or Bumerangue.e_ele(id):
		return "quebrar"
	return "colocar" if Toque.se_coloca(id) else ""
