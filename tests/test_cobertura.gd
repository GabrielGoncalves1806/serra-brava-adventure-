extends RefCounted
# A pedra da serra ganha neve ou grama por cima, só no desenho (J10).

const SEMENTE := 12345

func _mundo() -> Mundo:
	var t := Terreno.da(SEMENTE)
	var m := Mundo.new()
	m.iniciar(Gerador.gerar(SEMENTE), Gerador.rio(SEMENTE), t.bioma, t.topo)
	return m

# Os pedaços com mais neve da ilha de casa.
func _da_serra(m: Mundo, quantos: int) -> Array[Vector3i]:
	var conta: Array = []
	for x in 16:
		for z in 16:
			var n := 0
			for a in range(2, 16, 4):
				for b in range(2, 16, 4):
					var p := Vector3i(x * 16 + a, 0, z * 16 + b)
					n += int(m.bioma(Vector3(p)) == Terreno.Bioma.SERRA and m.nasceu(p.x, p.z) - Mundo.NIVEL_AGUA in [6, 7, 8, 9])
			conta.append([n, Vector3i(x, 0, z)])
	conta.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var saem: Array[Vector3i] = []
	for k in quantos:
		saem.append(conta[k][1])
	return saem

# Vector3i do bloco -> {código: true} dos cantos do topo dele. O cristal de minério fica de fora: a ponta dele não cai em número inteiro.
func _topos(m: Mundo, c: Vector3i) -> Dictionary:
	var arr := MalhaChunk.construir(m, c).surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cor: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var saida := {}
	for i in range(0, idx.size(), 3):
		if n[idx[i]].y < 0.9 or v[idx[i]] != v[idx[i]].round() or v[idx[i + 1]] != v[idx[i + 1]].round():
			continue
		var p := Vector3i(((v[idx[i]] + v[idx[i + 1]] + v[idx[i + 2]]) / 3.0 - Vector3(0, 0.5, 0)).floor())
		for k in 3:
			saida.get_or_add(p, {})[cor[idx[i + k]].a8] = true
	return saida

func test_nenhum_andar_da_serra_tem_xadrez() -> bool:
	var m := _mundo()
	var viu := {}
	var errados := 0
	for c in _da_serra(m, 5):
		var topos := _topos(m, c)
		for p: Vector3i in topos:
			if p.y != m.nasceu(p.x, p.z) or m.bioma(Vector3(p)) != Terreno.Bioma.SERRA or not m.bloco(p) in [Mundo.Bloco.PEDRA, Mundo.Bloco.NEVE, Mundo.Bloco.TERRA]:
				continue
			var andar := p.y - Mundo.NIVEL_AGUA
			var quer: int = {6: Mundo.Bloco.TERRA + MalhaChunk.ABERTO, 7: Mundo.Bloco.PEDRA + MalhaChunk.ABERTO + Cobertura.CANTO, 8: Mundo.Bloco.PEDRA + MalhaChunk.ABERTO + Cobertura.CANTO,
				9: Mundo.Bloco.NEVE + MalhaChunk.ABERTO}.get(andar, -1)
			if quer < 0 or m.bloco(p + Vector3i.UP) != Mundo.Bloco.AR:
				continue
			viu["%d %d" % [andar, m.bloco(p)]] = true
			errados += int(topos[p] != {quer: true})
	m.free()
	if errados > 0 or viu.size() < 6:
		print("errados: ", errados, "  vistos: ", viu)
	return errados == 0 and viu.size() >= 6  # o 6 e o 9 com os dois blocos

func test_so_o_desenho_muda() -> bool:
	var m := _mundo()
	var c := _da_serra(m, 1)[0]
	var limpa := MalhaChunk.faces(MalhaChunk.janela(m, c), c, PackedByteArray(), null).fechar(null, MalhaChunk.material_chao())
	var coberta := MalhaChunk.construir(m, c)
	var a := limpa.surface_get_arrays(0)
	var b := coberta.surface_get_arrays(0)
	var certo: bool = a[Mesh.ARRAY_VERTEX] == b[Mesh.ARRAY_VERTEX] and a[Mesh.ARRAY_INDEX] == b[Mesh.ARRAY_INDEX] and a[Mesh.ARRAY_COLOR] != b[Mesh.ARRAY_COLOR] and m.diferencas.is_empty()
	m.free()
	return certo

# Tirou a neve e apareceu pedra, ou pôs pedra: ela fica limpa.
func test_onde_mexeram_a_pedra_e_pedra() -> bool:
	var m := _mundo()
	var certo := true
	var provas := 0
	for c in _da_serra(m, 2):
		for p: Vector3i in _topos(m, c).keys():
			if provas >= 6 or p.y != m.nasceu(p.x, p.z) or p.y - Mundo.NIVEL_AGUA != 9 or m.bloco(p + Vector3i.DOWN) != Mundo.Bloco.PEDRA:
				continue
			provas += 1
			m.definir_bloco(p, Mundo.Bloco.AR)
			var limpa := Mundo.Bloco.PEDRA + MalhaChunk.ABERTO
			certo = certo and _topos(m, c)[p + Vector3i.DOWN] == {limpa: true}
			m.definir_bloco(p, Mundo.Bloco.PEDRA)
			certo = certo and _topos(m, c)[p] == {limpa: true}
	m.free()
	return certo and provas == 6

func test_fora_da_serra_nao_tem_conta() -> bool:
	var m := _mundo()
	var vazias := 0
	var erradas := 0
	for x in 16:
		for z in 16:
			var tem := false
			for i in 256:
				tem = tem or m.bioma(Vector3(x * 16 + i % 16, 0, z * 16 + i / 16)) == Terreno.Bioma.SERRA
			if not tem:
				vazias += 1
				erradas += int(not Cobertura.da(m, Vector3i(x, 0, z)).is_empty())
	m.free()
	return vazias > 50 and erradas == 0

func test_os_dois_desenhos_sabem_da_cobertura() -> bool:
	var certo := Cobertura.CANTO == 128
	for nome: String in ["chao", "chao_leve"]:
		var fonte := FileAccess.get_file_as_string("res://scripts/mundo/%s.gdshader" % nome)
		certo = certo and fonte.contains("const int CANTO = 128;") and not fonte.contains(">= ABERTO")
		var campos: Array = (load("res://scripts/mundo/%s.gdshader" % nome) as Shader).get_shader_uniform_list().map(func(d: Dictionary) -> String: return d["name"])
		certo = certo and campos.has("dia")  # compila, e sabe a hora: de noite a neve não brilha sozinha
	return certo
