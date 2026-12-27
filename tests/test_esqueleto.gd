extends RefCounted
# O bicho de pele inteira (tarefa L127): a malha com os ossos dentro, a conta dos ossos, a perna que alcança e a corrente que atrasa. Prova com o modelo do dragão.

var sorte := RandomNumberGenerator.new()

func _deu(certo: Array, o_que := "") -> bool:
	if certo.has(false):
		push_error("%s %s" % [o_que, certo])
	return not certo.has(false)

func _novo() -> Array:
	var pai := Node3D.new()
	return [pai, Esqueleto.new("dragao", pai)]

func _torcer(e: Esqueleto) -> void:
	sorte.seed = 11
	for nome: String in e.nomes():
		e.girar_em(nome, Vector3(sorte.randf_range(-0.5, 0.5), sorte.randf_range(-0.5, 0.5), sorte.randf_range(-0.5, 0.5)))

# Um desenho só, e todo ponto da pele com peso inteiro em ossos que existem.
func test_a_pele_e_uma_malha_so() -> bool:
	var par := _novo()
	var e: Esqueleto = par[1]
	var malha := e.pele.mesh
	var tudo := malha.surface_get_arrays(0)
	var dela: PackedFloat32Array = tudo[Mesh.ARRAY_CUSTOM0]
	var certo := [malha.get_surface_count() == 1, par[0].find_children("*", "MeshInstance3D", true, false).size() == 1, dela.size() == tudo[Mesh.ARRAY_VERTEX].size() * 4]
	# no OpenGL, do formato de um byte só chega o primeiro número: tem que ser ponto flutuante
	certo.append((malha.surface_get_format(0) >> Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT) & Mesh.ARRAY_FORMAT_CUSTOM_MASK == Mesh.ARRAY_CUSTOM_RGBA_FLOAT)
	var inteiro := true
	for v in dela.size() / 4:
		var soma := 0.0
		for k in range(v * 4, v * 4 + 4):
			inteiro = inteiro and dela[k] >= 0.0 and int(dela[k]) < e.nomes().size()
			soma += fposmod(dela[k], 1.0) / 0.998
		inteiro = inteiro and absf(soma - 1.0) < 0.01
	certo.append(inteiro)
	par[0].free()
	return _deu(certo)

# O arquivo vem sem a normal: a que o jogo conta é a da face, inteira, e virada pro lado que se vê.
func test_a_normal_e_a_de_cada_face() -> bool:
	var par := _novo()
	var tudo: Array = par[1].pele.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = tudo[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = tudo[Mesh.ARRAY_NORMAL]
	var faces: PackedInt32Array = tudo[Mesh.ARRAY_INDEX]
	var tortas := 0
	var volume := 0.0
	for t in range(0, faces.size(), 3):
		var a := v[faces[t]]
		var fora := (v[faces[t + 2]] - a).cross(v[faces[t + 1]] - a)
		volume += a.dot(fora) / 6.0
		for k in 3:
			tortas += int(n[faces[t + k]].distance_to(fora.normalized()) > 0.01)
	par[0].free()
	var cena: Node = load("res://assets/modelos/dragao.glb").instantiate()
	var m: MeshInstance3D = cena.find_children("*", "MeshInstance3D", true, false)[0]
	var sem: bool = m.mesh.surface_get_arrays(0)[Mesh.ARRAY_NORMAL] == null
	cena.free()
	return _deu([n.size() == v.size(), tortas == 0, volume > 1.0, sem], "%d tortas, volume %.1f" % [tortas, volume])

# O que vai pro shader dobra a pele pra onde `agora` diz que o osso está; e em repouso ela fica como foi feita.
func test_o_shader_recebe_a_mesma_conta() -> bool:
	var par := _novo()
	var e: Esqueleto = par[1]
	var certo := []
	for torce: bool in [false, true]:
		if torce:
			_torcer(e)
			e.deslocar("quadril", Vector3(0.1, -0.4, 0.2))
		e.vestir()
		var pior := 0.0
		for k in e.nomes().size():
			var nome: String = e.nomes()[k]
			var p := e.casa(nome) + Vector3(0.1, 0.2, -0.3)
			var quer := e.agora(nome) * Vector3(0.1, 0.2, -0.3)
			var v := Vector4(p.x, p.y, p.z, 1.0)
			pior = maxf(pior, quer.distance_to(Vector3(e._linhas[k * 3].dot(v), e._linhas[k * 3 + 1].dot(v), e._linhas[k * 3 + 2].dot(v))))
			if not torce:
				pior = maxf(pior, quer.distance_to(p))
		certo.append(pior < 0.001)
	par[0].free()
	return _deu(certo)

# A ponta chega em todo lugar que a perna alcança; no que não alcança, estica até onde dá, e osso nenhum muda de tamanho.
func test_a_perna_alcanca_e_nao_estica() -> bool:
	var par := _novo()
	var e: Esqueleto = par[1]
	_torcer(e)
	var l1 := e.casa("coxa_e").distance_to(e.casa("canela_e"))
	var l2 := e.casa("canela_e").distance_to(e.casa("pe_e"))
	var pior := 0.0
	var mudou := 0.0
	for k in 200:
		var a := e.agora("coxa_e").origin
		var longe := sorte.randf_range(absf(l1 - l2) + 0.05, (l1 + l2) * (1.0 if k % 2 else 1.6))
		var alvo := a + Vector3(sorte.randf_range(-1, 1), -1.2, sorte.randf_range(-1, 1)).normalized() * longe
		var pisa := Quaternion(Vector3.UP, sorte.randf_range(-1, 1))
		e.por_o_pe("coxa_e", "canela_e", "pe_e", alvo, Vector3(0.2, 0.1, 1.0), pisa)
		var joelho := e.agora("canela_e").origin
		var pe := e.agora("pe_e")
		mudou = maxf(mudou, maxf(absf(a.distance_to(joelho) - l1), absf(joelho.distance_to(pe.origin) - l2)))
		if longe < l1 + l2 - 0.02:
			pior = maxf(pior, pe.origin.distance_to(alvo))
		pior = maxf(pior, pe.basis.get_rotation_quaternion().angle_to(pisa) * 0.1)
	par[0].free()
	return _deu([pior < 0.002, mudou < 0.001], "errou %f, esticou %f" % [pior, mudou])

# Persegue o alvo e para nele, com quadro curto ou comprido; o corpo vira, e ela fica pra trás e depois volta.
func test_a_corrente_atrasa_e_assenta() -> bool:
	var certo := []
	for dt: float in [1.0 / 60.0, 1.0 / 20.0, 0.2]:
		var c := Esqueleto.Corrente.new(["a", "b", "c", "d"], 90.0, 25.0)
		var alvo := PackedVector2Array([Vector2(0.2, 0), Vector2(0.2, 0.1), Vector2(0, 0.3), Vector2(-0.1, 0)])
		for k in int(6.0 / dt):
			c.passar(alvo, Vector2.ZERO, 1.0, dt)
		var perto := range(4).all(func(k: int) -> bool: return c.x[k].distance_to(alvo[k]) < 0.01)
		c.passar(alvo, Vector2(0, 0.5), 1.0, dt)
		certo.append_array([perto, c.x[3].y < alvo[3].y - 0.03])
	return _deu(certo)

func test_o_que_se_prende_vai_junto_e_a_pintura_troca() -> bool:
	var par := _novo()
	var e: Esqueleto = par[1]
	var preso := e.prender("cabeca")
	_torcer(e)
	e.vestir()
	var certo := [preso.position.distance_to(e.agora("cabeca").origin) < 0.001]
	var base := Malha.material_vivo()
	var antes := base.shader
	base.shader = load("res://scripts/mundo/modelo_vivo_leve.gdshader")
	e.vestir()
	certo.append((e.pele.material_override as ShaderMaterial).shader == base.shader)
	base.shader = antes
	par[0].free()
	return _deu(certo)
