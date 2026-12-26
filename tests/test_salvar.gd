extends RefCounted
# Abre o jogo, mexe, salva, fecha, abre de novo e compara.

var ARQUIVO := "user://save_de_teste_%d.json" % OS.get_process_id()  # vários testes podem rodar juntos

func _abrir() -> Principal:
	Salvar.caminho = ARQUIVO
	var p: Principal = load("res://scenes/principal.tscn").instantiate()
	Engine.get_main_loop().root.add_child(p)
	return p

func _limpar() -> void:
	for fim in [".json", ".tmp", "_quebrado.json", "_anterior.json"]:
		if FileAccess.file_exists(ARQUIVO.get_basename() + fim):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(ARQUIVO.get_basename() + fim))
	Salvar.caminho = "user://save_teste_%d.json" % OS.get_process_id()
	Salvar._bloqueado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func _escrever(texto: String) -> void:
	var f := FileAccess.open(ARQUIVO, FileAccess.WRITE)
	f.store_string(texto)
	f.close()

func test_fecha_abre_e_ta_tudo_la() -> bool:
	_limpar()
	Jogo.semente = 777
	var p := _abrir()
	await Engine.get_main_loop().physics_frame
	var buraco := Vector3i(134, Jogo.mundo.altura(134, 134) - 1, 134)
	var torre := Vector3i(124, Jogo.mundo.altura(124, 124), 124)
	Jogo.mundo.definir_bloco(buraco, Mundo.Bloco.AR)
	Jogo.mundo.definir_bloco(torre, Mundo.Bloco.TERRA)
	p.objetos.terminar()
	var arvore: ObjetoMundo = p.objetos._vivos.values().filter(func(o: ObjetoMundo) -> bool: return o.tipo == "arvore")[0]
	var toco := arvore.celula
	while p.objetos.em(toco) != null:
		arvore.golpear(&"machado4")
	p.jogador.corpo.position = Vector3(130.5, Jogo.mundo.altura(130, 124), 124.5)
	p.jogador.inventario.adicionar(&"madeira", 7)
	p.jogador.inventario.adicionar(&"machado1", 1)
	p.jogador.selecionar(1)
	p.jogador.camera_rig.alternar()
	Jogo.tempo = 500.0
	var pos := p.jogador.corpo.position
	var certo := Salvar.salvar() == OK
	p.free()
	Jogo.semente = 0
	Jogo.tempo = 0.0

	p = _abrir()
	certo = certo and Jogo.semente == 777 and Jogo.tempo >= 500.0
	certo = certo and Jogo.mundo.bloco(buraco) == Mundo.Bloco.AR and Jogo.mundo.bloco(torre) == Mundo.Bloco.TERRA
	certo = certo and p.visao.pendentes().size() > VisaoMundo.CHUNKS * VisaoMundo.CHUNKS / 2  # em volta dele já está com os blocos salvos; o resto vai redesenhar
	p.objetos.terminar()
	certo = certo and p.objetos.em(toco) == null and p.objetos._vivos.size() > 500
	certo = certo and p.jogador.corpo.position.is_equal_approx(pos) and p.jogador.mao() == &"machado1"
	certo = certo and p.jogador.inventario.contar(&"madeira") == 7 and p.jogador.camera_rig.modo == CameraRig.Modo.TERCEIRA
	var ids := Jogo.drops.lista().map(func(d: Drop) -> String: return "%s:%d" % [d.id, d.n])
	certo = certo and ids.filter(func(id: String) -> bool: return not id.begins_with("muda_")) == ["madeira:5", "cipo:1"]  # a muda cai às vezes
	p.free()
	_limpar()
	return certo

func test_carregar_com_o_jogo_aberto_desfaz() -> bool:
	_limpar()
	var p := _abrir()
	Salvar.salvar()
	var chao := Vector3i(134, Jogo.mundo.altura(134, 134) - 1, 134)
	var antes: int = Jogo.mundo.bloco(chao)
	Jogo.mundo.definir_bloco(chao, Mundo.Bloco.AR)
	p.jogador.inventario.adicionar(&"pedra", 9)
	var certo := Salvar.carregar() and Jogo.mundo.bloco(chao) == antes and p.jogador.inventario.contar(&"pedra") == 0
	p.free()
	_limpar()
	return certo

func test_versao_desconhecida_nao_e_sobrescrita() -> bool:
	_limpar()
	var texto := '{"versao":99,"semente":5,"sistemas":{}}'
	_escrever(texto)
	var p := _abrir()
	var certo := Salvar.salvar() != OK and FileAccess.get_file_as_string(ARQUIVO) == texto
	p.free()
	_limpar()
	return certo

func test_save_quebrado_vira_copia_e_o_jogo_abre() -> bool:
	_limpar()
	_escrever('{"versao":1,"sem')
	var p := _abrir()
	var certo := Salvar.salvar() == OK and FileAccess.file_exists(ARQUIVO.get_basename() + "_quebrado.json")
	p.free()
	_limpar()
	return certo
