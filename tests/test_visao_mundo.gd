extends RefCounted

func test_ilha_inteira_e_so_refaz_o_que_mudou() -> bool:
	var vm := VisaoMundo.new()
	var antes := Time.get_ticks_msec()
	vm.montar()
	var ms := Time.get_ticks_msec() - antes
	var certo := ms < 3000
	if not certo:
		print("Montar demorou ", ms, " ms")
	# todo chunk tem chão
	for x in VisaoMundo.CHUNKS:
		for z in VisaoMundo.CHUNKS:
			certo = certo and vm._chao[Vector3i(x, 0, z)].mesh != null
	vm.mundo.definir_bloco(Vector3i(40, 40, 40), Mundo.Bloco.PEDRA)  # meio do chunk
	certo = certo and vm.pendentes() == [Vector3i(2, 0, 2)]
	vm._process(0.0)
	certo = certo and vm.pendentes().is_empty()
	vm.mundo.definir_bloco(Vector3i(48, 40, 40), Mundo.Bloco.PEDRA)  # borda com o vizinho
	certo = certo and vm.pendentes().size() == 2
	vm.free()
	return certo

func test_veios_viram_bloco() -> bool:
	var blocos := Gerador.gerar_com_veios(12345)
	return blocos.count(Mundo.Bloco.COBRE) > 0 and blocos.count(Mundo.Bloco.ESTANHO) > 0 \
		and blocos.count(Mundo.Bloco.FERRO) > 0
