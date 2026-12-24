extends RefCounted
class_name Modelos
# Low poly em assets/modelos/<nome>.glb.

static var _prontos: Dictionary = {}

static func malha(nome: String) -> ArrayMesh:
	if not _prontos.has(nome):
		_prontos[nome] = _juntar([[nome, Transform3D()]])
	return _prontos[nome]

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
# modelos: [nome do GLB, Transform3D], um ou vários.
static func _juntar(modelos: Array) -> ArrayMesh:
	var fosca := Malha.new()
	var polida := Malha.new()
	var acesa := Malha.new()
	for m: Array in modelos:
		var cena: Node = load("res://assets/modelos/%s.glb" % m[0]).instantiate()
		_somar(cena, m[1], fosca, polida, acesa)
		cena.free()
	return acesa.fechar(polida.fechar(fosca.fechar(), Malha.material_polido()), Malha.material_aceso())

static func _somar(cena: Node, base: Transform3D, fosca: Malha, polida: Malha, acesa: Malha) -> void:
	for peca: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var onde := peca.transform
		var pai := peca.get_parent()
		while pai is Node3D:
			onde = (pai as Node3D).transform * onde
			pai = pai.get_parent()
		onde = base * onde
		for s in peca.mesh.get_surface_count():
			var mat: BaseMaterial3D = peca.mesh.surface_get_material(s)
			var destino := acesa if mat.emission_enabled else (polida if mat.roughness < 0.6 else fosca)
			var tons: Image = mat.albedo_texture.get_image() if mat.albedo_texture != null else null
			var arr := peca.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var uv: Variant = arr[Mesh.ARRAY_TEX_UV]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			for t in range(0, idx.size(), 3):
				var cor := mat.albedo_color
				if tons != null and uv != null:
					var meio: Vector2 = (uv[idx[t]] + uv[idx[t + 1]] + uv[idx[t + 2]]) / 3.0
					var px := Vector2i((meio * Vector2(tons.get_size())).floor()).clamp(Vector2i.ZERO, tons.get_size() - Vector2i.ONE)
					cor = (cor.srgb_to_linear() * tons.get_pixelv(px).srgb_to_linear()).linear_to_srgb()
				destino.triangulo(onde * v[idx[t]], onde * v[idx[t + 1]], onde * v[idx[t + 2]], cor)
