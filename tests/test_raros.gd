extends RefCounted
# O drop raro (tarefa J4): a conta bate com a porcentagem escrita, e cai como coisa rara.

const MEIO := Vector3(20.5, 34, 20.5)
var fauna: Fauna

func _montar() -> void:
	var m := Mundo.new()
	for x in 40:
		for z in 40:
			m.blocos[Mundo.indice(Vector3i(x, 33, z))] = Mundo.Bloco.TERRA
	Jogo.mundo = m
	Jogo.tempo = 60.0
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	fauna = Fauna.new()
	fauna.sorte.seed = 5
	fauna.montar(m)

func _limpar() -> void:
	fauna.free()
	Jogo.drops.free()
	Jogo.mundo.free()
	Jogo.tempo = 0.0

func _com_raros() -> Array:
	return Animal.ESPECIES.keys().filter(func(e: String) -> bool: return not Raros.de(e).is_empty())

# Até quatro desvios: com a sorte fixa, não falha por azar.
func _bate(saiu: int, chance: float, de: int) -> bool:
	return absf(saiu - chance * de) <= 4.0 * sqrt(de * chance * (1.0 - chance)) + 1.0

func test_todo_bicho_do_mundo_tem_raro_que_existe() -> bool:
	var certo := true
	for e: String in Animal.ESPECIES:
		var chefe := e in ["rei_da_mina", "dragao", "aranha_rainha", "aranhinha", "slimezinho"]
		if Raros.de(e).is_empty() != chefe:
			print(e, ": ", Raros.de(e))
			certo = false
		for id: String in Raros.de(e):
			var chance: float = Raros.de(e)[id]
			if not Dados.itens.has(id) or chance <= 0.0 or chance > 0.25:
				print(e, " solta ", id, " com ", chance)
				certo = false
	return certo

func test_vinte_mil_sorteios_batem_com_a_tabela() -> bool:
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 99
	var certo := true
	for e: String in _com_raros():
		for vezes: float in [1.0, 2.0]:
			var conta := {}
			for i in 20000:
				for id in Raros.sortear(e, sorte, vezes):
					conta[String(id)] = conta.get(String(id), 0) + 1
			for id: String in Raros.de(e):
				if not _bate(conta.get(id, 0), Raros.de(e)[id] * vezes, 20000):
					print(e, " ", id, ": saiu ", conta.get(id, 0), " em 20000, e a tabela diz ", Raros.de(e)[id] * vezes)
					certo = false
	return certo

# Mil goblins de verdade, derrubados: o que cai no chão, o que o aviso diz e o que o Diário anota.
func test_mil_bichos_derrubados() -> bool:
	_montar()
	var avisos := []
	var feitos := {}
	var ouve := func(texto: String) -> void: avisos.append(texto)
	var anota := func(oque: String, n: int) -> void: feitos[oque] = feitos.get(oque, 0) + n
	Eventos.aviso.connect(ouve)
	Eventos.fez.connect(anota)
	for i in 1000:
		var g := fauna.criar("goblin", MEIO)
		g.apanhar(999.0, MEIO + Vector3.BACK)
		g.free()
	Eventos.aviso.disconnect(ouve)
	Eventos.fez.disconnect(anota)
	var no_chao := {}
	for d in Jogo.drops.lista():
		if d.raridade != "":
			no_chao[String(d.id)] = no_chao.get(String(d.id), 0) + d.n
	var certo := true
	for id: String in Raros.de("goblin"):
		var dito: String = "Drop raro: %s (%s)" % [Dados.nome(StringName(id)), Raros.por_cento(Raros.de("goblin")[id])]
		var n: int = no_chao.get(id, 0)
		if not _bate(n, Raros.de("goblin")[id], 1000) or avisos.count(dito) != n or feitos.get("raro:goblin:" + id, 0) != n:
			print(id, ": no chão ", n, ", avisos ", avisos.count(dito), ", no Diário ", feitos.get("raro:goblin:" + id, 0))
			certo = false
	_limpar()
	return certo

func test_certo_solta_sempre_e_o_da_presa_do_outro_nunca() -> bool:
	_montar()
	var sorte := RandomNumberGenerator.new()
	sorte.seed = 3
	var certo := true
	for e: String in _com_raros():
		for i in 200:
			certo = certo and not Raros.sortear(e, sorte, 1.0, true).is_empty()
	for i in 200:  # morto por outro bicho: nada
		var g := fauna.criar("goblin", MEIO)
		g.apanhar(999.0, MEIO + Vector3.BACK, 1.0, false)
		g.free()
	certo = certo and Jogo.drops.lista().is_empty()
	_limpar()
	return certo

func test_o_brilho_vai_no_save_e_a_partida_antiga_abre() -> bool:
	_montar()
	Jogo.drops.soltar(&"casaco", 1, MEIO).realcar("raro")
	Jogo.drops.soltar(&"pele", 2, MEIO)
	var guardado: Dictionary = JSON.parse_string(JSON.stringify(Jogo.drops.salvar()))
	Jogo.drops.free()
	Jogo.drops = Drops.new()
	Jogo.drops.carregar(guardado)
	var lista := Jogo.drops.lista()
	var certo: bool = lista.size() == 2 and lista[0].raridade == "raro" and lista[1].raridade == "" and guardado["itens"][1].size() == 5
	_limpar()
	return certo

func test_por_cento() -> bool:
	return Raros.por_cento(0.03) == "3%" and Raros.por_cento(0.015) == "1,5%" and Raros.por_cento(0.1) == "10%"
