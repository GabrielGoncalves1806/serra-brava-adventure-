extends RefCounted

const COBRE := 5
const ESTANHO := 6
const FERRO := 7
const TERRA := 2
const AGUA := 4

func test_mesma_semente_bytes_iguais() -> bool:
	var a := Gerador.gerar(12345)
	var b := Gerador.gerar(12345)
	return a == b

func test_diferentes_sementes_bytes_diferentes() -> bool:
	var a := Gerador.gerar(1)
	var b := Gerador.gerar(2)
	return a != b

func test_centro_seco_e_plano() -> bool:
	var blocos := Gerador.gerar(777)
	var objs := Gerador.objetos(777, blocos)
	var idx := Mundo.indice(Vector3i(Mundo.MEIO, 34, Mundo.MEIO))
	if blocos[idx] != TERRA:
		return false
	if blocos[idx] == AGUA:
		return false
	return true

func test_tem_veio_de_cada_tipo() -> bool:
	var blocos := Gerador.gerar(555)
	var objs := Gerador.objetos(555, blocos)
	var tem_cobre := false
	var tem_estanho := false
	var tem_ferro := false
	for o in objs:
		var t: Variant = o["tipo"]
		if typeof(t) == TYPE_INT:
			if t == COBRE:
				tem_cobre = true
			elif t == ESTANHO:
				tem_estanho = true
			elif t == FERRO:
				tem_ferro = true
	return tem_cobre and tem_estanho and tem_ferro

func test_ferro_somente_longe_do_centro() -> bool:
	var blocos := Gerador.gerar(999)
	var objs := Gerador.objetos(999, blocos)
	for o in objs:
		var t: Variant = o["tipo"]
		if typeof(t) == TYPE_INT and t == FERRO:
			var pos: Vector3i = o["pos"]
			var d := Vector2(pos.x - Mundo.MEIO, pos.z - Mundo.MEIO).length()
			if d <= 40.0:
				return false
	return true
