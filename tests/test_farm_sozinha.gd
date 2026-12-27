extends RefCounted
# A farm que se sustenta (tarefa A14): 12 dias de árvore e de horta, com quem joga longe dali.

const Campo := preload("res://tests/campo_da_farm.gd")
const DIA := 240.0
const X := 1  # giros
const MENOS_Z := 2
const MENOS_X := 3

var campo: Campo
var f: Fabrica

func _abrir() -> void:
	campo = Campo.new()
	await campo.abrir()
	f = Jogo.fabrica
	f.set_physics_process(false)
	Jogo.drops.process_mode = Node.PROCESS_MODE_DISABLED
	seed(7)

func _por(b: RefCounted, x: int, z: int) -> void:
	campo.peca(b, Vector3i(x, 0, z))

# A frente é a célula (x, 8). Quebrador de um lado, colocador do outro, funil embaixo; o que é de plantar volta, o resto vai pro baú.
func _montar(ferramenta: StringName, de_plantar: StringName, quantas: int) -> Estrutura:
	var q := Quebrador.new(Campo.Q + Vector3i(4, 0, 8), X)
	q.inserir(ferramenta, 1)
	_por(q, 4, 8)
	var k := Colocador.new(Campo.Q + Vector3i(6, 0, 8), MENOS_X)
	k.inserir(de_plantar, quantas)
	_por(k, 6, 8)
	_por(Funil.new(Campo.Q + Vector3i(5, 0, 9), MENOS_Z), 5, 9)
	for x in range(5, 9):
		campo.construir(&"esteira", Vector3i(x, 0, 10), X)
	var filtro := Filtro.new(X)
	filtro.escolhido = de_plantar
	campo.construir(&"esteira", Vector3i(9, 0, 10), X)
	campo.peca(filtro, Vector3i(9, 0, 10), true)
	var bau := campo.construir(&"bau", Vector3i(9, 0, 11))
	campo.construir(&"esteira", Vector3i(10, 0, 10), MENOS_Z)
	campo.construir(&"esteira", Vector3i(10, 0, 9), MENOS_Z)
	for x in range(7, 11):
		campo.construir(&"esteira", Vector3i(x, 0, 8), MENOS_X)
	campo.ligar_tudo()
	return bau

func _passar(dias: float, passo: float) -> void:
	var conferir := 0.0
	for i in ceili(dias * DIA / passo):
		Jogo.tempo += passo
		f.adiantar(passo)
		conferir += passo
		if conferir >= Pomar.CONFERE_S:
			conferir = 0.0
			Jogo.pomar.crescer()

func test_arvore_por_doze_dias() -> bool:
	var certo := []
	for passo: float in [0.05, Sono.PASSO]:
		await _abrir()
		var bau := _montar(&"machado2", &"muda_arvore", 6)
		_passar(12.5, passo)
		var tem: Dictionary = f.peca(bau).conteudo()
		var k: Colocador = f._pecas[Campo.Q + Vector3i(6, 0, 8)]
		certo.append(tem.get(&"madeira", 0) >= 15)
		certo.append(Jogo.pomar.em(Campo.Q + Vector3i(5, 0, 8)) != null and k.conteudo().get(&"muda_arvore", 0) > 0)
		certo.append(campo.no_chao(&"madeira") == 0 and not tem.has(&"muda_arvore"))
		campo.fechar()
	return Campo.certo(certo)

func test_horta_por_doze_dias() -> bool:
	await _abrir()
	campo.construir(&"canteiro", Vector3i(5, 0, 8))
	var bau := _montar(&"enxada", &"semente_batata", 1)
	_passar(12.0, Sono.PASSO)
	var batatas: int = f.peca(bau).conteudo().get(&"batata", 0)
	var sementes := 0
	for c: Vector3i in f._pecas:
		sementes += int(f._pecas[c].conteudo().get(&"semente_batata", 0))
	var plantada := int(Jogo.construcao.em(Campo.Q + Vector3i(5, 0, 8)).cultura == "batata")
	var no_chao := campo.no_chao(&"semente_batata")
	campo.fechar()
	return Campo.certo([batatas >= 60, sementes + plantada + no_chao == 1])
