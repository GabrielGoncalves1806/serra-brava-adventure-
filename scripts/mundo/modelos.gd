extends RefCounted
class_name Modelos
# Low poly em assets/modelos/<nome>.glb.

# Item sem GLB próprio usa o de outro, com outras cores: {material do GLB: cor}.
const ITENS := {
	"pedra": ["pedrinha", {}],
	"cobre": ["minerio", {}],
	"ferro": ["minerio", {"rocha": "#74727a", "metal": "#e0a386", "metal_claro": "#fbdccb"}],
	"estanho": ["minerio_cristal", {}],
	"lingote_cobre": ["lingote", {}],
	"lingote_ferro": ["lingote", {"metal": "#a3abb2", "metal_claro": "#dfe5e9"}],
	"lingote_estanho": ["lingote", {"metal": "#a9ccd8", "metal_claro": "#e4f4f9"}],
	"bronze": ["lingote", {"metal": "#b98232", "metal_claro": "#e8bd68"}],
	"semente_cenoura": ["semente", {}],
	"semente_batata": ["semente", {"fita": "#a77b45", "grao": "#dcb882"}],
	"semente_milho": ["semente", {"fita": "#f2bd2c", "grao": "#ffdc6b"}],
	"assada": ["carne", {"carne": "#8b4a29", "gordura": "#c98c56"}],
	"machado1": ["machado_pedra", {"metal": "#84786a"}],
	"machado2": ["machado_pedra", {"cabo": "#7d4f2e", "metal": "#b9c0c6"}],
	"machado3": ["machado_metal", {"metal": "#dd7a35", "metal_claro": "#ffb47c"}],
	"machado4": ["machado_metal", {}],
	"picareta1": ["picareta_pedra", {"metal": "#84786a"}],
	"picareta2": ["picareta_pedra", {"cabo": "#7d4f2e", "metal": "#b9c0c6"}],
	"picareta3": ["picareta_metal", {"metal": "#dd7a35", "metal_claro": "#ffb47c"}],
	"picareta4": ["picareta_metal", {}],
}

# Construção feita de mais de um GLB, ou maior que ele: [nome, escala, posição, giro em graus (opcional)].
const OBRAS := {
	"roda_agua": [["roda_agua", Vector3(2.6, 2.6, 1.28), Vector3(0, 0.05, 0)], ["roda_apoio", Vector3.ONE, Vector3.ZERO]],
	"serraria": [["serraria", Vector3.ONE * 1.95, Vector3.ZERO], ["mastro", Vector3.ONE, Vector3(-0.78, 0, -0.88), -90.0]],
	# a saída é +z, como na reta; o nome diz de que lado o item chega
	"esteira_da_esquerda": [["esteira_curva_esp", Vector3.ONE, Vector3.ZERO, 90.0]],
	"esteira_da_direita": [["esteira_curva", Vector3.ONE, Vector3.ZERO, -90.0]],
}
# O que gira quando trabalha: peças do primeiro GLB da obra ([] = ele todo), pivô e eixo dentro dele, voltas por segundo.
const GIRAM := {
	"roda_agua": [[], Vector3(0, 0.5, 0), Vector3.BACK, 0.13],
	"serraria": [["disco", "centro"], Vector3(0.1, 0.5, 0), Vector3.BACK, 1.6],
}

static var _prontos: Dictionary = {}

static func malha(nome: String) -> ArrayMesh:
	if not _prontos.has(nome):
		_prontos[nome] = _juntar([[nome, Transform3D()]])
	return _prontos[nome]

# A construção inteira numa malha só, do tamanho que ela tem no mundo.
static func obra(id: StringName) -> ArrayMesh:
	if not OBRAS.has(String(id)):
		return malha(String(id))
	var chave := "obra " + id
	if not _prontos.has(chave):
		_prontos[chave] = _juntar(_partes_da_obra(id))
	return _prontos[chave]

static func _partes_da_obra(id: StringName) -> Array:
	return OBRAS[String(id)].map(func(p: Array) -> Array:
		return [p[0], Transform3D(Basis(Vector3.UP, deg_to_rad(p[3] if p.size() > 3 else 0.0)) * Basis.from_scale(p[1]), p[2]), {}])

# A obra sem a peça que gira, e só ela: {malha, pivo, eixo, voltas}.
static func fixa(id: StringName) -> ArrayMesh:
	if not GIRAM.has(String(id)):
		return obra(id)
	var chave := "fixa " + id
	if not _prontos.has(chave):
		var pecas := _partes_da_obra(id)
		var solta: Array = GIRAM[String(id)][0]
		if solta.is_empty():
			pecas.remove_at(0)
		else:
			pecas[0].append(func(peca: String) -> bool: return not solta.has(peca))
		_prontos[chave] = _juntar(pecas)
	return _prontos[chave]

# Sem escora quando não tem nada do lado pra ela apoiar.
static func mastro(com_escora: bool) -> ArrayMesh:
	if com_escora:
		return malha("mastro")
	if not _prontos.has("mastro liso"):
		_prontos["mastro liso"] = _juntar([["mastro", Transform3D(), {}, func(peca: String) -> bool: return peca != "escora"]])
	return _prontos["mastro liso"]

static func girante(id: StringName) -> Dictionary:
	var g: Array = GIRAM[String(id)]
	var parte: Array = _partes_da_obra(id)[0]
	var onde: Transform3D = parte[1]
	var chave := "girante " + id
	if not _prontos.has(chave):
		_prontos[chave] = _juntar([[parte[0], Transform3D(onde.basis, onde.basis * -(g[1] as Vector3)), {},
			func(peca: String) -> bool: return g[0].is_empty() or g[0].has(peca)]])
	return {"malha": _prontos[chave], "pivo": onde * (g[1] as Vector3), "eixo": g[2], "voltas": g[3]}

# O mesmo modelo com outras cores: {material do GLB: cor}.
static func tingida(nome: String, cores: Dictionary) -> ArrayMesh:
	var chave := "%s %s" % [nome, cores]
	if not _prontos.has(chave):
		_prontos[chave] = _juntar([[nome, Transform3D(), cores]])
	return _prontos[chave]

static func item(id: StringName) -> ArrayMesh:
	if id == &"cerca":  # poste sozinho parece estaca
		return cerca([Vector3i.LEFT, Vector3i.RIGHT])
	var chave := "item " + id
	if not _prontos.has(chave):
		var forma: Array = ITENS.get(String(id), [String(id), {}])
		_prontos[chave] = _juntar([[forma[0], Transform3D(), forma[1]]])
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
	return acesa.fechar(polida.fechar(fosca.fechar(), Malha.material_polido()), Malha.material_aceso())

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
			pecas[String(grupo.name)] = {"pivo": onde.origin,
				"malha": acesa.fechar(polida.fechar(fosca.fechar(), Malha.material_polido()), Malha.material_aceso())}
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
