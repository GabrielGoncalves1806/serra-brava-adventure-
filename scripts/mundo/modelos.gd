extends RefCounted
class_name Modelos
# Low poly em assets/modelos/<nome>.glb. O que ainda não tem GLB usa as caixas da POC:
# [largura, altura, fundo, x, y, z, cor, giro].

const PARTES := {
	"arvore": [[.45, 1.6, .45, 0, .8, 0, "#6d4a30"], [2.4, .45, 2.4, 0, 1.5, 0, "#2f6b47"], [1.9, .45, 1.9, 0, 2, 0, "#377a50", .78],
		[1.5, .45, 1.5, 0, 2.5, 0, "#3f8658"], [1.05, .45, 1.05, 0, 3, 0, "#479260", .78], [.6, .45, .6, 0, 3.45, 0, "#539e69"],
		[.25, .35, .25, 0, 3.85, 0, "#5fa872"]],
	"pedra": [[1.0, .8, .9, 0, .4, 0, "#8b9094", .3], [.6, .6, .6, .25, .3, .2, "#777c82", 1], [.6, .4, .6, -.15, .9, -.1, "#a1a6a8", .7]],
	"arbusto": [[.9, .65, .9, 0, .35, 0, "#3f7d3a", .4], [.6, .45, .6, .15, .75, -.1, "#4c9044"]],
	"frutas": [[.2, .2, .2, .5, .55, .15, "#d9304f"], [.2, .2, .2, -.45, .45, .3, "#d9304f"], [.2, .2, .2, .1, .6, .55, "#e8506a"],
		[.2, .2, .2, .3, 1, -.1, "#d9304f"], [.2, .2, .2, -.2, .72, -.3, "#e8506a"]],
	"graveto": [[.7, .1, .12, 0, .08, 0, "#8a6038", .5], [.35, .1, .1, .12, .1, .14, "#9a7044", -.6]],
	"pedrinha": [[.32, .2, .28, 0, .1, 0, "#9aa0a3", .4], [.2, .14, .2, .25, .07, .15, "#83898e"]],
	"cipo": [[.12, .5, .12, 0, .2, 0, "#4f7d32", .4], [.55, .1, .12, .05, .45, 0, "#66993d", .5], [.5, .1, .12, -.08, .3, .12, "#5b8a37", -.8],
		[.22, .06, .18, .3, .5, .15, "#7fb24c"], [.22, .06, .18, -.3, .36, .25, "#7fb24c", 1]],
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
		_prontos[nome] = _juntar(load(glb)) if ResourceLoader.exists(glb) else Malha.voxels(PARTES[nome])
	return _prontos[nome]

# O GLB vem em várias peças, cada uma com seu material e uma paletinha de tons.
# Vira uma malha só, com a cor no vértice: desenha de uma vez e repete barato pela ilha.
static func _juntar(glb: PackedScene) -> ArrayMesh:
	var cena := glb.instantiate()
	var fosca := Malha.new()
	var polida := Malha.new()
	for peca: MeshInstance3D in cena.find_children("*", "MeshInstance3D", true, false):
		var onde := peca.transform
		var pai := peca.get_parent()
		while pai is Node3D:
			onde = (pai as Node3D).transform * onde
			pai = pai.get_parent()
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
	cena.free()
	return polida.fechar(fosca.fechar(), Malha.material_polido())
