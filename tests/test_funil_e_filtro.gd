extends RefCounted
# Funil e filtro (tarefa A14): junta do chão, separa, e nunca some, dobra nem erra o caminho.

const Campo := preload("res://tests/campo_da_farm.gd")
const X := 1  # giros
const MENOS_Z := 2

var campo: Campo
var f: Fabrica

func _abrir() -> void:
	campo = Campo.new()
	await campo.abrir()
	f = Jogo.fabrica
	f.set_physics_process(false)
	Jogo.drops.process_mode = Node.PROCESS_MODE_DISABLED  # fica onde caiu

func _andar(segundos: float) -> void:
	for i in roundi(segundos * 20):
		f.passo(0.05)

func _total(id: StringName) -> int:
	var n := campo.no_chao(id)
	for c: Vector3i in f._pecas:
		if f._pecas[c] is Maquina:  # a lenha do gerador
			continue
		n += int(f._pecas[c].conteudo().get(id, 0))
	return n

func _soltar(id: StringName, n: int, c: Vector3i) -> void:
	Jogo.drops.soltar(id, n, Vector3(Campo.Q + c) + Vector3(0.5, 0.6, 0.5))

func test_junta_em_volta_e_poe_no_bau_de_tras() -> bool:
	await _abrir()
	campo.peca(Funil.new(Campo.Q + Vector3i(5, 0, 5), MENOS_Z), Vector3i(5, 0, 5))
	var bau := campo.construir(&"bau", Vector3i(5, 0, 6))
	_soltar(&"madeira", 5, Vector3i(5, 0, 3))
	_soltar(&"cipo", 1, Vector3i(7, 0, 5))
	_soltar(&"pedra", 2, Vector3i(12, 0, 5))  # longe
	_andar(12.0)
	var certo := [f.peca(bau).conteudo() == {&"madeira": 5, &"cipo": 1}, campo.no_chao(&"madeira") == 0, campo.no_chao(&"pedra") == 2]
	campo.fechar()
	return Campo.certo(certo)

func test_entrega_na_esteira_que_passa_atras() -> bool:
	await _abrir()
	campo.peca(Funil.new(Campo.Q + Vector3i(5, 0, 5), MENOS_Z), Vector3i(5, 0, 5))
	for x in range(4, 8):
		campo.construir(&"esteira", Vector3i(x, 0, 6), X)
	var bau := campo.construir(&"bau", Vector3i(8, 0, 6))
	campo.ligar_tudo()
	_soltar(&"madeira", 7, Vector3i(4, 0, 3))
	var certo := []
	for i in 40:
		_andar(1.0)
		certo.append(_total(&"madeira") == 7)
	certo.append(f.peca(bau).conteudo() == {&"madeira": 7})
	campo.fechar()
	return Campo.certo(certo)

func test_sem_ter_pra_quem_dar_nao_vira_deposito() -> bool:
	await _abrir()
	var funil := Funil.new(Campo.Q + Vector3i(5, 0, 5), MENOS_Z)
	campo.peca(funil, Vector3i(5, 0, 5))
	_soltar(&"madeira", 50, Vector3i(5, 0, 3))
	_andar(20.0)
	var certo := [funil.conteudo() == {&"madeira": Funil.CABE}, campo.no_chao(&"madeira") == 50 - Funil.CABE, not funil.aceita(&"pedra")]
	var outro := Funil.new(Vector3i.ZERO, 0)
	outro.carregar(JSON.parse_string(JSON.stringify(funil.salvar())))
	certo.append(outro.conteudo() == funil.conteudo())
	campo.fechar()
	return Campo.certo(certo)

# esteira -> filtro -> baú em frente, e um baú de lado
func _separa(lado: int, escolhido: StringName) -> Array:
	await _abrir()
	campo.construir(&"esteira", Vector3i(5, 0, 8), X)
	campo.construir(&"esteira", Vector3i(6, 0, 8), X)
	var filtro := Filtro.new(X)
	filtro.escolhido = escolhido
	campo.peca(filtro, Vector3i(6, 0, 8), true)
	var frente := campo.construir(&"bau", Vector3i(7, 0, 8))
	var do_lado := campo.construir(&"bau", Vector3i(6, 0, 8 + lado)) if lado != 0 else null
	campo.ligar_tudo()
	var entrada: Esteira = f._pecas[Campo.Q + Vector3i(5, 0, 8)]
	var fila: Array[StringName] = [&"madeira", &"muda_arvore", &"cipo", &"madeira", &"muda_arvore"]
	for i in 400:
		if not fila.is_empty() and entrada.item == &"":
			entrada.inserir(fila.pop_front(), 1)
		f.passo(0.05)
	var deu := [f.peca(frente).conteudo(), f.peca(do_lado).conteudo() if do_lado != null else {}, filtro.item]
	campo.fechar()
	return deu

func test_o_escolhido_segue_e_o_resto_sai_pro_lado() -> bool:
	var certo := []
	for lado: int in [1, -1]:
		certo.append(await _separa(lado, &"muda_arvore") == [{&"muda_arvore": 2}, {&"madeira": 2, &"cipo": 1}, &""])
	return Campo.certo(certo)

func test_sem_escolha_e_uma_esteira() -> bool:
	return Campo.certo([await _separa(1, &"") == [{&"madeira": 2, &"muda_arvore": 2, &"cipo": 1}, {}, &""]])

func test_o_que_nao_tem_saida_espera() -> bool:
	return Campo.certo([await _separa(0, &"muda_arvore") == [{}, {}, &"madeira"]])

func test_o_filtro_lembra_o_escolhido() -> bool:
	var a := Filtro.new(X)
	a.escolhido = &"madeira"
	a.inserir(&"pedra", 1)
	var b := Filtro.new(X)
	b.carregar(JSON.parse_string(JSON.stringify(a.salvar())))
	return Campo.certo([b.escolhido == &"madeira", b.item == &"pedra"])
