extends RefCounted
# Partida de antes do combustível (tarefa L34): a fornalha que andava com energia vira elétrica ao abrir, e nada some nem para.

const Y := Mundo.NIVEL_AGUA + 1

var c: Construcao
var f: Fabrica

func _montar() -> void:
	var m := Mundo.new()
	for x in range(50, 80):
		for z in range(50, 80):
			m.blocos[Mundo.indice(Vector3i(x, Y - 1, z))] = Mundo.Bloco.TERRA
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

# Como a versão efb95d3 gravava. obras: [tipo, x, z, giro]; dentro: [x, z, entrada, saida]; fios: [x, z, x, z]
func _abrir(obras: Array, dentro: Array, fios: Array, bau := {}) -> void:
	var pecas := []
	for d: Array in dentro:
		pecas.append([d[0], Y, d[1], {"entrada": d[2], "saida": d[3], "fazendo": 3 if d[2].has("cobre") else 0, "andou": 1.5}])
	for onde: Vector2i in bau:
		var b := Bau.new()
		for id: StringName in bau[onde]:
			b.inserir(id, bau[onde][id])
		pecas.append([onde.x, Y, onde.y, b.salvar()])
	c.carregar(JSON.parse_string(JSON.stringify({"lista": obras.map(func(o: Array) -> Array: return [o[0], o[1], Y, o[2], o[3], "", 0.0])})))
	f.carregar(JSON.parse_string(JSON.stringify({"pecas": pecas, "fios": fios.map(func(w: Array) -> Array: return [w[0], Y, w[1], w[2], Y, w[3]])})))

func _em(x: int, z: int) -> Estrutura:
	return c.em(Vector3i(x, Y, z))

func _andar(segundos: float) -> void:
	for i in roundi(segundos * 20):
		f.passo(0.05)

func _tudo() -> Dictionary:
	var soma := {}
	for e: Estrutura in c.todas():
		var dela: Dictionary = {} if f.peca(e) == null else f.peca(e).conteudo()
		for id: StringName in dela:
			soma[id] = soma.get(id, 0) + dela[id]
	return soma

func _diz(certo: bool, o_que: Variant) -> bool:
	if not certo:
		print(o_que)
	return certo

func test_com_fio_vira_eletrica_e_segue_fundindo() -> bool:
	_montar()
	_abrir([["gerador", 60, 63, 0], ["bau", 60, 60, 0], ["esteira", 61, 60, 1], ["fornalha", 62, 60, 2], ["esteira", 63, 60, 1], ["bau", 64, 60, 0]],
		[[60, 63, {"madeira": 25}, {}], [62, 60, {"cobre": 9, "madeira": 7}, {"lingote_cobre": 2}]], [[60, 63, 62, 60]], {Vector2i(60, 60): {&"cobre": 11, &"madeira": 5}})
	var forno := _em(62, 60)
	var certo := _diz(forno.tipo == "fornalha_eletrica" and forno.giro == 2 and f.energia.ligados(_em(60, 63), forno) and Jogo.drops.lista().is_empty(), forno.tipo)
	certo = _diz(_tudo() == {&"madeira": 37, &"cobre": 20, &"lingote_cobre": 2}, _tudo()) and certo
	_andar(90.0)
	# cobre: 20 viram 10; a madeira dela, que antes sumia no lingote, sai como carvão
	var sai: Dictionary = f.peca(_em(64, 60)).conteudo()
	certo = _diz(certo and sai == {&"lingote_cobre": 12, &"carvao": 6} and f.peca(_em(60, 60)).conteudo().is_empty(), [sai, f.peca(forno).salvar()])
	_limpar()
	return certo

# Sem fio nela: a energia vinha da esteira encostada, e dela seguia pra esteira do outro lado.
func test_que_recebia_pela_esteira_tambem_vira() -> bool:
	_montar()
	_abrir([["gerador", 57, 60, 0], ["esteira", 59, 60, 1], ["fornalha", 60, 60, 0], ["esteira", 61, 60, 1], ["fornalha", 62, 60, 0], ["esteira", 63, 60, 1], ["bau", 64, 60, 0]],
		[[57, 60, {"madeira": 10}, {}], [60, 60, {"cobre": 8, "madeira": 4}, {}], [62, 60, {"lingote_estanho": 2}, {}]], [])
	var certo := _em(60, 60).tipo == "fornalha_eletrica" and _em(62, 60).tipo == "fornalha_eletrica"
	_andar(60.0)
	# a primeira faz cobre e manda; a segunda junta com o estanho; o carvão passa por ela sem entupir
	certo = _diz(certo and f.peca(_em(64, 60)).conteudo() == {&"bronze": 2, &"carvao": 2}, [_tudo(), _em(60, 60).tipo, _em(62, 60).tipo])
	_limpar()
	return certo

# Gerador apagado na hora de salvar não muda nada: a rede é que conta.
func test_rede_apagada_conta_e_esteira_solta_nao() -> bool:
	_montar()
	_abrir([["gerador", 57, 60, 0], ["esteira", 59, 60, 1], ["fornalha", 60, 60, 0], ["esteira", 69, 66, 1], ["fornalha", 70, 66, 0], ["fornalha", 74, 74, 0]],
		[[57, 60, {}, {}], [60, 60, {}, {}], [70, 66, {"ferro": 4, "madeira": 9}, {}], [74, 74, {}, {}]], [])
	var certo := _diz(_em(60, 60).tipo == "fornalha_eletrica" and _em(70, 66).tipo == "fornalha" and _em(74, 74).tipo == "fornalha", "tipos")
	# a que ficou a lenha: a madeira de dentro foi pro fogo, e ela já anda sozinha
	var m: Maquina = f.peca(_em(70, 66))
	certo = _diz(certo and m.entrada == {&"ferro": 4} and m.combustivel == {&"madeira": 9}, m.salvar())
	_andar(8.5)
	certo = _diz(certo and m.saida == {&"lingote_ferro": 2} and m.combustivel == {&"madeira": 8}, m.salvar())
	_limpar()
	return certo

# Só vale pra save antigo: a fornalha a lenha de agora, encostada numa esteira ligada, abre como estava.
func test_save_de_agora_nao_muda() -> bool:
	_montar()
	for o: Array in [[&"gerador", 57, 60, 0], [&"esteira", 59, 60, 1], [&"fornalha", 60, 60, 0]]:
		c.colocar(o[0], Vector3i(o[1], Y, o[2]), o[3])
	f.peca(_em(57, 60)).inserir(&"madeira", 5)
	f.peca(_em(60, 60)).inserir(&"madeira", 3, &"entra")
	_andar(2.0)
	var obras: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(f.salvar()))
	c.carregar(obras)
	f.carregar(dentro)
	var m: Maquina = f.peca(_em(60, 60))
	var certo := _diz(_em(60, 60).tipo == "fornalha" and m.entrada == {&"madeira": 3} and m.combustivel.is_empty(), m.salvar())
	_limpar()
	return certo
