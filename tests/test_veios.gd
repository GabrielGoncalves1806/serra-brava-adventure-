extends RefCounted
# Minério é objeto 3D no mapa (tarefa V3b), com as mesmas exigências de quando era bloco.

const VEIOS := {"veio_cobre": &"cobre", "veio_estanho": &"estanho", "veio_ferro": &"ferro"}

func _montar(mundo: Mundo = null) -> Objetos:
	if mundo == null:
		mundo = Mundo.new()
		mundo.iniciar(Gerador.gerar(12345))
	Jogo.mundo = mundo
	Jogo.jogador = null
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	var o := Objetos.new()
	o.montar(mundo, 12345)
	return o

func _limpar(o: Objetos) -> void:
	o.free()
	Jogo.drops.free()
	Jogo.mundo.free()

func _primeiro(o: Objetos, tipo: String) -> ObjetoMundo:
	for x: ObjetoMundo in o._vivos.values():
		if x.tipo == tipo:
			return x
	return null

func test_os_tres_nascem_no_chao() -> bool:
	var o := _montar()
	var certo := true
	for tipo: String in VEIOS:
		var v := _primeiro(o, tipo)
		if v == null or not Jogo.mundo.solido(v.celula + Vector3i.DOWN) or Jogo.mundo.solido(v.celula):
			print("Problema com ", tipo)
			certo = false
	_limpar(o)
	return certo

func test_chao_do_jogo_nao_tem_minerio() -> bool:
	var v := VisaoMundo.new()
	v.montar(12345)
	var certo := v.mundo.blocos.count(Mundo.Bloco.COBRE) + v.mundo.blocos.count(Mundo.Bloco.ESTANHO) \
		+ v.mundo.blocos.count(Mundo.Bloco.FERRO) == 0
	v.free()
	return certo

# [veio, ferramenta, golpes até quebrar; 0 = nem arranha]
func test_picareta_certa_e_golpes_de_antes() -> bool:
	var o := _montar()
	var certo := true
	for caso: Array in [
		["veio_cobre", &"", 0], ["veio_cobre", &"machado4", 0], ["veio_cobre", &"picareta1", 0], ["veio_cobre", &"picareta2", 6],
		["veio_estanho", &"picareta1", 0], ["veio_estanho", &"picareta2", 7],
		["veio_ferro", &"picareta2", 0], ["veio_ferro", &"picareta3", 5],
	]:
		var v := _primeiro(o, caso[0])
		var cheia := v.vida
		var onde := v.celula
		var golpes := 0
		var recusou := false
		while golpes < 20 and not recusou and o.em(onde) != null:
			recusou = v.golpear(caso[1]) != ""
			golpes += 1
		if caso[2] == 0:
			certo = certo and recusou and v.vida == cheia
		else:
			var d: Drop = Jogo.drops.lista()[-1]
			certo = certo and golpes == caso[2] and d.id == VEIOS[caso[0]] and d.n == 4
		if not certo:
			print(caso, " levou ", golpes, ", recusou: ", recusou)
			break
	_limpar(o)
	return certo

func test_minerado_continua_minerado() -> bool:
	var o := _montar()
	var onde := _primeiro(o, "veio_cobre").celula
	while o.em(onde) != null:
		o.em(onde).golpear(&"picareta4")
	Jogo.tempo += 10 * 240
	o.renascer()
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(o.salvar()))
	o.carregar(salvo)
	var certo := o.em(onde) == null
	Jogo.tempo = 0.0
	_limpar(o)
	return certo

# Save de quando minério era bloco: onde já foi cavado, ou onde puseram terra em cima, não nasce veio.
func test_save_antigo_nao_deixa_veio_flutuando() -> bool:
	var o := _montar()
	var cavado := _primeiro(o, "veio_cobre").celula
	var coberto := _primeiro(o, "veio_estanho").celula
	Jogo.mundo.definir_bloco(cavado + Vector3i.DOWN, Mundo.Bloco.AR)
	Jogo.mundo.definir_bloco(coberto, Mundo.Bloco.TERRA)
	o.carregar({"removidos": [], "frutas": []})
	var certo := o.em(cavado) == null and o.em(coberto) == null and not Jogo.mundo.ocupados.has(cavado) \
		and _primeiro(o, "veio_cobre") != null
	_limpar(o)
	return certo

# Save de quando a ilha tinha mais veios: o minerado pode ser um que não nasce mais.
func test_save_com_veio_que_nao_existe_mais() -> bool:
	var o := _montar()
	var total := o._vivos.size()
	var fantasma := Mundo.indice(Vector3i(Mundo.MEIO, 60, Mundo.MEIO))
	o.carregar({"removidos": [[fantasma, 0.0]], "frutas": []})
	Jogo.tempo += 10 * 240
	o.renascer()
	var certo := not o._removidos.has(fantasma) and o._vivos.size() == total
	Jogo.tempo = 0.0
	_limpar(o)
	return certo

func test_toda_ilha_tem_os_tres_e_sem_exagero() -> bool:
	var certo := true
	for semente: int in [1, 2, 3, 777, 12345, 99147, 99999]:
		var conta := {Mundo.Bloco.COBRE: 0, Mundo.Bloco.ESTANHO: 0, Mundo.Bloco.FERRO: 0}
		for v: Dictionary in Gerador.objetos(semente, PackedByteArray()):
			if v["tipo"] is int:
				conta[v["tipo"]] += 1
		var soma: int = conta.values().reduce(func(a: int, b: int) -> int: return a + b)
		if conta.values().min() < 20 or soma < 130 or soma > 320:
			print("Semente ", semente, ": ", conta)
			certo = false
	return certo
