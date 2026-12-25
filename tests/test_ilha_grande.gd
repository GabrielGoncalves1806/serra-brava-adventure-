extends RefCounted
# Montar a ilha aos poucos (tarefa I1) dá no mesmo que montar tudo, e não perde nada no caminho.

func _mundo() -> Mundo:
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(12345), Gerador.rio(12345), Terreno.da(12345).bioma)
	Jogo.mundo = m
	Jogo.jogador = null
	Jogo.pessoas.clear()
	Jogo.drops = Drops.new()
	Jogo.inventario = Inventario.new()
	return m

func _limpar(m: Mundo) -> void:
	Jogo.drops.free()
	m.free()

func test_objetos_aos_poucos() -> bool:
	var m := _mundo()
	var de_uma_vez := Objetos.new()
	de_uma_vez.montar(m, 12345)
	var todos := de_uma_vez._vivos.keys()
	de_uma_vez.free()
	m.ocupados.clear()
	var aos_poucos := Objetos.new()
	aos_poucos.montar(m, 12345, false)
	var no_comeco := aos_poucos._vivos.size()
	# perto do começo já está tudo lá
	var falta_perto := todos.filter(func(i: int) -> bool:
		var p := Vector2(i % Mundo.TAM.x - Mundo.MEIO, (i / Mundo.TAM.x) % Mundo.TAM.z - Mundo.MEIO)
		return p.length() < 24 and not aos_poucos._vivos.has(i)).size()
	var passos := 0
	while aos_poucos._vivos.size() < todos.size() and passos < 400:
		aos_poucos._process(0.016)
		passos += 1
	var fim := aos_poucos._vivos.keys()
	todos.sort()
	fim.sort()
	var certo := fim == todos and no_comeco < todos.size() * 0.5 and falta_perto == 0
	if not certo:
		print("no começo ", no_comeco, ", no fim ", fim.size(), " de ", todos.size(), " em ", passos, " passos; faltou perto: ", falta_perto)
	aos_poucos.free()
	_limpar(m)
	return certo

# Salvar antes de terminar de montar: o que foi tirado e a fruta colhida longe continuam valendo.
func test_salvar_no_meio_da_montagem() -> bool:
	var m := _mundo()
	var a := Objetos.new()
	a.montar(m, 12345)
	var arvore: ObjetoMundo = null
	var arbusto: ObjetoMundo = null
	for o: ObjetoMundo in a._vivos.values():
		if Vector2(o.position.x - Mundo.MEIO, o.position.z - Mundo.MEIO).length() > 70:
			if o.tipo == "arvore":
				arvore = o
			elif o.tipo == "arbusto":
				arbusto = o
	var longe := arvore.celula
	var moita := arbusto.celula
	while a.em(longe) != null:
		a.em(longe).golpear(&"machado4")
	arbusto.fruta_em = Jogo.tempo + 50.0
	var salvo: Dictionary = JSON.parse_string(JSON.stringify(a.salvar()))
	a.free()
	m.ocupados.clear()
	var b := Objetos.new()
	b.montar(m, 12345, false)
	b.carregar(salvo)
	var de_novo: Dictionary = JSON.parse_string(JSON.stringify(b.salvar()))  # ainda não chegou lá
	var certo: bool = de_novo["removidos"].size() == salvo["removidos"].size() and de_novo["frutas"].size() == 1
	b.terminar()
	certo = certo and b.em(longe) == null and b.em(moita) != null and b.em(moita).fruta_em > Jogo.tempo
	b.free()
	_limpar(m)
	return certo

func test_chao_aos_poucos() -> bool:
	var v := VisaoMundo.new()
	var antes := Time.get_ticks_msec()
	v.montar(12345, false)
	var ms := Time.get_ticks_msec() - antes
	var total := VisaoMundo.CHUNKS * VisaoMundo.CHUNKS
	var certo := v.pendentes().size() < total and v.pendentes().size() > total / 2 and v._chao.has(Vector3i(Mundo.MEIO / 16, 0, Mundo.MEIO / 16))
	# mexer num chunk que já existe não espera a fila
	v.mundo.definir_bloco(Vector3i(Mundo.MEIO, 40, Mundo.MEIO), Mundo.Bloco.PEDRA)
	v._process(0.0)
	certo = certo and not v._sujos.has(Vector3i(Mundo.MEIO / 16, 0, Mundo.MEIO / 16))
	for i in 300:
		v._process(0.0)
	certo = certo and v.pendentes().is_empty() and v._chao.size() == total
	if not certo or ms > 2500:
		print("começar levou ", ms, " ms; pendentes ", v.pendentes().size(), ", prontos ", v._chao.size())
		certo = false
	v.free()
	return certo

# Partida da ilha pequena: aparece, não abre e o arquivo não muda.
func test_partida_da_ilha_pequena() -> bool:
	var arquivo := "user://ilha_pequena_%d.json" % OS.get_process_id()
	var texto := '{"versao":1,"nome":"Antiga","semente":777,"sistemas":{"jogo":{"tempo":500.0}}}'
	var f := FileAccess.open(arquivo, FileAccess.WRITE)
	f.store_string(texto)
	f.close()
	var era := Salvar.antigo
	Salvar.antigo = arquivo
	var lista := Salvar.partidas().filter(func(p: Dictionary) -> bool: return p["caminho"] == arquivo)
	var certo: bool = lista.size() == 1 and not lista[0]["serve"] and lista[0]["nome"] == "Antiga" and not Salvar.abrir(arquivo)
	certo = certo and FileAccess.get_file_as_string(arquivo) == texto
	Salvar.antigo = era
	DirAccess.remove_absolute(ProjectSettings.globalize_path(arquivo))
	return certo

# Construiu ou cavou onde uma planta ainda ia aparecer: ela não nasce dentro da parede nem no ar.
func test_nada_nasce_dentro_de_construcao() -> bool:
	var m := _mundo()
	Jogo.construcao = Construcao.new()
	Jogo.construcao.montar(m)
	var o := Objetos.new()
	o.montar(m, 12345, false)
	var longe: Array = o._originais.values().filter(func(x: Dictionary) -> bool: return not o._vivos.has(Mundo.indice(x["pos"])))
	var parede: Vector3i = longe[0]["pos"]
	var buraco: Vector3i = longe[50]["pos"]
	Jogo.construcao.colocar(&"cerca", parede, 0)
	m.definir_bloco(buraco + Vector3i.DOWN, Mundo.Bloco.AR)
	o.terminar()
	var certo: bool = m.ocupados[parede] is Estrutura and o.em(parede) == null and o.em(buraco) == null
	certo = certo and o.em(longe[100]["pos"]) != null
	Jogo.construcao.free()
	Jogo.construcao = null
	o.free()
	_limpar(m)
	return certo
