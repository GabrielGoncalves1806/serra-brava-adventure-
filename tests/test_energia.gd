extends RefCounted
# Energia por fio (tarefa A3): fonte → poste → poste → máquina.

const Y := Mundo.NIVEL_AGUA + 1
const RODA := Vector3i(60, Y - 1, 65)
const SERRA := Vector3i(60, Y, 40)

var c: Construcao
var f: Fabrica

func _montar() -> void:
	var m := Mundo.new()
	for x in range(40, 90):
		for z in range(30, 80):
			var molhado := absi(z - 65) <= 1
			m.blocos[Mundo.indice(Vector3i(x, Y - 2, z))] = Mundo.Bloco.PEDRA
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.AGUA if molhado else Mundo.Bloco.TERRA
			if molhado:
				m.rio[Vector2i(x, z)] = Vector2i.RIGHT
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	c = Construcao.new()
	c.montar(m)
	Jogo.construcao = c
	f = Fabrica.new()
	f.montar(c)
	Jogo.fabrica = f

func _limpar() -> void:
	f.free()
	c.free()
	Jogo.fabrica = null
	Jogo.construcao = null
	Jogo.drops.free()
	Jogo.mundo.free()

func _por(id: StringName, p: Vector3i) -> Estrutura:
	c.colocar(id, p, 0)
	return c.em(p)

func _ligada(p: Vector3i) -> bool:
	f.passo(0.1)
	return f.energia.energizado(c.em(p))

# roda no rio, dois postes e a serraria longe da água
func _linha() -> Array[Estrutura]:
	var linha: Array[Estrutura] = [_por(&"roda_agua", RODA), _por(&"poste", Vector3i(60, Y, 58)), _por(&"poste", Vector3i(60, Y, 48)), _por(&"serraria", SERRA)]
	for i in 3:
		if f.energia.pode_ligar(linha[i], linha[i + 1]) != "":
			print("ligação ", i, ": ", f.energia.pode_ligar(linha[i], linha[i + 1]))
		f.ligar(linha[i], linha[i + 1])
	return linha

func test_liga_quebra_no_meio_e_religa() -> bool:
	_montar()
	var linha := _linha()
	var certo := _ligada(SERRA) and _ligada(Vector3i(60, Y, 48))
	c.quebrar(Vector3i(60, Y + 2, 48))  # o poste do meio, batendo no alto
	certo = certo and not _ligada(SERRA) and _ligada(Vector3i(60, Y, 58))
	# caiu o poste e os dois fios que estavam nele
	var caiu := {}
	for d in Jogo.drops.lista():
		caiu[d.id] = caiu.get(d.id, 0) + d.n
	certo = certo and caiu == {&"poste": 1, &"fio_cobre": 2}
	var novo := _por(&"poste", Vector3i(61, Y, 48))
	f.ligar(linha[1], novo)
	certo = certo and not _ligada(SERRA)
	f.ligar(novo, linha[3])
	certo = certo and _ligada(SERRA)
	c.quebrar(RODA)
	certo = certo and not _ligada(SERRA) and not _ligada(Vector3i(61, Y, 48))
	_limpar()
	return certo

func test_perto_sem_fio_nao_liga() -> bool:
	_montar()
	_por(&"roda_agua", RODA)
	_por(&"poste", Vector3i(60, Y, 62))
	_por(&"serraria", Vector3i(61, Y, 62))
	var certo := not _ligada(Vector3i(60, Y, 62)) and not _ligada(Vector3i(61, Y, 62))
	_limpar()
	return certo

func test_o_que_nao_da_pra_ligar() -> bool:
	_montar()
	var a := _por(&"poste", Vector3i(50, Y, 40))
	var perto := _por(&"poste", Vector3i(61, Y, 40))
	var longe := _por(&"poste", Vector3i(63, Y, 40))
	var cerca := _por(&"cerca", Vector3i(52, Y, 42))
	var e := f.energia
	var certo := e.pode_ligar(a, perto) == "" and e.pode_ligar(a, longe) != "" and e.pode_ligar(a, a) != "" and e.pode_ligar(a, cerca) != ""
	for y in 5:
		Jogo.mundo.blocos[Mundo.indice(Vector3i(56, Y + y, 40))] = Mundo.Bloco.TERRA
	certo = certo and e.pode_ligar(a, perto) != ""  # morro no meio
	_limpar()
	return certo

func test_soltar_o_fio() -> bool:
	_montar()
	var linha := _linha()
	var certo := _ligada(SERRA) and f.energia.ligados(linha[2], linha[1])
	certo = certo and f.soltar(linha[2], linha[1]) and not f.soltar(linha[1], linha[2]) and not _ligada(SERRA)
	_limpar()
	return certo

# Dois caminhos: cai um, o outro segura. E anel não trava a conta.
func test_dois_caminhos() -> bool:
	_montar()
	var linha := _linha()
	var outro := _por(&"poste", Vector3i(65, Y, 53))
	f.ligar(linha[1], outro)
	f.ligar(outro, linha[2])
	f.soltar(linha[1], linha[2])
	var certo := _ligada(SERRA)
	f.soltar(outro, linha[2])
	certo = certo and not _ligada(SERRA)
	_limpar()
	return certo

func test_salva_e_volta_ligado() -> bool:
	_montar()
	_linha()
	var obras: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	var fios: Dictionary = JSON.parse_string(JSON.stringify(f.salvar()))
	c.quebrar(Vector3i(60, Y, 58))
	c.carregar(obras)
	f.carregar(fios)
	var certo := _ligada(SERRA) and f.energia.ligados(c.em(Vector3i(60, Y, 58)), c.em(Vector3i(60, Y, 48)))
	# save de antes do M7 não tem fábrica nenhuma
	c.carregar({})
	f.carregar({})
	certo = certo and f.energia.fios().is_empty() and f.salvar()["fios"].is_empty()
	_limpar()
	return certo
