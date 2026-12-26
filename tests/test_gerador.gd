extends RefCounted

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

func test_tem_minerio_de_cada_tipo_na_rocha() -> bool:
	var blocos := Gerador.gerar(555)
	return blocos.has(Mundo.Bloco.COBRE) and blocos.has(Mundo.Bloco.ESTANHO) and blocos.has(Mundo.Bloco.FERRO)
