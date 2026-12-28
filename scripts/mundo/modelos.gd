extends RefCounted
class_name Modelos
# Low poly em assets/modelos/<nome>.glb.

# Item sem GLB próprio usa o de outro, com outras cores: {material do GLB: cor}.
const ITENS := {
	"cobre": ["minerio", {}],
	"ferro": ["minerio_ferro", {}],
	"estanho": ["minerio_cristal", {}],
	"cobre_triturado": ["minerio_moido", {}],
	"estanho_triturado": ["minerio_moido", {"metal": "#8fd4ea", "metal_claro": "#e8f8ff"}],
	"ferro_triturado": ["minerio_moido", {"metal": "#a25a47", "metal_claro": "#f0cdbb"}],
	"lingote_cobre": ["lingote", {}],
	"lingote_ferro": ["lingote", {"metal": "#a3abb2", "metal_claro": "#dfe5e9"}],
	"lingote_estanho": ["lingote", {"metal": "#a9ccd8", "metal_claro": "#e4f4f9"}],
	"bronze": ["lingote", {"metal": "#b98232", "metal_claro": "#e8bd68"}],
	"semente_cenoura": ["semente", {}],
	"semente_batata": ["semente", {"fita": "#a77b45", "grao": "#dcb882"}],
	"semente_milho": ["semente", {"fita": "#f2bd2c", "grao": "#ffdc6b"}],
	"assada": ["carne", {"carne": "#8b4a29", "gordura": "#c98c56"}],
	"ui_calor": ["chama", {}],
}

const CUBINHOS := 7.0  # da maior medida, na versão de longe
static var _prontos: Dictionary = {}

static func malha(nome: String) -> ArrayMesh:
	if not _prontos.has(nome):
		_prontos[nome] = Folhagem.malha(nome) if Folhagem.tem(nome) else _juntar([[nome, Transform3D()]])
	return _prontos[nome]

# Só as peças do GLB com nome começado assim.
static func so_com(nome: String, comecos: Array) -> ArrayMesh:
	var chave := "%s so com %s" % [nome, comecos]
	if not _prontos.has(chave):
		var entra := func(peca: String) -> bool: return comecos.any(func(c: String) -> bool: return peca.begins_with(c))
		_prontos[chave] = Folhagem.malha(nome, entra) if Folhagem.tem(nome) else _juntar([[nome, Transform3D(), {}, entra]])
	return _prontos[chave]

# O mesmo modelo com outras cores: {material do GLB: cor}.
static func tingida(nome: String, cores: Dictionary) -> ArrayMesh:
	var chave := "%s %s" % [nome, cores]
	if not _prontos.has(chave):
		_prontos[chave] = _juntar([[nome, Transform3D(), cores]])
	return _prontos[chave]

static func item(id: StringName) -> ArrayMesh:
	if Trofeus.TROFEUS.has(String(id)):
		return Trofeus.malha(id)
	if Bloquinho.tem(id):
		return Bloquinho.malha(id)
	if Carpintaria.desenha(id):
		return Carpintaria.solta(id)
	if Armadura.peca(id) != "":
		return Vestuario.solta(id)
	if id == &"moinho":
		return Obras.moinho_inteiro()
	if id == &"portal":  # aberto: com a tampa junto, uma coisa entra na outra
		return Obras.obra(id)
	if id == &"barco":
		return Estaleiro.casco()
	if id == Construcao.ESCADA:
		return EscadaDeCorda.rolo()
	if id == &"cerca":  # poste sozinho parece estaca
		return cerca([Vector3i.LEFT, Vector3i.RIGHT])
	if id == &"calha":
		return Obras.calha([Vector3i.LEFT, Vector3i.RIGHT])
	var chave := "item " + id
	if not _prontos.has(chave):
		var forma: Array = ITENS.get(String(id), [String(id), {}])
		_prontos[chave] = _juntar([[forma[0], Transform3D(), forma[1]]])
	return _prontos[chave]

# A versão de longe: junta os vértices que caem no mesmo cubinho e joga fora as faces que sumiram. Mesma cor e mesmo tamanho; o fosco não se mistura com o polido.
static func rala(cheia: ArrayMesh) -> ArrayMesh:
	var chave := "rala %d" % cheia.get_instance_id()
	if _prontos.has(chave):
		return _prontos[chave]
	var caixa := cheia.get_aabb()
	var cubo := maxf(caixa.size.y, maxf(caixa.size.x, caixa.size.z)) / CUBINHOS
	var saida: ArrayMesh = null
	for s in cheia.get_surface_count():
		var arr := cheia.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var cores: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
		var somas := {}  # cubinho, e se brilha -> [soma dos pontos, quantos]
		var casas: Array[Vector4i] = []
		for i in v.size():
			var q := Vector3i(((v[i] - caixa.position) / cubo).round())
			casas.append(Vector4i(q.x, q.y, q.z, int(Malha.brilha(cores[i]))))
			var e: Array = somas.get_or_add(casas[i], [Vector3.ZERO, 0])
			e[0] += v[i]
			e[1] += 1
		var malha := Malha.new()
		var ja := {}
		for t in range(0, idx.size(), 3):
			var c: Array[Vector4i] = [casas[idx[t]], casas[idx[t + 1]], casas[idx[t + 2]]]
			if c[0] == c[1] or c[1] == c[2] or c[0] == c[2]:
				continue
			var igual := c.duplicate()
			igual.sort()
			if ja.has(igual):
				continue
			ja[igual] = true
			var q := c.map(func(casa: Vector4i) -> Vector3: return somas[casa][0] / somas[casa][1])
			malha.triangulo(q[0], q[1], q[2], cores[idx[t]])
		saida = malha.fechar(saida, cheia.surface_get_material(s))
	_prontos[chave] = saida if saida != null else cheia
	return _prontos[chave]

# Poste com duas travas pra cada lado que tem outra cerca.
static func cerca(vizinhas: Array) -> ArrayMesh:
	var chave := "cerca %s" % [vizinhas]
	if not _prontos.has(chave):
		var pecas := [["cerca", Transform3D()]]
		for d: Vector3i in vizinhas:
			for y: float in [0.41, 0.83]:
				pecas.append(["cerca_trave", Transform3D(Basis(Vector3.UP, atan2(-d.z, d.x)), Vector3(0, y, 0))])
		_prontos[chave] = _juntar(pecas)
	return _prontos[chave]

# Canteiro plantado: 3 fileiras do mesmo pé, cada um com seu giro e tamanho.
static func horta(nome: String, por_fileira: int, variante: int) -> ArrayMesh:
	var chave := "%s x%d #%d" % [nome, por_fileira, variante]
	if not _prontos.has(chave):
		var sorte := RandomNumberGenerator.new()
		sorte.seed = variante
		var pes := []
		for z: float in [-0.3, 0.0, 0.3]:
			for i in por_fileira:
				var x := (i + 0.5) / por_fileira - 0.5 + sorte.randf_range(-0.04, 0.04)
				var giro := Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3.ONE * sorte.randf_range(0.85, 1.15))
				pes.append([nome, Transform3D(giro, Vector3(x, 0.14, z))])
		_prontos[chave] = _juntar(pes)
	return _prontos[chave]

# O GLB vem em várias peças, cada uma com seu material e uma paletinha de tons.
# Vira uma malha só, com a cor no vértice: desenha de uma vez e repete barato pela ilha.
# modelos: [nome do GLB, Transform3D, cores trocadas (opcional), quais peças entram (opcional)], um ou vários.
static func _juntar(modelos: Array) -> ArrayMesh:
	var fosca := Malha.new()
	var polida := Malha.new()
	var acesa := Malha.new()
	for m: Array in modelos:
		var cena: Node = load("res://assets/modelos/%s.glb" % m[0]).instantiate()
		_somar(cena, m[1], m[2] if m.size() > 2 else {}, fosca, polida, acesa, m[3] if m.size() > 3 else Callable())
		cena.free()
	return Malha.num_so(fosca, polida, acesa)

# Modelo de bicho, com as peças soltas pra animar: {nome: {malha, pivo}}.
static func partes(nome: String) -> Dictionary:
	var chave := "partes " + nome
	if not _prontos.has(chave):
		var cena: Node = load("res://assets/modelos/%s.glb" % nome).instantiate()
		var pecas := {}
		for grupo: Node3D in cena.find_child(nome, true, false).get_children():
			var onde := _na_cena(grupo)
			var fosca := Malha.new()
			var polida := Malha.new()
			var acesa := Malha.new()
			_somar(grupo, onde.affine_inverse(), {}, fosca, polida, acesa)
			pecas[String(grupo.name)] = {"pivo": onde.origin, "malha": Malha.num_so(fosca, polida, acesa)}
		cena.free()
		_prontos[chave] = pecas
	return _prontos[chave]

static func _na_cena(no: Node3D) -> Transform3D:
	var onde := no.transform
	var pai := no.get_parent()
	while pai is Node3D:
		onde = (pai as Node3D).transform * onde
		pai = pai.get_parent()
	return onde

static func _somar(cena: Node, base: Transform3D, cores: Dictionary, fosca: Malha, polida: Malha, acesa: Malha, entra := Callable()) -> void:
	for peca: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		if entra.is_valid() and not entra.call(String(peca.name)):
			continue
		var onde := base * _na_cena(peca)
		for s in peca.mesh.get_surface_count():
			var mat: BaseMaterial3D = peca.mesh.surface_get_material(s)
			var destino := acesa if mat.emission_enabled else (polida if mat.roughness < 0.6 else fosca)
			var tons: Image = mat.albedo_texture.get_image() if mat.albedo_texture != null else null
			var arr := peca.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uv: Variant = arr[Mesh.ARRAY_TEX_UV]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			var tinta := Color(cores.get(mat.resource_name, mat.albedo_color))
			for t in range(0, idx.size(), 3):
				var cor := tinta
				if tons != null and uv != null:
					var meio: Vector2 = (uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
					var px := Vector2i((meio * Vector2(tons.get_size())).floor()).clamp(Vector2i.ZERO, tons.get_size() - Vector2i.ONE)
					cor = (cor.srgb_to_linear() * tons.get_pixelv(px).srgb_to_linear()).linear_to_srgb()
				destino.triangulo(onde * v[idx[t]], onde * v[idx[t + 1]], onde * v[idx[t + 2]], cor)
