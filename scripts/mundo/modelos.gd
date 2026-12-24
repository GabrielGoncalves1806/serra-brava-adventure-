extends RefCounted
class_name Modelos
# Low poly em assets/modelos/<nome>.glb. O que ainda não tem GLB usa as caixas da POC:
# [largura, altura, fundo, x, y, z, cor, giro].

const PARTES := {
	"cerca": [[.16, 1.1, .16, 0, .55, 0, "#7a5230"]],
	"fogueira": [[1, .18, .22, 0, .1, 0, "#6d4a30", .78], [1, .18, .22, 0, .14, 0, "#6d4a30", -.78], [.4, .6, .4, 0, .45, 0, "#ff9b2e"],
		[.26, .2, .26, .6, .1, 0, "#8b9094"], [.26, .2, .26, .3, .1, .52, "#8b9094", 1], [.26, .2, .26, -.3, .1, .52, "#8b9094", 2],
		[.26, .2, .26, -.6, .1, 0, "#8b9094", 3], [.26, .2, .26, -.3, .1, -.52, "#8b9094", 4], [.26, .2, .26, .3, .1, -.52, "#8b9094", 5]],
	"fornalha": [[1.5, .5, 1.5, 0, .25, 0, "#6d7377"], [1.35, .8, 1.35, 0, .9, 0, "#8b9094"], [1.5, .2, 1.5, 0, 1.4, 0, "#6d7377"],
		[.45, .7, .45, -.35, 1.8, -.35, "#5f6468"], [.62, .5, .06, 0, .72, .69, "#2b1a10"], [.42, .2, .08, 0, .6, .7, "#ff8a2e"]],
	"oficina": [[1.7, .35, 1.1, 0, .2, 0, "#765238"], [1.6, .12, 1, 0, .48, 0, "#bd8a54"], [.22, .8, .22, -.55, .92, -.3, "#795438"],
		[.22, .8, .22, .55, .92, -.3, "#795438"], [.22, .8, .22, -.55, .92, .3, "#795438"], [.22, .8, .22, .55, .92, .3, "#795438"],
		[.9, .12, .7, 0, .95, 0, "#9da5a3"]],
	"canteiro": [[1, .12, 1, 0, .06, 0, "#5a3d26"], [.9, .06, .14, 0, .14, -.3, "#6d4a30"],
		[.9, .06, .14, 0, .14, 0, "#6d4a30"], [.9, .06, .14, 0, .14, .3, "#6d4a30"]],
}

static var _prontos: Dictionary = {}

static func malha(nome: String) -> ArrayMesh:
	if not _prontos.has(nome):
		var glb := "res://assets/modelos/%s.glb" % nome
		_prontos[nome] = _juntar([[nome, Transform3D()]]) if ResourceLoader.exists(glb) else Malha.voxels(PARTES[nome])
	return _prontos[nome]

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
	for m: Array in modelos:
		var cena: Node = load("res://assets/modelos/%s.glb" % m[0]).instantiate()
		_somar(cena, m[1], fosca, polida)
		cena.free()
	return polida.fechar(fosca.fechar(), Malha.material_polido())

static func _somar(cena: Node, base: Transform3D, fosca: Malha, polida: Malha) -> void:
	for peca: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var onde := peca.transform
		var pai := peca.get_parent()
		while pai is Node3D:
			onde = (pai as Node3D).transform * onde
			pai = pai.get_parent()
		onde = base * onde
		for s in peca.mesh.get_surface_count():
			var mat: BaseMaterial3D = peca.mesh.surface_get_material(s)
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
				(polida if mat.roughness < 0.6 else fosca).triangulo(onde * v[idx[t]], onde * v[idx[t + 1]], onde * v[idx[t + 2]], cor)
