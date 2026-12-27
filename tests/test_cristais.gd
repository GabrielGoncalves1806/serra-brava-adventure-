extends RefCounted
# L94: o minério é um bloco de pedra com cristais de verdade saindo dele, na malha do pedaço.

const METAIS := [Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO, Mundo.Bloco.CARVAO]
const MEIO := Vector3i(8, 20, 8)
const FACE := 6  # pontos de índice de uma face de bloco

# A malha do pedaço (0, 0) com estes blocos.
func _arrays(postos: Dictionary) -> Array:
	var m := Mundo.new()
	for p: Vector3i in postos:
		m.definir_bloco(p, postos[p])
	var mesh := MalhaChunk.construir(m, Vector3i.ZERO)
	m.free()
	return mesh.surface_get_arrays(0)

# Só os triângulos de cristal, que são os que levam o número do minério: [a, b, c, normal]
func _cristais(arr: Array) -> Array:
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var cor: PackedColorArray = arr[Mesh.ARRAY_COLOR]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var achados := []
	for i in range(0, idx.size(), 3):
		if cor[idx[i]].a8 % MalhaChunk.ABERTO in METAIS:
			achados.append([v[idx[i]], v[idx[i + 1]], v[idx[i + 2]], n[idx[i]]])
	return achados

# Pedra em volta, com esta face aberta. `tapa` = o que também é pedra na camada da frente.
func _na_parede(id: int, p: Vector3i, k: int, tapa: Array) -> Dictionary:
	var n := Vector3i(MalhaChunk.FACES[k]["offset"])
	var postos := {}
	for x in range(-1, 2):
		for y in range(-1, 2):
			for z in range(-1, 2):
				var d := Vector3i(x, y, z)
				var na_frente := d.x * n.x + d.y * n.y + d.z * n.z == 1
				if not na_frente or d - n in tapa:
					postos[p + d] = Mundo.Bloco.PEDRA
	postos[p] = id
	return postos

func test_a_pedra_em_volta_e_a_da_parede() -> bool:
	for id: int in METAIS:
		var com := _arrays({MEIO: id})
		var sem := _arrays({MEIO: Mundo.Bloco.PEDRA})
		var faces := []
		var cor: PackedColorArray = com[Mesh.ARRAY_COLOR]
		var v: PackedVector3Array = com[Mesh.ARRAY_VERTEX]
		for i in cor.size():
			if cor[i].a8 % MalhaChunk.ABERTO == Mundo.Bloco.PEDRA:
				faces.append([v[i], cor[i]])
		var era := []
		for i in sem[Mesh.ARRAY_VERTEX].size():
			era.append([sem[Mesh.ARRAY_VERTEX][i], sem[Mesh.ARRAY_COLOR][i]])
		if faces != era or era.size() != 24:
			print("a face do minério ", id, " não é a da pedra")
			return false
	return true

func test_so_sai_cristal_de_face_a_vista() -> bool:
	for id: int in METAIS:
		var enterrado := _na_parede(id, MEIO, 0, [])
		for x in range(-1, 2):
			for z in range(-1, 2):
				enterrado[MEIO + Vector3i(x, 1, z)] = Mundo.Bloco.PEDRA
		if not _cristais(_arrays(enterrado)).is_empty():
			print("cristal em bloco enterrado")
			return false
		for k in 6:
			if _cristais(_arrays(_na_parede(id, MEIO, k, []))).is_empty():
				print("a face ", k, " do minério ", id, " ficou sem cristal")
				return false
	return true

# Encaixe: a raiz na pedra, a ponta a até um quarto de bloco, e nada dentro do bloco do lado.
func test_nenhum_voa_nem_entra_no_vizinho() -> bool:
	for id: int in METAIS:
		for k in 6:
			var n := Vector3(MalhaChunk.FACES[k]["normal"])
			var lados := [Vector3i(0, 0, 0)]
			for o in 6:
				if o / 2 != k / 2:
					lados.append(Vector3i(MalhaChunk.FACES[o]["offset"]))
			for vez in Cristais.ARRANJOS:
				var p := MEIO + Vector3i(vez % 4, 0, vez / 4 * 3)
				for aberto: Vector3i in lados:  # fechado de todo lado menos este (o zero: menos nenhum)
					var tapa := []
					for x in range(-1, 2):
						for y in range(-1, 2):
							for z in range(-1, 2):
								var d := Vector3i(x, y, z)
								if d != Vector3i.ZERO and d != aberto and Vector3(d).dot(n) == 0.0:
									tapa.append(d)
					var c := Vector3(p) + Vector3.ONE * 0.5
					for t: Array in _cristais(_arrays(_na_parede(id, p, k, tapa))):
						var fundo := INF
						for q: Vector3 in t.slice(0, 3):
							var alto := (q - c).dot(n) - 0.5
							fundo = minf(fundo, alto)
							var fora := (q - c - n * (q - c).dot(n))
							var passou := fora - Vector3(aberto) * fora.dot(Vector3(aberto))
							var de_lado := fora.dot(Vector3(aberto))
							if alto > Cristais.ALTO + 0.001 or alto > 0.0 and passou.abs()[passou.abs().max_axis_index()] > 0.5 \
									or de_lado > 0.5 + Cristais.PASSA or alto <= 0.0 and fora.abs()[fora.abs().max_axis_index()] > 0.5 and aberto == Vector3i.ZERO:
								print("minério %d, face %d, arranjo %d: ponto fora do lugar %s" % [id, k, vez, q - c])
								return false
	return true

# Cada peça é fechada por fora: nenhuma face do avesso, e nenhuma faltando.
func test_todas_as_pecas_e_todas_viradas_pra_fora() -> bool:
	for id: int in METAIS:
		var pecas: Array = Cristais.JEITOS[id]["pecas"]
		for a: Dictionary in Cristais._arranjos[id]:
			var molde: Molde = a["dentro"]
			var por_peca := molde.pontos.size() / pecas.size()
			var lados: int = Cristais.JEITOS[id]["lados"]
			var certo := lados * 9 if Cristais.JEITOS[id].has("ponta") else lados * 12 + (lados - 2) * 3
			if por_peca != certo or molde.pontos.size() % pecas.size() != 0:
				print("o minério ", id, " ficou sem alguma peça: ", molde.pontos.size(), " pontos")
				return false
			for m: Molde in [molde, a["quina"]]:
				for i in range(0, m.pontos.size(), certo):
					var meio := Vector3.ZERO
					for q in certo:
						meio += m.pontos[i + q] / certo
					for t in range(i, i + certo, 3):
						var fora := (m.pontos[t + 1] - m.pontos[t]).cross(m.pontos[t + 2] - m.pontos[t])
						if fora.dot(m.pontos[t] - meio) >= 0.0 or m.normais[t].dot(m.pontos[t] - meio) <= 0.0:
							print("face do avesso no minério ", id)
							return false
	return true

# O7: a fenda escura fica rente à pedra, dentro da face e virada pra fora, e toda peça de dentro sai dela ou encostada nela.
func test_a_fenda_fica_na_face_e_as_pecas_saem_dela() -> bool:
	for id: int in METAIS:
		for a: Dictionary in Cristais._arranjos[id]:
			var fenda: Molde = a["fenda"]
			var certo := fenda.pontos.size() == 18
			for i in fenda.pontos.size():
				var q := fenda.pontos[i]
				certo = certo and fenda.normais[i].z > 0.99 and q.z > 0.002 and q.z < 0.02 and absf(q.x) < 0.48 and absf(q.y) < 0.48
				certo = certo and fenda.cores[i].get_luminance() < 0.2 and fenda.cores[i].a8 == id
			var pecas: int = Cristais.JEITOS[id]["pecas"].size()
			var cada: int = a["dentro"].pontos.size() / pecas
			for n in pecas:
				var perto := INF
				for i in range(n * cada, (n + 1) * cada):
					for q in fenda.pontos:
						perto = minf(perto, Vector2(q.x - a["dentro"].pontos[i].x, q.y - a["dentro"].pontos[i].y).length())
				certo = certo and perto < 0.14
			if not certo:
				print("fenda fora do lugar no minério ", id)
				return false
	return true

func test_vizinhos_diferentes_e_sempre_iguais_a_si() -> bool:
	for id: int in METAIS:
		var vistos := {}
		for d: Vector3i in [Vector3i.ZERO, Vector3i.RIGHT, Vector3i.UP]:
			var pontos := []
			for t: Array in _cristais(_arrays(_na_parede(id, MEIO + d, 4, []))):
				pontos.append((t[0] - Vector3(d)).snapped(Vector3.ONE * 0.001))
			if vistos.has(pontos):
				print("dois vizinhos iguais no minério ", id)
				return false
			vistos[pontos] = true
		if str(_arrays(_na_parede(id, MEIO, 4, []))) != str(_arrays(_na_parede(id, MEIO, 4, []))):
			return false
	return true

# O celular é fraco: uma face não passa disto.
func test_uma_face_custa_pouco() -> bool:
	for id: int in METAIS:
		for a: Dictionary in Cristais._arranjos[id]:
			var quantos: int = (a["dentro"].pontos.size() + a["quina"].pontos.size() + a["fenda"].pontos.size()) / 3
			if quantos > 100:
				print("o minério ", id, " tem ", quantos, " triângulos numa face")
				return false
	return true

# L95: quem apanha racha inteiro, a pedra e os cristais.
func test_os_cristais_racham_com_o_bloco() -> bool:
	var m := Mundo.new()
	var r := Rachadura.new()
	var certo := true
	for id: int in METAIS:
		m.definir_bloco(MEIO, id)
		var quantos := []
		for quanto: float in [0.1, 0.5, 1.0]:
			r.mostrar(m, MEIO, quanto)
			quantos.append(r._cristais.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX].size())
		var pontos: PackedVector3Array = r._cristais.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
		var c := Vector3(MEIO) + Vector3.ONE * 0.5
		for q in pontos:
			var longe := (r.transform * r._cristais.transform * q - c).abs()
			if longe[longe.max_axis_index()] < 0.3 or longe[longe.max_axis_index()] > 0.52 + Cristais.ALTO:
				print("risco fora do cristal no minério ", id, ": ", longe)
				certo = false
				break
		if quantos[0] == 0 or quantos[1] <= quantos[0] or quantos[2] <= quantos[1]:
			print("o minério ", id, " rachou assim: ", quantos)
			certo = false
		r.mostrar(m, MEIO, 0.0)
	m.definir_bloco(MEIO, Mundo.Bloco.PEDRA)
	r.mostrar(m, MEIO, 0.5)
	certo = certo and r.visible and r._cristais.mesh == null
	r.free()
	m.free()
	return certo

func test_a_lasca_tem_a_cor_do_cristal() -> bool:
	for id: int in METAIS:
		var cores: Array = Cristais.JEITOS[id]["cores"]
		if cores.filter(func(c: String) -> bool: return c in Lascas.DE_BLOCO[id]).size() < 3:
			print("a lasca do minério ", id, " é de outra cor")
			return false
	return true
