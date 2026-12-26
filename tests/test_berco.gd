extends RefCounted
# A mina nasce sozinha na ilha (tarefa W23): uma vez só, num lugar bom, sem encostar no que é de alguém, e nada fica boiando na boca dela.

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _abrir(semente: int, nasce := true) -> Principal:
	Jogo.semente = semente
	Berco.ligado = nasce
	var p := Principal.new()
	Engine.get_main_loop().root.add_child(p)
	return p

func _fechar(p: Principal) -> void:
	p.get_parent().remove_child(p)
	p.free()
	Berco.ligado = false
	Jogo.semente = 0
	Jogo.tempo = 0.0

func test_nasce_uma_vez_e_volta_do_save() -> bool:
	var p := _abrir(12345)
	var ms := Jogo.masmorras
	var d := ms.lista[0]
	var porta := d.porta_de_fora()
	var certo := [ms.lista.size() == 1, d.planta.id == "mina", Vector2(porta.x - 128, porta.z - 128).length() < 110.0, d.desce <= Berco.DEGRAUS + 10, Berco.pra_que_lado("mina") != ""]
	Berco.nascer()
	certo.append(ms.lista.size() == 1)
	# de volta do save, no mesmo lugar, sem procurar outro
	certo.append(Salvar.salvar() == OK)
	var salvo := FileAccess.get_file_as_string(Salvar.caminho)
	_fechar(p)
	Jogo.semente = 0
	Berco.ligado = true
	var q := Principal.new()
	Engine.get_main_loop().root.add_child(q)
	certo.append_array([Jogo.masmorras.lista.size() == 1, Jogo.masmorras.lista[0].porta_de_fora() == porta, not salvo.is_empty()])
	# nada do mapa ficou em cima do chão que ela abriu, montado ou por montar
	q.objetos.terminar()
	var no_ar := 0
	for i: int in q.objetos._vivos:
		no_ar += 1 if Jogo.mundo.aberta(q.objetos._originais.get(i, {"pos": Vector3i(-999, 0, 0)})["pos"]) else 0
	certo.append(no_ar == 0)
	var torre := Jogo.masmorras.lista[0].vivas.moveis.filter(func(m: MovelDeMasmorra) -> bool: return m is EntradaDaMina)
	certo.append(torre.size() == 1 and torre[0].celulas().size() == 8)
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Salvar.caminho))
	_fechar(q)
	return _deu(certo)

# Quanto um lugar vale: perto da casa de alguém, na serra e longe demais valem menos.
func test_a_nota_do_lugar() -> bool:
	var p := _abrir(777, false)
	var campo := Vector3i.ZERO
	for i in 60 * 60:  # um lugar de campo, na distância boa
		var x := 68 + i % 60 * 2
		var z := 68 + i / 60 * 2
		var c := Vector3i(x, Jogo.mundo.altura(x, z), z)
		var longe := Vector2(x - 128, z - 128).length()
		if campo == Vector3i.ZERO and longe > 50.0 and longe < 75.0 and Jogo.mundo.bioma(Vector3(c)) == Terreno.Bioma.CAMPO and Vector2(x, z).distance_to(Vector2(Jogo.covil.lugar.x, Jogo.covil.lugar.z)) > 60.0:
			campo = c
	var vale := func(porta: Vector3i, degraus: int, obras: Array[Vector2]) -> float: return Berco.nota(obras).call({"porta": porta, "desce": degraus})
	var nada: Array[Vector2] = []
	var casa: Array[Vector2] = [Vector2(campo.x + 5, campo.z)]
	var certo := [campo != Vector3i.ZERO, vale.call(campo, 20, casa) < vale.call(campo, 20, nada), vale.call(campo, 44, nada) < vale.call(campo, 20, nada), vale.call(Vector3i(130, 40, 130), 20, nada) < vale.call(campo, 20, nada)]
	Jogo.masmorras.nao_coube("mina")
	Jogo.masmorras.nao_coube("mina")
	Berco.ligado = true
	Berco.nascer()
	certo.append(Jogo.masmorras.lista.is_empty())  # já tentou o bastante: não procura a cada vez que se abre
	_fechar(p)
	return _deu(certo)
