class_name Folhagem
# A copa da mata: a barriga escura e o topo claro, onde o sol pega, e um terceiro formato, alto e oval, tirado do primeiro.

const TOPO := Color("#5e9a48")
const BARRIGA := Color("#336c48")
const DE_ONDE := {"arvore_mata": "arvore_mata", "arvore_mata_2": "arvore_mata_2", "arvore_mata_3": "arvore_mata"}
const COPA_DE := 2.2   # m: daqui pra cima é copa e galho
const FINA := 0.74     # a oval
const ALTA := 1.30

# Folha da copa: o cipó pendurado é verde vivo, e fica como está.
static func _folha(c: Color) -> bool:
	return c.g > c.r and c.r < 0.27

static func tem(nome: String) -> bool:
	return DE_ONDE.has(nome)

static func malha(nome: String, entra := Callable()) -> ArrayMesh:
	var crua := Modelos._juntar([[DE_ONDE[nome], Transform3D(), {}, entra]])
	var oval := nome == "arvore_mata_3"
	var saida := ArrayMesh.new()
	for s in crua.get_surface_count():
		var arr := crua.surface_get_arrays(s)
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var cor: PackedColorArray = arr[Mesh.ARRAY_COLOR]
		var de := INF
		var ate := -INF
		var claro := 0.0
		var folhas := 0
		for i in v.size():
			if _folha(cor[i]):
				de = minf(de, v[i].y)
				ate = maxf(ate, v[i].y)
				claro += cor[i].get_luminance()
				folhas += 1
		for i in v.size():
			if folhas > 0 and _folha(cor[i]):
				var sobe := clampf(0.10 + 0.50 * (v[i].y - de) / (ate - de) + 0.36 * n[i].y, 0.0, 1.0)
				var tom := clampf(cor[i].get_luminance() * folhas / claro, 0.86, 1.14)  # o que cada folha já tinha de diferente
				var c := BARRIGA.lerp(TOPO, sobe)
				cor[i] = Color(c.r * tom, c.g * tom, c.b * tom, cor[i].a)
			if oval:
				var quanto := smoothstep(COPA_DE, COPA_DE + 0.6, v[i].y)
				var fina := lerpf(1.0, FINA, quanto)
				v[i] = Vector3(v[i].x * fina, v[i].y if quanto == 0.0 else COPA_DE + (v[i].y - COPA_DE) * lerpf(1.0, ALTA, quanto), v[i].z * fina)
				n[i] = Vector3(n[i].x / fina, n[i].y / lerpf(1.0, ALTA, quanto), n[i].z / fina).normalized()
		arr[Mesh.ARRAY_VERTEX] = v
		arr[Mesh.ARRAY_NORMAL] = n
		arr[Mesh.ARRAY_COLOR] = cor
		saida.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		saida.surface_set_material(s, crua.surface_get_material(s))
	return saida
