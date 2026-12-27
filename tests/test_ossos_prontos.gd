extends RefCounted
# Ossos calculados por quem chama, e onde uma reta encosta na pele dobrada (tarefa H1). Prova com o modelo do dragão.

var sorte := RandomNumberGenerator.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _torcido(pai: Node3D) -> Esqueleto:
	var e := Esqueleto.new("dragao", pai)
	sorte.seed = 11
	for nome: String in e.nomes():
		e.girar_em(nome, Vector3(sorte.randf_range(-0.4, 0.4), sorte.randf_range(-0.4, 0.4), sorte.randf_range(-0.4, 0.4)))
	e.deslocar("quadril", Vector3(0.1, -0.4, 0.2))
	e.vestir()
	return e

func _ossos(e: Esqueleto) -> Array[Transform3D]:
	var todos: Array[Transform3D] = []
	for nome: String in e.nomes():
		todos.append(e.agora(nome))
	return todos

# Os dois caminhos dão a mesma pele, e o que está preso num osso acompanha.
func test_a_pele_sai_igual_pelos_dois_caminhos() -> bool:
	var pai := Node3D.new()
	var a := _torcido(pai)
	var b := Esqueleto.new("dragao", pai)
	var preso := b.prender("cabeca")
	b.vestir_pronto(_ossos(a))
	var pior := 0.0
	for k in a._linhas.size():
		pior = maxf(pior, (a._linhas[k] - b._linhas[k]).length())
	var certo := [pior < 0.0005, preso.position.distance_to(a.agora("cabeca").origin) < 0.001, b.agora("cabeca").origin.distance_to(a.agora("cabeca").origin) < 0.001]
	b.vestir()  # e voltar pro outro caminho volta pros giros dele, que ninguém mexeu
	certo.append(b.agora("cabeca").origin.distance_to(b.casa("cabeca")) < 0.001)
	pai.free()
	return _deu(certo, "a pele difere em %f" % pior)

# Mira num ponto da pele dobrada: a reta encosta ali, ou em coisa que está na frente, e nunca depois.
func test_a_reta_encosta_na_pele_dobrada() -> bool:
	var pai := Node3D.new()
	var e := _torcido(pai)
	var tudo := e.pele.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var passou := 0
	var errou := 0
	for tentativa in 60:
		var i := sorte.randi() % v.size()
		if fposmod(dela[i * 4], 1.0) < 0.99 * 0.998:  # só ponto que é de um osso só: nele a conta é exata
			continue
		var osso: String = e.nomes()[int(dela[i * 4])]
		var ponto := e.agora(osso) * (v[i] - e.casa(osso))
		var de := ponto + Vector3(sorte.randf_range(-1, 1), sorte.randf_range(0.2, 1), sorte.randf_range(-1, 1)).normalized() * 12.0
		var achou := e.encostar(de, (ponto - de).normalized())
		passou += 1
		if not achou.is_empty() and de.distance_to(achou[1]) > de.distance_to(ponto) + 0.12:
			errou += 1
		if achou.is_empty():  # na beira de uma face pode escapar uma ou outra
			errou += 1
	var longe := e.encostar(Vector3(0, 40, -9), Vector3.BACK).is_empty()
	pai.free()
	return _deu([passou > 20, errou <= passou / 10, longe], "%d de %d" % [errou, passou])
