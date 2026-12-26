extends RefCounted

const TERRA := 2

func test_um_bloco_solto_doze_triangulos() -> bool:
	var m := Mundo.new()
	m._ready()
	m.definir_bloco(Vector3i(5, 1, 5), TERRA)
	var mesh := MalhaChunk.construir(m, Vector3i(0, 0, 0))
	if mesh == null:
		return false
	var arr := mesh.surface_get_arrays(0)
	var idx: Array = arr[ArrayMesh.ARRAY_INDEX]
	return idx.size() / 3 == 12

func test_dois_vizinhos_vinte_triangulos() -> bool:
	var m := Mundo.new()
	m._ready()
	m.definir_bloco(Vector3i(5, 1, 5), TERRA)
	m.definir_bloco(Vector3i(6, 1, 5), TERRA)
	var mesh := MalhaChunk.construir(m, Vector3i(0, 0, 0))
	if mesh == null:
		return false
	var arr := mesh.surface_get_arrays(0)
	var idx: Array = arr[ArrayMesh.ARRAY_INDEX]
	return idx.size() / 3 == 20

func test_chunk_vazio_retorna_null() -> bool:
	var m := Mundo.new()
	m._ready()
	var mesh := MalhaChunk.construir(m, Vector3i(0, 0, 0))
	return mesh == null
