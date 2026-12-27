extends RefCounted
# O item que se põe como bloco inteiro é um bloco também na mão, no chão e no ícone (tarefa J3).

func _certo(nome: String, valor: bool, veio: Variant = "") -> bool:
	if not valor:
		print(nome, ": ", veio)
	return valor

func test_quem_vira_bloco_inteiro_e_um_cubo() -> bool:
	var certo := true
	for id: StringName in Acoes.SOLTOS:
		if Acoes.SOLTOS[id] >= Formas.DE:
			continue
		var caixa := Modelos.item(id).get_aabb()
		var cubo := caixa.size.x > 0.9 and caixa.size.x < 1.3 and absf(caixa.size.x - caixa.size.y) < 0.3 and absf(caixa.size.z - caixa.size.y) < 0.3
		certo = _certo(String(id), cubo and absf(caixa.position.y) < 0.05, caixa) and certo
	return certo

# A cor e a camada de cada face são as que o pedaço do mundo usa.
func test_terra_barro_e_pedra_tem_o_desenho_do_mundo() -> bool:
	var certo := true
	for caso: Array in [[&"terra", Mundo.Bloco.TERRA, [0, 1, 2]], [&"barro", Mundo.Bloco.LAMA, [6, 6, 6]], [&"pedra", Mundo.Bloco.PEDRA, [3, 3, 3]], [&"areia", Mundo.Bloco.AREIA, [21, 21, 21]], [&"azulejo", Mundo.Bloco.AZULEJO, [23, 23, 23]]]:
		var arr := Modelos.item(caso[0]).surface_get_arrays(0)
		var normais: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		certo = _certo(String(caso[0]) + " leve", arr[Mesh.ARRAY_INDEX].size() == 36, arr[Mesh.ARRAY_INDEX].size()) and certo
		for i in normais.size():
			var cor := MalhaChunk._cor_bloco(caso[1], normais[i].round())
			var camada: int = caso[2][0 if normais[i].y > 0.5 else 1 if normais[i].y < -0.5 else 2]
			if absf(cores[i].r - cor.r) + absf(cores[i].g - cor.g) + absf(cores[i].b - cor.b) > 0.02 or cores[i].a8 != camada:
				certo = _certo(String(caso[0]), false, [normais[i], cores[i], cor, camada])
				break
	return certo

# O bloco de construir é o do mundo, com a borda: a mesma conta de triângulos, as mesmas cores, e em pé no meio.
func test_o_de_construir_e_o_do_mundo() -> bool:
	var certo := true
	for id: StringName in Acoes.SOLTOS:
		if Bloquinho.DE.has(id) or id in Bloquinho.SO_DE_AMOSTRA:
			continue
		var m := Mundo.new()
		m.definir_bloco(Vector3i(8, 20, 8), Acoes.SOLTOS[id])
		var de_la := MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0)
		m.free()
		var daqui := Modelos.item(id).surface_get_arrays(0)
		var camadas := func(cores: PackedColorArray) -> Dictionary:
			var tem := {}
			for c in cores:
				tem[c.a8 & (MalhaChunk.ABERTO - 1)] = true
			return tem
		certo = _certo(String(id) + " triângulos", daqui[Mesh.ARRAY_INDEX].size() == de_la[Mesh.ARRAY_INDEX].size(), [daqui[Mesh.ARRAY_INDEX].size(), de_la[Mesh.ARRAY_INDEX].size()]) and certo
		certo = _certo(String(id) + " camadas", camadas.call(daqui[Mesh.ARRAY_COLOR]) == camadas.call(de_la[Mesh.ARRAY_COLOR]), camadas.call(daqui[Mesh.ARRAY_COLOR])) and certo
		var meio := Modelos.item(id).get_aabb().get_center()
		certo = _certo(String(id) + " no meio", is_zero_approx(meio.x) and is_zero_approx(meio.z) and meio.y > 0.2, meio) and certo
	return certo

# A terra vermelha, que no mundo muda de cor com a altura, tem faixas também no cubo: quatro cores de lado, de ponta a ponta.
func test_a_terra_vermelha_tem_faixas() -> bool:
	var arr := Modelos.item(&"terra_vermelha").surface_get_arrays(0)
	var cores := {}
	for i in arr[Mesh.ARRAY_VERTEX].size():
		if absf(arr[Mesh.ARRAY_NORMAL][i].y) < 0.5:
			cores[Color(arr[Mesh.ARRAY_COLOR][i], 1.0).to_html(false)] = true
	return _certo("faixas", cores.size() == 4 and arr[Mesh.ARRAY_INDEX].size() == 36 + 4 * 3 * 6, [cores.keys(), arr[Mesh.ARRAY_INDEX].size()]) and _certo("de pé", absf(Modelos.item(&"terra_vermelha").get_aabb().size.y - 1.0) < 0.01)

# O celular troca a pintura, e o bloco solto vai junto.
func test_a_pintura_do_celular_pega_o_bloco_solto() -> bool:
	var agua := ShaderMaterial.new()
	Pintura.usar(true, agua)
	var leve := Bloquinho.material().shader.resource_path
	Pintura.usar(false, agua)
	var cheia := Bloquinho.material().shader.resource_path
	return leve.ends_with("bloquinho_leve.gdshader") and cheia.ends_with("bloquinho.gdshader") and Bloquinho.material().get_shader_parameter("camadas") != null
