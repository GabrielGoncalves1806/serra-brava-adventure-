extends RefCounted

# O Godot só desenha a face cujos vértices estão em sentido horário vistos de fora.
func test_faces_viradas_pra_fora() -> bool:
	var m := Mundo.new()
	m.definir_bloco(Vector3i(1, 1, 1), Mundo.Bloco.TERRA)
	var arr := MalhaChunk.construir(m, Vector3i.ZERO).surface_get_arrays(0)
	m.free()
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
	var centro := Vector3(1.5, 1.5, 1.5)
	var certo := true
	for i in range(0, idx.size(), 3):
		var a := v[idx[i]]
		var fora := (v[idx[i + 1]] - a).cross(v[idx[i + 2]] - a)
		if fora.dot(a - centro) >= 0 or n[idx[i]].dot(a - centro) <= 0:
			print("Triângulo do avesso, normal ", n[idx[i]])
			certo = false
	return certo and idx.size() == 36

func test_cores() -> bool:
	var cima := Vector3.UP
	var lado := Vector3.RIGHT
	var grama := Color("#6f9e4c")
	var terra := Color(0.5, 0.35, 0.2)
	return MalhaChunk._cor_bloco(Mundo.Bloco.GRAMA, cima) == grama \
		and MalhaChunk._cor_bloco(Mundo.Bloco.TERRA, cima) == grama \
		and MalhaChunk._cor_bloco(Mundo.Bloco.TERRA, lado) == terra \
		and MalhaChunk._cor_bloco(Mundo.Bloco.PEDRA, cima) == Color(0.6, 0.6, 0.6) \
		and MalhaChunk._cor_bloco(Mundo.Bloco.AGUA, cima) == Color(0.2, 0.4, 0.8)

func test_cada_minerio_tem_sua_cor() -> bool:
	var cores := {}
	for id in [Mundo.Bloco.COBRE, Mundo.Bloco.ESTANHO, Mundo.Bloco.FERRO, Mundo.Bloco.CARVAO, Mundo.Bloco.PEDRA]:
		cores[MalhaChunk._cor_bloco(id, Vector3.UP)] = true
	return cores.size() == 5

func test_sem_numero_magico_de_bloco() -> bool:
	var fonte: String = (load("res://scripts/mundo/malha_chunk.gd") as GDScript).source_code
	return not fonte.contains("id == 1") and fonte.contains("Mundo.Bloco.")
