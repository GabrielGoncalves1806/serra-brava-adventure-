extends RefCounted
# Energia que tem conta (tarefa A22): cada fonte dá um tanto, cada máquina usa um tanto, e quando falta tudo anda mais devagar.

const Y := Mundo.NIVEL_AGUA + 1
const DIA := 240.0
const DA := {"roda_agua": 6, "gerador": 4}
const USA := {"serraria": 3, "fornalha_eletrica": 2, "quebrador": 1, "colocador": 1, "filtro": 1, "bomba": 1, "esteira": 0, "triturador": 4, "portal": 6}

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

func _por(id: StringName, x: int, z: int, giro := 0, y := Y) -> Estrutura:
	c.colocar(id, Vector3i(x, y, z), giro)
	return c.em(Vector3i(x, y, z))

func _gerador(x: int, z: int) -> Estrutura:
	var g := _por(&"gerador", x, z)
	f.peca(g).inserir(&"madeira", 30)
	return g

func _serraria(x: int, z: int) -> Estrutura:
	return _por(&"serraria", x, z)

# Quantas receitas cada uma termina em tantos segundos, sem nunca faltar madeira nem lugar.
func _produz(quais: Array, segundos: float) -> Array:
	var fez := quais.map(func(_e: Estrutura) -> int: return 0)
	for i in roundi(segundos * 20):
		for e: Estrutura in quais:
			var m: Maquina = f.peca(e)
			m.entrada = {&"cobre": 30} if m.tipo == "fornalha_eletrica" else {&"madeira": 30}
			m.saida.clear()
		f.passo(0.05)
		for k in quais.size():
			fez[k] += int((f.peca(quais[k]) as Maquina).terminou)
	return fez

func _certo(partes: Array) -> bool:
	if partes.all(func(x: Variant) -> bool: return x == true):
		return true
	print("   ", partes)
	return false

func test_a_tabela() -> bool:
	var certo := []
	for id: String in Estrutura.ESTRUTURAS:
		var dela: Dictionary = Estrutura.ESTRUTURAS[id]
		if dela.has("usa") and USA.has(id):
			certo.append(typeof(dela["usa"]) == TYPE_INT and dela["usa"] == USA[id])
		if dela.has("fonte") and DA.has(id):
			certo.append(typeof(dela["fonte"]) == TYPE_INT and dela["fonte"] == DA[id])
	return _certo(certo + [certo.size() == USA.size() + DA.size()])

# A fábrica de quem já joga: roda, serraria, fornalha elétrica e esteira. Com o gerador apagado, tudo cheio.
func test_a_fabrica_de_hoje_anda_igual() -> bool:
	_montar()
	var roda := _por(&"roda_agua", 60, 65, 0, Y - 1)
	var serra := _serraria(60, 58)
	var forno := _por(&"fornalha_eletrica", 64, 58)
	var gerador := _por(&"gerador", 68, 58)
	_por(&"esteira", 62, 58, 1)
	f.ligar(roda, serra)
	f.ligar(serra, forno)
	f.ligar(forno, gerador)
	f.passo(0.05)
	var r := f.energia.rede(serra)
	var certo := [r.gera == 6, r.usa == 5, r.passo() == 1.0, _produz([serra, forno], 60.0) == [24, 30]]
	f.peca(gerador).inserir(&"madeira", 2)
	f.passo(0.05)
	f.passo(0.05)
	certo.append(f.energia.rede(serra).gera == 10)
	_limpar()
	return _certo(certo)

# 4 de força pra 6 de uso: as duas fazem dois terços do que fariam, e nenhuma para.
func test_faltou_anda_mais_devagar_na_proporcao() -> bool:
	_montar()
	var g := _gerador(50, 50)
	var a := _serraria(56, 50)
	var b := _serraria(60, 50)
	f.ligar(g, a)
	f.passo(0.05)  # o gerador pega fogo
	var so_uma: Array = _produz([a], 60.0)
	f.ligar(a, b)
	f.passo(0.05)
	var r := f.energia.rede(b)
	var certo := [so_uma == [24], r.gera == 4, r.usa == 6, is_equal_approx(r.passo(), 4.0 / 6.0)]
	var as_duas := _produz([a, b], 60.0)
	certo.append(as_duas == [16, 16])
	certo.append(f.trabalhando(a) and f.trabalhando(b) and f.motivo(a) == "")
	# outro gerador na mesma rede: volta a andar cheio
	var g2 := _gerador(50, 54)
	f.ligar(g2, g)
	f.passo(0.05)
	f.passo(0.05)
	certo.append(f.energia.rede(a).gera == 8 and f.energia.rede(a).passo() == 1.0)
	_limpar()
	return _certo(certo)

func test_uma_rede_nao_pesa_na_outra() -> bool:
	_montar()
	var g := _gerador(50, 50)
	var a := _serraria(56, 50)
	f.ligar(g, a)
	var g2 := _gerador(50, 40)
	var b := _serraria(56, 40)
	var c2 := _serraria(60, 40)
	f.ligar(g2, b)
	f.ligar(b, c2)
	var sozinho := _por(&"poste", 80, 40)
	f.passo(0.05)
	f.passo(0.05)
	var certo := [f.energia.rede(a).passo() == 1.0, f.energia.rede(b).passo() < 1.0, f.energia.rede(a) != f.energia.rede(b), f.energia.rede(b) == f.energia.rede(c2)]
	# sem fonte também se sabe o que falta
	var solta := _serraria(70, 40)
	f.ligar(solta, sozinho)
	f.passo(0.05)
	var r := f.energia.rede(sozinho)
	certo.append(r != null and r.gera == 0 and r.usa == 3 and r.passo() == 0.0 and not f.energia.energizado(solta))
	_limpar()
	return _certo(certo)

# A esteira leva menos, e a bomba rega mais devagar.
func test_esteira_e_bomba_tambem_sentem() -> bool:
	var tempos := []
	var cresceu := []
	for quantas: int in [0, 3]:
		_montar()
		var g := _gerador(50, 50)
		var antes := g
		for i in quantas:
			var s := _serraria(54 + i * 4, 50)
			f.ligar(antes, s)
			antes = s
		var e := _por(&"esteira", 50, 56)
		f.ligar(g, e)
		var bomba := _por(&"bomba", 52, 63)
		_por(&"calha", 52, 62)
		var canteiro := _por(&"canteiro", 52, 61)
		f.ligar(e, bomba)
		f.passo(0.05)
		f.passo(0.05)
		f.peca(e).inserir(&"pedra", 1)
		var levou := 0.0
		while f.peca(e).andou < 1.0 and levou < 60.0:
			f.passo(0.05)
			levou += 0.05
		tempos.append(levou)
		Jogo.tempo = 100.0
		canteiro.plantar("milho", 100.0)
		for i in 200:
			f.passo(0.05)
		cresceu.append(100.0 - canteiro.plantado_em)  # segundos que a água adiantou
		_limpar()
	Jogo.tempo = 0.0
	var anda := 4.0 / 10.0  # três serrarias e a bomba
	return _certo([absf(tempos[1] - tempos[0] / anda) < 0.11, is_equal_approx(snappedf(cresceu[0], 0.01), 8.0), is_equal_approx(snappedf(cresceu[1], 0.01), snappedf(8.0 * anda, 0.01))])

# Desligada: para, sai da conta, e o fio continua passando por ela. Vai no save.
func test_desligada() -> bool:
	_montar()
	var g := _gerador(50, 50)
	var a := _serraria(56, 50)
	var b := _serraria(60, 50)
	f.ligar(g, a)
	f.ligar(a, b)
	f.desligar(a, true)
	f.passo(0.05)
	f.passo(0.05)
	var certo := [f.energia.rede(b).usa == 3, _produz([a, b], 30.0) == [0, 12], not f.trabalhando(a), f.motivo(a) != ""]
	var obras: Dictionary = JSON.parse_string(JSON.stringify(c.salvar()))
	var dentro: Dictionary = JSON.parse_string(JSON.stringify(f.salvar()))
	c.carregar(obras)
	f.carregar(dentro)
	a = c.em(Vector3i(56, Y, 50))
	b = c.em(Vector3i(60, Y, 50))
	g = c.em(Vector3i(50, Y, 50))
	f.passo(0.05)
	certo.append_array([a.desligada, not b.desligada, f.energia.rede(b).usa == 3])
	f.desligar(a, false)
	f.passo(0.05)
	certo.append_array([f.energia.rede(b).usa == 6, _produz([a], 30.0)[0] > 0])
	# gerador desligado não dá nem queima
	f.desligar(g, true)
	f.passo(0.05)
	var lenha: int = f.peca(g).conteudo()[&"madeira"]
	for i in 100:
		f.passo(DIA / 20.0)
	certo.append_array([f.energia.rede(b).gera == 0, not f.energia.energizado(b), f.peca(g).conteudo()[&"madeira"] == lenha])
	_limpar()
	return _certo(certo)

# Uma madeira por dia: uma árvore plantada dá 5 em três dias, e o gerador que cuida dela queima 3.
func test_o_gerador_se_paga() -> bool:
	_montar()
	var g := _gerador(50, 50)
	for i in roundi(3 * DIA * 2):
		f.passo(0.5)
	var gastou: int = 30 - int(f.peca(g).conteudo()[&"madeira"])
	_limpar()
	return _certo([Maquina.QUEIMA_S == DIA, float(Dados.const_("dia_segundos")) == DIA, gastou >= 2 and gastou <= 3])

func test_o_que_se_le() -> bool:
	_montar()
	var g := _gerador(50, 50)
	var a := _serraria(56, 50)
	var poste := _por(&"poste", 56, 55)
	f.ligar(g, a)
	f.ligar(a, poste)
	f.passo(0.05)
	f.passo(0.05)
	var certo := [f.energia.rede(a).texto() == "Rede: gera 4, usa 3", LinhaDaRede.de(poste) == "Rede: gera 4, usa 3", LinhaDaRede.de(a) == LinhaDaRede.de(g), LinhaDaRede.de(null) == ""]
	var b := _serraria(60, 50)
	f.ligar(a, b)
	f.passo(0.05)
	certo.append(LinhaDaRede.de(poste) == "Rede: gera 4, usa 6. Falta força: tudo anda a 66%")
	certo.append(LinhaDaRede.de(_por(&"bau", 70, 50)) == "" and LinhaDaRede.de(_por(&"serraria", 74, 50)) == "" and LinhaDaRede.de(_por(&"esteira", 58, 55)) == "")
	_limpar()
	return _certo(certo)
